# 版本记录

> 状态：**现行**
> 规则：新版本加在**顶部**；旧条目只能追加勘误，不能改写。
> 版本格式：`v<上游版本>-onyx.<n>`。

---
## v0.5.2-onyx.9（2026-12-14）

**主题：整条线迁到上游 0.5.2（宽屏分栏、滚动与编辑、已保存网络、SNTP、亮度、重置页），只做同步，不改功能代码。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.2-onyx.9-OS4.0.2.0.XOLCNXM.img` |
| 大小 | 104,857,600 字节 |
| SHA-256 | `0ba51817cced89109b678d393bc26cebbad081dc3493986bdb7d4481e2f0c49d` |
| ramdisk | 63,080,069 字节（LZ4） |
| 内含 skyward | 11,949,720 字节 · `f6e871d326c354dd9e3a8271bfd66740f6e8149d9768ba666d16f4224e625d43` |
| 内含 system-init | 1,051,944 字节 · `5b66faf93026784898058becbd5b9ddd22c0a72e68ea835a7b9b22b9462fc3cc` |
| 真机 | ⏳ 未上机（本轮无设备） |

- **上游基线**：0.5.1（`43ec6da`）→ 0.5.2（`f1a8297`）；34 个文件、+2,856 / −457，新增 `crates/skyward-ui/src/app/split.rs`（宽屏分栏）、`scroll.rs`、编辑/输入、`sntp.rs`、已保存网络、`refused.rs`、`reset.rs` 等。
- **补丁**：9 个补丁按 `f1a8297` 全量重生成（0001 4,018 B、0002 3,549 B、0003 71,538 B、0004 24,645 B、0006 358,376 B、0007 120,062 B、0008 114,716 B、0009 195,225 B、0010 21,871 B）；干净 0.5.2 树上按序 apply 9/9 成功，与工作树 78 个改动文件逐文件 SHA-256 `mismatch 0`。
- **版本**：Cargo `0.5.2`，显示版本 `0.5.2-onyx.9`；`upstream.lock` 改为 `f1a8297` / `v0.5.2`。
- **构建**：NDK r29 + clang；`skyward` 11,949,720 B、`skyward-system-init`（`+crt-static`）1,051,944 B；镜像 104,857,600 字节，`skyward-pack list` 909 条目。
- **未做**：真机刷入、安装页后台刷入、备份、浏览器运行时下载；这些都没有设备可验。

## v0.5.1-onyx.8（2026-12-05）

**主题：页内 WebRTC —— 云·原神在这个 recovery 的浏览器里可以直接玩。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.8-OS4.0.2.0.XOLCNXM.img` |
| 大小 | 104,857,600 字节 |
| SHA-256 | `ac9581ac9b8aea1ceed95824050e8a073ecf46546eedb656907f9b2ce551b552` |
| ramdisk | 63,052,837 字节（LZ4） |
| 内含 skyward | 11,907,456 字节 |
| runtime | `runtime-v1.5.8`（首次打开浏览器时下载，约 61.9 MB） |

- **云·原神能进游戏**：TLS 信令、SDP、ICE、DTLS、H.264 全链路打通，真机进入游戏内蒙德场景（UID 263814585），连续操作两分钟以上不掉线。
- **三处必要修复**（都在重新编译的 `libWPEWebKit` 里）：① 强制 `bundle-policy=max-bundle`，否则 answer 不带 `a=group:BUNDLE`，ICE 聚合必然失败；② 运行时新增 `libforcectl2.so`，把 libnice 的 `controlling-mode` 钉在 TRUE（WebKit 不设置角色；不钉会与同样自认 controlling 的对端反复 487 冲突）；③ answer 的 `m=video` 按 offer 的 rtpmap/fmtp 自带 H.264 偏好（原来为空或只有 H.265，服务器因此不发流）。
- **runtime 1.5.8**：容器 240,725,909 字节 / sha256 `70c26a23…15be` / 464 条目；`zstd -19` 后 61,915,813 字节 / `36bb30c2…2a3a`。
- 构建与补丁：`crates/skyward/src/browser.rs` 的 runtime 常量换到 1.5.8；`crates/skyward-browser/src/sandbox.rs` 的 `LD_PRELOAD` 加 `libforcectl2.so`；补丁 0006/0007/0009/0010 按当前树重生成。

---


## v0.5.1-onyx.6（2026-12-03）

**主题：浏览器顶栏按参考图重做、自动隐藏、中文拼音输入法、网页内输入路由、Root 模块管理。**

