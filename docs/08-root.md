# 一键 Root（SukiSU Nova + KernelPatch）

> 状态：**现行**（实现已随镜像构建，镜像级离线校验通过；**未在真机验证**）
> 对应版本：`v0.5.1-onyx.1`
> 相关：补丁 `0008-root`（后端 `crates/skyward/src/root.rs`）、补丁 `0006-ui`（页面）

---

## 1. 它做什么

从安装页进入「Root」后，recovery 会在本机完成四件事：

1. 用镜像里的 `kptools` 给**当前槽位的 boot 分区**打 KernelPatch（`kpimg` 提供内核补丁体），并把原 boot 备份下来；
2. 生成一个 16 字节的 **superkey**（32 个十六进制字符），KernelPatch 用它做管理态提权；
3. 把 **SukiSU Nova** 管理器（`assets/root/sukisu-nova.apk`，`com.sukisu.nova`）装进 `/data/app`，让系统里能打开管理器；
4. 写一份结果报告 `report.json`（阶段、结果、superkey 的 SHA-256、管理器状态），供页面显示。

它**无损**：只改 boot 分区里 KernelPatch 需要的那一段，原 boot 有备份；管理器装在 `/data/app`，可卸载；不动 system / vendor / userdata。页面上的「移除 Root（恢复原 boot）」会把备份写回去。

## 2. 怎么用

前提：已经有一份原厂 boot 可以回滚。管理器要装进 `/data/app`：`/data` 还没打开时，Root 流程会先用解密页同一套逻辑（`open_without_credential`）尝试自动打开；仍打不开时 Root 照常进行，只是管理器装不上——结果页会写明原因，之后可以再点「安装 SukiSU Nova 管理器」补装。工作区默认也在 `/data` 下。

1. 主界面 →「安装」→ 进到安装二级界面 →「Root」；
2. 页面顶部显示当前状态，分三档：
   - **未打补丁**：可以打开开关「同时安装 SukiSU Nova 管理器」，点「刷入一键 Root」；
   - **已打补丁**：显示「移除 Root（恢复原 boot）」与「安装 SukiSU Nova 管理器」两个按钮；
   - **不支持**：本机的 boot 布局/内核让 KernelPatch 走不下去时显示（原因会写在下面）；
3. 刷入过程中页面显示阶段与进度，提示「请勿断电或重启，完成后按提示重启。」；
4. 完成后页面显示 superkey 的**前 8 位**与它的保存路径，按提示重启进系统，打开 SukiSU Nova 管理器确认授权。

> superkey 只显示前 8 位是故意的：完整值要你到文件里取（见第 4 节）。

## 3. 文件落在哪

| 位置 | 内容 |
| --- | --- |
| `/skyward/kptools`、`/skyward/kpimg`、`/skyward/sukisu-nova.apk` | 镜像内资产（ramdisk，只读；由 `scripts/build-image.sh` 从 `assets/root/` 打进） |
| `/data/skyward/root/` | 工作区：原 boot 备份、`superkey`、`report.json`（`/data` 已解密时的默认位置） |
| `/cache/skyward/root/` | 同上，`/data` 未解密时的回退位置；`/cache` 可能被系统清掉，别把它当长期备份 |
| `/data/app/~~<stage>/com.sukisu.nova-<code>/base.apk` | SukiSU Nova 管理器；两个目录与 APK 都是 `system:system` 属主、`u:object_r:apk_data_file:s0` 标签，父目录已 fsync |
| 当前槽位的 boot 分区 | 打过 KernelPatch 的 boot；原 boot 在 `/data/skyward/root`（或 `/cache/skyward/root`）的备份里 |

`report.json` 里只存 superkey 的 SHA-256（`superkey_sha256`），不存 key 本身。

## 4. superkey

- **是什么**：16 字节随机数，以 32 个小写十六进制字符表示；KernelPatch 用它进入管理态（`kpatch` / 管理器里的超级用户操作）；
- **存在哪**：工作区的 `superkey` 文件里，**明文**，权限 `0644`；下次再刷 Root 时会复用同一个 key，不会每次重新生成；
- **页面为什么只显示 8 位**：避免截图/录屏把完整 key 带出去；
- **丢了会怎样**：页面不再显示完整值，但文件还在就能取出来（`cat /data/skyward/root/superkey`）；文件也没了，可以用「安装 SukiSU Nova 管理器」与管理器自己的流程重新建一个，或移除 Root 后重来；
- **不要外传**：拿到 superkey 等于拿到 KernelPatch 的管理入口。

## 5. 风险

| 风险 | 说明 |
| --- | --- |
| 改 boot 分区 | 打补丁会重写当前槽位 boot 的 KernelPatch 段；备份在 `/data`（或 `/cache`）里，**`/data` 清空后备份就没了**。刷之前先用 fastboot 把原厂 boot 另存一份 |
| AVB / verified boot | 打了补丁的 boot 与原厂 AVB 哈希不再匹配。本项目的镜像靠解锁 bootloader + 自带无签名 AVB footer 启动；如果设备上完整 AVB 校验还开着，打补丁后的 boot 可能起不来（**本机未验证**） |
| 与 ROM 升级的关系 | 系统 OTA 会整体覆盖 boot（A/B 换槽），Root 随之消失，并且可能因 boot 校验失败而装不上；升级后要重新刷 Root，必要时先移除 Root 再升级 |
| 内核版本 | KernelPatch 的 `kpimg` 要与目标内核匹配；换底包（`OS4.0.2.0.XOLCNXM` 以外的版本）后不要直接沿用本镜像的 `kpimg` |
| 断电 | 刷 boot 过程中断电会让当前槽位 boot 不完整；A/B 机型可以切到另一个槽位进系统，再用 fastboot 修 |
| 管理器 | SukiSU Nova 装进 `/data/app` 后是普通的可卸载应用；但 Root 授权本身来自 boot，卸载管理器不等于移除 Root |

