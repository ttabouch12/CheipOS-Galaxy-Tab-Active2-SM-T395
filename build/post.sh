#!/bin/bash
# Post-process the pmbootstrap rootfs into /gta2srv/cheip/ payload
set -e
export PATH=$HOME/bin:/usr/sbin:/sbin:$PATH
G=~/gta2; W=~/.local/var/pmbootstrap
SRC=$(ls $W/chroot_native/home/pmos/rootfs/samsung-gtactive2lte-root.img)
OUT=$G/payload/gta2srv/cheip; rm -rf $G/payload; mkdir -p $OUT
cp --sparse=always $SRC $OUT/rootfs.img
# room to grow: 6 GiB file (sparse on the server, ext4 grows into it)
truncate -s 6G $OUT/rootfs.img; e2fsck -fy $OUT/rootfs.img >/dev/null || true; resize2fs $OUT/rootfs.img >/dev/null
M=/tmp/cheipmnt; sudo mkdir -p $M; sudo mount -o loop $OUT/rootfs.img $M
trap 'sudo umount $M 2>/dev/null || true' EXIT

# root is loop-mounted by the initramfs: no pmOS boot/root partitions
echo "# root is /data/gta2srv/cheip/rootfs.img, loop-mounted by the initramfs" | sudo tee $M/etc/fstab >/dev/null

sudo mkdir -p $M/etc/local.d $M/var/lib/cheip $M/etc/sysctl.d
# GPU UI + apps' GPU buffers as textures (session falls back by itself)
sudo tee $M/var/lib/cheip/shell.env >/dev/null <<'EOF'
# Galaxy Tab Active2: exynos DRM (DECON+DSIM, S6D7AA0) + panfrost (Mali-T830)
CHEIP_RENDERER=gpu
export CHEIP_RENDERER
# MFC (V4L2) frames go to the GPU as dma-bufs; CHEIP_HWVIDEO=0 turns it off
CHEIP_HWVIDEO=1
export CHEIP_HWVIDEO
EOF

sudo tee $M/etc/sysctl.d/90-gta2.conf >/dev/null <<'EOF'
# zram is the only swap: swap early and in single pages
vm.swappiness=100
vm.page-cluster=0
vm.vfs_cache_pressure=80
vm.dirty_background_ratio=5
vm.dirty_ratio=20
vm.dirty_writeback_centisecs=1500
kernel.sched_autogroup_enabled=1
EOF

sudo tee $M/etc/local.d/10-gta2-tune.start >/dev/null <<'EOF'
#!/bin/sh
# zram swap (lz4, half of RAM)
if [ -e /sys/block/zram0 ] && ! grep -q zram0 /proc/swaps; then
  echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null || true
  echo 1536M > /sys/block/zram0/disksize && mkswap /dev/zram0 >/dev/null && swapon -p 100 /dev/zram0
fi
# schedutil everywhere; eMMC: no I/O scheduler, small read-ahead
for p in /sys/devices/system/cpu/cpufreq/policy*; do echo schedutil > $p/scaling_governor 2>/dev/null; done
for q in /sys/block/mmcblk*/queue; do echo none > $q/scheduler 2>/dev/null; echo 128 > $q/read_ahead_kb 2>/dev/null; done
# MGLRU on, thrashing protection 1 s
echo y > /sys/kernel/mm/lru_gen/enabled 2>/dev/null; echo 1000 > /sys/kernel/mm/lru_gen/min_ttl_ms 2>/dev/null
exit 0
EOF

sudo tee $M/etc/local.d/20-gta2-firmware.start >/dev/null <<'EOF'
#!/bin/sh
# First boot: take the board-specific blobs from the stock system partition
# (read-only mount), as the ztOS firmware notes describe
F=/lib/firmware
B=$F/ath10k/QCA9377/hw1.0/board.bin
need=0; [ -e $B ] || need=1; ls $F/s5p-mfc-v10.fw >/dev/null 2>&1 || need=1
[ $need = 0 ] && exit 0
S=/run/stock; mkdir -p $S
for p in /dev/disk/by-partlabel/SYSTEM /dev/disk/by-partlabel/system /dev/disk/by-partlabel/VENDOR /dev/disk/by-partlabel/vendor; do
  [ -b "$p" ] && mount -o ro "$p" $S 2>/dev/null && break
