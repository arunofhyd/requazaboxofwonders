#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
sh "$MODDIR/control.sh" restore >/dev/null 2>&1 || true
exit 0
