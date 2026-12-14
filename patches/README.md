# 补丁

上游 0.5.2（`f1a8297`）之上、按序应用的补丁。`scripts/bootstrap.sh` 会把
`vendor/skyward` 拉到 `upstream.lock` 里的 commit，然后依次 `git apply`。

| 补丁 | 内容 |
| --- | --- |
| 0001-build-toolchain | 宿主 Windows（GNU）与 Android 交叉构建、Cargo.toml 版本、workspace 成员 |
| 0002-config | `[update] fullrom/source`、`[device] version` 等配置 |
| 0003-net | 官方卡刷包/自定义源（`skyward-net/src/official.rs`） |
| 0004-install | 安装进度口径修复（onyx 100%）、日志与阶段 |
| 0006-ui | 安装可退出、顶部进度条、日志面板、Root 页、系统更新源页、浏览器页（参考图顶栏 + 自动隐藏 + 拼音输入）、Root 模块页；0.5.2 起并入上游分栏 / 滚动 / 编辑改动 |
| 0007-runtime | Recovery 运行时接线（root/browser/engine log/job strip/槽位恢复/root 模块读写） |
| 0008-root | 一键 Root 后端（`crates/skyward/src/root.rs`）：有 `init_boot` 走 KernelSU LKM，否则 KernelPatch |
| 0009-browser | WPE 浏览器宿主、紧凑栏与 30fps、fuxi `libskyward_wpe_hook.so` 接入（`crates/skyward-browser`、`crates/skyward/src/browser.rs`、`tools/aera-repack`、`docs/browser.md`） |
| 0010-docs | 文档与 agent 规则 |

重生成见 `docs/03-build.md`。