done
if mountpoint -q $S; then
  w=$(find $S -maxdepth 6 -name bdwlan30.bin 2>/dev/null | head -1)
  [ -n "$w" ] && [ ! -e $B ] && mkdir -p ${B%/*} && cp "$w" $B && logger "gta2: wifi board data from $w"
  m=$(find $S -maxdepth 6 \( -iname 'mfc_fw*.bin' -o -iname 's5p-mfc*.fw' \) 2>/dev/null | head -1)
  [ -n "$m" ] && [ ! -e $F/s5p-mfc-v10.fw ] && cp "$m" $F/s5p-mfc-v10.fw && logger "gta2: MFC firmware from $m"
  umount $S
fi
# WiFi probed before the rootfs had its board file: probe it again
for d in /sys/bus/sdio/devices/*; do
  [ "$(cat $d/vendor 2>/dev/null)" = 0x0271 ] || continue
  n=${d##*/}; D=/sys/bus/sdio/drivers/ath10k_sdio
  [ -e $D/$n ] && echo $n > $D/unbind 2>/dev/null; echo $n > $D/bind 2>/dev/null
done
exit 0
EOF

sudo tee $M/etc/local.d/90-gta2-bootok.start >/dev/null <<'EOF'
#!/bin/sh
# Failsafe: the initramfs counts boots in /userdata/gta2srv/ml/tries and
# goes to TWRP after 2 failed ones. Mark this boot good only after 60 s up.
( sleep 60; [ -d /userdata/gta2srv/ml ] && echo 0 > /userdata/gta2srv/ml/tries && sync ) &
exit 0
EOF
sudo chmod 755 $M/etc/local.d/*.start
sudo rm -f $M/etc/runlevels/default/cheip-firmware
sudo ln -sf /etc/init.d/local $M/etc/runlevels/default/local 2>/dev/null || true
sudo ln -sf /etc/init.d/sysctl $M/etc/runlevels/boot/sysctl 2>/dev/null || true
echo "-- runlevels:"; ls $M/etc/runlevels/default | tr '\n' ' '; echo
echo "-- shell: $(ls -l $M/usr/bin/cheip-shell | cut -c1-80)"
echo "-- modules: $(ls $M/lib/modules)"
sudo umount $M; trap - EXIT
e2fsck -fy $OUT/rootfs.img >/dev/null || true

# boot files + extlinux snippet (trial label first, safe5g as fallback)
cp $G/out/arch/arm64/boot/Image.gz $OUT/Image.gz
gunzip -c $OUT/Image.gz > $OUT/Image
cp $G/out/arch/arm64/boot/dts/exynos/exynos7870-gtactive2lte-safe5g-mfc.dtb $G/out/arch/arm64/boot/dts/exynos/exynos7870-gtactive2lte-safe5g.dtb $OUT/
cat > $G/payload/extlinux.cheip.conf <<'EOF'
default cheip
timeout 1
label cheip
  menu label Cheip OS (mainline 6.18.67, MFC)
  linux /gta2srv/cheip/Image
  fdt /gta2srv/cheip/exynos7870-gtactive2lte-safe5g-mfc.dtb
  append gta2.sys=cheip console=tty0 loglevel=4 panic=10 clk_ignore_unused pd_ignore_unused s3c2410_wdt.tmr_atboot=0 quiet
label cheip-nomfc
  menu label Cheip OS (no MFC)
  linux /gta2srv/cheip/Image
  fdt /gta2srv/cheip/exynos7870-gtactive2lte-safe5g.dtb
  append gta2.sys=cheip console=tty0 loglevel=4 panic=10 clk_ignore_unused pd_ignore_unused s3c2410_wdt.tmr_atboot=0 quiet
EOF
ls -ls $OUT; du -sh --apparent-size $OUT/rootfs.img; du -sh $OUT/rootfs.img
echo POST_DONE
