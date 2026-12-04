# The browser, from the recovery's side

> 状态：**现行**（实现说明；运行时**首次使用时下载**）
> 适用：`skyward-vermeer` 与 `skyward-onyx`（同一套代码，设备差异在 `devices/<codename>.toml`）
> 上游基线：`kirklin/skyward` @ `43ec6da`（v0.5.1）+ 补丁 `0009`

中文速览：

- 运行时 `runtime.zst` 52,805,378 字节 · `7ebfb25d16daf1c4fec38fb331e96698bf240f88753da81dd37b50b46eff6410`，发布在 `Remoparrot/skyward-vermeer` 的 `runtime-v1.5.8` release；URL 硬编码在 `crates/skyward/src/browser.rs`，**首次打开浏览器时才下载**；
- worker 以 uid/gid `99090` 跑在沙箱里（只读 tmpfs 根、13 项检查）；
- 画面每帧 `canvas.blit_argb(frame, 1080, 2100, …)`，触摸坐标按 `/3` 映射到 359×699 的逻辑视口；
- **未在真机验证**：运行时下载、沙箱启动、上屏、触摸都只到编译与单元测试。

The AERA browser is a WebKit that runs as a separate process on the phone and
paints into a buffer the recovery shares with it. This document is what the
rest of skyward needs to know to put it on screen: the API, the one canvas
function that has to exist, what goes in the image, and what has not been
proven on hardware yet.

The design it implements is `D:\dsh-workspace\tmp\aerabrowser\DESIGN.md`; the
numbers there are measured, not estimated, and this crate repeats the ones it
depends on in its own tests so a wrong constant fails the build, not the
phone.

## 1. What is in the tree

| Path | What it is |
| --- | --- |
| `crates/skyward-browser/src/lib.rs` | `Browser`, `Config`, `Event`, `State`, `Error` — the handle the UI holds |
| `crates/skyward-browser/src/protocol.rs` | the 2 072-byte worker message, its 27 kinds, address normalisation |
| `crates/skyward-browser/src/runtime.rs` | AERAWEB1 and zstd containers, verification, installation, `stamp.json` |
| `crates/skyward-browser/src/sandbox.rs` | the jail, the thirteen checks, `spawn` |
| `crates/skyward-browser/src/download.rs` | manifest, mirrors, resumable download, progress |
| `crates/skyward-browser/src/channel.rs` | `SOCK_SEQPACKET` messages and the shared frame mapping |
| `tools/aera-repack/aera_repack.py` | `runtime.xz` → `runtime.bin` → `runtime.zst`, with the hashes checked |

The crate is in the workspace members. It builds for `aarch64-linux-android`
and for the host: the host build compiles the parsers, the downloader and the
protocol, but not the jail, which needs mount namespaces.

## 2. The short version

```rust
use std::time::Duration;
use skyward_browser::{Browser, Config, Event, Out};

// Once, when the page is first opened. `rootfs` is what runtime::install made.
let mut browser = Browser::open(&Config::new("/data/skyward/autobrowser/rootfs"))?;
browser.send(Out::Open("aera://start".into()))?;

// Every frame, from the same thread that draws.
for event in browser.poll(Duration::from_millis(16))? {
    match event {
        Event::Frame { sequence } => {
            let frame = browser.frame(sequence);          // 1080 x 2100, B,G,R,A
            canvas.blit_argb(frame, 1080, 2100, 0, 0);    // see section 5
        }
        Event::Status { progress, .. } => { /* the loading bar */ }
        Event::Closed { reason } => break,
        _ => {}
    }
}
browser.shutdown();   // also done on drop
```

A touch at a point on the screen is a touch at the same point in the logical
viewport divided by three:

```rust
let x = (touch.x / 3).min(359);
let y = ((touch.y - top) / 3).min(699);
browser.send(Out::TouchDown(Touch { x, y, id: 0 }))?;
```

## 3. API

### `Browser`

```rust
pub fn open(config: &Config) -> Result<Browser, Error>
pub fn poll(&mut self, timeout: Duration) -> Result<Vec<Event>, Error>
pub fn send(&mut self, out: Out) -> Result<(), Error>
pub fn frame(&self, sequence: u32) -> &[u8]
pub fn frame_size(&self) -> (u32, u32)
pub fn state(&self) -> &State
pub fn pid(&self) -> u32
pub fn is_running(&mut self) -> bool
pub fn shutdown(&mut self)
pub fn close(self) -> Result<(), Error>
```

