#!/usr/bin/env bash
# 取回固定版本的 Skyward 源码，并打上本仓库的设备补丁。
#
#   UPSTREAM_URL     默认 https://github.com/kirklin/skyward.git
#   UPSTREAM_COMMIT  默认取 upstream.lock 的 commit（没有 lock 时兜底 bd34c05，即 v0.3.1）
#   SKYWARD_SRC      默认 <repo>/vendor/skyward
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCK="$ROOT/upstream.lock"
LOCK_COMMIT=""
LOCK_VERSION=""
if [[ -f "$LOCK" ]]; then
  LOCK_COMMIT="$(sed -n 's/^commit=//p' "$LOCK" | head -n1)"
  LOCK_VERSION="$(sed -n 's/^version=//p' "$LOCK" | head -n1)"
fi
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/kirklin/skyward.git}"
UPSTREAM_COMMIT="${UPSTREAM_COMMIT:-${LOCK_COMMIT:-bd34c05}}"
UPSTREAM_VERSION="${UPSTREAM_VERSION:-${LOCK_VERSION:-}}"
SKYWARD_SRC="${SKYWARD_SRC:-$ROOT/vendor/skyward}"

if [[ -f "$SKYWARD_SRC/.onyx-patched" ]]; then
  PATCHED_COMMIT="$(tr -d '[:space:]' < "$SKYWARD_SRC/.onyx-patched" || true)"
  if [[ "$PATCHED_COMMIT" == "$UPSTREAM_COMMIT" ]]; then
    echo "已经打好补丁：$SKYWARD_SRC（$UPSTREAM_COMMIT${UPSTREAM_VERSION:+，$UPSTREAM_VERSION}）"
    exit 0
  fi
  echo "$SKYWARD_SRC 已打过补丁，但标记是 ${PATCHED_COMMIT:-（空）}，不是 $UPSTREAM_COMMIT。" >&2
  echo "要重新来一遍：rm -rf $SKYWARD_SRC && $0" >&2
  exit 1
fi

mkdir -p "$(dirname "$SKYWARD_SRC")"

if [[ ! -d "$SKYWARD_SRC/.git" ]]; then
  echo "==> clone $UPSTREAM_URL"
  git clone "$UPSTREAM_URL" "$SKYWARD_SRC"
fi

echo "==> 检出 $UPSTREAM_COMMIT${UPSTREAM_VERSION:+（$UPSTREAM_VERSION）}"
if ! git -C "$SKYWARD_SRC" cat-file -e "$UPSTREAM_COMMIT^{commit}" 2>/dev/null; then
  git -C "$SKYWARD_SRC" fetch --depth=1 origin "$UPSTREAM_COMMIT" ||
    git -C "$SKYWARD_SRC" fetch origin
fi
git -C "$SKYWARD_SRC" checkout --detach "$UPSTREAM_COMMIT"

echo "==> 打补丁"
for patch in "$ROOT"/patches/*.patch; do
  name="$(basename "$patch")"
  echo "    $name"
  git -C "$SKYWARD_SRC" apply --check "$patch"
  git -C "$SKYWARD_SRC" apply "$patch"
done

printf '%s\n' "$UPSTREAM_COMMIT" > "$SKYWARD_SRC/.onyx-patched"
echo
echo "完成：$SKYWARD_SRC"
echo "下一步：scripts/build-phone.sh / build-system-init.sh / build-pack.sh"
