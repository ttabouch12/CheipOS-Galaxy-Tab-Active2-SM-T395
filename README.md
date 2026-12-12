# Cheip OS for the Samsung Galaxy Tab Active2 (SM-T395, Exynos 7870)

Mainline Linux 6.18 + [Cheip OS](https://github.com/cheipstudio-cmyk/cheip-os) (a Rust/Slint phone & tablet shell on postmarketOS edge) running natively on the **Samsung Galaxy Tab Active2 LTE (SM-T395, "gtactive2lte")**, with Android apps through Waydroid.

This repository holds everything needed to build and install it, and to reuse the work on other **Exynos 7870 / 7880 / 7885** devices (Galaxy A3/A5/A7 2017, J7 Pro/Prime, J5 2017, Tab A 10.1 2016, On7 2016, ...): kernel patches, device trees, drivers, the Cheip OS patches, the system overlay and the build scripts.

<p align="center"><img src="docs/screenshots/home.png" width="360" alt="Cheip OS home screen on the Tab Active2"></p>

> Status: **daily-usable experimental port**. Display, GPU, touch, Wi-Fi, Bluetooth, battery/charging, sensors, USB-C, hardware video decoding and Android apps work. **Sound and the cellular modem do not work yet** (details below).

---

## Hardware status

| Part | Chip | Status | Notes |
|---|---|---|---|
| SoC / CPU | Exynos 7870, 8x Cortex-A53 | âœ… | cpufreq up to 1.794 GHz (boost OPPs), schedutil |
| Display | S6D7AA0 DSI panel, DECON + DSIM | âœ… | exynosdrm, 60 Hz, panel mounted 180Â° (rotated in the shell) |
| GPU | Mali-T830 MP1 | âœ… | panfrost + Mesa, GLES 3.1, DVFS; shell renders with Skia GL at 60 fps |
| Touchscreen | STM FTS8 | âœ… | new mainline driver (patch 0001) |
| Keys | Home / Back / Recents / Power / Vol | âœ… | hardware navigation mode in the shell (no gesture bar) |
| Wi-Fi | QCA9377 (ath10k SDIO) | âœ… | needs Samsung's calibrated `board.bin`; regdomain set at boot |
| Bluetooth | QCA9377 (hci_uart) | âœ… | |
| Battery / charger / fuel gauge | Silicon Mitus SM5705 | âœ… | new drivers; 80% charge-limit toggle in Settings |
| USB-C | S2MM005 CCIC | âœ… | device + host (OTG VBUS) |
| Torch | SM5705 flash LED | âœ… | new LED driver (movie mode) |
| Accelerometer / gyro | LSM6DS3 | âœ… | auto-rotation |
| Compass | AK09916 | âœ… | |
| Light sensor | AMS TMD3725 | âœ… | new IIO driver; adaptive brightness |
| Vibrator | GPIO | âœ… | |
| Thermal | Exynos 7870 TMU | âœ… | new minimal driver |
| Hardware video | MFC v10 (s5p-mfc) | âœ… | H.264/HEVC decode, 720p at ~246 fps, used by the Cheip player and mpv |
| Sound | COD3026X codec + s1402x mixer + I2S0 + PL330 ADMA | âš ï¸ WIP | codec and mixer drivers load and bind; the audio DMA (ADMA) hangs the bus on access. Audio modules are blacklisted by default |
| Modem | Samsung Shannon (SIPC5 over shared memory) | âŒ | no mainline driver; see [docs/MODEM.md](docs/MODEM.md) |
| Cameras | 4H5YC rear / 5E3 front (FIMC-IS) | âŒ | needs the Samsung ISP stack |
| GPS | | âŒ | |
| Deep sleep | | â“ | not verified yet |

## What is in here

```
kernel/patches/       43 patches on top of linux v6.18.67 (git am)
kernel/config/        config fragments (gta2, r7, usb-host, ztos, cheip)
kernel/*.dts          the board device trees (safe5g-mfc is the one booted)
cheip-os/patches/     9 patches for Cheip OS (branch base in cheip-os/BASE)
overlay/              files the image adds on top of postmarketOS + Cheip OS
initramfs/            the initramfs init (loop-mounts the rootfs from /data)
build/                build scripts (kernel, Skia shell cross-build)
install/              easy installer (Windows PowerShell and Linux bash)
docs/                 Waydroid notes, sound status, modem research, porting guide
```

## Boot chain

Samsung S-Boot â†’ **U-Boot** (in the BOOT partition, from
[postmarketOS-Galaxy-Tab-Active2-SM-T395](https://github.com/ttabouch12/postmarketOS-Galaxy-Tab-Active2-SM-T395)) â†’
`/data/extlinux/extlinux.conf` â†’ Linux `Image` with an **embedded initramfs** â†’ loop-mounts
`/data/gta2srv/cheip/rootfs.img` as `/`.

Android's partitions are not touched. The initramfs has two safety nets:

- **Trial boot**: if `/data/extlinux/trial` exists, the initramfs restores `extlinux.conf.good` *before* booting, so any crash or hang returns to the known-good kernel on the next boot.
- **Boot counter**: `/data/gta2srv/ml/tries` counts boots; after 2 failed boots it disarms extlinux and the next boot goes to TWRP. A boot marks itself good after 60 s.

## Install (easy)

Requirements: TWRP on the tablet, the U-Boot chain from the postmarketOS repo above, a PC with `adb`, ~6 GB free in `/data`.

1. Download the release files (`cheip-gta2.tar.zst` + `.sha256`) from the [Releases](../../releases) page.
2. Boot the tablet into TWRP and connect USB.
3. Run the installer:
   - Windows: `powershell -ExecutionPolicy Bypass -File install\install.ps1 cheip-gta2.tar.zst`
   - Linux:   `bash install/install.sh cheip-gta2.tar.zst`
4. `adb reboot`. The first boot is a **trial**; if it works, run the installer again with `--make-default` (or `make-default.ps1`).

Default user `cheip`, password **147147** â€” change it (`passwd`) after the first boot.

Android (Waydroid) images are downloaded the first time you open an Android app or the Store (~1 GB, Wi-Fi needed).

## Build from source

On a Debian/Ubuntu x86_64 machine (we used a Proxmox LXC, 8 cores / 14 GB RAM):

```sh
# kernel
git clone --depth 1 --branch v6.18.67 https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
cd linux && git am ../kernel/patches/*.patch
cp ../kernel/*.dts arch/arm64/boot/dts/exynos/   # board files are also in the patches
# see build/build.sh: defconfig + merge_config of kernel/config/*.config,
# CONFIG_INITRAMFS_SOURCE=initramfs/initramfs.list, make Image.gz modules dtbs

# Cheip OS shell (Skia GL renderer, aarch64 musl)
git clone https://github.com/cheipstudio-cmyk/cheip-os && cd cheip-os
git checkout $(cat ../cheip-os/BASE) && git am ../cheip-os/patches/*.patch
# build/x6.sh: cross-build with the Alpine sysroot (needs the c++/freetype header binds shown there)

# image: pmbootstrap (postmarketOS edge, device samsung-gtactive2lte, UI cheip),
# then build/post-process steps: see build/ and overlay/
```

## Android apps (Waydroid) â€” what we learned

Android 13 (LineageOS 20 Waydroid image, MAINLINE vendor) runs on the Mali GPU. Getting it fast and stable took these fixes; they matter for **any** mainline device:

1. **Kernel**: Android's `netd` needs policy routing and ~40 netfilter matches (`CONFIG_IP_MULTIPLE_TABLES`, `CONFIG_NETFILTER_XT_MATCH_OWNER/QUOTA2/BPF/...`, `CONFIG_NETFILTER_XT_TARGET_CHECKSUM`) â€” without them apps have no internet. All are in `kernel/config/cheip.config`.
2. **cgroup v2 must be mounted** (it was silently missing): LXC fails, and the shell's `cpu.uclamp.min` never applied. `overlay/etc/init.d/gta2-cgroupfix`.
3. **Compositor buffer formats**: the shell's Wayland compositor offered only 4 RGB dma-buf formats. A YUV video buffer was a fatal `zwp_linux_buffer_params.invalid_format` protocol error â†’ Waydroid's composer aborted â†’ SurfaceFlinger and **every app** died. Fixed in the Cheip OS patches (all formats Android uses are accepted).
4. **GPU, not SwiftShader**: `ro.hardware.gralloc=gbm`, `ro.hardware.egl=mesa`, `gralloc.gbm.device=/dev/dri/renderD128` (panfrost's render node, not the display node).
5. **Don't tune for 1 GB on a 2.8 GB device**: no `renice +8` of the container, no freeze 8 s after leaving Android, no paging Android out to zram, larger heaps (`dalvik.vm.heapgrowthlimit=256m`, `heapsize=512m`). Keep `ro.config.low_ram=true` (it disables freeform windows and their caption bars).
6. **Compile apps ahead of time**: `cmd package compile -m speed -f <pkg>` (apps installed as `verify` run interpreted).
7. **Android ready at boot** (`overlay/etc/local.d/95-gta2-android-warm.start`): the first app opens in seconds instead of a 30â€“40 s cold start.
8. **Keep free space**: a full rootfs (`ENOSPC`) makes `system_server` die in a loop.

Tried and rejected: **Android 11** (LineageOS 18.1 image) boots in 30 s and uses ~300 MB less RAM, but its `system_server` blocks forever waiting for the default display (`DisplayManagerService.onBootPhase`) â€” its older composer does not get a display from the Cheip compositor. Details in [docs/WAYDROID.md](docs/WAYDROID.md).

Video in Android apps is decoded in software (OMX.google.h264); Android's codec2 V4L2 path to the MFC is not wired up yet. For smooth YouTube use **Cheip Tube** (below) which uses the hardware decoder.

## Cheip Tube

`overlay/usr/local/bin/cheip-tube`: a native, touch-friendly YouTube client (GTK4). Search and trending through `yt-dlp`, playback in `mpv` with the **MFC hardware decoder** (`--hwdec=v4l2m2m-copy`, H.264 up to 720p). No Google account, no Google services.

## Sound â€” current state

- `sound/soc/codecs/cod3026x.c`: new codec driver (playback). Speaker = left channel, earpiece = right channel (the earpiece is used as a second speaker), headphones = stereo.
- `sound/soc/samsung/exynos7870-audmixer.c`: new driver for the s1402x audio mixer (register sequence from Samsung's driver).
- DT: I2S0 (`samsung,exynos7-i2s`), PL330 ADMA, mixer, codec on hsi2c0 @0x04, `simple-audio-card`.
- **Blocker**: any access to the ADMA (0x14890000) hangs the bus, although its clock gates are open and `DISPAUD_CFG` (0x148f1000) shows no block in reset. Under investigation (see [docs/SOUND.md](docs/SOUND.md)). The audio modules are blacklisted (`/etc/modprobe.d/gta2-audio-blacklist.conf`) so the system always boots.

## Porting to another Exynos 7870 device

See [docs/PORTING.md](docs/PORTING.md). Most of the SoC work (clocks, cpufreq, TMU, DRM, MFC, panfrost DVFS, audio mixer) is generic Exynos 7870; the board-specific parts are the panel, touchscreen, PMIC/charger, sensors and the device tree.

## Credits

- Cheip OS: [cheipstudio-cmyk/cheip-os](https://github.com/cheipstudio-cmyk/cheip-os)
- postmarketOS, Waydroid, Mesa/panfrost, the mainline Exynos 7870 work upstream
- Port and drivers: ttabouch12, with Claude (Anthropic) doing much of the engineering