`open` forks the worker into the jail. With `Config::diagnose` set — the
default — it first forks a child that builds the jail and runs the worker's own
thirteen `Validate()` checks inside it, so a system that cannot sandbox gets a
sentence saying which check failed instead of a worker that exits 78. Turning
the diagnosis off saves one fork and one `chroot`; the worker still refuses to
start.

`poll` waits up to `timeout` for the first message, then drains everything the
worker has sent. Frames are acknowledged inside `poll`: the worker holds the
next frame until the frame it published is acknowledged with its exact
sequence number, so a caller that does not poll gets one frame and then a
still picture. Poll at least once per frame time (16 ms) while the page is
visible.

`frame` borrows the shared mapping. It is 9 072 000 bytes at `sequence % 2` of
a two-slot buffer, so a UI must copy it out (or draw it) before polling again;
the next frame lands in the other slot, but the one after that reuses this one.

`send` is a blocking `sendmsg` on a `SOCK_SEQPACKET` socket. A message is 2 072
bytes and the socket buffer holds a thousand of them, so it does not block in
practice; the worker aborts if a send fails, and reading is what keeps it
draining. Messages the worker would reject — a touch outside 360 × 700, a zoom
outside 50–300 — are dropped by `Out::message` rather than sent.

`shutdown` sends `kClose`, waits half a second, then kills, and reaps. It is
idempotent and also runs on drop.

### `Config`

```rust
pub fn new(runtime: impl Into<PathBuf>) -> Config
pub fn with_font(mut self, font: impl Into<PathBuf>) -> Config
pub fn with_hook(mut self, hook: impl Into<PathBuf>) -> Config
pub fn without_diagnosis(mut self) -> Config
```

| Field | Default from `Config::new(rootfs)` | Bound at |
| --- | --- | --- |
| `runtime` | the argument | `/usr`, `/lib`, `/etc` (read-only) |
| `worker` | `/usr/bin/aera-browser-worker` | — (a path inside the jail) |
| `jail` | `<rootfs>/../jail` | `/` |
| `downloads` | `/sdcard/Download/Skyward` | `/downloads` |
| `profile` | `<rootfs>/../profile` | `/profile` |
| `font` | `None` | `/usr/share/fonts` |
| `resolv` | `/etc/resolv.conf` | `/etc/resolv.conf` |
| `hook` | `None` | `/hook.so`, and `LD_PRELOAD` is set |
| `diagnose` | `true` | — |

The runtime already ships DejaVu in `usr/share/fonts/aera`, so `font` is only
for adding one; the jail's `/etc` comes from the runtime too, except
`resolv.conf`, which has to be the phone's.

### `Event` and `State`

```rust
pub enum Event {
    Frame { sequence: u32 },
    Status { progress: u8, can_back: bool, can_forward: bool, uri: String },
    Error(String),
    Keyboard { show: bool, purpose: u32 },
    Download(Download),
    Cleared(Result<(), String>),
    Closed { reason: Option<String> },
}
```

`State` is the same information as a snapshot — `progress`, `can_back`,
`can_forward`, `uri`, `keyboard`, `keyboard_purpose`, `downloads` — folded from
every event `poll` returns. `State::apply(&Event)` is public, for a UI that
wants to keep its own copy as events arrive.

`Download` is `{ id, stage, percent, total_kib, got_kib, name }` with `stage`
one of `Started`, `Progress`, `Finished`, `Failed`, `Cancelled`.

### What the UI sends

```rust
pub enum Out {
    Open(String), Back, Forward, Reload, Stop,
    TouchDown(Touch), TouchMove(Touch), TouchUp(Touch),
    Key(char), Ack(u32), Close, Zoom(u16),
    CancelDownload(u32), CookiePolicy(CookiePolicy), ClearData,
}
```

`Open` runs the address through `protocol::address` first: `aera://start`,
`aera://test` and `http(s)://` are allowed, `file:`, `javascript:` and `data:`
are not, and a bare `example.com` becomes `https://example.com/`.

