#!/system/bin/sh
MODDIR=${0%/*}
BACKUP="$MODDIR/stock_backup.conf"

RESETPROP="resetprop"
if [ -x /data/adb/ksu/bin/resetprop ]; then
    RESETPROP="/data/adb/ksu/bin/resetprop"
elif [ -x /data/adb/magisk/resetprop ]; then
    RESETPROP="/data/adb/magisk/resetprop"
fi

# Remove classic_anim_level override and restore stock level 3
"$RESETPROP" --delete -p persist.sys.oplus.classic_anim_level 2>/dev/null
"$RESETPROP" -p persist.sys.oplus.anim_level 3 2>/dev/null || setprop persist.sys.oplus.anim_level 3
"$RESETPROP" --delete -p persist.sys.oplus.upgrade_anim_level 2>/dev/null

if [ -f "$BACKUP" ]; then
    while IFS='|' read -r ns key val; do
        [ -z "$ns" ] || [ -z "$key" ] && continue
        if [ -z "$val" ] || [ "$val" = "null" ]; then
            settings delete "$ns" "$key" 2>/dev/null
        else
            settings put "$ns" "$key" "$val" 2>/dev/null
        fi
    done < "$BACKUP"
fi
