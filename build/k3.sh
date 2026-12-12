set -e
bash ~/gta2/build.sh
grep -E 'CONFIG_(DRM_EXYNOS|DRM_SAMSUNG_DSIM|DRM_PANEL_SAMSUNG_S6D7AA0|DRM_PANFROST|BT_HCIUART|BT_QCA)=' ~/gta2/out/.config
G=~/gta2; O=$G/out; rm -rf /tmp/mods; make -C $G/linux O=$O ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- INSTALL_MOD_PATH=/tmp/mods INSTALL_MOD_STRIP=1 modules_install >/dev/null
rm -f /tmp/mods/lib/modules/*/build /tmp/mods/lib/modules/*/source
mkdir -p $G/upd; gunzip -c $O/arch/arm64/boot/Image.gz > $G/upd/Image
tar -C /tmp/mods/lib -czf $G/upd/modules.tgz modules
ls -l $G/upd; sha256sum $G/upd/*