`Zoom` is a percentage (50–300), not a scale factor: 100 is the design's 3.0.

`Key` sends one character as its code point. The worker turns that into a key
event for the focused field; there is no modifier or special-key vocabulary.

### Installing the runtime

```rust
pub fn install(
    container: &Path,
    dir: &Path,
    expect: Option<&Expectations>,
    durable: bool,
) -> Result<Summary>
pub fn installed(dir: &Path, expect: &Expectations) -> bool
pub fn default_candidates() -> Vec<PathBuf>
pub fn probe(candidates: &[PathBuf], needed: u64) -> Option<PathBuf>
```

`install` unpacks into `rootfs.tmp`, renames it to `rootfs` only when it is
whole and matches `expect`, and writes `stamp.json` beside it. `durable` adds
`fsync` on every file and on the directories, which costs about a second and a
half for the 210 MB runtime and is worth it on a first boot that might be
interrupted.

`default_candidates()` is `/cache/skyward/autobrowser`,
`/metadata/skyward/autobrowser`, `/data/skyward/autobrowser`, in that order;
`probe` picks the first with `needed` bytes free — 260 MiB covers the 210 MB
of unpacked runtime plus the container and the `.tmp` directory.

### Downloading it

```rust
pub fn fetch(
    transport: &dyn Transport,
    urls: &[String],
    dest: &Path,
    expected_sha256: &str,
    expected_size: u64,
    stop: &mut dyn FnMut() -> bool,
    progress: &mut dyn FnMut(&Progress),
) -> Result<u64>
```

`download` deliberately has no HTTP client in it: skyward already has one, and
the two crates should not both grow a TLS stack. Implement two methods and the
rest of the module works:

```rust
struct Net;

impl skyward_browser::download::Transport for Net {
    fn get_into(&self, url: &str, offset: u64, sink: &mut dyn std::io::Write,
                progress: &mut dyn FnMut(u64)) -> anyhow::Result<()> {
        // GET url with `Range: bytes=offset-`; copy the body into `sink`,
        // calling `progress` with the running byte count.
    }
    fn get_small(&self, url: &str, limit: usize) -> anyhow::Result<Vec<u8>> {
        // GET url, refuse more than `limit` bytes.
    }
}
```

`fetch` resumes from `<dest>.part`, tries each URL four times, walks the four
mirrors in `MANIFEST_URL` order (`gh-proxy.org`, `ghfast.top`,
`ghproxy.net`, `gh-proxy.com`), checks the sha256 before renaming the part
into place, and leaves the part alone when `stop` says to. `fetch_manifest`
reads `plugin.json` and returns the `Expectations` to install against.

### Checking a jail without starting it

```rust
pub fn validate() -> Vec<CheckResult>
pub fn first_failure() -> Option<(Check, String)>
pub fn diagnose(&self) -> Result<(), String>   // on sandbox::Jail
```

Both build the jail in a forked child and run the worker's own thirteen checks
there, returning the first failure with the step and the errno. Useful as a
"can this device run the browser at all" probe before the user waits for a
download, and as a support log line when it cannot.

## 4. Wiring it into skyward

The app is single-threaded: `crates/skyward/src/ui.rs` draws and dispatches
`Effect`s, and `crates/skyward-ui/src/app/mod.rs` holds the state. The browser
fits that shape as one more screen with one more `Effect` variant:

```rust
// crates/skyward-ui/src/app/mod.rs
pub enum Effect {
    // …
    BrowserOpen(String),          // address
    BrowserSend(BrowserCommand),  // back/reload/touch/key/zoom/…
}
```

and in `crates/skyward/src/` a module that owns the `Option<Browser>`:

```rust
match effect {
    Effect::BrowserOpen(address) => {
        if browser.is_none() {
            browser = Some(Browser::open(&config)?);
        }
        browser.as_mut().unwrap().send(Out::Open(address))?;
    }
    Effect::BrowserSend(command) => { /* map to Out */ }
}
```

then, once per drawn frame, before drawing:

```rust
if let Some(browser) = &mut browser {
    for event in browser.poll(Duration::from_millis(8))? {
        if let Event::Frame { sequence } = event {
            app.browser_frame = Some(sequence);
        }
        app.handle_browser_event(event);
    }
}
```

and after:

