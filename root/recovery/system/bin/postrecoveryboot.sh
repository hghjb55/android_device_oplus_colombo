#!/system/bin/sh
LOG=/tmp/colombo-mtp.log
G=/config/usb_gadget/g1

echo "watchdog up $(getprop sys.usb.config)" > $LOG

(
  CTRL=$(getprop sys.usb.controller)
  [ -n "$CTRL" ] || CTRL=4e00000.dwc3
  i=0
  while true; do
    cfg=$(getprop sys.usb.config)
    case "$cfg" in
      mtp,adb|mtp)
        if [ -e /dev/usb-ffs/mtp/ep1 ] && [ -e /dev/usb-ffs/adb/ep1 ]; then
          cur=$(cat $G/UDC 2>/dev/null)
          if [ "$cur" != "$CTRL" ]; then
            echo 0x22D9 > $G/idVendor 2>/dev/null
            echo 0x2765 > $G/idProduct 2>/dev/null
            echo mtp_adb > $G/configs/b.1/strings/0x409/configuration 2>/dev/null
            ln -sf $G/functions/ffs.mtp $G/configs/b.1/f1 2>/dev/null
            ln -sf $G/functions/ffs.adb $G/configs/b.1/f2 2>/dev/null
            echo $CTRL > $G/UDC 2>/dev/null
            setprop sys.usb.state mtp,adb
            echo "$i cfg=$cfg old=[$cur] now=[$(cat $G/UDC 2>/dev/null)]" >> $LOG
          fi
        elif [ "$(getprop init.svc.adbd)" != "running" ]; then
          setprop ctl.start adbd
        fi
        ;;
    esac
    i=$((i + 1))
    sleep 1
  done
) >/dev/null 2>&1 &

exit 0
