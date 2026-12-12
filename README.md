# Cheip OS for the Samsung Galaxy Tab Active2 (SM-T395, Exynos 7870)

Mainline Linux 6.18 + [Cheip OS](https://github.com/cheipstudio-cmyk/cheip-os) (a Rust/Slint phone & tablet shell on postmarketOS edge) running natively on the **Samsung Galaxy Tab Active2 LTE (SM-T395, "gtactive2lte")**, with Android apps through Waydroid.

This repository holds everything needed to build and install it, and to reuse the work on other **Exynos 7870 / 7880 / 7885** devices (Galaxy A3/A5/A7 2017, J7 Pro/Prime, J5 2017, Tab A 10.1 2016, On7 2016, ...): kernel patches, device trees, drivers, the Cheip OS patches, the system overlay and the build scripts.

<p align="center"><img src="docs/screenshots/home.png" width="360" alt="Cheip OS home screen on the Galaxy Tab Active2"></p>

> Status: **daily-usable experimental port**. Display, GPU, touch, Wi-Fi, Bluetooth, battery/charging, sensors, USB-C, hardware video decoding, Android apps (Waydroid), Flathub apps and Docker work. Sound output is working in testing since kernel #12; the microphone, cameras and the cellular modem do not work yet (details below).

---

## Hardware status

| Part | Chip | Status | Notes |
|---|---|---|---|
| SoC / CPU | Exynos 7870, 8x Cortex-A53 | ✅ | cpufreq up to 1.794 GHz (boost OPPs), schedutil |
| Display | S6D7AA0 DSI panel, DECON + DSIM | ✅ | exynosdrm, 60 Hz, panel mounted 180° (rotated in the shell) |
| GPU | Mali-T830 MP1 | ✅ | panfrost + Mesa, GLES 3.1, DVFS; shell renders with Skia GL at 60 fps |
| Touchscreen | STM FTS8 | ✅ | new mainline driver (patch 0001) |
| Keys | Home / Back / Recents / Power / Vol | ✅ | hardware navigation mode in the shell (no gesture bar) |
| Wi-Fi | QCA9377 (ath10k SDIO) | ✅ | needs Samsung's calibrated `board.bin`; regdomain set at boot |
| Bluetooth | QCA9377 (hci_uart) | ✅ | |
| Battery / charger / fuel gauge | Silicon Mitus SM5705 | ✅ | new drivers; 80% charge-limit toggle in Settings |
| USB-C | S2MM005 CCIC | ✅ | device + host (OTG VBUS) |
| Torch | SM5705 flash LED | ✅ | new LED driver (movie mode) |
| Accelerometer / gyro | LSM6DS3 | ✅ | auto-rotation |
| Compass | AK09916 | ✅ | |
| Light sensor | AMS TMD3725 | ✅ | new IIO driver; adaptive brightness |
| Vibrator | GPIO | ✅ | |
| Thermal | Exynos 7870 TMU | ✅ | new minimal driver |
| Hardware video | MFC v10 (s5p-mfc) | ✅ | H.264/HEVC decode, 720p at ~246 fps, used by the Cheip player and mpv |
| Sound (output) | COD3026X codec + s1402x mixer + I2S0 + PL330 ADMA | 🧪 testing | new codec, mixer and reset drivers; sound card `GalaxyTabActive2`, playback runs with DMA. Speaker = left, earpiece = right (2 speakers), headphones stereo |
| Microphone | COD3026X ADC | 🚧 WIP | capture device exists and the codec ADC powers up; recorded data is still silent (mixer record route) |
| Modem | Samsung Shannon (SIPC5 over shared memory) | ❌ | no mainline driver; see [docs/MODEM.md](docs/MODEM.md) |
| Cameras | 4H5YC rear / 5E3 front (FIMC-IS) | ❌ | needs the Samsung ISP stack |
| GPS | | ❌ | |
| Deep sleep | | ❓ | not verified yet |
| Storage | 16 GB eMMC (14.7 GiB) | ✅ | the system lives in a file on USERDATA (11.1 GB); it is grown on first boot |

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

Samsung S-Boot → **U-Boot** (in the BOOT partition, from
[postmarketOS-Galaxy-Tab-Active2-SM-T395](https://github.com/ttabouch12/postmarketOS-Galaxy-Tab-Active2-SM-T395)) →
`/data/extlinux/extlinux.conf` → Linux `Image` with an **embedded initramfs** → loop-mounts
`/data/gta2srv/cheip/rootfs.img` as `/`.

Android's partitions are not touched. The initramfs has two safety nets:

- **Trial boot**: if `/data/extlinux/trial` exists, the initramfs restores `extlinux.conf.good` *before* booting, so any crash or hang returns to the known-good kernel on the next boot.
- **Boot counter**: `/data/gta2srv/ml/tries` counts boots; after 2 failed boots it disarms extlinux and the next boot goes to TWRP. A boot marks itself good after 60 s.

## Apps

| Source | How | Notes |
|---|---|---|
| Cheip Store | built in | curated, touch-friendly GTK apps from Alpine/postmarketOS |
| **Flathub** | *Flathub* icon (GNOME Software + Flatpak) | thousands of Linux apps; installed Flatpak apps get their own icon on the home screen |
| **postmarketOS / Alpine** | same *Flathub* app (GNOME Software apk plugin) | every package of postmarketOS edge, with a GUI |
| **Ubuntu / Debian / Arch apps** | `distrobox create -i ubuntu:24.04` | runs other distributions' apps in containers (uses Docker) |
| **Android** | Waydroid (Android 13) with F-Droid and Aurora Store | GPU accelerated; see [docs/WAYDROID.md](docs/WAYDROID.md) |
| **Docker** | *Docker* icon opens Portainer (web UI) at `http://127.0.0.1:9000` | data in `/userdata/gta2srv/docker` |
| YouTube | *Cheip Tube* | hardware decoding through the MFC |

Other stores that were checked: the **Ubuntu Touch OpenStore** needs Lomiri and Ubuntu Touch's click runtime, and the **Sailfish** store needs Sailfish's closed Silica UI, so neither runs on this base; **Snap** needs systemd. Their apps that exist as Flatpaks or Alpine packages are available through the two stores above, and Debian/Ubuntu apps through Distrobox.

## Install (easy)

Three ways, all from the [Releases](../../releases) page:

### A. TWRP (recommended)
1. Copy `CheipOS-SM-T395-twrp.zip` to the tablet or an SD card.
2. In TWRP: *Install* → choose the zip → swipe.
   The zip installs U-Boot into the BOOT partition if it is not there yet, puts Cheip OS in `/data/gta2srv/cheip/` and arms a **trial boot**.
3. Reboot. If anything fails, the next boot returns to the previous system (or to TWRP).

Android's own data in `/data` is kept, but Android will no longer boot (BOOT now holds U-Boot). Keep TWRP to go back.

### B. Odin (clean install, erases /data)
1. Boot to Download mode (Vol Down + Home + Power), OEM unlock must be on.
2. Odin 3.13+: put `AP_CheipOS_SM-T395.tar.md5` in **AP**, untick *Auto Reboot*, *Start*.
   This flashes U-Boot to BOOT and a ready USERDATA image with Cheip OS. **All data on the tablet is erased.**
3. Hold Vol Down + Power to reboot.

### C. adb from TWRP (scripts in `install/`)
Requirements: TWRP, the U-Boot chain from the postmarketOS repo above, a PC with `adb`, ~6 GB free in `/data`.

1. Download `cheip-gta2.tar.zst` + `.sha256`.
2. Boot the tablet into TWRP and connect USB.
3. Run the installer:
   - Windows: `powershell -ExecutionPolicy Bypass -File install\install.ps1 cheip-gta2.tar.zst`
   - Linux:   `bash install/install.sh cheip-gta2.tar.zst`
4. `adb reboot`. The first boot is a **trial**; if it works, run the installer again with `--make-default` (or `make-default.ps1`).

Default user `cheip`, password **147147** — change it (`passwd`) after the first boot.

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

## Android apps (Waydroid) — what we learned

Android 13 (LineageOS 20 Waydroid image, MAINLINE vendor) runs on the Mali GPU. Getting it fast and stable took these fixes; they matter for **any** mainline device:

1. **Kernel**: Android's `netd` needs policy routing and ~40 netfilter matches (`CONFIG_IP_MULTIPLE_TABLES`, `CONFIG_NETFILTER_XT_MATCH_OWNER/QUOTA2/BPF/...`, `CONFIG_NETFILTER_XT_TARGET_CHECKSUM`) — without them apps have no internet. All are in `kernel/config/cheip.config`.
2. **cgroup v2 must be mounted** (it was silently missing): LXC fails, and the shell's `cpu.uclamp.min` never applied. `overlay/etc/init.d/gta2-cgroupfix`.
3. **Compositor buffer formats**: the shell's Wayland compositor offered only 4 RGB dma-buf formats. A YUV video buffer was a fatal `zwp_linux_buffer_params.invalid_format` protocol error → Waydroid's composer aborted → SurfaceFlinger and **every app** died. Fixed in the Cheip OS patches (all formats Android uses are accepted).
4. **GPU, not SwiftShader**: `ro.hardware.gralloc=gbm`, `ro.hardware.egl=mesa`, `gralloc.gbm.device=/dev/dri/renderD128` (panfrost's render node, not the display node).
5. **Don't tune for 1 GB on a 2.8 GB device**: no `renice +8` of the container, no freeze 8 s after leaving Android, no paging Android out to zram, larger heaps (`dalvik.vm.heapgrowthlimit=256m`, `heapsize=512m`). Keep `ro.config.low_ram=true` (it disables freeform windows and their caption bars).
6. **Compile apps ahead of time**: `cmd package compile -m speed -f <pkg>` (apps installed as `verify` run interpreted).
7. **Android ready at boot** (`overlay/etc/local.d/95-gta2-android-warm.start`): the first app opens in seconds instead of a 30–40 s cold start.
8. **Keep free space**: a full rootfs (`ENOSPC`) makes `system_server` die in a loop.

Tried and rejected: **Android 11** (LineageOS 18.1 image) boots in 30 s and uses ~300 MB less RAM, but its `system_server` blocks forever waiting for the default display (`DisplayManagerService.onBootPhase`) — its older composer does not get a display from the Cheip compositor. Details in [docs/WAYDROID.md](docs/WAYDROID.md).

Video in Android apps is decoded in software (OMX.google.h264); Android's codec2 V4L2 path to the MFC is not wired up yet. For smooth YouTube use **Cheip Tube** (below) which uses the hardware decoder.

## Cheip Tube

`overlay/usr/local/bin/cheip-tube`: a native, touch-friendly YouTube client (GTK4). Search and trending through `yt-dlp`, playback in `mpv` with the **MFC hardware decoder** (`--hwdec=v4l2m2m-copy`, H.264 up to 720p). No Google account, no Google services.

## Sound

- `sound/soc/codecs/cod3026x.c`: new codec driver (playback). Speaker = left channel, earpiece = right channel (the earpiece is used as a second speaker), headphones = stereo.
- `sound/soc/samsung/exynos7870-audmixer.c`: new driver for the s1402x audio mixer (register sequence from Samsung's driver).
- `drivers/reset/reset-exynos7870-dispaud.c`: new reset controller. **The audio DMA (PL330 at 0x14890000) does not answer the bus after power-up until it gets a reset pulse in `DISPAUD_CFG` (0x148f1000, bit 3).** Without it any access froze the tablet; with it the PL330 probes (`PL330 DMAC-341330`).
- DT: I2S0 (`samsung,exynos7-i2s`), PL330 ADMA, mixer, codec on hsi2c0 @0x04, `simple-audio-card`. Details in [docs/SOUND.md](docs/SOUND.md).

## What else was fixed along the way

- Boot splash (Plymouth, Cheip logo, rotated for the 180° panel) instead of scrolling kernel text
- CPU: schedutil `rate_limit_us` 4000 (was switching frequency ~1500 times/s), boost OPPs, cgroup v2 + uclamp for the shell
- D-Bus at 30% CPU from stacked `bluetoothctl` calls: timeout and a single refresh
- 80% / 100% charge limit in Settings (`charge_behaviour` inhibit/resume)
- Lock screen: 10 s screen-off timeout, fade on lock/unlock; Home animation from apps
- Recents really stops Android apps; freeform caption bars removed
- Wi-Fi regulatory domain at boot, Samsung `board.bin` for the QCA9377
- Bigger system: Android images and Docker data moved to `/userdata`; offline `e2fsck` + grow step in the initramfs

## Porting to another Exynos 7870 device

See [docs/PORTING.md](docs/PORTING.md). Most of the SoC work (clocks, cpufreq, TMU, DRM, MFC, panfrost DVFS, audio mixer) is generic Exynos 7870; the board-specific parts are the panel, touchscreen, PMIC/charger, sensors and the device tree.

## Credits

- Cheip OS: [cheipstudio-cmyk/cheip-os](https://github.com/cheipstudio-cmyk/cheip-os)
- postmarketOS, Waydroid, Mesa/panfrost, the mainline Exynos 7870 work upstream
- Port and drivers: ttabouch12, with Claude (Anthropic) doing much of the engineering