| 项 | 值 |
| --- | --- |
| 镜像 | `skyward-v0.5.1-onyx.6-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节 |
| SHA-256 | `60f79ecec7973de46643544b3423d625763a5278888b0d546508bdbc54462d03` |
| ramdisk | 63,052,188 字节（LZ4） |
| 内含 skyward | 11,906,720 字节 · `4dad37b12825dc441fc9422c95bb2b8ab0b7f856158637f39c8fc3aef7c514ac` |
| 内含 system-init | 1,037,928 字节 · `5d616d0b8d9f9355f108b960a105818fdd51bd09a0927a0a13dd693328c3918c` |
| 真机 | ⏳ 未上机：onyx 无设备，vermeer 同源代码构建时也已离线 |

- **浏览器顶栏重做**（`pages.rs::web`、`widgets.rs::web_mark`）：浅灰通栏（状态栏同色）+ 六个白色圆角方块按钮（`×`、`‹`、`›`、刷新、下载、键盘）+ 中间浅灰地址栏；图标全部用 Canvas 向量绘制；`‹`/`›` 方向修正。
- **自动隐藏**：`input.rs` 在 `WebTouch` 按下时收栏并让地址栏失焦；点顶部 22 dp 热区再出；收栏时页面不位移。
- **中文输入法**（新 `crates/skyward-ui/src/pinyin.rs`，46,914 B / 408 音节 / 12,988 字）：候选条并列前 8 个，空格提交首选，底行 `中`/`abc` 切换，数字标点直通，长按删除键清空整段。
- **网页内输入**：`WebOut::Key(char)` 把按键送进引擎；引擎报告输入焦点时键盘自动弹出，地址栏不再截走输入。
- **Root 模块管理**：新 `crates/skyward/src/root_modules.rs` 读 `/data/adb/modules`，新 `crates/skyward-ui/src/app/root_modules.rs` + `pages::root_modules` 出页面（「高级」页入口），开关写入或删除 `disable` 文件。
- **性能**：引擎帧缓冲复用（不再每帧 `to_vec()` 9 MB）、上屏节流 33 ms → 16 ms、每 2 s 打印 draw/present 耗时与 `web fps`。
- **补丁**：`0006-ui` 与 `0007-runtime` 重新生成，干净 `43ec6da` worktree 按序应用 9 个补丁后与工作树 14,721 个文件逐个比哈希 `different 0`。

---

## v0.5.1-onyx.5（2026-12-03 凌晨）

**主题：修「一键 Root 后 SukiSU Nova 管理器不出现」（`/data/app` 写入链路）。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.5-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节 |
| SHA-256 | `4461465b880adc4e1f4ef286deae51481feea715b0e5500a3d753dbca381ca53` |
| ramdisk | 62,985,005 字节（LZ4） |
| 内含 skyward | 11,807,232 字节 · `61fff2fa5170fc96f7ab3b81b4f995ff53e993495e0efc321a0628d8cae1a954` |
| 内含 system-init | 1,037,928 字节 · `5d616d0b8d9f9355f108b960a105818fdd51bd09a0927a0a13dd693328c3918c` |
| 真机 | ⏳ 未上机：构建时两台设备都不在 |

- **管理器写进 `/data/app` 的三处修正**（`crates/skyward/src/root.rs`）：`security.selinux` 标签按 C 字符串带 `\0` 写入（`setfilecon` 的写法；此前不带终止符，部分内核直接拒绝）；`~~<stage>` 与 `<包名>-<code>` 两个目录补上 `system:system` 属主与 `apk_data_file` 标签（此前只有 `base.apk` 有）；写完 `fsync` `/data/app` 父目录并把三个条目读回校验。
- **Root 流程更稳**：装管理器前 `/data` 没打开时先用解密页同一套逻辑自动开；管理器装失败不再把整次 Root 判失败，结果页写明原因，之后可再点「安装 SukiSU Nova 管理器」重试。
- **键盘长按删除**：行为不变（按住 ≥500ms 松手清空当前输入框，短按删一个字符），补两个单测（`a_held_delete_key_empties_the_field_it_types_into` / `a_tapped_delete_key_still_takes_one_character`）。
- **浏览器**：与 `.4` 相同（AERA WPE；运行时首次打开下载 52,805,378 字节）。
- **补丁**：`0006-ui`（多 `entry.rs` 单测）与 `0008-root`（本轮修正）重新生成；干净 `43ec6da` worktree 按序应用 `apply_fail=0`，与工作树逐文件比对 `missing 0 / different 0`。

---

## v0.5.1-onyx.4（2026-12-02 深夜）

**主题：浏览器下载列表与日志、键盘长按删除清空输入。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.4-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节 |
| SHA-256 | `1da231b94927137849050204601af8923cc6858c86eb0c47a09d67d5d4d82b48` |
| ramdisk | 62,984,426 字节（LZ4） |
| 内含 skyward | 11,806,304 字节 · `f214e60f9b7530a011aef8d659fb363773d4e9784166535675dc47626a80eba8` |
| 内含 system-init | 1,037,928 字节 · `5d616d0b8d9f9355f108b960a105818fdd51bd09a0927a0a13dd693328c3918c` |
| 真机 | ⏳ 未上机：K70 于 22:12 掉电离线，本版只做了构建与镜像结构校验 |

- **onyx Wi-Fi 打包修复**：onyx 的 `[wlan] preload = "/skyward/wpa-aidl-shim.so"` 依赖的 shim 之前没被 `--extra` 打进镜像，wpa_supplicant 起不来、Wi-Fi 打不开；本版打包已带上（5,312 B，镜像内 `skyward/wpa-aidl-shim.so`）。
- **浏览器下载列表**：引擎上报的下载现在显示在浏览器页底部浮层（最新两条：文件名、进度、已下载/总大小），还在下载的可点「取消」，取消请求经 `Out::CancelDownload` 交给 worker。
- **浏览器日志**：runtime 解包、引擎启动与失败、每个下载的结束都写 `/sdcard/Skyward/browser.log`（同时写内核日志），对齐 fuxi 版行为，便于现场排障。
- **键盘长按删除**：删除键按住 ≥500ms 松手会清空当前输入框（短按仍只删一个字符），覆盖搜索、解密、锁屏、改名、WLAN、下载、浏览器地址、自定义源等所有输入页；实现在 `Touch::Up` 按 `Drag::Press.at` 计时，新增 `Action::ClearTyping`。
- **补丁**：9 个补丁重新生成（总 1,201,936 B），干净 `43ec6da` worktree 按序应用 `apply_fail=0`，与工作树逐文件比对 `missing 0 / different 0`。

---

## v0.5.1-onyx.3（2026-12-02）

**主题：版本号改由设备配置在运行时提供（修 `.2` 显示成 `.1` 的问题）。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.3-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节 |
| SHA-256 | `d3c4552245b88541d6d66b590e354d4d9b3099cb2b695b389a9ec50e5c670b42` |
| ramdisk | 62,979,329 字节（LZ4） |
| 内含 skyward | 11,802,848 字节 · `43f11d8b266c2bff0c73414453c842ee1648612c1024be93c8c631463f6fcb15` |
| 内含 system-init | 1,037,928 字节 · `5d616d0b8d9f9355f108b960a105818fdd51bd09a0927a0a13dd693328c3918c` |
| 真机 | ⏳ onyx 未刷入；同源 `.2` 已在 K70 验证浏览器 / Root / 系统更新 |

- **根因**：`skyward-info` 的 `VERSION` 取自 `env!("CARGO_PKG_VERSION")`，镜像里「关于本机 / Skyward 更新」显示的版本与 `devices/<code>.toml` 的 `[device] version` 可能不一致（`.2` 上显示成 `.1`，于是永远提示有新版本）。
- **修法**：`skyward-config` 新增 `Device::version`，`DeviceInfo` 增加 `skyward_version`，关于页 / Skyward 更新页 / 规格页改读它，`Task::CheckSkyward` 也用它参与 semver 比较。同一二进制放进不同机型镜像，各显示各的版本。
- **兼容**：配置项为空时回退到 crate 版本。

---

## v0.5.1-onyx.2（2026-12-02）

**主题：浏览器修复（紧凑自隐顶栏 / 中文与字体 / fuxi hook / 30fps）；一键 Root 改为 init_boot 优先的 KernelSU LKM。**

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.2-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节 |
| SHA-256 | `0b7ea92a90fe33ebc1f5707a00d5092774ff841d9f9333e769123970c8abdcac` |
| ramdisk | 62,977,913 字节（LZ4） |
| 底包 | HyperOS **OS4.0.2.0.XOLCNXM**（Android 17） |
| 原厂 recovery | `ce53850714fe2ca9ab22600a00e71813df2775dc94244192c83a224d7ecd3357` |
| 真机 | ⏳ onyx 未刷入；浏览器修复在 K70（vermeer）验证 |

### 新增（用户可见）

- 浏览器页改为覆盖式紧凑顶栏（× / ‹ / › / 地址栏 / 刷新）：手指落到页面即收起，点顶部 26dp 条再出现；页面满宽，键盘不再压窄；
- 画面更新限制 30fps、只画最新帧，空闲 CPU 从约 35% 降到 3.5%；
- 移植 fuxi（小米 13）浏览器内嵌的 `libskyward_wpe_hook.so`：移动 UA、导航转下载；镜像新增 `skyward/libskyward_wpe_hook.so`（5,200 B）；
- MiSans 字体绑进 jail，中文页面不再豆腐块；
- 一键 Root：有 `init_boot` 分区的机型默认走 KernelSU LKM（从管理器 APK 解出 ksud 3.0.0 → `ksud boot-patch` → 校验 `kernelsu.ko` → 写回并回读），无 init_boot 的机型保留 KernelPatch。

### 已知问题

- 浏览器下载事件能收到，但下载文件在浏览器关闭后会被 worker 清理，尚无下载列表页；
- hook 的 UA 固定为小米 13（2211133G）；
- onyx 本版未真机验证，上述结论来自 K70 同源代码。

---

## v0.5.1-onyx.1（2026-12-02）

**主题：** 整条线迁到上游 `kirklin/skyward` **0.5.1**（`43ec6da`），补丁系列整套换代；一次带上四件用户能看见的新东西——一键 Root、浏览器、系统更新（含自定义源）和新的安装页，并修掉 onyx「卡 100% 不真正刷入」。

| 项 | 值 |
| --- | --- |
| 镜像 | `out/skyward-v0.5.1-onyx.1-OS4.0.2.0.XOLCNXM.img` · 104,857,600 字节（产物在构建机，未进仓库） |
| SHA-256 | `3e98fa5794c21f54808b75c8c6716a7677867d823917852527fcfc3b561b6775` |
| ramdisk | 62,952,659 字节（上一版 50,848,041） |
| 底包 | HyperOS **OS4.0.2.0.XOLCNXM**（Android 17） |
| 上游 | `kirklin/skyward` @ `43ec6da`（v0.5.1）+ 9 个补丁（`0001`–`0010`，无 `0005`） |
| 真机 | ⏳ 未刷入。`v0.5.1-onyx.1` 只做了编译与镜像结构校验 |

### 新增（用户可见）

1. **一键 Root（SukiSU Nova + KernelPatch）** —— 安装页二级界面「Root」：recovery 内用 `kptools` 给当前槽位的 boot 打 KernelPatch 补丁，先把原 boot 备份到 `/data/skyward/root`（`/data` 未解密时用 `/cache/skyward/root`），生成 16 字节 superkey，再把 SukiSU Nova 管理器装进 `/data/app`。无损、可移除（页面上的「移除 Root」会把原 boot 写回）。用法与风险见 [`08-root.md`](08-root.md)。
2. **浏览器** —— 主界面「下载」下面新增「浏览器」页：WPE WebKit 运行时**首次使用时才下载**（`runtime.zst` 52,805,378 字节，来自 `Remoparrot/skyward-vermeer` 的 `runtime-v1.5.6` release，源码常量是固定地址），跑在 uid 99090 的沙箱 worker 里，只读 tmpfs。实现说明见 [`browser.md`](browser.md)。
3. **系统更新** —— 默认按机型读小米官方卡刷包（官方更新接口；失败回退 `mirom.ezbox.idv.tw` 索引），也支持自定义下载源：`/data/skyward/update-source.txt`，`/data` 未解密时读 `/cache/skyward/update-source.txt`。下载完整包后直接进安装。
4. **安装页** —— 刷入中可以退出页面、后台继续；屏幕顶部常驻进度条，点一下回到对应页面；进度卡下面滚动日志（优先 `update_engine` 日志）；刷入期间禁用关机 / 重启 / 切系统。
5. **onyx「卡 100% 不真正刷入」修复** —— 改用上游按块去重的计数（`Followed`）；UI 在 Verifying / Finishing 阶段不再显示 100%，100% 只在结束时出现。
6. **CI** —— `.github/workflows/release.yml`（tag `v<version>` 时从零构建并发布 `recovery.img` + 原厂 recovery + `SHA256SUMS`）与 `sync-upstream.yml` / `scripts/ci-sync-upstream.sh`（跟随上游新 commit，自动重生成补丁并开 PR）。

### 升级 / 破坏性变化

- **补丁系列换代**：旧的 `0001-windows-host-build` … `0004-onyx-v0.3.0-wifi-ui` 全部作废，`patches/` 换成 9 个新补丁（`0001-build-toolchain`、`0002-config`、`0003-net`、`0004-install`、`0006-ui`、`0007-runtime`、`0008-root`、`0009-browser`、`0010-docs`）；`patches/README.md` 重写了每个补丁的作用。
- **上游锁**：`upstream.lock` 从 `bd34c05`（v0.3.1）改为 `43ec6da`（v0.5.1）。补丁与 lock 必须成对更新——单独改 lock 会让 `bootstrap.sh` 把旧补丁打在新源码上。
- **ramdisk 变大**：50,848,041 → 62,952,659 字节，主要是 `assets/root/` 三个 root 资产（`kptools` 248,616 B、`kpimg` 294,384 B、`sukisu-nova.apk` 12,016,450 B）、浏览器宿主和新的 UI 代码。
- 旧版本（0.3.1-onyx.4）仍是**最后一个在真机上验证过的版本**，出了问题可以先刷回去。

### 未验证

- 没有在 onyx 上刷入过本版：`/data` 解密、WLAN、触摸、MTP 都还没复测。
- 一键 Root 的 boot 路径：`init_boot` 的 Unsolicited 校验返回 `State::Unsupported`（reason `kernel_size=0`），boot 打补丁、备份、`/data/app` 安装都没上机。
- 浏览器运行时下载与 WPE 渲染、系统更新三条路径、安装页后台刷入与进度条，都没有设备上的证据。
- 两个工作流从未在 GitHub Actions 上端到端跑通。

### 已知问题

- 仓库里的 `SHA256SUMS` 已更新到 0.5.1；镜像已随 `v0.5.1-onyx.1` 发布（构建机 `tmp/synctest/out/` 与本地产物同哈希）。
- ramdisk 1,064 个 cpio 条目；内含 `system/bin/recovery` 11,766,176 字节（`033e4725…a9ef`）与 `skyward/system-init` 1,037,928 字节（`23c85777…e73`），与 vermeer 镜像内同名文件逐字节相同；
- 浏览器运行时的 release 挂在 `Remoparrot/skyward-vermeer`（不是 onyx 仓库），onyx 也从那里下载——改地址要同时改两个仓库的源码常量。

---

## v0.3.1-onyx.4 · 2026-11-19

**主题：分区工具、Root 模块管理、文件管理入口；密钥程序库顺序**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `5ed7093847dd4e88eeb6c8dc369dd4bba9e209260794c76dbb552a23cc4451bd` |
| 内含 skyward | 9,021,808 字节 · `e00535ab8e94baa19ccb5a9015c196febe4c60ac4239a3bb9881ca83d5599f5f` |
| ramdisk | 50,848,041 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（构建底包不变；真机系统 OS4.0.4.0.XOLCNXM） |
| 上游 | `kirklin/skyward` @ `bd34c05`（v0.3.1）+ 0001–0008 |

### 新增

- 安装页「分区」（在「安装方式」上面）：A/B 分区合并成一项，点进去选槽位；可把分区提取成 `/sdcard/Download/<name>.img`，或把 `/sdcard/Download` 里的 `.img` 刷入；带分区搜索；
- 首页「安装」下面新增「Root 模块管理」：读 `/data/adb/modules`，开关写/删 `disable`；
- 文件管理入口移到首页设备卡片内、读数条正下方；
- 补丁 0008：vendor/odm 程序的 VNDK 库排到安装系统库之前；`[device] version` + `SKYWARD_VERSION`。

### 验证（onyx 真机）

- `fastboot flash recovery` 刷入后启动到解密页；
- `dmesg`：`onyx 0.3.1-onyx.4 recovery up`；
- qseecomd / ssgtzd / keymint / gatekeeper 在跑，`vendor.sys.listeners.registered=true`。

### 未验证

- 解锁后的 `/data` 解密、文件管理 / 分区 / Root 模块页面的视觉与操作；
- 安装整包 / 备份 / 恢复 / MTP；
- Release：tag `v0.3.1-onyx.4` → `e182a4e`，release id `451399594`（`recovery.img` + 原厂 recovery + `SHA256SUMS`）。

---

## v0.3.1-onyx.3 · 2026-11-19

**主题：data 备份不再被小米内存扩展的 `/data/extm` 交换文件卡死**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `a525afa9fef1d2166547b7b2ac21f8c99053960730e93f77f94199c063d06376` |
| 内含 skyward | 8,965,824 字节 · `d470bc4068b821759c67813d3593e67e64bf89831c40f3cd27211f153cd19e13` |
| ramdisk | 50,815,375 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（构建底包不变；真机系统已到 OS4.0.4.0.XOLCNXM，见 `00-status.md`） |
| 上游 | `kirklin/skyward` @ `bd34c05`（v0.3.1）+ 0001–0007 |
| zip | 未打（在线更新取裸 `recovery.img`） |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357`（未改动） |

