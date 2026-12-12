#!/bin/bash
set -e
cd ~/gta2 && bash img.sh && bash post.sh && bash overlay.sh && bash pack.sh
bash make-packages.sh
echo RELEASE_DONE
