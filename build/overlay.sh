#!/bin/bash
# Bake the Galaxy Tab Active2 fixes into the clean Cheip OS rootfs (after post.sh)
set -e
export PATH=$HOME/bin:/usr/sbin:/sbin:$PATH
G=~/gta2; P=$G/payload; IMG=$P/gta2srv/cheip/rootfs.img
M=/tmp/cheipov; sudo mkdir -p $M; sudo mount -o loop $IMG $M
trap 'sudo umount $M 2>/dev/null || true' EXIT
T=$(mktemp -d); tar -xzf $G/overlay.tgz -C $T; tar -xzf $G/fw.tgz -C $T
O=$T/overlay
# files
for d in etc/local.d etc/init.d etc/modprobe.d etc/plymouth usr/local/bin usr/share/applications usr/share/icons usr/libexec/cheip etc/conf.d etc/docker etc/flatpak; do
  sudo mkdir -p $M/$d; sudo cp -a $O/$d/. $M/$d/
done
sudo mkdir -p $M/usr/share/plymouth/themes; sudo cp -a $O/usr/share/plymouth/themes/cheip-r180 $M/usr/share/plymouth/themes/
sudo rm -f $M/etc/modprobe.d/gta2-audio-blacklist.conf $M/etc/modprobe.d/gta2-audio-test.conf
[ -L $M/var/lib/flatpak ] || { sudo rm -rf $M/var/lib/flatpak; sudo ln -s /userdata/gta2srv/flatpak $M/var/lib/flatpak; }
sudo mkdir -p $M/etc/cheip $M/var/lib/cheip; sudo touch $M/etc/cheip/cpu-policy-gta2 $M/var/lib/cheip/android-warm
sudo cp $O/var/lib/cheip/shell.env.example $M/var/lib/cheip/shell.env
sudo sed -i '/^CHEIP_WL_DEBUG/d' $M/var/lib/cheip/shell.env
# firmware
sudo mkdir -p $M/lib/firmware/ath10k/QCA9377/hw1.0
sudo cp $T/fw/s5p-mfc-v10.fw $M/lib/firmware/
sudo cp $T/fw/ath10k/QCA9377/hw1.0/* $M/lib/firmware/ath10k/QCA9377/hw1.0/
# services (OpenRC runlevels as symlinks: no aarch64 chroot needed)
ln_rl() { sudo mkdir -p $M/etc/runlevels/$1; sudo ln -sf /etc/init.d/$2 $M/etc/runlevels/$1/$2; }
ln_rl sysinit gta2-splash; ln_rl default docker; ln_rl default apk-polkit-server; ln_rl boot gta2-cgroupfix; ln_rl default gta2-chargelimit
sudo chmod 755 $M/etc/init.d/gta2-* $M/etc/local.d/*.start $M/usr/local/bin/*
# cgroups v2 (uclamp for the shell, Waydroid's LXC)
grep -q '^rc_cgroup_mode="unified"' $M/etc/rc.conf || echo 'rc_cgroup_mode="unified"' | sudo tee -a $M/etc/rc.conf >/dev/null
grep -q '^rc_controller_cgroups="YES"' $M/etc/rc.conf || echo 'rc_controller_cgroups="YES"' | sudo tee -a $M/etc/rc.conf >/dev/null
# boot splash + quiet console in the extlinux entry
sudo sed -i 's/ quiet$/ quiet splash loglevel=3 vt.global_cursor_default=0/' $P/extlinux.cheip.conf || true
grep -q splash $P/extlinux.cheip.conf || sudo sed -i '/append/ s/$/ splash loglevel=3 vt.global_cursor_default=0/' $P/extlinux.cheip.conf
echo "overlay applied:"; ls $M/etc/local.d $M/etc/init.d | grep gta2; grep append $P/extlinux.cheip.conf
rm -rf $T