### 1. 备份 data 每次都失败在进度约 45%

**现象**：备份页勾「data 分区」→ 内部存储 → 完成后校验，备份能跑起来，写到约 17 GB（进度约 45%）时失败，进度页转成失败页；`dmesg` 只有一行：

```
skyward: backup failed: back up the data partition's files:
archive /data/extm/OuEEYQAAAAAriBSUBbu0U1W8A4UpuT1s:
open /data/extm/OuEEYQAAAAAriBSUBbu0U1W8A4UpuT1s: Required key not available (os error 126)
```

**根因**：`/data/extm` 是 HyperOS「内存扩展」放交换文件的目录（本机 6 GiB，文件名每次开机重起，内容用与安全世界绑定的密钥封装）。换一次启动再打开就是 `ENOKEY`，recovery 里永远打不开它；它还是易失的内存内容，备份回去也没有意义。

**修法**：`devices/onyx.toml` 新增 `[backup] data_skipped = ["extm"]`，与上游默认表里跳过 `vendor/goodix`、`vendor/tzstorage`（指纹 / 安全世界）同一机制；解包侧同样跳过，恢复时不会把交换文件写回去。改动只在设备配置，Rust 代码与上游一致。详见 [`sessions/2026-11-19-backup-extm.md`](sessions/2026-11-19-backup-extm.md) 与 [坑 33](06-pitfalls.md)。

