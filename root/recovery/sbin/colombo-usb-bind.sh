#!/system/bin/sh
LOG=/tmp/usb-bind.log
UDC=/config/usb_gadget/g1/UDC

ctrl="$(getprop sys.usb.controller)"
[ -z "$ctrl" ] && ctrl=4e00000.dwc3

{
    echo "start ctrl=$ctrl config=$(getprop sys.usb.config)"
    i=0
    while [ $i -lt 20 ]; do
        i=$((i+1))
        sleep 1
        n=$(ls -l /proc/[0-9]*/fd 2>/dev/null | grep -c "usb-ffs")
        echo "$ctrl" > "$UDC"
        echo "try$i fds=$n udc=[$(cat "$UDC")]"
        if [ -n "$(cat "$UDC")" ]; then
            echo "BOUND at try$i"
            break
        fi
    done
} >> "$LOG" 2>&1
