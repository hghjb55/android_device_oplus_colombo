#!/system/bin/sh
LOG=/tmp/colombo-mtp.log
TLOG=/tmp/colombo-tp.log
G=/config/usb_gadget/g1
TP=/sys/bus/spi/drivers/ilitek,ili7807s

echo "watchdog up $(getprop sys.usb.config)" > $LOG

# 触摸坐标默认校准：sx sy ox oy（运行时可直接改这个文件，立即生效）

# 触摸唤醒：内核只在关屏方向发 DRM 通知（MODE_SLEEP flag = 1），TWRP 接管屏幕
# 那次会把触摸 IC 送进深睡且不再唤醒；唯一可靠的手段是让 SPI 驱动重新 probe
# 一次（probe 会复位 IC 并重新申请中断）。
(
  n=0
  while [ $n -lt 90 ]; do
    sleep 1
    n=$((n + 1))
    if dmesg | grep -q "MODE_SLEEP flag = 1" || [ $n -ge 25 ]; then
      sleep 2
      echo spi0.1 > $TP/unbind 2>/dev/null
      sleep 1
      echo spi0.1 > $TP/bind 2>/dev/null
      echo "tp rebind @${n}s" >> $TLOG
      break
    fi
  done
) >/dev/null 2>&1 &

(
  CTRL=$(getprop sys.usb.controller)
  [ -n "$CTRL" ] || CTRL=4e00000.dwc3
  i=0
  while true; do
    cfg=$(getprop sys.usb.config)
    case "$cfg" in
      mtp,adb|mtp)
        if [ -e /dev/usb-ffs/mtp/ep1 ] && [ -e /dev/usb-ffs/adb/ep1 ] && [ -L $G/configs/b.1/f1 ]; then
          cur=$(cat $G/UDC 2>/dev/null)
          if [ "$cur" != "$CTRL" ]; then
            echo 0x22D9 > $G/idVendor 2>/dev/null
            echo 0x2765 > $G/idProduct 2>/dev/null
            echo mtp_adb > $G/configs/b.1/strings/0x409/configuration 2>/dev/null
            echo "$CTRL" > $G/UDC 2>>$LOG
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
