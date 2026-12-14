# 现在在哪（00-status）

> 更新日期：2026-12-14
> 当前版本：**v0.5.2-onyx.9**
> 上游基线：`kirklin/skyward` @ `f1a8297f1a452ba323e48510a1a65bfd5af1552e`（v0.5.2）

---

## 1. 当前版本

| 项 | 值 |
| --- | --- |
| 版本（显示） | `0.5.2-onyx.9`（`dmesg` / 关于本机；运行时读 `devices/onyx.toml` 的 `[device] version`） |
| 镜像 | `out/skyward-v0.5.2-onyx.9-OS4.0.2.0.XOLCNXM.img`（本机构建产物在 `tmp/synctest/out/`） |
| 大小 | 104,857,600 字节 |
| SHA-256 | `0ba51817cced89109b678d393bc26cebbad081dc3493986bdb7d4481e2f0c49d` |
| ramdisk | 63,080,069 字节（LZ4） |
| 内含 skyward | 11,949,720 字节 · `f6e871d326c354dd9e3a8271bfd66740f6e8149d9768ba666d16f4224e625d43` |
| 内含 system-init | 1,051,944 字节 · `5b66faf93026784898058becbd5b9ddd22c0a72e68ea835a7b9b22b9462fc3cc` |
| 内含配置 | `devices/onyx.toml`（`version = "0.5.2-onyx.9"`） |
| 底包 | HyperOS OS4.0.2.0.XOLCNXM（Android 17） |
| 原厂 recovery | 104,857,600 字节 · `ce53850714fe2ca9ab22600a00e71813df2775dc94244192c83a224d7ecd3357` |
| 上游 | `kirklin/skyward` @ `f1a8297`（v0.5.2）+ 9 个补丁（编号 0001–0010，跳过 0005） |
| Root 资产 | `assets/root/`：`kptools` 248,616 B、`kpimg` 294,384 B、`sukisu-nova.apk` 12,016,450 B、`libskyward_wpe_hook.so` 5,200 B，构建时打进 ramdisk |

| WLAN / 触摸 | onyx 的 WLAN 走 `skyward/wpa-aidl-shim.so`，触摸走 `/odm/bin/touch_report_debug` 服务；两者都随镜像打包，未上机复验 |

> ⏳ **本版没有真机证据**：本轮同步时没有设备。只做了编译、补丁重放与镜像结构校验；0.5.2 改的是上游 UI/运行时，触摸、`/data` 解密、WLAN、浏览器都要上机复验。

