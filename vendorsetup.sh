#!/bin/bash
COLOMBO_TREE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
SRC="$COLOMBO_TREE/root/recovery"
DST="$COLOMBO_TREE/recovery/root"

# 1) TWRP 只认 recovery/root。init.rc 不带过去，它是原厂 recovery 的 init.rc，
#    build 会在 rm init*.rc 之后才拷设备目录，带过去就会把 TWRP 的 init.rc 顶掉。
if [ -d "$SRC" ]; then
    rm -rf "$DST"; mkdir -p "$DST"
    cp -a "$SRC/." "$DST/"
    rm -f "$DST/init.rc"
fi
