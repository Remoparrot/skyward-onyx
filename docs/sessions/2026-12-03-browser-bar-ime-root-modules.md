# 2026-12-03 浏览器顶栏重做、中文输入法、网页输入与 Root 模块页（v0.5.1-onyx.6）

## 1. TL;DR

- 用户在 K70 上刷了 `.5` 后提了五件事：浏览器太卡、顶栏样式和他发的参考图不一样、要中文输入法、网页里点搜索框打字会跑到地址栏、Root 模块管理不见了。
- 本轮把五件都做进了 `tmp/synctest`，onyx 与 vermeer 共用同一份代码：顶栏按参考图重做、手指落页面即收栏、拼音输入法、网页内输入直发引擎、`/data/adb/modules` 管理页；顺手把每帧分配的 9 MB 和 33 ms 上屏节流改成复用缓冲 + 16 ms。
- 产物：`skyward-v0.5.1-onyx.6-OS4.0.2.0.XOLCNXM.img`（104,857,600 B，SHA-256 `60f79ece…2d03`）。**onyx 没有设备，全部改动未上机**。

## 2. 对话重点

- 用户原话（m06944）：「浏览器还是太卡了，顶栏的样式和我发的不一样，加一个中文输入法，在网页内点搜索输入的会到顶部的地址栏，root模块管理还是没有」。
- Root 模块补充（m07011）：「root模块在data/adb了，我这台机子没安装模块，root模块管理功能在之前的版本就有了，直接搬」——0.3.1 只有 UI、没有读写，本轮补上 runtime 实现。
- 参考图是 12-02 20:52 用户发的 `20261202-205258-cd8b7f.jpg`（1080x2400）。

## 3. 修复内容

与 vermeer 同源（同一份 `tmp/synctest`，9 个补丁逐个相同）：

| 文件 | 改动 |
| --- | --- |
| `crates/skyward-ui/src/pages.rs` | `web()` 整页重写（浅灰通栏 + 六按钮 + 灰地址栏 + 下载面板 + 候选条）；`root_modules()` 新页面；`advanced()` 入口 |
| `crates/skyward-ui/src/widgets.rs` | `WebMark`/`web_mark()`（全部向量绘制）；`Cap::Ime`；`keyboard_with(…, ime)` |
| `crates/skyward-ui/src/app/web.rs` | `WebFocus`、`focus/fresh/downloads_open/ime/ime_text`、`WebOut::Key`、`web_address`、`web_page_key` |
| `crates/skyward-ui/src/app/act.rs` | Web 页按键分流（地址栏 / 网页 / 拼音）、`WebDownloads`、`ImePick` |
| `crates/skyward-ui/src/app/input.rs` | 手指落页面即收栏、地址栏失焦 |
| `crates/skyward-ui/src/app/root_modules.rs` | 新：`RootModule`、`set_root_modules` |
| `crates/skyward-ui/src/pinyin.rs` | 新：408 音节 / 12,988 字 + `lookup` |
| `crates/skyward/src/root_modules.rs` | 新：读 `/data/adb/modules`、写入/删除 `disable` |
| `crates/skyward/src/ui.rs` | `ReadRootModules`/`ToggleRootModule` 接线；帧缓冲复用；16 ms 节流；每 2 s 时序日志 |

## 4. 设计思路

- **顶栏**：参考图是「浅灰通栏 + 六个独立白色圆角方块 + 灰地址栏」，旧实现是「一条白胶囊 + 文字字形」；新实现把状态栏和工具条铺同一种浅灰，图标用 Canvas 图元画，不为图标字体准备字形。
- **自动隐藏**：`Frame::hit` 倒序遍历，整幅画面的命中最早 push，保证按钮与顶栏热区优先；收栏放在 `input.rs` 的按下分支，因为旧代码里 `Action::WebTouch` 从不派发。
- **输入法**：不做联网词库，把「拼音音节 → 常用字」按 jieba 词频嵌进二进制（46 KB）；recovery 没有 InputMethodManager，候选条画在键盘上方。
- **网页内输入**：引擎的 `Event::Keyboard` 本来就表示「页面上有输入框获得焦点」，旧代码当成「打开地址栏键盘」；现在按焦点分流。
- **Root 模块**：KernelSU / Magisk / APatch 都用「目录里有没有 `disable`」表示停用，读写就是建/删空文件；`/data` 未解密时页面先提示。

## 5. 踩过的坑

- `Frame::hit` 倒序导致下载面板的「取消」被整幅画面吞掉，改画面命中先 push。
- `‹`/`›` 方向画反（`if Back { -1 }`），改为 `if Back { 1 }`。
- 拼音表第一版排序全错：`readings` 以 int 码位为键，写成 `if ch in readings`；jieba 词频在第二列。两处修好才有 12,988 字的合理顺序。
- 在 recovery 里手动再起一个 `recovery ui` 会和常驻服务抢 DRM/KMS，随后设备从 USB 上彻底消失；**onyx 上机时不要这么做**。
- 浏览器每帧 `to_vec()` 9 MB、33 ms 节流叠加 present 的 18 MB 拷贝，是「卡」的主要来源之一。

## 6. 验证与证据

| 项 | 结果 |
| --- | --- |
| 编译 | `cargo check -p skyward --target aarch64-linux-android` 通过（宿主 `cargo test -p skyward-ui` 因 Android-only 依赖不可构建） |
| 补丁重放 | 干净 `43ec6da` worktree 依序应用 9 个补丁，与工作树 14,721 个文件逐个比哈希：`different 0` |
| 镜像结构 | `skyward-pack cat` 读出 `system/bin/recovery` 11,906,720 B、`skyward/device.toml` 版本 `.6` |
| 镜像哈希 | `60f79ece…2d03`，`sha256sum` 复核一致 |
| 真机 | ❌ 无：onyx 没有设备，vermeer 构建时也已离线 |

## 7. 未完成 / 下一步 / 风险

- **全部 UI 改动未上机**：顶栏观感、候选条位置、网页内打字是否进输入框、Root 模块开关是否被 KernelSU 认，都要等 onyx 能上机逐项过。
- onyx 的 `devices/onyx.toml` 只改了 `version`，其余与 `.5` 完全一致；风险仍是「未解锁 BL / 刷入前没备份原厂 recovery」。
- 浏览器卡顿只做了结构性优化，真实帧率要看设备日志里的 `frames … draw … ms, present … ms` 与 `web fps`。
- 拼音表只有单字，没有词组与联想。
