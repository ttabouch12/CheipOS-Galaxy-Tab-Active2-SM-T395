set -e
cd ~/gta2/linux; O=~/gta2/out; mkdir -p $O
M=~/ta2/ubuntu/server-mini/mainline
k(){ make O=$O ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j8 "$@"; }
k defconfig
for a in $(grep -oE "^CONFIG_ARCH_[A-Z0-9_]+=y" $O/.config | cut -d= -f1 | sed 's/CONFIG_//'); do case $a in ARCH_EXYNOS|ARCH_MMAP_RND*|ARCH_HAS*|ARCH_SUPPORTS*|ARCH_WANT*|ARCH_USE*|ARCH_INLINE*|ARCH_KEEP*|ARCH_PROC*|ARCH_SPARSEMEM*|ARCH_SELECT*|ARCH_HIBER*|ARCH_FORCE*|ARCH_BINFMT*|ARCH_SUSPEND*|ARCH_CORRECT*|ARCH_STACKWALK|ARCH_ENABLE*|ARCH_FLATMEM*|ARCH_DMA*|ARCH_NR*|ARCH_HAVE*) ;; *) ./scripts/config --file $O/.config -d $a;; esac; done
for s in DRM_NOUVEAU DRM_AMDGPU DRM_RADEON DRM_I915 DRM_MSM DRM_TEGRA INFINIBAND CAN WLAN_VENDOR_INTEL WLAN_VENDOR_REALTEK WLAN_VENDOR_MARVELL WLAN_VENDOR_MEDIATEK WLAN_VENDOR_TI NET_VENDOR_INTEL NET_VENDOR_MELLANOX NET_VENDOR_REALTEK STAGING; do ./scripts/config --file $O/.config -d $s; done
./scripts/kconfig/merge_config.sh -m -O $O $O/.config $M/gta2.config $M/r7.config $M/usb-host.config ~/ta2/ztos/kernel/ztos.config ~/gta2/cfg/cheip.config
./scripts/config --file $O/.config --set-str INITRAMFS_SOURCE /home/dev/gta2/initramfs/initramfs.list
k olddefconfig
for c in DRM_EXYNOS DRM_PANEL_SAMSUNG_S6D7AA0 DRM_PANFROST ATH10K_SDIO TOUCHSCREEN_STM_FTS8 CHARGER_SM5705 BATTERY_SM5705 MFD_SM5705 CPUFREQ_DT VIDEO_SAMSUNG_S5P_MFC ANDROID_BINDERFS PSI PREEMPT LRU_GEN ZRAM SND_SOC TYPEC; do grep -qE "^CONFIG_$c=(y|m)" $O/.config || echo "CFG $c MISSING"; done
k Image.gz modules exynos/exynos7870-gtactive2lte.dtb exynos/exynos7870-gtactive2lte-safe5g.dtb exynos/exynos7870-gtactive2lte-safe5g-mfc.dtb exynos/exynos7870-gtactive2lte-safe3g.dtb
ls -l $O/arch/arm64/boot/Image.gz $O/arch/arm64/boot/dts/exynos/exynos7870-gtactive2lte*.dtb
