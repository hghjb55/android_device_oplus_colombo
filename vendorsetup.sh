#!/bin/bash
COLOMBO_TREE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
SRC="$COLOMBO_TREE/root/recovery"
DST="$COLOMBO_TREE/recovery/root"
TOP="$COLOMBO_TREE/../../.."

# TWRP 只把 device/<vendor>/<device>/recovery/root 下的东西拷进 ramdisk。
# root/recovery/init.rc 是原厂 recovery 的 init.rc，带过去会顶掉 TWRP 自己的，
# 所以拷完必须删掉。
if [ -d "$SRC" ]; then
    rm -rf "$DST"
    mkdir -p "$DST"
    cp -a "$SRC/." "$DST/"
    rm -f "$DST/init.rc"
fi

# 触摸坐标校准：BoardConfig.mk 里的 COLOMBO_TOUCH_CAL = "sx sy ox oy"
# 编译期注入成 evdev 事件层的默认值；运行时 /tmp/touch.cal 可覆盖。
CAL="$(sed -n 's/^[[:space:]]*COLOMBO_TOUCH_CAL[[:space:]]*:=[[:space:]]*//p' "$COLOMBO_TREE/BoardConfig.mk" | head -1 | tr -d '\r')"
set -- $CAL
SX="${1:-1.0}"; SY="${2:-1.0}"; OX="${3:-0}"; OY="${4:-0}"
case "$SX$SY" in *[!0-9.]*) SX=1.0; SY=1.0;; esac
case "$OX$OY" in *[!0-9-]*) OX=0; OY=0;; esac
echo "colombo: touch cal = $SX $SY $OX $OY"

EV="$TOP/bootable/recovery/minuitwrp/events.cpp"
if [ -f "$EV" ] && ! grep -q "colombo: runtime touch calibration" "$EV"; then
python3 - "$EV" "$SX" "$SY" "$OX" "$OY" <<'PY'
import sys
p, sx, sy, ox, oy = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5]
s = open(p).read()
anchor = "    *y = (p->y - p->yi.minimum) * (fb_height - 1) / (p->yi.maximum - p->yi.minimum);\n"
if anchor not in s:
    sys.stderr.write("colombo: touch-cal anchor missing, skipped\n")
    sys.exit(1)
ins = anchor + """
    /* colombo: runtime touch calibration, /tmp/touch.cal overrides defaults */
    {
        static long tf_key = -1;
        static double tf_sx = %s, tf_sy = %s;
        static int tf_ox = %s, tf_oy = %s;
        struct stat tf_st;
        if (stat("/tmp/touch.cal", &tf_st) == 0) {
            long key = (long)tf_st.st_mtime * 100003 + (long)tf_st.st_size;
            if (key != tf_key) {
                tf_key = key;
                FILE *tf_f = fopen("/tmp/touch.cal", "r");
                if (tf_f) {
                    double kx = 1.0, ky = 1.0;
                    int kox = 0, koy = 0;
                    if (fscanf(tf_f, "%%lf %%lf %%d %%d", &kx, &ky, &kox, &koy) == 4) {
                        if (kx > 0.5 && kx < 1.5) tf_sx = kx;
                        if (ky > 0.5 && ky < 1.5) tf_sy = ky;
                        tf_ox = kox;
                        tf_oy = koy;
                    }
                    fclose(tf_f);
                }
            }
        }
        *x = (int)(*x * tf_sx) + tf_ox;
        *y = (int)(*y * tf_sy) + tf_oy;
    }
""" % (sx, sy, ox, oy)
open(p, "w").write(s.replace(anchor, ins, 1))
print("colombo: touch-cal patch applied")
PY
fi

# 关屏保护：TWRP 关屏会关掉 CRTC，内核随之把触摸 IC 送进深睡且永不再唤醒。
# TW_NO_SCREEN_BLANK 在 12.1 里没接线（blanktimer.cpp 由 gui/Android.bp 编译，
# 拿不到 BoardConfig 的 LOCAL_CFLAGS），所以这里直接给它补个定义：
# 关屏只降背光，不关 CRTC，触摸就不会睡。
BT="$TOP/bootable/recovery/gui/blanktimer.cpp"
if [ -f "$BT" ] && ! grep -q "colombo: keep panel on" "$BT"; then
python3 - "$BT" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
anchor = "#include <string>\n"
if anchor not in s:
    sys.stderr.write("colombo: blanktimer anchor missing, skipped\n")
    sys.exit(1)
open(p, "w").write(s.replace(anchor, "/* colombo: keep panel on */\n#define TW_NO_SCREEN_BLANK 1\n" + anchor, 1))
print("colombo: blanktimer patched (keep panel on)")
PY
fi
