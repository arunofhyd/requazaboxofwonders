#!/system/bin/sh
MODDIR=${0%/*}

RESETPROP="resetprop"
if [ -x /data/adb/ksu/bin/resetprop ]; then
    RESETPROP="/data/adb/ksu/bin/resetprop"
elif [ -x /data/adb/magisk/resetprop ]; then
    RESETPROP="/data/adb/magisk/resetprop"
fi

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 3

# Ensure persistent properties match Option 3 targets
"$RESETPROP" -p persist.sys.oplus.anim_level 3 2>/dev/null || setprop persist.sys.oplus.anim_level 3
"$RESETPROP" -p persist.sys.oplus.upgrade_anim_level 3 2>/dev/null || setprop persist.sys.oplus.upgrade_anim_level 3
"$RESETPROP" -p persist.sys.oplus.classic_anim_level 1 2>/dev/null || setprop persist.sys.oplus.classic_anim_level 1
"$RESETPROP" debug.systemui.gaussblur_level 3 2>/dev/null || setprop debug.systemui.gaussblur_level 3

# Clear leftover blur overrides written persistently by Realme_flagship_unlock
settings put system system_material_blur_enable 0 2>/dev/null
settings put system system_material_stroke_enable 0 2>/dev/null
settings put system animationBlurrySwitch 0 2>/dev/null
settings put global oost_launcher_force_blur 0 2>/dev/null
settings put global oost_systemui_fluid_cloud_unified_material 0 2>/dev/null
settings put global oost_keyboard_material_unlock 0 2>/dev/null
