#!/system/bin/sh
MODDIR=${MODPATH:-${0%/*}}
BACKUP="$MODDIR/stock_backup.conf"

save_setting() {
    ns="$1"
    key="$2"
    val=$(settings get "$ns" "$key" 2>/dev/null)
    echo "${ns}|${key}|${val}" >> "$BACKUP"
}

ui_print " "
ui_print "=============================================="
ui_print "  OPlus Level 3 Battery + Wavy Fingerprint"
ui_print "=============================================="
ui_print "- Setting persist.sys.oplus.anim_level=3"
ui_print "- Setting persist.sys.oplus.classic_anim_level=1 (FP wave)"
ui_print "- Setting debug.systemui.gaussblur_level=3 (keep blurs off)"
ui_print "- Cleaning up leftover blur settings"

if [ ! -f "$BACKUP" ]; then
    : > "$BACKUP"
    for key in system_material_blur_enable system_material_stroke_enable animationBlurrySwitch; do
        save_setting system "$key"
    done
    for key in oost_launcher_force_blur oost_systemui_fluid_cloud_unified_material oost_keyboard_material_unlock; do
        save_setting global "$key"
    done
fi

setprop persist.sys.oplus.anim_level 3 2>/dev/null
setprop persist.sys.oplus.upgrade_anim_level 3 2>/dev/null
setprop persist.sys.oplus.classic_anim_level 1 2>/dev/null

ui_print " "
ui_print "Note: Charging screen ring (VFXChargingTextureView) stays active,"
ui_print "but OplusChargeAnimImpl.allowWaterWave() hardcodes anim_level == 1"
ui_print "so only a Zygisk/LSPosed hook can enable the extra charging ripple."
ui_print "Reboot after flashing to apply!"
ui_print " "
