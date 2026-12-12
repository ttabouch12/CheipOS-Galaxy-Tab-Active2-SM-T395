#!/bin/bash
# install.sh - install Cheip OS on the Galaxy Tab Active2 (SM-T395) from TWRP, as a TRIAL boot.
# Usage: bash install.sh cheip-gta2.tar.zst [size_gb]     |  bash install.sh --make-default
# Needs: adb, tar with zstd, tablet in TWRP, U-Boot chain installed.
set -euo pipefail
A() { adb shell "$1" | tr -d '\r'; }
adb devices | grep -q 'recovery$' || { echo "No device in TWRP"; exit 1; }
[ "$(A '[ -f /data/extlinux/extlinux.conf ] && echo yes')" = yes ] || { echo "U-Boot chain not installed (see README)"; exit 1; }

if [ "${1:-}" = "--make-default" ]; then
  A 'cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf && cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf.good && rm -f /data/extlinux/trial && echo 0 > /data/gta2srv/ml/tries && sync'
  echo "Cheip OS is now the default boot."; exit 0
fi
P=${1:?payload .tar.zst}; SIZE=${2:-6}
[ "$(A '[ -f /data/extlinux/trial ] && echo yes')" = yes ] && { echo "A trial boot is already pending"; exit 1; }
[ -f "$P.sha256" ] && (cd "$(dirname "$P")" && sha256sum -c "$(basename "$P").sha256")
S=$(mktemp -d); trap 'rm -rf "$S"' EXIT
tar --zstd -xf "$P" -C "$S"
FREE=$(A "df -k /data | tail -1 | awk '{print \$4}'")
[ "$FREE" -gt $((SIZE*1024*1024+200000)) ] || { echo "Not enough space in /data for ${SIZE}G"; exit 1; }
A 'mkdir -p /data/gta2srv/cheip /data/gta2srv/ml'
for f in "$S"/gta2srv/cheip/*; do echo "push $(basename "$f")"; adb push "$f" /data/gta2srv/cheip/ >/dev/null; done
A "truncate -s ${SIZE}G /data/gta2srv/cheip/rootfs.img; e2fsck -fy /data/gta2srv/cheip/rootfs.img >/dev/null 2>&1; resize2fs /data/gta2srv/cheip/rootfs.img"
A 'cp /data/extlinux/extlinux.conf /data/extlinux/extlinux.conf.good'
adb push "$S/extlinux.cheip.conf" /data/extlinux/extlinux.conf.cheip >/dev/null
A 'cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf && touch /data/extlinux/trial && echo 0 > /data/gta2srv/ml/tries && sync'
echo "Armed as a one-time trial. Reboot: adb reboot   (user cheip / 147147)"
echo "If it works: boot TWRP again and run: bash install.sh --make-default"
