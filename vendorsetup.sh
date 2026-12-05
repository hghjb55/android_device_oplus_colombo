#!/bin/bash
COLOMBO_TREE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
SRC="$COLOMBO_TREE/root/recovery"
DST="$COLOMBO_TREE/recovery/root"

# TWRP 只把 device/<vendor>/<device>/recovery/root 下的东西拷进 ramdisk。
# root/recovery/init.rc 是原厂 recovery 的 init.rc，带过去会顶掉 TWRP 自己的，
# 所以拷完必须删掉。
if [ -d "$SRC" ]; then
    rm -rf "$DST"
    mkdir -p "$DST"
    cp -a "$SRC/." "$DST/"
    rm -f "$DST/init.rc"
fi