## 6. 回滚

1. 页面：「Root」→「移除 Root（恢复原 boot）」，会从备份把原 boot 写回当前槽位，然后重启；
2. fastboot：`fastboot flash boot <原厂 boot.img>`——原厂 boot 在官方全量包里；本机已抽出 `OS4.0.2.0.XOLCNXM` 的 `D:\dsh-workspace\tmp\onyx-boot\boot.img`（sha256 `1e87310b…`），别用别的机型 / 别的底包的；
3. 不想动 boot：至少去 `/data/app` 卸载管理器、在管理器里取消授权，但 KernelPatch 段仍在 boot 里。

## 7. 未验证 / 已知限制

- **onyx 官方 boot.img 离线打补丁已通过**（2026-12-02）：从官方全量包 `OS4.0.2.0.XOLCNXM` 的 payload 抽出 `boot.img`，100,663,296 B，sha256 `1e87310bc9b29f29a529e195fa093dde173e2136dd4f82c7ec006b65a2667257`，header v4，kernel 36,801,024 B（Linux 6.6.118-android15）。`kptools -d` 读到 kallsyms（token table `0x014c67c0`）；`-p -i boot.img -k assets/root/kpimg -s …` 成功，kernel 变为 37,097,072 B，AVB footer 保留（`image_size=36,823,040`、`vbmeta_size=2,368`、preserved at `37,117,952`）；`unpack` + `-u` 还原 36,801,024 B，仅 44 B 差异（偏移 15,400,428–15,404,469，与 K70 的 32 B 同类残留）。

- **镜像内 root 资产已逐一核对**（2026-12-02，两张已发布镜像）：`skyward/kptools` 248,616 B（sha256 `f5264c91…`，模式 100644，运行时由 `ensure_executable` 补 x 位）、`skyward/kpimg` 294,384 B（首 8 字节 `KP1158\0\0`，与 `root.rs` 的 `KP_MAGIC` 一致）、`skyward/sukisu-nova.apk` 12,016,450 B / sha256 `1202adb8…ac85`（与 `MANAGER_APK_LEN` / `MANAGER_APK_SHA256` 一致）；`plan()` 的 `missing_tools()` 只查文件存在性，APK 的长度与哈希是在写入 `/data/app` 时校验的。

- **`/data/app` 写入链路在 `.5` 修过**（2026-12-03）：`security.selinux` 属性现在带结尾 `\0` 写（`setfilecon` 的写法），`~~<stage>` 与 `com.sukisu.nova-<code>` 两个目录补 `system:system` 属主与 `apk_data_file` 标签，写完 fsync `/data/app` 并读回三个条目；这三处修正是针对「Root 成功但管理器不出现」，尚未上机验证；
- **没有在 onyx 真机上写过 boot 补丁**：页面三档状态、进度阶段、完成文案只在代码里；离线 `kptools` 校验只能证明补丁本身能打、能还原，不能证明 recovery 写完 boot 后系统能起来；
- `/cache/skyward/root` 这条回退路径没在「`/data` 未解密」的真实场景里跑过；
- SukiSU Nova 管理器装上后能否正常打开、能否拿到 root 授权，未验证；
- 「移除 Root（恢复原 boot）」未验证（没有打过补丁，也就没有备份可恢复）；
- 本版镜像本身**还没在 onyx 上刷过**（见 [`00-status.md`](00-status.md)），Root 自然更没机会验证。

真机验证顺序建议：先备好原厂 boot（fastboot 能刷回） → 只在 recovery 里跑「打补丁前」的校验与 superkey 生成 → 再真正打补丁 → 重启看系统能否起来 → 打开管理器确认授权 → 最后试一次「移除 Root」。


## 8. v0.5.1-*.2 起：init_boot 优先的 KernelSU LKM

从 0.5.1-vermeer.2 / 0.5.1-onyx.2 起，`crates/skyward/src/root.rs` 的 `inspect()` 会先看 `/dev/block/by-name/init_boot_<slot>`：

- **有 init_boot**（K70、Turbo 4 Pro 都有）：走 KernelSU LKM。备份 `init_boot-<slot>.img.bak` → 从 `/skyward/sukisu-nova.apk` 解出 `lib/arm64-v8a/liblaapkjdiji.so`（即 ksud 3.0.0）→ `ksud boot-patch --boot <备份> --partition init_boot --out <目录> --out-name init_boot.img` → 校验输出大小等于分区、header 可读、ramdisk 含 `kernelsu.ko` → 写回 `init_boot_<slot>` 并回读比对 → 失败自动写回备份；管理器照旧装进 `/data/app`。
- **没有 init_boot**：保留原 KernelPatch 路径（kptools + kpimg + superkey，改 `boot`）。

K70 真机结果：recovery 写入成功，重启后 SukiSU Nova 显示 LKM / 工作中、ksud 以 root 运行；应用通过 `/system/bin/su` 申请 root 的授权链路已在 K70 上闭环（探针 APK 实测 `uid=0(root) … context=u:r:ksu:s0`）；onyx 未上机。
