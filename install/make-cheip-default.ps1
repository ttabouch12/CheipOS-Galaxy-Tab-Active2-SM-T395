# make-cheip-default.ps1 - after a good Cheip OS trial: boot Cheip OS by default.
# Works from Cheip OS over USB SSH (ssh cheip@172.16.42.1) or from TWRP (adb).
$ErrorActionPreference = 'Stop'
$recovery = adb devices | Select-String 'recovery$'
if ($recovery) {
  adb shell 'cp /data/extlinux/extlinux.conf.good /data/extlinux/extlinux.conf.before-cheip && cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf.good && cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf && sync'
} else {
  ssh cheip@172.16.42.1 'doas sh -c "cp /userdata/extlinux/extlinux.conf.good /userdata/extlinux/extlinux.conf.before-cheip && cp /userdata/extlinux/extlinux.conf.cheip /userdata/extlinux/extlinux.conf.good && cp /userdata/extlinux/extlinux.conf.cheip /userdata/extlinux/extlinux.conf && sync"'
}
Write-Host "Cheip OS is now the default. The previous default is saved as extlinux.conf.before-cheip."
