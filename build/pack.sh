set -e
export PATH=/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
P=~/gta2/payload/gta2srv/cheip; M=/tmp/chk
sudo mount -o loop,ro $P/rootfs.img $M; ls $M/etc/local.d/; sudo umount $M
e2fsck -fy $P/rootfs.img >/dev/null 2>&1 || true
resize2fs -M $P/rootfs.img 2>&1 | tail -1
ls -l $P/rootfs.img
cd ~/gta2/payload && rm -f cheip-gta2.tar.zst
tar --sparse -cf - gta2srv extlinux.cheip.conf | zstd -T8 -10 -q -o cheip-gta2.tar.zst
ls -l cheip-gta2.tar.zst; sha256sum cheip-gta2.tar.zst | tee cheip-gta2.tar.zst.sha256
