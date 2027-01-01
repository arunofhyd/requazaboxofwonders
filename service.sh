#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done

sleep 2
sh "$MODDIR/control.sh" apply force >/dev/null 2>&1 || true
exit 0
