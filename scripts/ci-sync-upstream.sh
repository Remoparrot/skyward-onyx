#!/usr/bin/env bash
# 把一个上游 tag 的补丁重放并验证，供 .github/workflows/sync-upstream.yml 调用。
#
#   scripts/ci-sync-upstream.sh <upstream-tag> <upstream-commit>
#
# 做什么：
#   1. 浅取上游 commit 到临时目录（不碰 vendor/）；
#   2. 按序 `git apply --check` 全部补丁；有补丁需要 `--3way` 时，在临时目录里
#      逐个补丁提交，再把每个补丁重写成相对新基线的 diff；
#   3. 用全新 clone 按序 `git apply` 再验一遍（模拟 bootstrap.sh 的普通 apply）；
#   4. source scripts/env.sh 后跑 `cargo check --locked --target aarch64-linux-android --workspace`；
#   5. 全过才写 patches/ 与 upstream.lock；任何一步失败都不改仓库文件。
#
# 退出码：0 成功；2 补丁冲突 / 补丁验证失败；3 cargo check 失败。
#
# 环境：ANDROID_NDK 必填（cargo check）；REPORT 可选（写 Markdown 报告）；
#       WORK_DIR 可选（默认 mktemp -d）；UPSTREAM_URL 可覆盖。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TAG="${1:?用法：$0 <upstream-tag> <upstream-commit>}"
COMMIT="${2:?用法：$0 <upstream-tag> <upstream-commit>}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/kirklin/skyward.git}"
REPORT="${REPORT:-}"
WORK="${WORK_DIR:-$(mktemp -d)}"
OWN_WORK=0
if [[ -z "${WORK_DIR:-}" ]]; then
  OWN_WORK=1
fi
trap 'if [[ "$OWN_WORK" == "1" ]]; then rm -rf "$WORK"; fi' EXIT

mkdir -p "$WORK"
SRC="$WORK/skyward"
VERIFY="$WORK/verify"
NEW_PATCHES="$WORK/new-patches"
CONFLICT="$WORK/conflicts.md"
mkdir -p "$NEW_PATCHES"
: > "$CONFLICT"

log() { printf '%s\n' "$*"; }

write_report() {
  local body="$1"
  if [[ -n "$REPORT" ]]; then
    printf '%s\n' "$body" > "$REPORT"
  fi
}

fail_report() {
  local body="$1"
  write_report "$body"
  printf '%s\n' "$body" >&2
}

# 和 bootstrap.sh 一样：只取需要的那个 commit。
fetch_at() {
  local dir="$1" commit="$2"
  rm -rf "$dir"
  git init -q "$dir"
  git -C "$dir" remote add origin "$UPSTREAM_URL"
  git -C "$dir" fetch -q --depth=1 origin "$commit"
  git -C "$dir" checkout -q --detach FETCH_HEAD
}

PATCHES=("$ROOT"/patches/[0-9]*.patch)
if [[ "${#PATCHES[@]}" -eq 0 ]]; then
  fail_report "# 上游同步失败：$TAG

\`patches/\` 下没有补丁，无法验证。"
  exit 2
fi

log "==> 取上游 $TAG（$COMMIT）"
if ! fetch_at "$SRC" "$COMMIT" 2>"$WORK/fetch.err"; then
  fail_report "# 上游同步失败：$TAG

取不到 \`$COMMIT\`：

\`\`\`
$(head -n 40 "$WORK/fetch.err")
\`\`\`
"
  exit 2
fi
BASE="$(git -C "$SRC" rev-parse HEAD)"
log "    $BASE"

# 3-way 需要补丁 index 行里的旧 blob；补丁基线是 upstream.lock 的 commit。
# 只取新 commit 时这些 blob 不在，--3way 会退化成普通 apply。
# 先按 lock 的 tag 取（远端通常不允许按裸 SHA fetch 未 advertise 的 commit）。
LOCK_BASE="$(sed -n 's/^commit=//p' "$ROOT/upstream.lock" 2>/dev/null | head -n1 || true)"
LOCK_TAG="$(sed -n 's/^version=//p' "$ROOT/upstream.lock" 2>/dev/null | head -n1 || true)"
if [[ -n "$LOCK_BASE" && "$LOCK_BASE" != "$BASE" ]]; then
  fetched_base=0
  if [[ -n "$LOCK_TAG" ]] &&
     git -C "$SRC" fetch -q --depth=1 origin "refs/tags/$LOCK_TAG:refs/tags/ci-base" 2>"$WORK/base-fetch.err"; then
    fetched_base=1
    got="$(git -C "$SRC" rev-parse 'refs/tags/ci-base^{commit}' 2>/dev/null || true)"
    if [[ -n "$got" && "$got" != "$LOCK_BASE"* && "$LOCK_BASE" != "$got"* ]]; then
      log "    警告：$LOCK_TAG 指向 $got，与 upstream.lock 的 $LOCK_BASE 不一致"
    fi
  fi
  if [[ "$fetched_base" == "0" ]] &&
     ! git -C "$SRC" fetch -q --depth=1 origin "$LOCK_BASE" 2>>"$WORK/base-fetch.err"; then
    log "    警告：取不到补丁基线 $LOCK_BASE，--3way 可能退化为普通 apply"
  fi
fi

THREEWAY=0
FAILED_PATCH=""
declare -a COMMITS=()
for patch in "${PATCHES[@]}"; do
  name="$(basename "$patch")"
  err="$WORK/$name.err"

  if git -C "$SRC" apply --check "$patch" 2>"$err"; then
    git -C "$SRC" apply "$patch"
    mode="clean"
  elif git -C "$SRC" apply --3way --check "$patch" 2>>"$err"; then
    git -C "$SRC" apply --3way "$patch"
    mode="3way"
    THREEWAY=1
  else
    FAILED_PATCH="$name"
    {
      echo "## 冲突补丁：\`$name\`"
      echo
      echo "涉及文件："
      grep -oE 'patch failed: [^:]+' "$err" | sed 's/patch failed: /- `/' | sed 's/$/`/' | sort -u || true
      echo
      echo "错误输出："
      echo
      echo '```'
      head -n 60 "$err"
      echo '```'
    } >> "$CONFLICT"
    break
  fi

  git -C "$SRC" add -A
  git -C "$SRC" -c user.name="skyward-ci" -c user.email="skyward-ci@localhost" \
    commit -q -m "$name"
  COMMITS+=("$(git -C "$SRC" rev-parse HEAD)")
  log "    $mode $name"