```rust
if let (Some(browser), Some(sequence)) = (&browser, app.browser_frame.take()) {
    canvas.blit_argb(browser.frame(sequence), 1080, 2100, 0, 0);
}
```

Three rules that matter more than the plumbing:

1. **Poll every frame, even when nothing changed.** The worker's socket has
   room for a thousand messages, but a frame is only painted after the last
   one is acknowledged; a loop that polls only on touch events shows one frame
   per touch.
2. **Never block.** `poll` with a 0–8 ms timeout in the draw path; a longer
   timeout is a visible stutter. If the browser is not the current screen,
   keep polling at a few hundred milliseconds so the socket does not fill and
   the page does not stall, or send `Out::Stop`.
3. **Drop the frame borrow before the next poll.** `frame()` borrows the
   browser; copy or draw inside the same expression.

Memory: the two frame slots are 18 144 000 bytes of `memfd_create` memory,
plus the worker's own WebKit heap (60–150 MB for a page). On a 6 GB phone that
is fine; on anything smaller it is the first thing to give.

## 5. `blit_argb`: the one function `skyward-ui` needs

`Canvas::blit_scaled` samples with `f32` bilinear interpolation and takes
25–60 ms for a 1080 × 2400 frame. That is fine for a wallpaper and hopeless
for a page: at 60 Hz the frame budget is 16.6 ms for everything.

The browser's frames are 1080 × 2100, exactly one third of the 360 × 700
logical viewport, so no scaling is involved — the only work is swapping red
and blue. WPE hands back `ARGB8888`, which on a little-endian phone is
`B,G,R,A` in memory; `Canvas` is `R,G,B,A` (it writes
`(r | b << 16 | g << 8 | 0xff << 24).to_le_bytes()`).

Specification:

```rust
impl Canvas {
    /// Copy a browser frame into this canvas, one pixel for one pixel,
    /// swapping red and blue. `src` is `ARGB8888` as WPE writes it — B, G, R,
    /// A in memory — and is opaque; alpha becomes 255. Pixels outside the
    /// canvas's visible region are dropped, so a scrolled canvas works.
    pub fn blit_argb(&mut self, src: &[u8], w: u32, h: u32, x: i32, y: i32)
}
```

and the implementation, which belongs beside `blit_scaled` in
`crates/skyward-ui/src/canvas.rs` (it needs the private fields, so it cannot
live outside that file):

```rust
pub fn blit_argb(&mut self, src: &[u8], w: u32, h: u32, x: i32, y: i32) {
    let stride = w as usize * 4;
    if src.len() < stride * h as usize {
        return;
    }
    let x0 = x.max(self.left as i32);
    let x1 = (x + w as i32).min((self.left + self.span) as i32);
    let y0 = y.max(self.top as i32);
    let y1 = (y + h as i32).min(self.bottom as i32);
    if x0 >= x1 || y0 >= y1 {
        return;
    }
    let columns = (x1 - x0) as usize;
    for dy in y0..y1 {
        let start = (dy - y) as usize * stride + (x0 - x) as usize * 4;
        let source = &src[start..start + columns * 4];
        let at = self.at(x0, dy);
        let target = &mut self.data[at..at + columns * 4];
        for (from, to) in source.chunks_exact(4).zip(target.chunks_exact_mut(4)) {
            to[0] = from[2];
            to[1] = from[1];
            to[2] = from[0];
            to[3] = 255;
        }
    }
}
```

That is 2 268 000 pixels and 9 MB written per frame; in the release build
`skyward-ui` already compiles with `opt-level = 3`, and the loop is a byte
swap over two contiguous rows, so it should land in the low single-digit
milliseconds — measure it with `Ticks`-style timing before trusting that. If
it does not, the next step is a `u32` version over `chunks_exact_mut(4)` with
`u32::from_le_bytes`/`to_le_bytes`, or a `memcpy` of the row into a scratch
`Vec<u32>`; the swap cannot be avoided without changing the frame format.

The frame is 2100 rows of a 2400-row screen, so the page occupies the top
2 100 pixels and the bottom 300 are the recovery's own chrome.

## 6. What goes in the image

### The runtime asset

