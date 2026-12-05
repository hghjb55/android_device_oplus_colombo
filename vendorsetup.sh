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

# 2) OTG 挂载点，TWRP 里写死的是 /usb-otg
sed -i 's#/usb_otg#/usb-otg#g' "$COLOMBO_TREE/recovery.fstab"

# 3) import 路径 + ffs.mtp + UDC
IR="$DST/init.recovery.qcom.rc"
if [ -f "$IR" ]; then
    sed -i 's#import /vendor/etc/init/hw/init.qcom.usb.rc#import /init.qcom.usb.rc#' "$IR"
    grep -q colombo-mtp-fix "$IR" || cat >> "$IR" <<'EOF'

# colombo-mtp-fix
on early-init
    setprop vendor.usb.use_ffs_mtp 1
on property:sys.usb.config=mtp,adb && property:sys.usb.configfs=1
    write /config/usb_gadget/g1/configs/b.1/strings/0x409/configuration "mtp_adb"
    write /config/usb_gadget/g1/UDC ${sys.usb.controller}
EOF
fi
