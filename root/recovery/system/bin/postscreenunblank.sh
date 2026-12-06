#!/system/bin/sh
# 亮屏后补一次触摸复位：复位放后台跑，避免卡住 TWRP 的 GUI 线程导致黑屏。
TP=/sys/bus/spi/drivers/ilitek,ili7807s
if [ -e $TP/unbind ]; then
  (
    echo spi0.1 > $TP/unbind 2>/dev/null
    sleep 1
    echo spi0.1 > $TP/bind 2>/dev/null
    echo "tp rebind (unblank)" >> /tmp/colombo-tp.log
  ) >/dev/null 2>&1 &
fi
exit 0
