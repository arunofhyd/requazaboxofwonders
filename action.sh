#!/system/bin/sh
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
CTRL="$MODDIR/control.sh"

echo "┌────────────────────────────────────────────────────┐"
echo "│   Requaza's Box of Wonders · Profile Sync & Audit  │"
echo "└────────────────────────────────────────────────────┘"
echo "  [•] Re-applying saved WebUI profile & live checks..."
echo ""

sh "$CTRL" apply force >/dev/null 2>&1 || true
sh "$CTRL" summary

echo ""
echo "  Tip: Open WebUI to change toggles, check Wakelock Radar,"
echo "  export backups, or edit Doze Exempt Apps."
