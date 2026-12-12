#!/bin/bash
# Build the TWRP zip and the Odin AP package from ~/gta2/payload (after img.sh, post.sh, overlay.sh, pack.sh)
set -e
export PATH=/usr/sbin:/sbin:$PATH
G=~/gta2; P=$G/payload; C=$P/gta2srv/cheip; O=$G/release-pkg; T=$(mktemp -d)
VER=${VER:-$(date +%Y%m%d)}
rm -rf $O; mkdir -p $O
[ -f $G/boot-uboot.img ] || { echo "missing $G/boot-uboot.img (U-Boot BOOT image)"; exit 1; }

# ---------- TWRP flashable zip ----------
Z=$T/zip; mkdir -p $Z/META-INF/com/google/android $Z/cheip
cp $G/pkg/update-binary $Z/META-INF/com/google/android/update-binary
echo '#MAGISK' > $Z/META-INF/com/google/android/updater-script
cp $C/Image $C/exynos7870-gtactive2lte-safe5g-mfc.dtb $C/exynos7870-gtactive2lte-safe5g.dtb $Z/cheip/
cp $P/extlinux.cheip.conf $G/boot-uboot.img $Z/
pigz -6 -c $C/rootfs.img > $Z/cheip/rootfs.img.gz 2>/dev/null || gzip -6 -c $C/rootfs.img > $Z/cheip/rootfs.img.gz
(cd $Z && zip -q -0 -r $O/CheipOS-SM-T395-twrp-$VER.zip META-INF boot-uboot.img extlinux.cheip.conf cheip)

# ---------- Odin AP: BOOT (U-Boot) + USERDATA (ext4 with Cheip OS) ----------
U=$T/ud; mkdir -p $U/extlinux $U/gta2srv/cheip $U/gta2srv/ml
cp $C/Image $C/*.dtb $U/gta2srv/cheip/
cp --sparse=always $C/rootfs.img $U/gta2srv/cheip/rootfs.img
truncate -s 6G $U/gta2srv/cheip/rootfs.img; e2fsck -fy $U/gta2srv/cheip/rootfs.img >/dev/null 2>&1 || true
resize2fs $U/gta2srv/cheip/rootfs.img >/dev/null
cp $P/extlinux.cheip.conf $U/extlinux/extlinux.conf; cp $P/extlinux.cheip.conf $U/extlinux/extlinux.conf.good
cp $P/extlinux.cheip.conf $U/extlinux/extlinux.conf.cheip
echo 0 > $U/gta2srv/ml/tries
# USERDATA is 11384 MiB on SM-T395 (16 GB); the filesystem must not be bigger than the partition
UD_MB=${UD_MB:-11384}
truncate -s ${UD_MB}M $T/userdata.raw
mke2fs -q -t ext4 -O ^metadata_csum,^64bit -L data -d $U $T/userdata.raw
img2simg $T/userdata.raw $T/userdata.img; rm -f $T/userdata.raw
lz4 -q -B6 --content-size $T/userdata.img $T/userdata.img.lz4; rm -f $T/userdata.img
cp $G/boot-uboot.img $T/boot.img; lz4 -q -B6 --content-size $T/boot.img $T/boot.img.lz4; rm -f $T/boot.img
A=$O/AP_CheipOS_SM-T395-$VER.tar
tar -H ustar -C $T -cf $A boot.img.lz4 userdata.img.lz4
md5sum -t $A | sed 's|  .*/|  |' >> $A; mv $A $A.md5

# ---------- adb payload (install/install.ps1, install.sh) ----------
cp $P/cheip-gta2.tar.zst $O/cheip-gta2-$VER.tar.zst
(cd $O && sha256sum * > SHA256SUMS)
ls -l $O; rm -rf $T