Ship `runtime.zst` (52 805 378 bytes, sha256
`7ebfb25d16daf1c4fec38fb331e96698bf240f88753da81dd37b50b46eff6410`) in the
ramdisk at `/system/etc/skyward/browser/runtime.zst`, or download it on first
run. Both work; the ramdisk copy means the browser works with no network and
no waiting, at the cost of 53 MB of RAM in a recovery that already holds a
compressed rootfs. The first-run download path is `download::fetch` into
`probe(default_candidates())`, and after that `install` gives the same state.

The old `runtime.xz` is 40 963 812 bytes — 12 MB smaller — but cannot be
decoded on the phone: the xz stream uses the AArch64 BCJ filter, and every
`liblzma` that links into a musl recovery is older than that filter. That is
the whole reason `tools/aera-repack` exists.

### Directories

| Path | Made by | Notes |
| --- | --- | --- |
| `<install>/rootfs` | `runtime::install` | 210 809 085 bytes, 445 entries |
| `<install>/stamp.json` | `runtime::install` | version, sha256, size, entries, time |
| `<install>/jail` | `sandbox` | emptied and rebuilt on every start |
| `<install>/profile` | `Config` | cookies, cache; survived across runs |
| `/sdcard/Download/Skyward` | the user | the page's downloads land here |

Free space to look for: 260 MiB, not the 210 MB, because the install needs the
container and the `rootfs.tmp` beside the old tree.

### Identifiers the jail hard-codes

| Value | Why |
| --- | --- |
| uid 99090, gid 99090 | the worker's `Validate()` refuses anything else |
| gid 3003 | `INTERNET`; setgroups([3003]) is one of the accepted shapes |
| tmpfs, mode 0755, owner 0 | `/` must be a tmpfs mounted with `MS_NOSUID\|MS_NODEV` |
| 512 MiB | the `/tmp` tmpfs size |

The rest of the jail is in `sandbox.rs` and mirrors DESIGN §4.2: a private
mount namespace, `MS_PRIVATE` on `/`, the runtime's `usr`/`lib`/`etc` bound
read-only, `/etc/resolv.conf`, the fonts, `/tmp` as tmpfs, `/downloads` and
`/profile`, then the device nodes — `/dev/null`, `/dev/urandom`, `/dev/zero`,
`/dev/kgsl-3d0`, `/dev/dri`, `/dev/dma_heap`, `/dev/ion` — each only if it
exists on the device. Then `chroot`, remount `/` read-only, remove `/data`,
`/dev/block`, `/sys` and `/proc`, drop the capability bounding set and set
`NO_NEW_PRIVS`, drop to 99090:99090, install the seccomp filter, and exec.

Nothing outside the crate needs to know that list; the thirteen checks and the
`Step` enum in `sandbox.rs` are the diagnostic surface.

### Kernel

The jail needs mount namespaces (`CONFIG_NAMESPACES`, `CLONE_NEWNS`), tmpfs,
`memfd_create` and `F_ADD_SEALS`, seccomp filters, and `chroot`. A recovery
kernel has all of these; a kernel with `CONFIG_SECCOMP_FILTER` off fails check
4 and the browser will not start — which is the right outcome, since the
worker's own `Validate()` would refuse anyway.

The seccomp filter allows everything except 21 dangerous calls (module
loading, kexec, reboot, `ptrace`, `bpf`, `perf_event_open`, handle-based
opens, clock and hostname changes, keyrings). It does not touch `unshare`,
`mount` or `setns`; the jail is built before the filter goes on, and the worker
needs `mount` for WebKit's own sandbox.

## 7. `tools/aera-repack`

```
python tools/aera-repack/aera_repack.py \
    --plugin-json plugin.json \
    --xz runtime.xz --bin runtime.bin --zst runtime.zst \
    --xz-bin /d/msys2/usr/bin/xz.exe --zstd-bin /d/msys2/usr/bin/zstd.exe
```

