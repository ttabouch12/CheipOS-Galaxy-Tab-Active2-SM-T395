# Android apps on Cheip OS (Waydroid) — Galaxy Tab Active2

## Setup used

| Item | Value |
|---|---|
| Image | LineageOS 20 (Android 13) Waydroid, `VANILLA` system + `MAINLINE` vendor |
| GPU | Mesa panfrost (Mali-T830), `ro.hardware.gralloc=gbm`, `ro.hardware.egl=mesa`, `gralloc.gbm.device=/dev/dri/renderD128` |
| Windows | `persist.waydroid.multi_windows=true`, `ro.config.low_ram=true` (no freeform caption bars) |
| Memory | `dalvik.vm.heapgrowthlimit=256m`, `dalvik.vm.heapsize=512m`, zram swap on the host |
| Compile | `dalvik.vm.dex2oat-threads=4`, apps compiled with `cmd package compile -m speed -f <pkg>` |
| Start | Android session started at boot by `/etc/local.d/95-gta2-android-warm.start` (Android ready ~40 s after boot) |

The full property file is `overlay/var/lib/waydroid/waydroid-properties.cfg`.

## Problems found and their fixes

### 1. No internet inside Android
`netd` failed to set up routing: the kernel had no policy routing and was missing many netfilter matches.
Fix: policy routing (`IP_MULTIPLE_TABLES`, `IP_ROUTE_FWMARK`, `IPV6_MULTIPLE_TABLES`), the xt matches/targets Android's netd uses (owner, quota2, bpf, socket, mark/connmark, `CHECKSUM`, ...). The exact list is in `kernel/config/cheip.config`.

### 2. Every app crashed at once (the big one)
Symptom: LibreTube crashed when a video started; after one crash all apps stopped responding; NewPipe ignored touches.
Root cause: the Cheip compositor advertised only 4 RGB dma-buf formats. When Android sent a video (YUV) or a 10-bit buffer, the compositor raised the protocol error `zwp_linux_buffer_params_v1.invalid_format` (code 4). A protocol error disconnects the client — here the Waydroid hwcomposer — so SurfaceFlinger died and took every app with it.
Fix (Cheip OS patch): accept ARGB/XRGB/ABGR/XBGR8888, RGB565/BGR565, RGB888/BGR888, the 2101010 and 16161616F formats, NV12/NV21/YUV420/YVU420/P010, and multi-plane imports on the GPU path.
Result: video plays in LibreTube, 0 disconnects and 0 crashes in testing; NewPipe cold start ~3.7 s.

### 3. Software rendering
Cheip's helper fell back to SwiftShader (`android-soft`) on non-Qualcomm devices. Patched: on devices with ≥2 GB RAM and a working render node, always use the GPU.

### 4. Cheip killed or froze Android apps
The shell's memory guard read the GPU free memory from `/sys/module/msm` (Qualcomm only) and enforced a "one Android app" rule meant for 1 GB phones. Patched: the rule applies only below 2 GB RAM; Android stays warm for 10 minutes after leaving it; no paging Android out to zram, no `renice`.

### 5. cgroup v2 not mounted
OpenRC did not mount cgroup2 on this kernel config, so `uclamp` for the shell and parts of LXC did not work. Fix: `/etc/init.d/gta2-cgroupfix` and `rc_cgroup_mode="unified"`.

### 6. Disk full
When `/` filled up, Android looped in `system_server`. Keep at least 1 GB free; the installer grows the rootfs to 6 GB by default.

### 7. Recents did not kill Android apps
The shell's force-stop now also removes the app's Android task as well as force-stopping it.

## Android 11 — tried, rejected
The LineageOS 18.1 (Android 11) Waydroid image boots in ~30 s and uses ~300 MB less RAM, but `system_server` blocks in `DisplayManagerService.onBootPhase` waiting for the default display; its older hwcomposer does not get a display from the Cheip compositor. Watchdog then restarts it in a loop. F-Droid also refuses to install on it. Android 13 is the working choice.

## Still to do
- **Hardware video decode inside Android**: Android uses `c2.android.avc.decoder` (software). The MFC is a standard V4L2 M2M decoder (`/dev/video0`), so the path is the `v4l2_codec2` HAL in the vendor image with `/dev/video0` passed into the container.
- Android keyboard overlay (the IME window is detected by app_id `inputmethod`/`.latin` and shown as an overlay; needs more testing).
- Lighter alternatives being evaluated: Android Translation Layer (runs some APKs natively without a container), and a trimmed Android Go–style image.

## Useful commands
```sh
waydroid status
sudo waydroid shell -- cmd package compile -m speed -f org.schabi.newpipe
sudo waydroid shell -- logcat -b crash
waydroid prop set persist.waydroid.multi_windows true
```