done

if [[ -n "$FAILED_PATCH" ]]; then
  fail_report "# 上游同步失败：$TAG

- tag：\`$TAG\`
- commit：\`$COMMIT\`
- 结果：补丁冲突，需要人工 rebase

$(cat "$CONFLICT")

## 下一步

1. 在本地 \`rm -rf vendor/skyward && scripts/bootstrap.sh\` 后按冲突逐块解决；
2. 改完补丁再跑一次 \`scripts/ci-sync-upstream.sh $TAG $COMMIT\`；
3. 不要把半成品补丁直接合进主分支。

> 由 GitHub Actions 自动生成，未合并、未发布。"
  exit 2
fi

# 有补丁需要 3-way 时，重写成相对新基线的补丁；否则原补丁已经干净。
if [[ "$THREEWAY" == "1" ]]; then
  log "==> 重写补丁（$THREEWAY）"
  prev="$BASE"
  i=0
  for patch in "${PATCHES[@]}"; do
    name="$(basename "$patch")"
    cur="${COMMITS[$i]}"
    git -C "$SRC" diff --binary "$prev" "$cur" > "$NEW_PATCHES/$name"
    prev="$cur"
    i=$((i + 1))
  done
  VERIFY_PATCHES=("$NEW_PATCHES"/*.patch)
else
  VERIFY_PATCHES=("${PATCHES[@]}")
fi

log "==> 用全新 clone 复验普通 git apply"
if ! fetch_at "$VERIFY" "$COMMIT" 2>"$WORK/verify-fetch.err"; then
  fail_report "# 上游同步失败：$TAG

复验 clone 失败：

\`\`\`
$(head -n 40 "$WORK/verify-fetch.err")
\`\`\`
"
  exit 2
fi
for patch in "${VERIFY_PATCHES[@]}"; do
  name="$(basename "$patch")"
  if ! git -C "$VERIFY" apply --check "$patch" 2>"$WORK/verify-$name.err"; then
    {
      echo "## 补丁在新基线上不能普通 apply：\`$name\`"
      echo
      echo '```'
      head -n 60 "$WORK/verify-$name.err"
      echo '```'
    } > "$CONFLICT"
    fail_report "# 上游同步失败：$TAG

$(cat "$CONFLICT")

补丁重写后仍不能从零应用，按冲突处理。"
    exit 2
  fi
  git -C "$VERIFY" apply "$patch"
done
log "    OK"

log "==> cargo check（aarch64-linux-android）"
export SKYWARD_SRC="$VERIFY"
# shellcheck source=/dev/null
source "$ROOT/scripts/env.sh"
export CARGO_TARGET_DIR="$WORK/target"
if ! ( cd "$VERIFY" && cargo check --locked --target aarch64-linux-android --workspace ) \
    >"$WORK/cargo-check.log" 2>&1; then
  fail_report "# 上游同步失败：$TAG

- tag：\`$TAG\`
- commit：\`$COMMIT\`
- 结果：补丁能应用，但 \`cargo check --target aarch64-linux-android --workspace --locked\` 失败

\`\`\`
$(tail -n 80 "$WORK/cargo-check.log")
\`\`\`

## 下一步

先在本地上游 commit 上复现，修好代码 / 补丁后再跑：

\`\`\`sh
scripts/ci-sync-upstream.sh $TAG $COMMIT
\`\`\`

> 由 GitHub Actions 自动生成。"
  exit 3
fi
log "    OK"

# 只有全部通过后才改仓库。
if [[ "$THREEWAY" == "1" ]]; then
  cp "$NEW_PATCHES"/*.patch "$ROOT/patches/"
fi
printf 'commit=%s\nversion=%s\n' "$COMMIT" "$TAG" > "$ROOT/upstream.lock"

MODE="clean"
if [[ "$THREEWAY" == "1" ]]; then
  MODE="regenerated"
fi
write_report "# 上游同步成功：$TAG

- tag：\`$TAG\`
- commit：\`$COMMIT\`
- 补丁：\`$MODE\`
- \`cargo check --target aarch64-linux-android --workspace --locked\`：通过
- \`upstream.lock\`：已更新

请审核 PR 里的 \`upstream.lock\` 与 \`patches/\` 差异；合并前在本地再跑一次完整构建。"

log "==> 完成：$TAG $COMMIT（补丁模式：$MODE）"
