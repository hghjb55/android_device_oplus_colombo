#!/system/bin/sh
# TWRP 每次亮屏后补一次触摸复位：关屏会让触摸 IC 再次深睡，且内核不会发唤醒通知。
TP=/sys/bus/spi/drivers/ilitek,ili7807s
if [ -e $TP/unbind ]; then
  echo spi0.1 > $TP/unbind 2>/dev/null
  sleep 1
  echo spi0.1 > $TP/bind 2>/dev/null
  echo "tp rebind (unblank)" >> /tmp/colombo-tp.log
fi
exit 0