发布资产在 [Releases](https://github.com/Remoparrot/skyward-onyx/releases)；仓库里只有源码、补丁、配置和文档。

### .9 这一版做了什么

1. **整条线迁到上游 0.5.2**：`upstream.lock` 改为 `commit=f1a8297` / `version=v0.5.2`；上游相对 0.5.1 改了 34 个文件（+2,856 / −457），新增宽屏分栏视图（`crates/skyward-ui/src/app/split.rs`）、滚动惯性、文本编辑与输入、亮度、已保存网络、SNTP 对时、gatekeeper refused 处理、重置页等；
2. **9 个补丁按 `f1a8297` 重生成**：干净 0.5.2 树上按序 `git apply` 全部成功，与工作树比对 78 个改动文件、哈希 `mismatch 0`；
3. **版本号**：Cargo 版本随上游为 `0.5.2`，显示版本递增为 `0.5.2-onyx.9`；
4. **构建**：NDK r29 + clang（`aarch64-linux-android26`）编 `skyward`（11,949,720 B），`skyward-system-init` 用 `+crt-static` 静态链接（1,051,944 B）；两个镜像都是 104,857,600 字节。

### 上一版（.8）

- 页内 WebRTC：runtime `runtime-v1.5.8`，浏览器里可进云·原神；已真机验证（vermeer）。

---

## 2. 已校验 / 未验证（本版）

### 已校验（都不是真机证据）

| 项 | 结果 | 证据 |
| --- | --- | --- |
| 编译 | ✅ | `cargo build -p skyward --release --target aarch64-linux-android`、`skyward-system-init`（`+crt-static`）均成功 |
| 镜像结构 | ✅ | `skyward-pack list`：909 个条目可解析；`system/bin/recovery`、`skyward/system-init`、`skyward/device.toml`、字体与 Root 资产都在 |
| 镜像哈希 | ✅ | 见上表；本机 `Get-FileHash` 与打包输出一致 |
| 补丁重放 | ✅ | 干净 0.5.2 树按序应用 9 个补丁：9/9 ok；与工作树 78 个改动文件逐文件 SHA-256，`mismatch 0` |
| 版本号 | ✅ | `skyward-pack cat skyward-v0.5.2-onyx.9-OS4.0.2.0.XOLCNXM.img skyward/device.toml` 读回 `version = "0.5.2-onyx.9"` |

### 未验证

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 真机刷入 | ⏳ | 无设备；刷前留好原厂 recovery（`recovery-stock-OS4.0.2.0.XOLCNXM.img`） |
| 触摸 / `/data` 解密 / user 0 CE | ⏳ | 0.5.2 改了上游运行时，需复验 |
| 浏览器 / 系统更新 / 一键 Root | ⏳ | 沿用 0.5.1 的实现，未随 0.5.2 上机 |
| 安装页 / 备份 / MTP | ⏳ | 上机时一并复验 |

---

## 3. 未验证 / 已知限制（沿用）

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 安装系统整包 | ⚠️ | A/B 整包装到另一槽可能报错误 7；0.5.2 上游重写了安装与镜像路径，未复验 |
| 备份 / 恢复 | ⚠️ | 备份配置在；恢复未验证 |
| MTP | ⚠️ | `skyward-mtp.rc` 已加，未连接验证 |
| 双系统 | ❌ | 未实测 |
| user 999 | ❌ | 只有 weaver 绑定的 protector，recovery 无 eSE 通道 |
| 换底包 | ⚠️ | 只对 OS4.0.2.0.XOLCNXM 验证；换版本要重验服务路径 / VINTF / WLAN 固件 |
| `setprop ctl.stop recovery` | ❌ | 实测会重启整机，禁止使用 |
| 恢复模式 adb | ⚠️ | root + `ro.adb.secure=0`，共享镜像前留意 |
| CI | ❌ | 工作流未推到 GitHub（token 缺 `workflow` scope），发布靠本机构建 |

---

## 4. 下一步

1. **真机刷入复验（第一优先）**：`fastboot flash recovery_b out/skyward-v0.5.2-onyx.9-OS4.0.2.0.XOLCNXM.img` → `fastboot reboot recovery`；重点看触摸、`/data` 自动解密、user 0 CE、WLAN、首页读数，以及 0.5.2 的分栏 / 编辑页；
2. **安装页**：整包刷入时退出页面，确认后台继续、顶部进度条、日志滚动、刷入期间按钮禁用；
3. **浏览器 / 系统更新**：运行时下载、沙箱启动、上屏与触摸；官方源发现新版本；
4. **发布下一版**：按 `agent.md` §6 流程。

---

## 5. 构建环境（参考）

| 组件 | 版本 |
| --- | --- |
| 宿主 | Windows 10/11 + MSYS2（构建走 PowerShell + clang，不依赖 bash） |
| Rust | 1.100.0 `1.100.0-x86_64-pc-windows-gnu`，target `aarch64-linux-android` |
| Android NDK | r29（29.0.14206865） |
| MinGW-w64 | gcc 16.2.0 + binutils 2.47 |
| lz4 | 1.10.0（PATH） |

完整命令见 [`03-build.md`](03-build.md)；CI 的等价流程见 [`09-ci.md`](09-ci.md) 第 8 节。

---

## 6. 发布检查单（v0.5.2-onyx.9）

- [x] 镜像大小 104,857,600
- [x] 头部 v4 / kernel 0 / ramdisk 63,080,069
- [x] `system/bin/recovery`、`skyward/system-init`、`skyward/device.toml`、`skyward/MiSansVF.ttf` 存在
- [x] `skyward/kptools`、`skyward/kpimg`、`skyward/sukisu-nova.apk` 在 ramdisk 里
- [x] 镜像 SHA-256 `0ba51817cced89109b678d393bc26cebbad081dc3493986bdb7d4481e2f0c49d`
- [x] 原厂 recovery 的 SHA-256 与配置 `[stock] recovery` 一致（`ce53850714fe2ca9ab22600a00e71813df2775dc94244192c83a224d7ecd3357`）
- [x] `upstream.lock` = `f1a8297` / `v0.5.2`，9 个补丁在干净树上全部 apply
- [x] `devices/onyx.toml` 的 `[device] version = "0.5.2-onyx.9"`
- [ ] 真机：刷入 / 触摸 / `/data` 解密 / user 0 CE / WLAN / 首页读数（未验证）
- [ ] 安装页后台刷入、备份、MTP（未验证）
- [ ] 浏览器运行时下载与沙箱（未验证）
- [x] `SHA256SUMS` 已更新
- [ ] Release `v0.5.2-onyx.9`（发布中）
