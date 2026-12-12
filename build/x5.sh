set -e
export PATH=/home/dev/gta2/skiawrap:$HOME/.cargo/bin:$HOME/bin:/usr/bin:/bin:/usr/sbin:/sbin
cd ~/gta2/cheip-os
CHEIP_ARCH=aarch64 CHEIP_FEATURES=device-skia sh scripts/cross-shell.sh /home/dev/gta2/sysroot-a64 /home/dev/gta2/cheip-shell-skia-aarch64 strip
ls -l /home/dev/gta2/cheip-shell-skia-aarch64