### 2. 版本号

`patches/0006` 与 `vendor/skyward/Cargo.toml` / `Cargo.lock` 的 workspace 版本从 `0.3.1-onyx.2` 改为 `0.3.1-onyx.3`（关于本机显示 `0.3.1-onyx.3`）。

### 3. 测试与验证

- 构建：`build-phone.sh` / `build-image.sh` / `verify-image.sh` 全绿；镜像 104,857,600 字节、ramdisk 50,815,375 字节、1062 条；镜像内 `system/bin/recovery` 含 `0.3.1-onyx.3`，其 SHA-256 与构建产物一致（`d470bc40…9e13`）。
- data 备份（修复本体）：在**只差版本号的测试镜像**上跑通——同一份代码与 `device.toml`，勾 data + 内部存储 + 完成后校验，34.4 GB 写完并校验（`backup saved in /sdcard/Skyward/backups/…`，`backup.toml` 中 size/stored 34,833,827,840、sha256 `8c98ce7c…2dfc`），比修复前少 6.5 GB、不再卡在 `/data/extm`。
- 真机（本版）：`fastboot flash recovery` 刷入；`dmesg`：`onyx 0.3.1-onyx.3 recovery up`；`sha256sum /system/bin/recovery` 为 `d470bc40…9e13`；`/skyward/device.toml` 含 `data_skipped = ["extm"]`；关于本机显示 `0.3.1-onyx.3`、`OS4.0.4.0.XOLCNXM`。
- **未做**：本版刷入后按用户要求没有再跑第二遍 data 备份（第一次验证备份与随后的复跑均已删除）；恢复（restore）全流程未跑；onyx.2 的两处安装期修复仍待在真机上跑一次完整官方整包（见 `00-status.md` 第 4 节）。

---

## v0.3.1-onyx.2 · 2026-11-19

**主题：修「官方整包刷完不自动刷回 Skyward」与「刷整包时进度卡在 100%」**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `f1b7685e60498e92a19cda4c27202b4e470074702dcc8f8991376bb4429a7d38` |
| 内含 skyward | 8,959,728 字节 · `6e2c030e0e216845a4ec242ac8a7ff99f7448fa4e0ce9c06d56be0442ea06840` |
| ramdisk | 50,811,639 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17；与 onyx.1 相同） |
| 上游 | `kirklin/skyward` @ `bd34c05`（v0.3.1）+ 0001–0007 |
| zip | 未打（在线更新取裸 `recovery.img`） |

### 1. 整包刷完，recovery 还是原厂的

**现象**：在「安装」里选官方整包（`payload.bin` 那种），update_engine 一路成功，重启能进新系统；但再进 recovery 是原厂界面。`dmesg` 里要么没有 `install: this recovery written back to …`，要么是 `Reflashed(Failed("write /dev/block/by-name/recovery_b: Operation not permitted"))`。

**根因**：Android 17 的 `update_engine` 在校验（`FilesystemVerifierAction`）结束后会把刚写完的目标块设备置为只读（`BLKRO`）。Skyward 收尾用 `Kept::write()` 打开 `recovery_<目标槽>` 写回自己时拿到 `EPERM`，于是 `Reflashed` 落到 `Failed`，recovery 分区里留着包里的原厂镜像。同一结论见上游 PR #48 的实机记录（「update_engine 校验后留下目标块设备只读、导致保留 recovery 写入 EPERM」）。

**修法**（补丁 0007，`crates/skyward-install/src/image/protection.rs` + `image.rs`）：`image::flash()` 在写每个设备之前先用 `BLKROGET` 读标志，只读就用 `BLKROSET 0` 清掉；写完、`sync_all`、读回校验完再把标志恢复原样（成功与出错路径都恢复，`ReadOnly` 的 `Drop` 兜底并写 kmsg）。只对**这次选中的设备**做，普通文件不碰 ioctl。顺手加两条 kmsg：没打开「自动重新刷入 Skyward」、以及收尾判断「两个槽位都已经是这个 build、不用写」，下次看 `dmesg` 就能分辨是没触发还是写失败。

### 2. 刷整包时进度一到 100% 就不动

**现象**：进度条很快跳到 100%，之后十几分钟一动不动，实际还在写；写完才跳「完成」。

**根因**：进度取的是「包被读到的最远字节」（`Mount::served()`）。`package::identify` 要读 zip 末尾的中央目录，那一下 `served()` 就等于整个包的大小，`done = served - payload_offset` 被 clamp 成 `total`，于是从第一秒就是 100%。

**修法**（补丁 0007，`fuse.rs` + `run.rs`）：`apply()` 先用 `Mount::watch_payload(payload_offset, payload_size)` 标出 payload 区间，FUSE 服务端只累计落在这个区间里的读字节（`Mount::payload_read()`），`Stage::Writing` 于是跟着 update_engine 真正读到的 payload 走；之后的校验阶段仍按分区显示「第 2 步，共 3 步：校验 …（n/m）」。

### 3. 测试与验证

- 单测：`crates/skyward-install/src/fuse.rs` 新增 `only_bytes_of_the_payload_range_count`（区间外的读不计、重复读同区间重复计、由调用方 clamp）。
- 构建：三个产物（`skyward` / `system-init` / `skyward-pack`）重编通过；镜像 `skyward-pack list` 1062 条、`scripts/verify-image.sh` 全绿；镜像内 `system/bin/recovery` 含 `0.3.1-onyx.2`、`clear the read-only flag of`、两条新 kmsg 文案。
- **未做**：没有在 onyx 上再刷一次完整 OTA。`BLKRO` 那一段依据的是上游 #48 在同类 Android 17 机器上的实机结论 + 本次代码；复验步骤见 [`00-status.md`](00-status.md) 第 3 节。

---

## v0.3.1-onyx.1 · 2026-11-14

