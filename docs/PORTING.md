# Porting this work to other Exynos 7870 / 7880 / 7885 devices

Candidates: Galaxy A3/A5/A7 (2017), J5/J7 (2017), J7 Prime/Pro, J7 Max, On7 2016, Galaxy Tab A 10.1 (2016, SM-T585), J2 Core is 7570 (different, but similar blocks).

## Reusable as-is (SoC level)
| Area | Where |
|---|---|
| Clocks, pinctrl, cpufreq + boost OPPs, TMU | kernel patches touching `drivers/clk/samsung`, `exynos7870.dtsi`, `drivers/thermal` |
| Display pipeline (DECON + DSIM) | exynosdrm patches |
| GPU (Mali-T830 panfrost + DVFS) | panfrost/DT patches |
| Hardware video (MFC v10) | s5p-mfc patches, firmware `s5p-mfc-v10.fw` |
| Audio mixer driver | `exynos7870-audmixer.c` (same mixer on all 7870 phones) |
| Initramfs with loop rootfs + trial boot | `initramfs/` |
| Cheip OS patches (dmabuf formats, Waydroid fixes, big-RAM behaviour) | `cheip-os/patches/` — device independent |
| Waydroid fixes | `docs/WAYDROID.md`, kernel netfilter config |

## Board specific (redo per device)
- Device tree: copy `exynos7870-gtactive2lte.dts`, change panel, touch, PMIC/charger, sensors, Wi-Fi.
- Panel driver (this tablet: S6D7AA0), touchscreen (STM FTS8), charger/fuel gauge (SM5705), sensors.
- Wi-Fi: many 7870 phones use Broadcom (brcmfmac) instead of QCA9377.
- Bootloader: these devices need the same U-Boot chain (S-Boot → U-Boot → extlinux) or an Android boot.img with the kernel+initramfs.

## Steps
1. Get U-Boot running for your board (see the postmarketOS port of this tablet).
2. Build this kernel with your board DTS; start with display + USB networking.
3. Build the rootfs with pmbootstrap (`samsung-<codename>` device package, UI `cheip`), apply `overlay/`, drop the gta2-only files (`gta2-chargelimit` needs a `charge_behaviour` sysfs).
4. Use the trial boot mechanism so a broken kernel never bricks the device.
