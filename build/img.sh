#!/bin/bash
# Cheip OS image for Galaxy Tab Active2 (gtactive2lte): build + post-process
set -e
export PATH=$HOME/.cargo/bin:$HOME/bin:/usr/sbin:/sbin:$PATH
PA=~/.local/var/pmbootstrap/cache_git/pmaports
G=~/gta2; O=$G/out; DEV=$PA/device/testing

echo "== 1. kernel package (Image with embedded initramfs)"
T=$G/pkgstage/gta2; rm -rf $G/pkgstage; mkdir -p $T/dtb $T/modules
cp $O/arch/arm64/boot/Image.gz $T/; cp $O/arch/arm64/boot/dts/exynos/exynos7870-gtactive2lte*.dtb $T/dtb/; cp $O/.config $T/config
make -C $G/linux O=$O ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- INSTALL_MOD_PATH=$T/modules INSTALL_MOD_STRIP=1 modules_install >/dev/null
rm -f $T/modules/lib/modules/*/build $T/modules/lib/modules/*/source
tar -C $G/pkgstage -czf $DEV/linux-samsung-gtactive2lte/linux-gta2.tar.gz gta2
sed -i "s/^pkgrel=.*/pkgrel=$(date +%s)/" $DEV/linux-samsung-gtactive2lte/APKBUILD

echo "== 2. cheip packages, shell prebuilt by the host cross build"
BIN=$G/cheip-shell-aarch64-hw; [ -x $BIN ] || BIN=$G/cheip-shell-aarch64
echo "shell binary: $BIN"
cd $G/cheip-os && git archive --format=tar.gz --prefix=cheip-os-$(tr -d " \n" < RELEASE)/ -o $PA/cheip/cheip-shell/cheip-os-$(tr -d " \n" < RELEASE).tar.gz HEAD
VER=$(tr -d ' \n' < $G/cheip-os/RELEASE)
TB=$PA/cheip/cheip-shell/cheip-os-$VER.tar.gz
rm -rf /tmp/cheiptar && mkdir -p /tmp/cheiptar && cd /tmp/cheiptar
tar -xzf $TB
mkdir -p cheip-os-$VER/prebuilt && cp $BIN cheip-os-$VER/prebuilt/cheip-shell-aarch64; cp $G/cheip-gpuflip-aarch64 cheip-os-$VER/prebuilt/
tar -czf $TB cheip-os-$VER
sed -i 's/^makedepends="linux-firmware-qcom gcc musl-dev cargo /makedepends="linux-firmware-qcom gcc musl-dev /' $PA/cheip/cheip-shell/APKBUILD
pmbootstrap -y checksum linux-samsung-gtactive2lte device-samsung-gtactive2lte cheip-shell postmarketos-ui-cheip
pmbootstrap -y build --arch aarch64 --force linux-samsung-gtactive2lte cheip-shell postmarketos-ui-cheip

echo "== 3. rootfs"
pmbootstrap -y install --split --no-sparse --filesystem ext4 --password "${PASSWORD:-147147}" --add gst-plugins-good,v4l-utils,linux-firmware-ath10k,linux-firmware-qca,htop,mpv,yt-dlp,alsa-utils,docker,docker-openrc,docker-cli-compose,flatpak,gnome-software,gnome-software-plugin-flatpak,gnome-software-plugin-apk2,apk-polkit-rs,py3-gobject3,gtk4.0,distrobox
echo INSTALL_DONE