**主题：同步上游 v0.3.1（新 UI 状态机、密钥服务自动发现、自带 OMAPI）+ 保留 onyx 全部设备能力**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `27fbfc1c442b969fa3134fa9577f83031a34ed0979c0e697cbfa5f805f73cf5f` |
| 内含 skyward | 8,955,824 字节 · `81e6e4d92b8afa0da5c74c7d626ce1ee87cc6cd8f7990385ac1c10c17b4c66f1` |
| ramdisk | 50,668,045 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| zip | 未打（在线更新取裸 `recovery.img`） |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357`（未改动） |
| 上游 | `kirklin/skyward` @ `bd34c05`（v0.3.1）+ 0001–0006 |

### 上游带来了什么

- **UI 状态机拆分**：`crates/skyward-ui/src/app.rs` 拆成 `app/*.rs`（按页面分模块），`skyward/src/ui.rs` 的 `run()` 收缩成 `Pages` 结构 + 每类事件一个方法；
- **密钥服务自动发现**：新增 `skyward-programs`，从安装系统的 `system_ext` / `vendor` / `odm` 分区读 init 脚本与 VINTF 描述，按手机自己的顺序拉起 qseecomd / keymint / gatekeeper / secure_element / weaver / boot-control，`devices/*.toml` 不再写这些服务；
- **自带 OMAPI 与 binder 服务端**：`skyward-omapi` crate 提供 `android.se.omapi.ISecureElementService`，`skyward-binder/src/serve.rs` 提供 binder 服务端。我们旧的 `0002-omapi-se-bridge` 因此退休；
- **其他**：Rust 1.100 / edition 2024、DNS 多服务器、长 kmsg 分条、boot 分区写前回填、MTP 在 Linux 宿主上可编、`skyward-pack described` 子命令等。

### 改了什么（onyx 侧）

- **补丁重排**：`0001` Windows 宿主编译（新增 `skyward-pack` 的 `described` feature 门控）、`0002` CE 的 gatekeeper 回退、`0003` 配置 / WLAN / 振动 / 密钥服务库路径、`0004` 并行下载 / 自更新 / 本地刷入、`0005` UI（锁屏模糊与滑块、首页读数、解密页、下载页、设置页、双击亮屏、AVB 页）、`0006` 版本与 `Cargo.lock`；
- **`devices/onyx.toml`**：删掉 6 个写死的密钥服务（含 `description` 字段），只留触摸 + WLAN / 振动 / 更新 / 底包配置；
- **UI 移植**：把 onyx.1–onyx.5 的改动从旧 `app.rs` 迁到新的 `app/*.rs`；锁屏、首页读数、解密页倒计时、下载页、二维码、纯文本网页、设置项、双击亮屏都保留；
- **面板不 rest**：沿用 onyx 的「息屏只关背光、面板保持 On」修复，上游的 rest/turn_off 逻辑没有启用。

### 踩到的坑（本次新增）

1. **keymint 一启动就退出**：`skyward-programs` 给 `/vendor` 程序只给 `/system/lib64:/vendor/lib64`，Android 17 recovery 没有 `libvndksupport.so`，keymint 报 `CANNOT LINK EXECUTABLE ... library "libvndksupport.so" not found` 后 exit 1，`/data` 因此打不开、也就没有锁屏。修法：`VENDOR_LIBRARIES` 加上 `/vendor/lib64/hw`、`/mnt/system/system/lib64`、`/mnt/system/system/lib64/bootstrap`（与我们 0.3.0 写死的服务表一致）。详见 [`06-pitfalls.md`](06-pitfalls.md)。
2. **Windows 宿主编 `skyward-pack`**：上游新加的 `described` 子命令依赖 `skyward-programs`，后者要 Unix 的 libc 接口。用 `--no-default-features` 把 `described` 关掉即可（`scripts/build-pack.sh` 已改）。
3. **旧 settings 兼容**：0.3.0 的 `settings.json` 里的 `remember_data` / `data_password` / WLAN 字段被新结构直接读到，升级后自动解密与自动连 WLAN 都还在。

### 真机验证

- `fastboot flash recovery` 后 `dmesg`：`onyx 0.3.1-onyx.1 recovery up`；
- `skyward keys`：自动发现 8 个程序（qseecomd / ssgtzd / hlosminkdaemon / keymint / gatekeeper / secure_element eSE1 / OMAPI / weaver / boot-control）；
- `/data`：`/dev/block/dm-9 holds f2fs at /data`；user 0 CE 自动解开（旧版记住的锁屏密码），`/sdcard/DCIM/Camera` 的 JPEG 可读；user 999 仍锁，日志说明原因；
- WLAN：`CMCC-A9s7-5G`、`freq: 5260`、`wlan0 has 192.168.1.227`、`reaches the internet`；
- 首页读数、锁屏（模糊快照 + 滑动解锁）、设置页（锁屏模糊滑杆、双击亮屏）、关于本机（`0.3.1-onyx.1`、`© 2026 Kirk Lin & Remoparrot`）均有截图；
- 未验证：触摸服务未重新注入复测（0.3.0 已验证）、振动未听感复测、下载/网页/AVB 页未点、数字键盘锁屏未点。

---

## v0.3.0-onyx.5 · 2026-11-14

**主题：下载页回归（删掉图形浏览器）+ 锁屏模糊与滑块 + 5 GHz WLAN + 解密前不锁屏 + 颜色按面板色域校正**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `e66006df7673e4340770635d1f82ae701b6be11e579e89abce089a2b5b2853e1` |
| 内含 skyward | 8,769,424 字节 · `a339f899c9fbded0830c05bc998fb760b7f14fe09b011d9cb715f095896fa183` |
| ramdisk | 50,694,276 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| zip | `skyward-v0.3.0-onyx.5-onyx-OS4.0.2.0.XOLCNXM.zip` · 45,861,788 字节 · `a428f0c9ea3b8797e6e0a0d2aedaf8c5110ffc6eafd5a734887eb6ea00621805` |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357`（未改动） |

### 改了什么

- **删掉图形浏览器**：回退 0007 的 `skyward-ui/src/web/`（HTML/CSS 排版、图片、链接、地址栏与键盘，约 2,700 行），「下载」页回到 onyx.3：网址输入 + 开始下载 + `/sdcard/Download/link.txt` + 二维码回传 + 进度卡；按键盘「确定」打开上游的纯文本网页页（只取标题/正文/链接）。
- **锁屏背景模糊**：锁屏画上一页的模糊快照（1/10 采样的小图拉伸），上面压一层半透明：浅色白 56、深色黑 88；设置页新增「锁屏背景模糊」滑杆（0 为关闭），值存 `/metadata/skyward/settings.json`。
- **锁屏滑块修复**：拖动圆形按钮时，原来用页面底色 `pal.bg` 把控件区域抹平，锁屏上就留下「背后一块纯色」；改为把控件所在行按页重画，模糊快照随页面一起回来（浅色/深色都验过）。
- **5 GHz WLAN**：`wpa_supplicant.conf` 写入 `country=<机型属性，默认 CN>`、`disable_scan_offload=1`、`sae_pwe=2`，去掉全局 `pmf=1`；WPA2-PSK 网络加 `ieee80211w=1`（可选 PMF），SAE 仍是 `ieee80211w=2`。世界监管域把 5.8 GHz 留给被动扫描、芯片 offload 扫描覆盖不全，是 5 GHz AP 扫不到/连不上的原因。
- **解密前不锁屏**：启动首屏直接是「解密」页；recovery 锁屏只在 data 解密后、息屏再点亮时出现。
- **颜色**：调色板统一做 sRGB → Display P3 + 饱和度 0.68 校正，观感接近系统「原色」；「色彩风格」页、设置项与搜索项一并删除（旧的 `vivid` 字段会被忽略）。
- **版本/补丁**：`0.3.0-onyx.5`；`patches/0008-onyx.5-lock-display-wifi.patch` 用干净上游重建（0001–0008 依次 apply 无警告，`diff -r` 与 vendor 树逐字一致）。

### 真机验证

- `fastboot flash recovery` 后 `dmesg`：`skyward: onyx 0.3.0-onyx.5 recovery up`。
- 首页：「下载」行回归、没有「浏览器」；设置页没有「色彩风格」行；`settings.json` 不再写 `vivid`。
- 锁屏（浅色/深色）：息屏 → 点亮，背景是上一页的模糊快照；按住滑块拖到 50% 截图，轨道与圆角处仍是模糊背景（圆角外取像素 `(235,236,239)`、`(240,242,244)`，随模糊画面变化；修复前是整块 `(243,243,243)`）。
- 5 GHz WLAN：`iw dev wlan0 link` 显示 `SSID: CMCC-A9s7-5G`、`freq: 5260`；`dmesg`：`wlan0 has 192.168.1.227`、`the network on wlan0 reaches the internet`；状态栏出现 WiFi 图标。
- 未验证：纯文本网页页未逐项点过；下载页的网址下载/二维码回传未逐项复测；数字键盘锁屏未复测。

### 同日重建：调色恢复原样（版本号不变，2026-11-14）

- **现象**：用户反馈初版 onyx.5「颜色太淡了」。根因是页面把 sRGB 采样值先转 Display P3、再压饱和度 0.68（`Theme::graded()` → `Palette::original()` → `stock()`，图标底色另走 `Theme::ink()`），等于把每个彩色往灰里拉：设置页滑杆蓝 `(74,128,247)` → `(97,126,200)`。
- **处理**：整层撤销——删 `theme.rs` 的 `graded()` / `Palette::original()` / `stock()` / `Theme::ink()`，删 `color.rs` 的 `p3()` / `desaturated()`，`icons::tile()` 不再调 `t.ink()`；`patches/0008` 里对应三段一并删除，干净上游 apply 0001–0008 后 `diff -r` 与 vendor 树 rc=0。版本号仍是 `v0.3.0-onyx.5`（用户明确要求不变）。
- **重建产物**（上面的表是初版数值，以本小节为准）：

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `ac9be2c5f8d9604e2384d57c99f544df3c002c3f65b430ceb0b1f822fc9e0de2` |
| 内含 skyward | 8,769,040 字节 · `4b712147e584ab227d56f5006187b8306fbb1b9f3b7fbec66c3e7a7e2fc0c846` |
| ramdisk | 50,692,327 字节 · 1062 条 |
| zip | `skyward-v0.3.0-onyx.5-onyx-OS4.0.2.0.XOLCNXM.zip` · 45,860,277 字节 · `6f54c7ec721e7ed25c012a9ddbbd5ce3d9765810ba5cf5a1011e79e5ffbd5c91` |
| 原厂 recovery | 未改动 · `ce538507…cd3357` |

- **真机**：`fastboot flash recovery` 后 `dmesg` 仍是 `onyx 0.3.0-onyx.5 recovery up`；设置页滑杆取色回到 `(74,128,247)`，首页图标蓝 `(52,130,255)` 与 onyx.4 截图一致；浅色/深色与锁屏复验正常。

## v0.3.0-onyx.4 · 2026-11-14

**主题：「下载」页改成图形浏览器（自带 HTML/CSS 排版与图片，不跑 JavaScript）+ 浏览器里的下载走 512 并行 + 关于本机署名**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `239d0fbb38c2dbde16595c1335ffe038df3ff48001d167bf3a9c2cfd4020f3ea` |
| 内含 skyward | 9,532,768 字节 · `84342335344898eda01fd9977a3b1be272c49a1cb92945d2be21bfb0a7fc6a85` |
| ramdisk | 51,185,270 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| zip | `skyward-v0.3.0-onyx.4-onyx-OS4.0.2.0.XOLCNXM.zip` · 46,292,174 字节 · `bdbff7e77664d1e5471ebb32d2cbc1fecd64083504568bdfbc949ebbc8de5935` |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357`（未改动） |

### 改了什么

- **浏览器**（新模块 `skyward-ui/src/web/`，约 2,700 行）：自带的小排版引擎——HTML 容错解析、CSS 子集（display / 颜色 / 字号 / 粗细 / 对齐 / 边距 / 行高 / 背景色 / 列表 / 宽度）、块与行内排版与折行（中文逐字可断行）、`<img>` 图片（PNG / JPEG / WebP / GIF，线性缩放）、链接命中与跳转、后退/刷新、地址栏 + 屏幕键盘、触摸滚动、按屏幕分批绘制（长页不占内存）；字符集按 `Content-Type` / `<meta charset>`，中文站常见 GBK 也能读。
- **只由脚本生成的页面**（原神/星穹铁道等官网）：页面本身没有内容时，浏览器改用页面自报的信息渲染——`<title>`、`meta description`、`og:image` 与内联样式里的图片、页面里的链接，并给出提示而不是一片空白。
- **浏览器内下载**：地址栏「下载」或点到非 HTML 的链接即开始下载，进度卡（网速 / 暂停 / 继续 / 停止）留在浏览器页里；`skyward-net/download.rs` 新增 `save_fast`：先用 `Range: bytes=0-0` 问长度，服务端支持分段就走与更新同一套「64 KiB 分段、最多 512 连接」的并行下载，不支持就退回单连接。
- **修复**：页面读取完成后的后续动作（如自动下载）原来被丢弃，现在与按键动作走同一条 effect 队列；二维码回传的 URL 会被截断的问题属已知项（页面读取只取一次 head）。
- **关于本机**：署名由「© 2026 Kirk Lin」改为「© 2026 Kirk Lin & Remoparrot」。
- **版本号**：`0.3.0-onyx.4`；新增 `patches/0007-onyx.4-browser.patch`（0001–0007 用干净上游重建，295 个文件逐字一致）。

### 真机验证

- `fastboot flash recovery` 写入 `0.3.0-onyx.4`；`dmesg`：`onyx 0.3.0-onyx.4 recovery up`；`/system/bin/recovery` 的 sha256 与镜像内一致。
- Bing 搜索页（`cn.bing.com/search?q=skyward+recovery`）：约 600 ms 取回，排版后 700+ 文本段 / 250+ 链接；截图确认标题、摘要、链接、颜色都对，点链接可跳转，`后退` 能回来。
- `bilibili.com`：SSR 的文字与 12 张封面图都渲染出来（导航、分类、卡片标题、横幅图）。
- `ys.mihoyo.com/main/`（纯脚本页）：显示官网标题、2.3 版本简介与页面自带的图，不再是白屏。
- 本机测试页（标题/段落/背景色/图片/列表/链接）：全部正常；点「去第二页」跳转、`后退` 回第一页。
- 下载：`/sdcard/Download/photo.png`（33 KB）与 `/sdcard/Download/x.img`（104,857,600 字节）都经浏览器下载完成；后者走 512 并行，本机 range 服务器约 12 秒（≈8.7 MB/s），与 Skyward 更新同一套速度。
- 关于本机：署名显示「© 2026 Kirk Lin & Remoparrot」。

### 已知限制

- 不运行 JavaScript，也没有 flex/grid 版式（按块排版）：脚本应用类站点（原神官网的动效、B 站的播放器、Bing 首页）只能显示静态内容；视频、WebGL 不予支持。
- 图片按页面里 `<img>` 与内联样式取，CSS 外部样式表里的背景图不取；HTTPS 只走系统内置根证书。
- 二维码回传的 URL 偶发被截短（服务器只读一次请求头）；地址栏直接输入或用 `keyboard` 不受影响。

## v0.3.0-onyx.3 · 2026-11-13

**主题：更新下载改为最多 512 连接并行（GitHub 45.85 MB 从约 17 分钟降到 17.2 秒）+ 首页读数在解密后补齐 + 更新页对本地刷入的进度/结果反馈**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `d0a67128ee1fbc54033dadae2cf9c55b429733c4b163e1528dedbaca370360c5` |
| 内含 skyward | 8,753,632 字节 · `bb75d7e4aef48a3a5f3b986e6b0974ad7daf531ed5e25d7fbb88611fc942ba44` |
| ramdisk | 50,681,746 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| zip | `skyward-v0.3.0-onyx.3-onyx-OS4.0.2.0.XOLCNXM.zip` · 46,347,671 字节 · `9f41916f651927de297222832a2f3295f2a445fdc87e44f16480957fdbbeb874` |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357` |

### 改了什么

- **并行下载**：`skyward-net/download.rs` 把带校验和的包（Skyward 更新、系统 OTA）按 64 KiB 分段、每段一个 `Range` 请求，最多 512 个连接同时取；全部写完再整文件核对 SHA-256 / MD5。单段失败重试（最多 4 次，退避 200 ms×n）；服务端不认 `Range`（回 200）时退回单连接；停止或失败时删除 `.part`，不会拿半截文件续传。
- **DNS 缓存**：`skyward-net/http.rs` 的自定义解析器按 (host, port) 缓存 5 分钟。512 个连接不再各查一次 DNS——实测路由器的 DNS 会拒答突发查询（`Query Refused`），这也是第一次 512 连接测试失败的原因。
- **首页读数补齐**：`skyward/src/ui.rs` 在 `/data` 打开或解锁完成后重新 `skyward_info::collect`，机型卡片的「可用空间」不再因为开机时 `/data` 未挂载而整块消失。
- **更新页反馈**：`skyward-ui/pages.rs` 把更新任务（进度 / 成功 / 失败）从「在线更新」段中独立出来；本地 `recovery.img` 刷入也用同一张进度卡和「更新成功 · 已将 Skyward 刷入槽位 B 的 recovery 分区。」。`SkywardJob` 新增 `local` 字段区分来源，本地刷入的版本号未知，文案不再写版本号。
- **版本号**：`0.3.0-onyx.3`；新增 `patches/0006-onyx.3-fast-download.patch`。

### 真机验证

- 同一份下载器代码（`skyward-net` 的 example `fetch`）在 onyx 上从 GitHub 下载 `v0.3.0-onyx.2` 的 45.85 MB zip：**17.2 s**，SHA-256 校验通过；此前单连接约 17 分钟（≈40 KB/s）。
- 本地 range 服务器 100 MB：并行 5.9 s（≈17.8 MB/s）、单连接 3.7 s（≈28 MB/s）——并行在快链路上有连接开销，收益主要来自 GitHub 这种单连接被限速的链路。
- `0.3.0-onyx.1` 高级 → Skyward 更新：检查到 `0.3.0-onyx.2`、下载并写入槽位 B；重启后 `dmesg`：`onyx 0.3.0-onyx.2 recovery up`，首页读数出现。
- 在 `0.3.0-onyx.2` 的更新页用「从本地 recovery.img 刷入」写入 `0.3.0-onyx.3` 镜像；`dmesg`：`Skyward's build written to [B]: Ok(())`。
- 重启后 `dmesg`：`onyx 0.3.0-onyx.3 recovery up`；`/system/bin/recovery` 的 sha256 与镜像内一致（`bb75d7e4…`）。
- onyx.3 首页机型卡片：`B / 当前槽位`、`已解密 / 数据分区`、`175.1GB / 可用空间`、`100% / 未充电`；可用空间在解密完成后出现（此前整列缺失）。
- onyx.3 再走一次本地刷入：页面出现进度卡，随后「更新成功 · 已将 Skyward 刷入槽位 B 的 recovery 分区。」与「重启到恢复模式」。

### 已知限制

- GitHub 直连在中国大陆时快时慢、偶尔完全连不上；本地刷入（`/sdcard/Download/recovery.img`）是兜底方案。
- 并行下载不续传：停止或失败会删掉 `.part`，下次从 0 开始。
- 512 是上限，实际连接数 = min(512, ⌈包大小 / 64 KiB⌉)。
- 系统 OTA（几 GB）同走并行路径；未在真机完整下载过 OTA。

---

## v0.3.0-onyx.1 · 2026-11-13

**主题：OS4 底包 + WLAN 自动连接 + 振动 + 锁屏（每次亮屏）/ 双击亮屏 + 自动解密页**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `714dfc27be9ae76c18366ebd36fc5dff587a9fa4c17873a803d55c8aa1210ba5` |
| 内含 skyward | 8,655,096 字节 · `fb67d123ac80eae2d71ba9fac706a8e577a2cf3532edda48550a2c1161452629` |
| ramdisk | 50,669,556 字节 · 1062 条 |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| zip | `skyward-v0.3.0-onyx.1-onyx-OS4.0.2.0.XOLCNXM.zip` · 45,840,075 字节 · `ab7bb064…6f62` |
| 原厂 recovery | `recovery-stock-OS4.0.2.0.XOLCNXM.img` · `ce538507…cd3357` |

### 改了什么

- **底包**：`[stock]` 从 OS3.0.306.0 换到 OS4.0.2.0.XOLCNXM；版本号改为 `0.3.0-onyx.1`；`has_root` 代替 `is_absolute` 以兼容 Windows 宿主校验。
- **WLAN**：`[wlan]` 配置 `qca_cld3_wcn7750` + `rfkill`，`wpss_boot` / `wlan_en_delay`，固件从 vendor 与 persist 取；`wlan.rs` 对 `EBUSY` 重试、启动自动开 WLAN；`wpa-aidl-shim` 让 AIDL supplicant 跳过 recovery 不认的 `addService`；UI 保存上次网络并在下次启动自动加入。
- **振动**：AW8697 的 sysfs 后端（`activate` / `duration` / `effect_id` / `gain`），`skyward haptic` 可测。
- **UI**：图 1 滑动锁屏（有 4–8 位 recovery 密码时改数字键盘）；**每次息屏再点亮都先显示**，解锁回原页；开机首屏滑动后自动进入解密页；双击亮屏；AVB 2.0 禁用页（未测）。控制中心已按用户要求删除。
- **记住密码**：解密页可记住手机锁屏密码，下次开机滑动后自动打开 user 0；密码换掉时自动失败、清空并回到手动输入；密码明文存 `/metadata`（0600）。
- **解密倒计时**：data 打开后「完成 · N 秒后进入主界面」，3 秒自动回主界面。
- **下载**：主界面「下载」；键盘「确定」打开文本网页，「开始下载」才下载；`link.txt`、二维码回传网页；文件存 `/sdcard/Download`，进度显示网速，可暂停/继续/停止；user 999 不再阻塞解密页。
- **网页**：内置文本浏览器（HTTP/HTTPS、重定向、HTML 取字/标题、滚动）；**无 JavaScript/CSS/图片**，不是 Chromium；`ys.mihoyo.com` 可显示标题与文本。
- **高级**：Skyward 更新与禁用 AVB 2.0 移到「高级」，设置页不再放。
- **Skyward 更新**：检查 `Remoparrot/skyward-onyx` 的 Release，asset 命名 `skyward-<tag>-onyx-*.zip`；版本比较按 `0.3.0-onyx.N`。
- **打包**：`skyward-pack recovery --extra RAMDISK=HOST`；`build-phone.sh` 编 shim，`build-image.sh` 把 shim 放进 `skyward/`。

### 真机验证

- 刷入后 `dmesg`：`onyx 0.3.0-onyx.1 recovery up`；
- `/data` 自动打开：`/dev/block/dm-9 holds f2fs at /data`；
- WLAN 扫描 CMCC-A9s7-5G（5 GHz / SAE），`wpa_state=COMPLETED`；重启后自动连接，`192.168.1.227/24`；
- 振动驱动：`awinic_haptic` 进入 RAM 模式，`level=0x40`，`duration=16`；
- 锁屏启动：无 recovery 密码时为滑动锁屏，`/data` 不打开；种入 4 位锁后为键盘，UI 存活。
- 注入触摸：从滑锁轨道左到右拖动后 `/data` 挂载、进入解密页；`pmic_pwrkey` 注入电源键，息屏后点亮背光，`wake()` 压入锁屏。
- 唤醒黑屏修复：面板不再 `rest`/`turn_off`，息屏只关背光；唤醒后 DPMS On、背光 10926，锁屏页可见。
- user 0 CE：`skyward data --credential <用户锁屏密码>` 后 `/data/media/0` 真实文件名，`DCIM/Camera` 的 JPEG 可读；user 999 仍锁。

### 已知限制

- user 0 CE 已用用户锁屏密码 + `skyward data --credential` 验证；
- 锁屏滑动、记住密码/自动解密、解密倒计时已用注入触摸验证；4–8 位键盘、双击亮屏未逐项点过；
- 下载页/二维码表单/本地 HTTP 下载/文本网页已验证；暂停/继续的 UI 按钮已实现，未在慢速大文件上逐项点过；
- AVB 2.0 按要求未测试；
- WLAN 密码明文存 `/metadata`（0600）；
- Skyward 在线更新只验证到配置/API，缺更高版本可测完整写入。

---

## v0.2.0-onyx.4 · 2026-11-12

**主题：user 0 的 CE 数据解开（gatekeeper 回退）**

| 项 | 值 |
| --- | --- |
| 镜像 | `recovery.img` · 104,857,600 字节 |
| SHA-256 | `b41bee5b5342e5a2f0f32ba01e9a0cca3c0ab69b520799e4e29ee49957f1f83f` |
| 内含 skyward | 8,619,216 字节 · `51e902f6995918df4ff430c2acccdbaaa29ee00e8963588029a1f7423e86c7e5` |
| ramdisk | 49,643,317 字节 · 996 条 |
| zip | `skyward-v0.2.0-onyx-OS3.0.306.0.WOLCNXM.zip` · `667e0163…abb87` |

### 改了什么

- `crates/skyward-crypto/src/data.rs`：
  - `protector()` 拆成 `protector_ids()` / `protector_named()`，便于枚举同一用户的全部 protector；
  - `open_user_files()` 在 weaver 返回 `WeaverUnusable` 时，遍历同用户其他「`Bound::Secdiscardable` + 有 `.pwd`」的 protector，用同一个凭据走 gatekeeper 重试；
  - 抽出 `open_with_protector()`，保持原逻辑不变；
  - 新增 `WeaverUnusable` 错误类型，区分「weaver 不可用」与「凭据错误」。
- `crates/skyward-binder` + `crates/skyward/src/omapi.rs`：OMAPI → SE HAL 桥（实验，不自动启动）。
- `devices/onyx.toml`：v3 已有的 7 个服务配置保持不变。

### 真机验证

- 界面「解密」输入锁屏密码 → `/data` 挂载，`/data/media/0` 出现真实文件名；
- 相册 89 张，JPEG 头 `ffd8ffe1` 正常；
- `/data/data/com.tencent.mm`、`/data/media/0/Android/data/com.tencent.mm` 可读；
- f2fs 检查 0 错误；
- 只刷 recovery 分区，重启后系统正常进入。

### 已知限制

- user 999 仍锁（只有 weaver 绑定的 protector）；
- WLAN / 振动未配置；
- `setprop ctl.stop recovery` 会重启整机，禁止使用。

---

## v0.2.0-onyx.3 · 2026-11-12 00:07

**主题：触摸修好 + `/data` 设备级解密**

| 项 | 值 |
| --- | --- |
| 镜像 SHA-256 | `b1374ccd3e58017de8e9e794045f446525098f21fce0d6192ea2c5905017b5ee` |
| 状态 | 已备份为 `recovery-v3-backup.img`，不随 Release 分发 |

### 改了什么

- `devices/onyx.toml`：
  - 触摸服务从 `/odm/bin/touch_report` 改为 `/odm/bin/touch_report_debug`（onyx 没有非 debug 版本）；
  - 补 6 个安全世界服务：`qseecomd`、`keymint-qti`、`gatekeeper-qti`、`secure_element qti`、`weaver nxp`、`boot control qti`；
  - `gatekeeper` / `secure_element` / `weaver` 用 `description` 单独交 VINTF 片段。
- 去掉「写 `enable_touch_raw=0`」的尝试（无效）。

### 真机验证

- 触摸正常（`/dev/input/event7` 直接读仍无事件，证明来自 `touch_report_debug`）；
- `/data` 自动解密挂载，`/data/app`、`/data/misc`、`/data/media` 可读；
- user 0 / 999 的 CE 仍锁（当时的结论是「必须 weaver」）；
- 期间发现：VINTF 目录里一个空文件会让整份清单变 NULL（见踩坑 1）。

---

## v0.2.0-onyx.2 · 2026-11-11 23:16

**主题：密度修正 + 触摸改走小米触摸层 + 屏幕诊断**

| 项 | 值 |
| --- | --- |
| 镜像 SHA-256 | `9ae3c85e6db90f7802f217b75279e5ee81aacfa19377984c4cb41913d93ef9dd` |
| ramdisk | 998 条（当时的数字；v3 之后为 996） |

### 改了什么

- `density`：1109 → **512**（1280 ÷ 400 × 160）；
- 触摸：不再写 `enable_touch_raw`，改为拉起 `/odm/bin/touch_report`；
- 添加屏幕诊断：`bring_up` 结果、已挂载分区、已加载模块、`/dev/input` 设备名、touch 相关内核日志最后 28 行。

### 结果

- 密度正确，UI 不再溢出；
- 仍无触摸：onyx 没有 `touch_report`，服务起不来；
- 诊断页直接指出 `devices not brought up: /odm/bin/touch_report is missing`，为 v3 定位省了时间。

---

## v0.2.0-onyx.1 · 2026-11-11 22:35

**主题：首次构建**

| 项 | 值 |
| --- | --- |
| 镜像 SHA-256 | `78bbf0527829e78e35399ce6cba070181dad5066e54b8c7ce97d10bac2df6640` |
| ramdisk | 996 条（首次） |

### 做了什么

- 从官方全量包抽 stock recovery（`OS3.0.306.0.WOLCNXM`）；
- Rust gnu 宿主 + NDK r29 交叉编译 skyward / system-init；MinGW 链接宿主 `skyward-pack`；
- `patches/0001`：给 `ramdisk.rs` 的 Unix-only 函数加 `#[cfg(unix)]`；
- 首次打包：`system/bin/recovery` 换成 skyward，加 `skyward/`、符号链接、`prop.default` 属性；
- 结构级验证：header v4、kernel 0、ramdisk LZ4、996 条、aarch64 PIE、AVB footer。

### 结果

- 可以启动，但 density 1109 导致 UI 放大、无触摸（见 v2）。

---

## 仓库开源 · 2026-11-13

- 新建 `Remoparrot/skyward-onyx`，把 `devices/onyx.toml`、三个补丁、构建脚本、文档和真机结论整理进来；
- Release `v0.2.0-onyx.4` 提供 `recovery.img`、stock recovery、zip、`SHA256SUMS`；
- 新增 `agent.md`、`docs/00-status.md`、`docs/README.md`、`docs/sessions/`；
- 镜像与 zip 不进 git（100 MB 单文件限制），只放 Release。
