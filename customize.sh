#!/system/bin/sh
SKIPUNZIP=0

if ! type ui_print >/dev/null 2>&1; then ui_print() { echo "$@"; }; fi
if ! type set_perm >/dev/null 2>&1; then set_perm() { chmod "$4" "$1" 2>/dev/null; chown "$2:$3" "$1" 2>/dev/null; }; fi
if ! type set_perm_recursive >/dev/null 2>&1; then set_perm_recursive() { chmod -R "$4" "$1" 2>/dev/null; chown -R "$2:$3" "$1" 2>/dev/null; }; fi

OLD_MOD="/data/adb/modules/oplus_anim3_fp_wave"
OLD_RED="/data/adb/modules/oneplus_red_one_clock"
MOD_MODEL=$(getprop ro.product.model 2>/dev/null)
MOD_SDK=$(getprop ro.build.version.sdk 2>/dev/null)

ui_print ""
ui_print "┌──────────────────────────────────────────────┐"
ui_print "│   Requaza's Box of Wonders          v3.0.1   │"
ui_print "│   Author · Requaza   Telegram · @Requaza     │"
ui_print "└──────────────────────────────────────────────┘"
ui_print "  Device    : ${MOD_MODEL:-Unknown} (SDK ${MOD_SDK:-?})"
ui_print "  Platform  : ColorOS / OxygenOS / Realme UI"
ui_print ""

mkdir -p "$MODPATH/backup" "$MODPATH/runtime"

# Preserve preferences, whitelist & backups on upgrades
if [ -f "$OLD_MOD/config.conf" ]; then
    cp -f "$OLD_MOD/config.conf" "$MODPATH/config.conf"
    ui_print "  [•] Restored existing WebUI preferences"
else
    ui_print "  [•] Initialized default Level 3 battery profile"
fi

if [ -f "$OLD_MOD/doze_whitelist.txt" ]; then
    cp -f "$OLD_MOD/doze_whitelist.txt" "$MODPATH/doze_whitelist.txt"
    ui_print "  [•] Preserved custom Doze app whitelist"
else
    : > "$MODPATH/doze_whitelist.txt"
fi

if [ -d "$OLD_MOD/backup" ]; then
    cp -af "$OLD_MOD/backup/." "$MODPATH/backup/" 2>/dev/null || true
fi

if [ ! -f "$MODPATH/backup/orig_brand.txt" ]; then
    if [ -s "$OLD_RED/orig_brand.txt" ]; then
        cp -f "$OLD_RED/orig_brand.txt" "$MODPATH/backup/orig_brand.txt"
        ui_print "  [•] Migrated stock brand backup (OnePlus Clock)"
    else
        cur_brand=$(getprop ro.oplus.image.system_ext.brand 2>/dev/null)
        if [ -z "$cur_brand" ] || [ "$cur_brand" = "oneplus" ]; then
            hw_brand=$(getprop ro.product.brand 2>/dev/null | tr '[:upper:]' '[:lower:]')
            cur_brand="${hw_brand:-oppo}"
        fi
        printf '%s\n' "$cur_brand" > "$MODPATH/backup/orig_brand.txt"
    fi
fi

if [ ! -f "$MODPATH/backup/stock_red_one.txt" ] && [ -s "$OLD_RED/stock_backup.conf" ]; then
    awk -F'|' '$1=="SYS" && $2=="oneplus_red_one_enable" {print $3; exit}' "$OLD_RED/stock_backup.conf" > "$MODPATH/backup/stock_red_one.txt"
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/control.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
if [ -f "$MODPATH/zygisk/arm64-v8a.so" ]; then
    set_perm "$MODPATH/zygisk/arm64-v8a.so" 0 0 0644
    /system/bin/chcon u:object_r:system_lib_file:s0 "$MODPATH/zygisk/arm64-v8a.so" 2>/dev/null || true
fi

sh "$MODPATH/control.sh" gen_sysprop 2>/dev/null || true

ui_print ""
ui_print "  Features"
ui_print "  ├─ [✓] Animation Level Control (1 / 2 / 3)"
ui_print "  ├─ [✓] Wavy Fingerprint Ripple"
ui_print "  ├─ [✓] Zygisk Charging Water Ripple"
ui_print "  ├─ [✓] Smooth AOD & Unlock Transitions"
ui_print "  ├─ [✓] OnePlus Red 1 Lockscreen Clock"
ui_print "  ├─ [✓] Battery Suite + Custom App Exempt"
ui_print "  ├─ [✓] Private DNS, Refresh & Kernel Health"
ui_print "  └─ [✓] WebUI Studio + OTA Updates"
ui_print ""

if [ -d "$OLD_RED" ] && [ ! -e "$OLD_RED/remove" ]; then
    ui_print "  [!] Standalone oneplus_red_one_clock merged;"
    ui_print "      you can remove it safely."
    ui_print ""
fi

ui_print "  Next Step : Soft Restart (or Reboot), then tap WebUI."
ui_print ""
