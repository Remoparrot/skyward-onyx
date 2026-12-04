# Skyward for onyx · 红米 Turbo 4 Pro

> 把 [Skyward](https://github.com/kirklin/skyward)（Rust 从零写的第三方 recovery）移植到 **Redmi Turbo 4 Pro（onyx）**：触摸可用、`/data` 自动解密、**user 0 的 CE 存储（相册 / 微信）能用锁屏密码解开**，并补上 WLAN 自动连接、振动、recovery 锁屏（每次息屏点亮都显示滑动锁屏）、双击亮屏、Skyward 在线更新，以及 0.5.1 的一键 Root（SukiSU Nova + KernelPatch）与 WPE 浏览器（运行时首次使用下载）；只改写 recovery 分区、不动用户数据。

[![Release](https://img.shields.io/github/v/release/Remoparrot/skyward-onyx?label=release&color=1f6feb)](https://github.com/Remoparrot/skyward-onyx/releases)
[![License](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)
[![Device](https://img.shields.io/badge/device-onyx%20%C2%B7%20Redmi%20Turbo%204%20Pro-green)](#设备)
[![Base](https://img.shields.io/badge/base-OS4.0.2.0.XOLCNXM-orange)](#当前状态)
[![Upstream](https://img.shields.io/badge/upstream-kirklin%2Fskyward-8a2be2)](https://github.com/kirklin/skyward)

---

## 当前状态

| 项 | 值 |
| --- | --- |
| 版本 | `v0.5.1-onyx.8`（显示在「关于本机」与 `dmesg`） |
| 镜像 | `recovery.img` · **104,857,600 字节**（整分区） |
| SHA-256 | `ac9581ac9b8aea1ceed95824050e8a073ecf46546eedb656907f9b2ce551b552` |
| ramdisk | 63,052,837 字节（LZ4） |
| 内含 skyward | 11,907,456 字节 · `4dad37b12825dc441fc9422c95bb2b8ab0b7f856158637f39c8fc3aef7c514ac` |
| 内含 system-init | 1,037,928 字节 · `5d616d0b8d9f9355f108b960a105818fdd51bd09a0927a0a13dd693328c3918c` |
| 底包 | HyperOS **OS4.0.2.0.XOLCNXM**（Android 17） |
| 原厂 recovery | 104,857,600 字节 · SHA-256 `ce53850714fe2ca9ab22600a00e71813df2775dc94244192c83a224d7ecd3357` |
| 上游 | `kirklin/skyward` @ `43ec6da`（v0.5.1）+ 9 个补丁（编号 `0001`–`0010`，无 `0005`） |
| Root 资产 | `assets/root/`：`kptools` + `kpimg` + `sukisu-nova.apk`（12,016,450 B）+ `libskyward_wpe_hook.so`（5,200 B），构建时打进 ramdisk |
| 真机 | ⏳ **本版未在 onyx 刷入**（无设备）；同源代码在 K70 上已验证浏览器 / 一键 Root / 系统更新；onyx 最近一次真机仍是 `v0.3.1-onyx.4`（2026-11-19） |
| 本版新增 | 浏览器顶栏按参考图重做并自动隐藏、中文拼音输入法、网页内输入直通、Root 模块管理页、引擎帧缓冲复用；**均未上机** |
| 风险 | ⚠️ 需要解锁 bootloader；只刷 recovery 分区，详见[安装](docs/04-install.md)；一键 Root 会改 boot 分区，先读 [`docs/08-root.md`](docs/08-root.md) |

> ⚠️ **本版未在 onyx 真机复验**：浏览器 / 一键 Root / 系统更新已在 K70（vermeer）同源验证；onyx 的镜像只做了编译与结构校验。`.3` 相对 `.2` 只改版本号来源（关于页 / Skyward 更新页改读 `[device] version`），不涉及机型相关逻辑。上机前请先读[已知问题](#已知问题摘要)，并留好原厂 recovery。
>
> **一句话结论**：不需要 weaver，也不需要 OMAPI 桥。onyx 的 user 0 有两份 protector，其中一份绑在 gatekeeper 上；weaver 不可用时回退到它，用同一个锁屏密码即可拿到合成密码（SP），解开 CE。详细原理见[设计思路](docs/05-design-notes.md)。

### 能力

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 触摸 | ✅ | 拉起 `/odm/bin/touch_report_debug`，由 `libtouchreport.so` 把 raw 帧转成触摸 |
| `/data` 设备级解密 | ✅ | 0.3.1 起由上游 `skyward-programs` 从安装系统的 `system_ext` / `vendor` / `odm` 分区自动发现 qseecomd / ssgtzd / hlosminkdaemon / keymint / gatekeeper / secure_element / weaver / boot 的启动方式与就绪条件；`devices/onyx.toml` 只留触摸服务。开机自动挂载 |
| user 0 CE（相册 / 微信） | ✅ | 锁屏密码 → gatekeeper 绑定的第二份 protector → SP → CE key；真机验证 JPEG / 微信目录可读 |
| user 999（第二空间 / 应用分身） | ❌ | 只有 weaver 绑定的 protector，recovery 里没有 eSE 通道；解密页现在只等 user 0，不再被 999 卡住 |
| 密钥服务自动发现 | ✅ | 读安装系统分区的 init 脚本与 VINTF 描述，按手机自己的启动顺序拉起；onyx 上发现 8 个程序（含 secure_element eSE1 与 OMAPI 桥），不再需要手写服务表 |
| 备份 / 安装 / 文件管理 / 终端 | ⚠️ | 上游能力，随镜像提供；未逐项真机验证 |
| MTP | ⚠️ | 已带 `skyward-mtp.rc`，未逐项验证 |
| WLAN | ✅ | `qca_cld3_wcn7750` + `rfkill` 从 vendor_dlkm 加载；wpa_supplicant 用 `skyward/wpa-aidl-shim.so` 跳过 recovery 不认的 AIDL 注册；开机自动连接上次网络（密码存 `/metadata`，0600） |
| Skyward 在线更新 | ✅ | 高级 → 「Skyward 更新」；查 `Remoparrot/skyward-onyx` 的 Release，优先下裸 `recovery.img`、没有才取 zip；下载最多 512 连接并行（45.85 MB 实测 17.2 s），需要 WLAN |
| 从本地 recovery.img 刷入 | ✅ | 同一页把 `/sdcard/Download/recovery.img` 校验后写入 recovery 分区，不需要网络；onyx.2 → onyx.3 实测 |
| 系统更新（官方卡刷包） | ⚠️ | 默认按机型读小米官方卡刷包（官方更新接口，失败回退 `mirom.ezbox.idv.tw` 索引）；支持自定义下载源（`/data/skyward/update-source.txt`，`/data` 未解密时用 `/cache/skyward/update-source.txt`），下载完整包后直接进安装；**onyx 未上机**，同源逻辑已在 K70 真机发现新版本 |
| 安装页 | ⚠️ | 刷入中可退出页面转后台继续；屏幕顶部常驻进度条（点击回到对应页面）；进度卡下滚动日志（`update_engine` 日志优先）；刷入期间禁用关机 / 重启 / 切系统；**未真机验证** |
| 一键 Root（SukiSU Nova + KernelPatch） | ⚠️ | 安装页二级界面「Root」：recovery 内用 `kptools` 给当前槽位 boot 打 KernelPatch、备份原 boot、生成 superkey，并把 SukiSU Nova 管理器装到 `/data/app`；可无损移除。**镜像级离线校验已通过，未真机验证**。用法见 [`docs/08-root.md`](docs/08-root.md) |
| 浏览器 | ⚠️ | 主界面「下载」下面；WPE WebKit 运行时**首次使用时下载**（约 61.9 MB，`Remoparrot/skyward-vermeer` 的 `runtime-v1.5.8` release），跑在 uid 99090 的沙箱 worker 里；**未真机点按**，实现说明见 [`docs/browser.md`](docs/browser.md) |
| 首页机型卡片读数 | ✅ | 机型名/底包下四列：当前槽位 / 数据分区 / 可用空间 / 电量（充电时写充电中）；读不到的项自动省略，解密完成后补上可用空间 |
| 振动 | ✅ | AW8697（`awinic_haptic`，i2c 5-005a）的 `activate` / `duration` / `gain`；设置页滑杆与触摸反馈走同一路径 |
| recovery 锁屏 | ✅ | 每次息屏再点亮都先显示滑动锁屏（日期 / 时钟 / 电量 / 滑动解锁），解锁回原页面；背景是上一页的模糊快照（浅色/深色），设置页可调模糊强度；开机首屏直接是解密页（data 解密前不锁屏）；设置 4–8 位 recovery 密码后改为数字键盘；只存 salt + SHA-256 |
| 双击亮屏 | ✅ | 息屏后 400 ms 内两次点击点亮；设置页可关 |
| 下载 | ✅ | 主界面「下载」：输入/粘贴网址后「开始下载」；进度卡显示网速，可暂停/继续/停止；文件存 `/sdcard/Download`，名字取网址最后一段。与 Skyward 更新共用同一套 512 连接并行分段（服务端支持 `Range` 时，不支持自动退回单连接）；也可从 `/sdcard/Download/link.txt` 读链接。二维码让另一台手机扫码输入网址回传（需先连 WLAN）。0.5.1 起图形浏览器以独立的「浏览器」页回来（WPE 运行时首次使用下载） |
| 网页（纯文本） | ⚠️ | 下载页里按键盘「确定」，按输入的网址打开上游的网页页：取回标题、正文和链接（不解析样式、不下载图片）。0.5.1 起另有独立的「浏览器」页（WPE），这一项保留，未逐项真机验证 |
| 禁用 AVB 2.0 | ⚠️ | 高级 → 「禁用 AVB 2.0」页，写入当前槽位 vbmeta；**按要求未在真机点过** |
| 自动打开解密页 | ✅ | 正常进 recovery 首屏即「解密」，自动打开 `/data`（解密前不锁屏）；记住密码时自动解锁 |
| 记住解锁密码 | ✅ | 解密页「记住密码，下次自动解密」打开后，成功解锁即保存；下次开机自动解密 user 0。密码明文存 `/metadata/skyward/settings.json`（0600），换机/共享镜像前删掉 |
| 解密完成倒计时 | ✅ | data 打开后「完成」后面显示「完成 · N 秒后进入主界面」，3 秒后自动回主界面；点「完成」可立即走 |
| 双系统 / OTA / fastbootd | ⚠️ | 未在 onyx 上验证，不建议依赖 |

---

## 这是什么

Skyward 不是 TWRP 的换皮，也不是 AOSP recovery：它用 Rust 从零写了一套 recovery，**在原厂 recovery 的 ramdisk 上替换掉 `system/bin/recovery` 及其依赖**，内核仍由 boot 分区提供。因此它不需要 AOSP 源码树，也不会改动 boot / system / vendor。

本仓库是 onyx 的**设备移植**，包含：

1. `devices/onyx.toml` —— 设备配置：屏幕、触摸服务、安全世界服务、底包信息；
2. `patches/` —— 相对上游 v0.5.1 的设备补丁（产物解包工作流、机型表拆分、官方卡刷包与自定义源、安装页进度与后台刷入、UI 打磨、运行时安装器、一键 Root、浏览器、文档与版本号），共 9 个，编号 `0001`–`0010`（无 `0005`）；
3. `scripts/` —— 一条链的构建、取原厂镜像、打包、校验脚本；
4. `shim/` —— 让 vendor 的 AIDL `wpa_supplicant` 在 recovery 里跑起来的 `LD_PRELOAD` 小库（源码，构建时编进 ramdisk）；
5. `docs/` —— 架构、构建、刷入、设计、踩坑、排错、版本记录与会话记录。

镜像本身、原厂回滚镜像和 zip 在 [Releases](https://github.com/Remoparrot/skyward-onyx/releases) 里，不进仓库（单个 100 MB，超过 GitHub 单文件上限）。

### 设备

| 项 | 值 |
| --- | --- |
| 机型 | Redmi Turbo 4 Pro |
| 代号 | `onyx` |
| SoC | 第四代骁龙 8s（SM8735） |
| 屏幕 | 1280 × 2772，6.83"，density 512（400 dp 宽） |
| 分区 | A/B；recovery 为独立分区，大小 100 MB |
| 底包 | OS4.0.2.0.XOLCNXM（Android 17） |
| 触摸 | Novatek NT38771 + 小米触摸层（raw 帧） |

---

## 安装（刷入）

> 前提：bootloader 已解锁、电脑有 `adb` / `fastboot`、手机电量充足。**第一次刷之前先备份**。

1. 到 [Releases](https://github.com/Remoparrot/skyward-onyx/releases) 下载 `recovery.img` 与 `SHA256SUMS`，核对：

   ```sh
   sha256sum -c SHA256SUMS --ignore-missing
   ```

2. 手机进 fastboot：

   ```sh
   adb reboot bootloader
   fastboot devices
   ```

3. 刷入并重启到 recovery：

   ```sh
   fastboot flash recovery recovery.img
   fastboot reboot recovery
   ```

4. 第一次进入后：

   - 首屏是「解密」，自动打开 `/data`；首页能看到 `Redmi Turbo 4 Pro / onyx / OS4.0.2.0…`；
   - 触摸正常，说明 `touch_report_debug` 已拉起；
   - 在「解密」页输入**锁屏密码**，`/data` 与 `/data/media/0` 出现真实文件名；
   - 相册、微信目录可读，即 user 0 CE 已解开。

5. 回滚（随时可以）：

   ```sh
   fastboot flash recovery recovery-stock-OS4.0.2.0.XOLCNXM.img
   ```

刷 recovery 分区不会动 boot / system / userdata；即使 recovery 起不来，手机也能正常进系统，再用上面的命令刷回官方即可。完整步骤、风险与排错见 **[安装与回滚](docs/04-install.md)**。

> ⚠️ **不要在 recovery 里执行 `setprop ctl.stop recovery`**。本机实测两次都会导致整机重启（原因未查清）。换 UI 版本请直接刷镜像。
>
> ⚠️ recovery 里的 adb 是 **root 且无需授权**：手机在 recovery 时，任何人拿到手机和数据线都能读存储。用完请重启回系统。

---

## 从源码构建

不需要 AOSP。需要 Rust、Android NDK、MinGW-w64（仅 Windows 宿主）和 `lz4`。参考构建环境：

| 组件 | 版本 / 说明 |
| --- | --- |
| 宿主 | Windows 10/11 + MSYS2 bash（参考）；Linux 理论可行，未实测 |
| Rust | 1.100.0（CI 固定）；本机参考环境见 `docs/03-build.md` |
| Android NDK | r29（29.0.14206865） |
| MinGW-w64 | gcc 16.2.0 + binutils 2.47（只用于链接宿主侧 `skyward-pack`） |
| lz4 | 1.10.0，需在 `PATH` 上 |

```sh
git clone https://github.com/Remoparrot/skyward-onyx.git
cd skyward-onyx

# 1) 取上游 43ec6da（v0.5.1，upstream.lock）并打 9 个补丁（只需一次）
scripts/bootstrap.sh

# 2) 指定 NDK 并自检
export ANDROID_NDK=/path/to/android-ndk-r29
scripts/check-deps.sh

# 3) 编译宿主打包器 + 取原厂 recovery + 编译手机侧两个二进制
scripts/build-pack.sh
scripts/fetch-stock.sh
scripts/build-phone.sh
scripts/build-system-init.sh

# 4) 打镜像并校验
scripts/build-image.sh
scripts/verify-image.sh out/skyward-v0.5.1-onyx.8-OS4.0.2.0.XOLCNXM.img
```

Windows 上有三个容易踩的点，脚本已经处理：`dlltool` 的系统临时目录不可写（改用仓库内 `tmp/`）、MSYS 的 `link.exe` 遮蔽 MSVC 链接器（强制 gnu 宿主工具链）、上游 `ramdisk.rs` 里有 Unix-only 代码（补丁 0001 用 `#[cfg(unix)]` 围起来）。

完整工具链、命令、校验方法和可复现性说明见 **[构建](docs/03-build.md)**。

---

## CI / 自动构建

- **发布**：[`release.yml`](.github/workflows/release.yml) 在 push `v*` tag、手动触发、或每周一定时，于 Linux runner 上从零取上游、打补丁、取原厂底包、编译、打镜像、校验并发 Release（`recovery.img`、`recovery-stock-OS4.0.2.0.XOLCNXM.img`、`SHA256SUMS`）；
- **跟随上游**：[`sync-upstream.yml`](.github/workflows/sync-upstream.yml) 每周检查 `kirklin/skyward` 的新 Release，把 `patches/` 重放到新 commit 并跑 `cargo check`；通过就开 PR，冲突/失败就开 issue，**不自动合并**；
- **上游 pin**：[`upstream.lock`](upstream.lock)（当前 `43ec6da` / `v0.5.1`），`scripts/bootstrap.sh` 默认读它。补丁与本锁成对更新——`sync-upstream` 工作流改锁时会重生成整套补丁，本地手工改 lock 前先 `rm -rf vendor/skyward`，否则旧工作树会把新补丁打歪。

工作流说明、权限、缓存与排错见 [`docs/09-ci.md`](docs/09-ci.md)。

---

## 仓库结构

```
README.md                     对外说明：是什么 / 怎么装 / 去哪下载
agent.md                      AI 与人类协作者的工作流（强制）
LICENSE                       GPL-3.0
NOTICE.md                     上游与第三方声明
SHA256SUMS                    发布产物的校验和
devices/onyx.toml             设备配置（屏幕、服务、底包）
patches/                      相对上游 v0.5.1 的补丁（按顺序应用，共 9 个，无 0005）
  0001-build-toolchain.patch
  0002-config.patch
  0003-net.patch
  0004-install.patch
  0006-ui.patch
  0007-runtime.patch
  0008-root.patch
  0009-browser.patch
  0010-docs.patch
shim/wpa-aidl-shim.c          AIDL wpa_supplicant 的 LD_PRELOAD 小库（源码）
scripts/                      bootstrap / 构建 / 取原厂镜像 / 打包 / 校验
docs/                         文档（入口 docs/README.md）
stock/                        原厂 recovery 的获取说明（镜像不进仓库）
out/                          本地构建输出（ignored）
```

---

## 文档

- **第一次来 / 新开一个 AI 会话** → [agent.md](agent.md) → [文档地图](docs/README.md) → [当前状态](docs/00-status.md)
- 想弄清原理 → [概览](docs/01-overview.md) + [架构](docs/02-architecture.md) + [设计思路](docs/05-design-notes.md)
- 想自己编 → [构建](docs/03-build.md)
- 想刷机 / 回滚 → [安装](docs/04-install.md)
- 出问题了 → [排错](docs/08-troubleshooting.md) + [踩坑记录](docs/06-pitfalls.md)
- 开 Root / 用浏览器 → [一键 Root](docs/08-root.md) + [浏览器](docs/browser.md)
- 想看版本变化 → [版本记录](docs/07-changelog.md)
- 想接手上一次的工作 → [会话记录](docs/sessions/)

## 协作与记录

这个仓库把「文档」当项目的一部分，而不是附属品：

- 每次 AI / 人类会话结束前，**必须**在 [`docs/sessions/`](docs/sessions/) 写一份 7 节齐全的会话记录；
- 版本变化同步 [版本记录](docs/07-changelog.md)，新坑同步 [踩坑记录](docs/06-pitfalls.md)；
- 新增文档登记到 [文档地图](docs/README.md)。

**新开一个对话时，把这句话发给 AI：**

> 读 `agent.md`、`docs/00-status.md`、`docs/README.md` 和 `docs/sessions/` 最新一份记录，
> 先用 5 行给我接手确认，在我确认之前不要改代码、不要刷机。

---

## 已知问题（摘要）

- **0.5.1 尚未真机刷入**：镜像 104,857,600 字节、SHA-256 `3e98fa57…d637`，只做了编译与镜像结构校验；刷前留好原厂 recovery（`recovery-stock-OS4.0.2.0.XOLCNXM.img`）。
- **一键 Root 未上真机**：boot 打补丁已在 onyx 官方 `boot.img`（从 `OS4.0.2.0.XOLCNXM` 全量包 payload 抽出）上离线走通（`kptools -d/-p/-u`，见 [`docs/08-root.md`](docs/08-root.md) 第 7 节）；真机写入、重启与 `/data/app` 安装未验证；`init_boot` 的 Unsolicited 校验是 `State::Unsupported`（reason `kernel_size=0`）。
- **浏览器与系统更新未上机**：浏览器运行时（52,805,378 B）首次使用才下载；官方卡刷包接口与自定义源都没在设备上跑过。
- **CI 未端到端跑通**：本机没有 GitHub Actions 执行记录，发布目前靠本地构建（见 [CI](docs/09-ci.md)）。
- **停 recovery 服务会重启整机**：不要 `setprop ctl.stop recovery`。
- **偶发黑屏 / 重启**：两次对应上面停服务；其余原因未查清（`pstore` 为空）。出现时先看 `adb shell dmesg | tail` 与 `/sys/fs/pstore`。
- **user 999 仍锁着**：只有 weaver 绑定的 protector，不影响 user 0。
- **WLAN / 振动已启用**：WLAN 依赖 `skyward/wpa-aidl-shim.so`；换底包后要重新核对 `[wlan]` 的路径、服务名与 AIDL 行为。
- **这是为 onyx + OS4.0.2.0 构建的移植**：换底包后服务路径 / VINTF 可能变化；刷前先确认 stock 回滚镜像。
- **AVB 2.0 禁用页未实测**：改的是 vbmeta，误操作可能让系统起不来；没有回滚手段不要点。

完整清单与处置见 **[排错](docs/08-troubleshooting.md)**。

---

## 许可与致谢

- 本仓库的移植代码、脚本与文档：[GPL-3.0](LICENSE)（与上游一致）。
- 上游：[kirklin/skyward](https://github.com/kirklin/skyward)，GPL-3.0，Rust 写的 recovery。
- 字体：`MiSansVF.ttf`（小米）、`KirkMono-Regular.ttf`（OFL-1.1，见 `KirkMono-OFL.txt`），随上游源码分发，本仓库不再单独附带。
- 原厂 recovery / 固件归小米通讯技术有限公司所有；本项目与小米、Redmi 无隶属关系，不分发完整固件包。
- `android.se.omapi` / `android.hardware.secure_element` 的接口定义归 AOSP（Apache-2.0）；本仓库只按 AIDL 布局做最小实现。

仓库名 `skyward-onyx`；上游项目名 **Skyward**；设备代号 **onyx**。

---

## English

A device port of [Skyward](https://github.com/kirklin/skyward) (a Rust recovery) for the **Redmi Turbo 4 Pro (`onyx`)**, built on HyperOS `OS4.0.2.0.XOLCNXM`. Touch works, `/data` auto-decrypts, **user 0's credential-encrypted storage (photos, WeChat) unlocks with the lock-screen password**, and WLAN auto-connects, vibration, a recovery lock (shown on every screen-on), and double-tap-to-wake are included. Only the recovery partition is written; roll back with the stock image from the release. See [`docs/`](docs/README.md) for the full build, design, and troubleshooting notes (Chinese).