It decompresses with `xz -dc` (the host's 5.8.4 knows the ARM64 BCJ filter),
checks the payload's sha256 against the manifest, walks the container to
prove it parses, compresses with `zstd -19 -T0`, then decompresses its own
output and compares the bytes. `runtime.bin` is deleted at the end unless
`--keep-bin`. It writes `runtime.zst.json` with everything it measured.

Measured on the 1.5.6 release, 2026-12-02:

| Step | Size | sha256 | Time |
| --- | --- | --- | --- |
| `runtime.xz` | 40 963 812 | `009a7c13…fb0a29` | — |
| `xz -dc` | 210 809 085 | `dca7711d…bbae974` | 1.8 s |
| `zstd -19 -T0` | 52 805 378 | `7ebfb25d…eff6410` | 21.5 s |

The zstd file is 25.05 % of the container. Decompressing it on the phone costs
about a second at `zstd`'s usual 200 MB/s.

## 8. What has not been proven

Everything above is checked on a host: the protocol round-trips, the container
parses to the exact bytes the release says, the zstd file reads back the same,
and the crate compiles for `aarch64-linux-android`. None of it has run on the
vermeer.

1. **The jail.** `sandbox::diagnose` runs in a forked child and needs real
   privileges; the unit test skips itself without root. The mount sequence,
   the `remount /` and the thirteen checks have never executed against a real
   kernel.
2. **The GPU.** The page is composited by WebKit through `zink` on `Turnip`,
   and Turnip (`libvulkan_freedreno.so`) and the KGSL driver live in
   `/vendor/lib64` and `/system/lib64` on the device — not in the runtime. The
   jail as designed hides both. If the first page is white or the worker
   aborts in `libgallium`, this is why: the fix is binding those two
   directories read-only into the jail and adding them to `LD_LIBRARY_PATH`,
   which the runtime's `usr/lib/libgallium-26.2.2.so → usr/lib/dri/zink_dri.so`
   link suggests was the intent.
3. **`/proc` and `/sys`.** Both are deliberately absent, and WebKit reads
   `/proc/self/…` for its own sandboxing and memory accounting. The worker's
   `Validate()` requires them gone, so this is by design, but how WebKit
   behaves without them is untested.
4. **`/dev/dma_heap` and `/dev/ion`.** Bound when they exist. Whether WebKit's
   buffer allocation needs them — and whether `kgsl-3d0` alone is enough — is
   unknown.
5. **The three fallbacks.** DESIGN §8 lists them (no GPU → software, no
   sandbox → refuse); only the first is implemented here, as the diagnosis
   failure. There is no software rendering path yet.
6. **Timing.** The 16 ms poll and the 9 MB blit are both estimates; nobody has
   measured a frame on the phone.

When the hardware test happens, the first three commands to run are
`sandbox::diagnose()` (does the jail exist), `Browser::open` followed by one
`poll` with a 5 s timeout (does the worker say hello), and a `blit_argb` of
`aera://test` (does anything appear).


## 9. v0.5.1-*.2 的浏览器改动（2026-12-02，vermeer 真机验证）

- **紧凑顶栏**：页面从状态栏下开始，`× ‹ › [地址栏] 刷新` 覆盖在页面上；手指落到页面即收栏（不位移页面），点顶部 26dp 条再出现。地址栏截断显示 URL 尾部，点它弹键盘。
- **满宽**：键盘弹起时页面保持满宽、由键盘遮住底部，不再缩成窄条。
- **帧率**：`Pages::web_poll` 上限 30fps，且只取最新 sequence；空闲 CPU 从约 35% 降到 3.5%。
- **字体**：`/skyward/MiSansVF.ttf` 由 `Config::with_font` 绑进 jail 的 `/usr/share/fonts/skyward/MiSansVF.ttf`，中文页面不再豆腐块。
- **fuxi hook**：从 `skyward_rec_fuxi.img`（小米 13）的 `system/bin/recovery` 中提取内嵌的 `libskyward_wpe_hook.so`（5,200 B，ELF DYN AArch64，`dlsym` 取 WebKit 符号），随镜像放到 `skyward/libskyward_wpe_hook.so`；`Host::open` 检测到后 `Config::with_hook`，jail 把它绑到 `/usr/lib/libskyward_wpe_hook.so` 并 `LD_PRELOAD`。实测：UA 变成 hook 里的小米 13 串，`application/octet-stream` 导航转为 Download 事件。
- **已知缺口**：下载文件在浏览器关闭后会被 worker 清理，页面还没有下载列表；hook 的 UA 固定为 2211133G。
- **onyx 状态**：与 vermeer 同一份代码，未在 onyx 上刷入验证。
