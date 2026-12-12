#!/bin/bash
# private mount namespace: host header paths that skia-bindings hardcodes -> Alpine sysroot
set -e
mount --bind /home/dev/gta2/sysroot-a64/usr/include/c++/15.2.0 /usr/include/c++/14
[ -d /usr/include/freetype2 ] || mkdir -p /usr/include/freetype2
mount --bind /home/dev/gta2/sysroot-a64/usr/include/freetype2 /usr/include/freetype2
exec su dev -c 'bash /home/dev/gta2/x5.sh'
