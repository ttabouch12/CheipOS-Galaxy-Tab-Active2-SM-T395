# install.ps1 - install Cheip OS on the Galaxy Tab Active2 (SM-T395) from TWRP, as a TRIAL boot.
# Usage:  powershell -ExecutionPolicy Bypass -File install.ps1 cheip-gta2.tar.zst [-SizeGB 6] [-MakeDefault]
# Needs: adb in PATH, tablet in TWRP, U-Boot chain installed (/data/extlinux/extlinux.conf exists),
#        Windows 10 1803+ tar (bsdtar). If tar cannot read .zst, install zstd: winget install zstd
param([Parameter(Mandatory=$true)][string]$Payload, [int]$SizeGB = 6, [switch]$MakeDefault)
$ErrorActionPreference = 'Stop'
function A([string]$c) { (adb shell $c 2>&1 | Out-String).Trim() }

if (-not (adb devices | Select-String 'recovery$')) { throw "No device in TWRP (adb devices must say 'recovery')." }
if ((A '[ -f /data/extlinux/extlinux.conf ] && echo yes') -ne 'yes') { throw "No /data/extlinux/extlinux.conf: install the U-Boot chain first (see README)." }

if ($MakeDefault) {
  if ((A '[ -f /data/extlinux/extlinux.conf.cheip ] && echo yes') -ne 'yes') { throw "Cheip OS is not installed yet." }
  A 'cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf && cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf.good && rm -f /data/extlinux/trial && echo 0 > /data/gta2srv/ml/tries && sync' | Out-Null
  Write-Host "Cheip OS is now the default boot."; exit 0
}
if ((A '[ -f /data/extlinux/trial ] && echo yes') -eq 'yes') { throw "A trial boot is already pending (/data/extlinux/trial). Boot it once first." }

# checksum
$sumFile = "$Payload.sha256"
if (Test-Path $sumFile) {
  $want = ((Get-Content $sumFile) -split '\s+')[0].ToLower()
  $got = (Get-FileHash $Payload -Algorithm SHA256).Hash.ToLower()
  if ($want -ne $got) { throw "SHA256 mismatch: download again." }
  Write-Host "sha256 OK"
}

# extract
$S = Join-Path $env:TEMP "cheip-gta2"
if (Test-Path $S) { Remove-Item -Recurse -Force $S }
New-Item -ItemType Directory $S | Out-Null
tar -xf $Payload -C $S
if ($LASTEXITCODE -ne 0) {
  if (-not (Get-Command zstd -ErrorAction SilentlyContinue)) { throw "tar cannot read .zst here. Install zstd (winget install zstd) and run again." }
  zstd -d -c $Payload | tar -xf - -C $S
}
$C = Join-Path $S "gta2srv\cheip"
if (-not (Test-Path "$C\rootfs.img")) { throw "payload incomplete (no rootfs.img)" }

# space check (KB free in /data)
$need = [int64]$SizeGB * 1024 * 1024 + 200000
$free = [int64](A "df -k /data | tail -1 | awk '{print `$4}'")
if ($free -lt $need) { throw "Not enough space in /data: $([math]::Round($free/1MB,1)) GB free, need $SizeGB GB. Use -SizeGB 4 or free space." }

A 'mkdir -p /data/gta2srv/cheip /data/gta2srv/ml' | Out-Null
Get-ChildItem $C -File | ForEach-Object {
  Write-Host "push $($_.Name) ($([math]::Round($_.Length/1MB)) MB)"
  adb push $_.FullName "/data/gta2srv/cheip/$($_.Name)" | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "adb push failed for $($_.Name)" }
}
# grow the root filesystem
Write-Host "growing rootfs to $SizeGB GB"
A "truncate -s ${SizeGB}G /data/gta2srv/cheip/rootfs.img; e2fsck -fy /data/gta2srv/cheip/rootfs.img >/dev/null 2>&1; resize2fs /data/gta2srv/cheip/rootfs.img" | Write-Host

# arm a one-time trial: on the trial boot the initramfs restores extlinux.conf.good first,
# so if anything fails the next reboot returns to the system you had.
A 'cp /data/extlinux/extlinux.conf /data/extlinux/extlinux.conf.good' | Out-Null
adb push (Join-Path $S "extlinux.cheip.conf") /data/extlinux/extlinux.conf.cheip | Out-Null
A 'cp /data/extlinux/extlinux.conf.cheip /data/extlinux/extlinux.conf && touch /data/extlinux/trial && echo 0 > /data/gta2srv/ml/tries && sync' | Out-Null
Remove-Item -Recurse -Force $S
Write-Host ""
Write-Host "Cheip OS is armed as a one-time trial. Reboot now:  adb reboot"
Write-Host "User: cheip   Password: 147147  (change it with passwd)"
Write-Host "If it works, boot TWRP again and run:  install.ps1 $Payload -MakeDefault"
