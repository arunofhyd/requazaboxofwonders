#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
CTRL="$MODDIR/control.sh"

echo "┌──────────────────────────────────────────────┐"
echo "│   Requaza's Box of Wonders · Quick Check     │"
echo "└──────────────────────────────────────────────┘"

sh "$CTRL" apply force >/dev/null 2>&1 || true

json=$(sh "$CTRL" status 2>/dev/null)
echo "  Status  : Applied active WebUI profile"
echo "  Details : $json"
echo ""
echo "  Open WebUI in KernelSU to tune visuals, DNS,"
echo "  Refresh Rate, Wakelock Radar & Doze Exempt Apps."
