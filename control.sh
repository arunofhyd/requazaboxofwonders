#!/system/bin/sh
# Requaza's Box of Wonders — Unified Control Engine
MODDIR=${0%/*}
[ "$MODDIR" != "$0" ] || MODDIR=.
export PATH="/data/adb/ksu/bin:/system/bin:/system/xbin:$PATH"
umask 022

CONF="$MODDIR/config.conf"
WLFILE="$MODDIR/doze_whitelist.txt"
BKDIR="$MODDIR/backup"
RTDIR="$MODDIR/runtime"
EXPORT_FILE="/sdcard/Download/requaza_box_backup.conf"
URI="content://com.oplus.customize.coreapp.configmanager.configprovider.AppFeatureProvider/app_feature"
APP_XML="/my_product/etc/extension/com.oplus.app-features.xml"

RP=""
for p in /data/adb/ksu/bin/resetprop /data/adb/magisk/resetprop /system/bin/resetprop; do
    [ -x "$p" ] && { RP="$p"; break; }
done
[ -n "$RP" ] || RP="resetprop"

rp() { "$RP" "$@" >/dev/null 2>&1; }
rp_del() { "$RP" -d "$1" >/dev/null 2>&1; }

# Defaults
ANIM_LEVEL=3
FINGERPRINT_WAVE=1
CHARGE_RIPPLE=1
AOD_SMOOTH=1
RED_ONE_CLOCK=1
UI_BLUR=battery
FAST_DOZE=1
GMS_TELEMETRY=1
OEM_TELEMETRY=1
TRACE_SILENCER=1
DNS_MODE=stock
REFRESH_MODE=stock

# Security helpers: symlink guard & atomic writes
safe_rm_link() {
    [ -L "$1" ] && rm -f "$1" 2>/dev/null || true
}

atomic_move() {
    src="$1"; dst="$2"; mode="${3:-0644}"
    safe_rm_link "$dst"
    chmod "$mode" "$src" 2>/dev/null || true
    chown 0:0 "$src" 2>/dev/null || true
    mv -f "$src" "$dst"
}

validate_pkg() {
    case "$1" in
        ''|*[!A-Za-z0-9._]*|.*|*..*|*.) return 1 ;;
        *.*) return 0 ;;
        *) return 1 ;;
    esac
}

validate_setting() {
    k="$1"; v="$2"
    case "$k" in
        ANIM_LEVEL) case "$v" in 1|2|3) return 0 ;; *) return 1 ;; esac ;;
        FINGERPRINT_WAVE|CHARGE_RIPPLE|AOD_SMOOTH|RED_ONE_CLOCK|FAST_DOZE|GMS_TELEMETRY|OEM_TELEMETRY|TRACE_SILENCER)
            case "$v" in 0|1) return 0 ;; *) return 1 ;; esac ;;
        UI_BLUR) case "$v" in battery|glass) return 0 ;; *) return 1 ;; esac ;;
        DNS_MODE) case "$v" in stock|adguard|cloudflare|quad9|off) return 0 ;; *) return 1 ;; esac ;;
        REFRESH_MODE) case "$v" in stock|max|eco) return 0 ;; *) return 1 ;; esac ;;
        *) return 1 ;;
    esac
}

restore_setting() {
    ns="$1"; k="$2"; v="$3"
    if [ -z "$v" ] || [ "$v" = "null" ] || [ "$v" = "NULL" ]; then
        settings delete "$ns" "$k" >/dev/null 2>&1 || true
    else
        settings put "$ns" "$k" "$v" >/dev/null 2>&1 || true
    fi
}

backup_globals_if_missing() {
    bk="$1"; shift
    [ -f "$bk" ] && [ ! -L "$bk" ] && return 0
    safe_rm_link "$bk"
    tmp="$bk.tmp.$$"
    safe_rm_link "$tmp"
    : > "$tmp"
    for k in "$@"; do
        printf '%s=%s\n' "$k" "$(settings get global "$k" 2>/dev/null)" >> "$tmp"
    done
    atomic_move "$tmp" "$bk" 0600
}

restore_globals_from_backup() {
    bk="$1"
    [ -f "$bk" ] && [ ! -L "$bk" ] || return 0
    while IFS='=' read -r k v; do
        [ -n "$k" ] || continue
        restore_setting global "$k" "$v"
    done < "$bk"
    rm -f "$bk"
}

restore_pkgs_from_backup() {
    bk="$1"
    [ -f "$bk" ] && [ ! -L "$bk" ] || return 0
    while IFS= read -r comp; do
        [ -n "$comp" ] && { pm default-state "$comp" >/dev/null 2>&1 || pm enable "$comp" >/dev/null 2>&1 || true; }
    done < "$bk"
    rm -f "$bk"
}

load_conf() {
    [ -f "$CONF" ] && [ ! -L "$CONF" ] || return 0
    while IFS='=' read -r k v || [ -n "$k" ]; do
        case "$k" in ''|\#*) continue ;; esac
        v=$(printf '%s' "$v" | tr -d '\r')
        validate_setting "$k" "$v" && eval "$k=\$v"
    done < "$CONF"
}

save_conf() {
    mkdir -p "$MODDIR"
    tmp="$CONF.tmp.$$"
    safe_rm_link "$tmp"
    cat > "$tmp" <<EOF
ANIM_LEVEL=$ANIM_LEVEL
FINGERPRINT_WAVE=$FINGERPRINT_WAVE
CHARGE_RIPPLE=$CHARGE_RIPPLE
AOD_SMOOTH=$AOD_SMOOTH
RED_ONE_CLOCK=$RED_ONE_CLOCK
UI_BLUR=$UI_BLUR
FAST_DOZE=$FAST_DOZE
GMS_TELEMETRY=$GMS_TELEMETRY
OEM_TELEMETRY=$OEM_TELEMETRY
TRACE_SILENCER=$TRACE_SILENCER
DNS_MODE=$DNS_MODE
REFRESH_MODE=$REFRESH_MODE
EOF
    atomic_move "$tmp" "$CONF" 0644
}

read_orig_brand() {
    mkdir -p "$BKDIR"
    if [ -s "$BKDIR/orig_brand.txt" ] && [ ! -L "$BKDIR/orig_brand.txt" ]; then
        cat "$BKDIR/orig_brand.txt" | tr -d '\r\n'
        return 0
    fi
    if [ -s /data/adb/modules/oneplus_red_one_clock/orig_brand.txt ]; then
        cat /data/adb/modules/oneplus_red_one_clock/orig_brand.txt > "$BKDIR/orig_brand.txt"
        chmod 0644 "$BKDIR/orig_brand.txt" 2>/dev/null || true
        cat "$BKDIR/orig_brand.txt" | tr -d '\r\n'
        return 0
    fi
    b=$(getprop ro.oplus.image.system_ext.brand 2>/dev/null)
    if [ "$b" = "oneplus" ] || [ -z "$b" ]; then
        hw=$(getprop ro.product.brand 2>/dev/null | tr '[:upper:]' '[:lower:]')
        b="${hw:-oppo}"
    fi
    tmp="$BKDIR/orig_brand.txt.tmp.$$"
    printf '%s\n' "$b" > "$tmp"
    atomic_move "$tmp" "$BKDIR/orig_brand.txt" 0644
    printf '%s' "$b"
}

read_stock_red_one() {
    mkdir -p "$BKDIR"
    if [ -s "$BKDIR/stock_red_one.txt" ] && [ ! -L "$BKDIR/stock_red_one.txt" ]; then
        cat "$BKDIR/stock_red_one.txt" | tr -d '\r\n'
        return 0
    fi
    if [ -s /data/adb/modules/oneplus_red_one_clock/stock_backup.conf ]; then
        val=$(awk -F'|' '$1=="SYS" && $2=="oneplus_red_one_enable" {print $3; exit}' /data/adb/modules/oneplus_red_one_clock/stock_backup.conf)
        printf '%s\n' "${val:-0}" > "$BKDIR/stock_red_one.txt"
        printf '%s' "${val:-0}"
        return 0
    fi
    cur=$(settings get system oneplus_red_one_enable 2>/dev/null)
    case "$cur" in
        1|oneplus) cur="0" ;;
        ''|null) cur="NULL" ;;
    esac
    tmp="$BKDIR/stock_red_one.txt.tmp.$$"
    printf '%s\n' "$cur" > "$tmp"
    atomic_move "$tmp" "$BKDIR/stock_red_one.txt" 0644
    printf '%s' "$cur"
}

gen_sysprop() {
    load_conf
    orig_b=$(read_orig_brand)
    tmp="$MODDIR/system.prop.tmp.$$"
    safe_rm_link "$tmp"
    {
        echo "# Auto-generated by Requaza's Box of Wonders control.sh"
        echo "persist.sys.oplus.anim_level=$ANIM_LEVEL"
        echo "persist.sys.oplus.upgrade_anim_level=$ANIM_LEVEL"
        if [ "$FINGERPRINT_WAVE" = "1" ]; then
            echo "persist.sys.oplus.classic_anim_level=1"
        else
            echo "persist.sys.oplus.classic_anim_level=-1"
        fi
        echo "persist.sys.requaza.charge_ripple=$CHARGE_RIPPLE"
        if [ "$AOD_SMOOTH" = "1" ]; then
            echo "persist.sys.wallpaperanimation.enable=true"
            echo "debug.kgd.new.motion=true"
        fi
        if [ "$RED_ONE_CLOCK" = "1" ]; then
            echo "ro.oplus.image.system_ext.brand=oneplus"
        elif [ -n "$orig_b" ] && [ "$orig_b" != "oneplus" ]; then
            echo "ro.oplus.image.system_ext.brand=$orig_b"
        fi
        if [ "$UI_BLUR" = "glass" ]; then
            echo "debug.systemui.gaussblur_level=1"
            echo "ro.oplus.display.disable.volume_blur=0"
            echo "ro.launcher.blur.appLaunch=1"
            echo "persist.sys.oplus.systemui.dynamic_blur=true"
            echo "persist.sys.drag.blur=1"
            echo "persist.sys.oost.launcher_force_blur=1"
        else
            echo "debug.systemui.gaussblur_level=3"
            echo "ro.oplus.display.disable.volume_blur=1"
            echo "ro.launcher.blur.appLaunch=0"
            echo "persist.sys.oplus.systemui.dynamic_blur=false"
            echo "persist.sys.drag.blur=0"
            echo "persist.sys.oost.launcher_force_blur=0"
        fi
    } > "$tmp"
    atomic_move "$tmp" "$MODDIR/system.prop" 0644
}

set_afp() {
    k="$1"; p="$2"
    esc=$(printf '%s' "$p" | sed 's/:/\\:/g')
    timeout 4 content delete --uri "$URI" --user 0 --where "featurename='$k'" >/dev/null 2>&1 || true
    timeout 4 content insert --uri "$URI" --user 0 --bind "featurename:s:$k" --bind "parameters:s:$esc" --bind "lists:s:[]" >/dev/null 2>&1 || true
}

del_afp_many() {
    timeout 4 content delete --uri "$URI" --user 0 --where "featurename IN ($1)" >/dev/null 2>&1 || true
}

backup_afp_once() {
    mkdir -p "$BKDIR"
    [ -s "$BKDIR/app_features.txt" ] && [ ! -L "$BKDIR/app_features.txt" ] && return 0
    raw=$(timeout 4 content query --uri "$URI" --user 0 --projection featurename:parameters --where "featurename IN ('os.personalization.theme.inspiration_aod.disable','com.oplus.aod.canvas','com.android.systemui.kg_light_os_level','com.oplus.systemui.panoramic_aod.enable','com.oplus.wallpapers.wallpaper_blur','com.oplus.wallpapers.wallpaper_matting','com.android.systemui.support_upgrade_anim_waterripple')" 2>/dev/null) || raw=""
    tmp="$BKDIR/app_features.txt.tmp.$$"
    safe_rm_link "$tmp"
    : > "$tmp"
    for k in \
        os.personalization.theme.inspiration_aod.disable \
        com.oplus.aod.canvas \
        com.android.systemui.kg_light_os_level \
        com.oplus.systemui.panoramic_aod.enable \
        com.oplus.wallpapers.wallpaper_blur \
        com.oplus.wallpapers.wallpaper_matting \
        com.android.systemui.support_upgrade_anim_waterripple
    do
        v=$(printf '%s\n' "$raw" | awk -v k="$k" '
            index($0, "featurename=" k ",") {
                s=$0; sub(/^.*parameters=/,"",s); sub(/, lists=.*$/,"",s); print s; f=1; exit
            }
            END { if (!f) print "ABSENT" }
        ')
        printf '%s|%s\n' "$k" "$v" >> "$tmp"
    done
    atomic_move "$tmp" "$BKDIR/app_features.txt" 0644
}

restore_afp() {
    [ -s "$BKDIR/app_features.txt" ] && [ ! -L "$BKDIR/app_features.txt" ] || return 0
    while IFS='|' read -r k v || [ -n "$k" ]; do
        [ -n "$k" ] || continue
        if [ "$v" = "ABSENT" ] || [ -z "$v" ]; then
            del_afp_many "'$k'"
        else
            set_afp "$k" "$v"
        fi
    done < "$BKDIR/app_features.txt"
}

xml_is_foreign_mounted() {
    mnt=$(awk -v t="$APP_XML" '$5==t {print $4}' /proc/1/mountinfo /proc/self/mountinfo 2>/dev/null | head -n 1)
    [ -n "$mnt" ] || return 1
    case "$mnt" in
        *oplus_anim3_fp_wave*) return 1 ;;
        *) return 0 ;;
    esac
}

bind_xml_aod() {
    [ -f "$APP_XML" ] || return 0
    if xml_is_foreign_mounted; then
        return 0
    fi
    if [ -d /data/adb/modules/k13_all_in_one ] && [ ! -e /data/adb/modules/k13_all_in_one/disable ]; then
        return 0
    fi
    mkdir -p "$RTDIR"
    src_xml="$APP_XML"
    [ -f "$BKDIR/stock_app_features.xml" ] && src_xml="$BKDIR/stock_app_features.xml" || {
        mnt=$(awk -v t="$APP_XML" '$5==t {print $4}' /proc/self/mountinfo 2>/dev/null)
        [ -z "$mnt" ] && cp -f "$APP_XML" "$BKDIR/stock_app_features.xml" 2>/dev/null && src_xml="$BKDIR/stock_app_features.xml"
    }
    [ -f "$src_xml" ] && grep -q '</extend_features>' "$src_xml" || return 0
    tmp="$RTDIR/app-features.xml.tmp.$$"
    safe_rm_link "$tmp"
    awk '
    /os\.personalization\.theme\.inspiration_aod\.disable/ ||
    /com\.android\.systemui\.kg_light_os_level/ ||
    /com\.oplus\.wallpapers\.wallpaper_blur/ ||
    /com\.oplus\.wallpapers\.wallpaper_matting/ ||
    /com\.oplus\.systemui\.panoramic_aod\.enable/ ||
    /com\.oplus\.aod\.canvas/ ||
    /com\.android\.systemui\.support_upgrade_anim_waterripple/ { next }
    /<\/extend_features>/ {
        print "\t<app_feature name=\"com.oplus.aod.canvas\" args=\"boolean:true\"/>"
        print "\t<app_feature name=\"com.android.systemui.kg_light_os_level\" args=\"int:0\"/>"
        print "\t<app_feature name=\"com.oplus.systemui.panoramic_aod.enable\" args=\"boolean:true\"/>"
        print "\t<app_feature name=\"com.oplus.wallpapers.wallpaper_blur\" args=\"int:2\"/>"
        print "\t<app_feature name=\"com.oplus.wallpapers.wallpaper_matting\" args=\"int:2\"/>"
        print "\t<app_feature name=\"com.android.systemui.support_upgrade_anim_waterripple\" args=\"boolean:true\"/>"
        print
        next
    }
    { print }
    ' "$src_xml" > "$tmp"
    lbl=$(/system/bin/ls -Zd "$APP_XML" 2>/dev/null | awk 'NR==1{print $1}')
    atomic_move "$tmp" "$RTDIR/app-features.xml" 0644
    [ -n "$lbl" ] && /system/bin/chcon "$lbl" "$RTDIR/app-features.xml" 2>/dev/null || true
    cur_mnt=$(awk -v t="$APP_XML" '$5==t {print $4; exit}' /proc/1/mountinfo 2>/dev/null)
    case "$cur_mnt" in
        *//deleted*|*modules_update*)
            umount -l "$APP_XML" 2>/dev/null || true
            cur_mnt=""
            ;;
    esac
    if [ -z "$cur_mnt" ]; then
        mount --bind "$RTDIR/app-features.xml" "$APP_XML" 2>/dev/null || true
    fi
}

unbind_xml_aod() {
    if ! xml_is_foreign_mounted; then
        mnt=$(awk -v t="$APP_XML" '$5==t {print "yes"; exit}' /proc/self/mountinfo 2>/dev/null)
        [ "$mnt" = "yes" ] && umount -l "$APP_XML" 2>/dev/null || true
    fi
}

apply_core_props() {
    rp persist.sys.oplus.anim_level "$ANIM_LEVEL"
    rp persist.sys.oplus.upgrade_anim_level "$ANIM_LEVEL"
    if [ "$FINGERPRINT_WAVE" = "1" ]; then
        rp persist.sys.oplus.classic_anim_level 1
    else
        rp persist.sys.oplus.classic_anim_level -1
    fi
    rp persist.sys.requaza.charge_ripple "$CHARGE_RIPPLE"

    if [ "$AOD_SMOOTH" = "1" ]; then
        rp persist.sys.wallpaperanimation.enable true
        rp debug.kgd.new.motion true
    else
        rp_del persist.sys.wallpaperanimation.enable
        rp_del debug.kgd.new.motion
    fi

    if [ "$UI_BLUR" = "glass" ]; then
        rp debug.systemui.gaussblur_level 1
        rp ro.oplus.display.disable.volume_blur 0
        rp ro.launcher.blur.appLaunch 1
        rp persist.sys.oplus.systemui.dynamic_blur true
        rp persist.sys.drag.blur 1
        rp persist.sys.oost.launcher_force_blur 1
        settings put system system_material_blur_enable 1 2>/dev/null || true
        settings put system oplus_customize_screen_blur 1 2>/dev/null || true
        settings put system animationBlurrySwitch 1 2>/dev/null || true
        settings put global disable_window_blurs 0 2>/dev/null || true
    else
        rp debug.systemui.gaussblur_level 3
        rp ro.oplus.display.disable.volume_blur 1
        rp ro.launcher.blur.appLaunch 0
        rp persist.sys.oplus.systemui.dynamic_blur false
        rp persist.sys.drag.blur 0
        rp persist.sys.oost.launcher_force_blur 0
        settings put system system_material_blur_enable 0 2>/dev/null || true
        settings put system oplus_customize_screen_blur 0 2>/dev/null || true
        settings put system animationBlurrySwitch 0 2>/dev/null || true
    fi
}

apply_red_one() {
    orig_b=$(read_orig_brand)
    stock_ro=$(read_stock_red_one)
    if [ "$RED_ONE_CLOCK" = "1" ]; then
        rp ro.oplus.image.system_ext.brand oneplus
        settings put system oneplus_red_one_enable 1 2>/dev/null || true
    else
        [ -n "$orig_b" ] && rp ro.oplus.image.system_ext.brand "$orig_b"
        restore_setting system oneplus_red_one_enable "$stock_ro"
    fi
}

apply_aod() {
    mkdir -p "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.aod" ] && [ "$(cat "$RTDIR/st.aod" 2>/dev/null)" = "$AOD_SMOOTH" ]; then
        [ "$AOD_SMOOTH" = "1" ] && bind_xml_aod || true
        return 0
    fi
    if [ "$AOD_SMOOTH" = "1" ]; then
        backup_afp_once
        del_afp_many "'os.personalization.theme.inspiration_aod.disable','com.android.systemui.kg_light_os_level','com.android.systemui.disable_biometric_unlock_anim'"
        set_afp "com.oplus.aod.canvas" "boolean:true"
        set_afp "com.android.systemui.kg_light_os_level" "int:0"
        set_afp "com.oplus.systemui.panoramic_aod.enable" "boolean:true"
        set_afp "com.oplus.wallpapers.wallpaper_blur" "int:2"
        set_afp "com.oplus.wallpapers.wallpaper_matting" "int:2"
        set_afp "com.android.systemui.support_upgrade_anim_waterripple" "boolean:true"
        bind_xml_aod
    else
        unbind_xml_aod
        restore_afp
    fi
    printf '%s\n' "$AOD_SMOOTH" > "$RTDIR/st.aod"
}

apply_whitelist_entries() {
    [ -s "$WLFILE" ] && [ ! -L "$WLFILE" ] || return 0
    while IFS= read -r pkg || [ -n "$pkg" ]; do
        pkg=$(printf '%s' "$pkg" | tr -d ' \t\r')
        validate_pkg "$pkg" || continue
        dumpsys deviceidle whitelist +"$pkg" >/dev/null 2>&1 || true
        am set-standby-bucket "$pkg" active >/dev/null 2>&1 || true
        appops set "$pkg" RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1 || true
    done < "$WLFILE"
}

apply_fast_doze() {
    mkdir -p "$BKDIR" "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.doze" ] && [ "$(cat "$RTDIR/st.doze" 2>/dev/null)" = "$FAST_DOZE" ]; then
        [ "$FAST_DOZE" = "1" ] && apply_whitelist_entries
        return 0
    fi
    if [ "$FAST_DOZE" = "1" ]; then
        backup_globals_if_missing "$BKDIR/doze.conf" device_idle_constants wifi_scan_always_enabled cached_apps_freezer
        c="light_after_inactive_to=60000,light_pre_idle_to=30000,light_idle_to=300000,light_max_idle_to=1800000,inactive_to=60000,sensing_to=0,motion_inactive_to=0,idle_after_inactive_to=0,idle_to=1800000,max_idle_to=21600000,quick_doze_delay_to=15000"
        settings put global device_idle_constants "$c" >/dev/null 2>&1 || true
        for kv in $(printf '%s' "$c" | tr ',' ' '); do
            cmd device_config put device_idle "${kv%%=*}" "${kv#*=}" >/dev/null 2>&1 || true
        done
        settings put global app_standby_enabled 1 >/dev/null 2>&1 || true
        settings put global adaptive_battery_management_enabled 1 >/dev/null 2>&1 || true
        settings put global cached_apps_freezer enabled >/dev/null 2>&1 || true
        settings put global wifi_scan_always_enabled 0 >/dev/null 2>&1 || true
        apply_whitelist_entries
    else
        restore_globals_from_backup "$BKDIR/doze.conf"
        for k in light_after_inactive_to light_pre_idle_to light_idle_to light_max_idle_to inactive_to sensing_to motion_inactive_to idle_after_inactive_to idle_to max_idle_to quick_doze_delay_to; do
            cmd device_config delete device_idle "$k" >/dev/null 2>&1 || true
        done
    fi
    printf '%s\n' "$FAST_DOZE" > "$RTDIR/st.doze"
}

GMS_TELEMETRY_COMPS="
com.google.android.gms/com.google.android.gms.ads.AdRequestBrokerService
com.google.android.gms/com.google.android.gms.ads.cache.CacheBrokerService
com.google.android.gms/com.google.android.gms.ads.identifier.service.AdvertisingIdNotificationService
com.google.android.gms/com.google.android.gms.ads.identifier.service.AdvertisingIdService
com.google.android.gms/com.google.android.gms.ads.jams.NegotiationService
com.google.android.gms/com.google.android.gms.ads.measurement.GmpConversionTrackingBrokerService
com.google.android.gms/com.google.android.gms.ads.social.GcmSchedulerWakeupService
com.google.android.gms/com.google.android.gms.analytics.AnalyticsService
com.google.android.gms/com.google.android.gms.analytics.AnalyticsTaskService
com.google.android.gms/com.google.android.gms.clearcut.uploader.QosUploaderService
com.google.android.gms/com.google.android.gms.clearcut.service.ClearcutLoggerService
com.google.android.gms/com.google.android.gms.common.stats.StatsUploadService
com.google.android.gms/com.google.android.gms.feedback.LegacyBugReportService
com.google.android.gms/com.google.android.gms.feedback.OfflineReportSendTaskService
com.google.android.gms/com.google.android.gms.measurement.PackageMeasurementReceiver
com.google.android.gms/com.google.android.gms.measurement.PackageMeasurementTaskService
com.google.android.gms/com.google.android.gms.measurement.service.MeasurementBrokerService
com.google.android.gms/com.google.android.gms.stats.PlatformStatsCollectorService
com.google.android.gms/com.google.android.gms.stats.eastworld.EastworldService
com.google.android.gms/com.google.android.gms.stats.service.DropBoxEntryAddedReceiver
com.google.android.gms/com.google.android.gms.stats.service.DropBoxEntryAddedService
com.google.android.gms/com.google.android.gms.usagereporting.service.UsageReportingIntentService
"

TRACKING_GLOBALS="
analytics_enabled|0
ga_collection_enabled|0
uploading_enabled|0
clearcut_enabled|0
clearcut_events|0
clearcut_gcm|0
gmscorestat_enabled|0
limit_ad_tracking|1
tron_enabled|0
usage_stats_enabled|0
usagestats_collection_enabled|0
network_watchlist_enabled|0
play_store_panel_logging_enabled|0
binder_calls_stats|sampling_interval=600000000,detailed_tracking=disable,enabled=false,upload_data=false
"

apply_gms_telemetry() {
    mkdir -p "$BKDIR" "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.gms" ] && [ "$(cat "$RTDIR/st.gms" 2>/dev/null)" = "$GMS_TELEMETRY" ]; then
        return 0
    fi
    if [ "$GMS_TELEMETRY" = "1" ]; then
        keys=$(printf '%s\n' "$TRACKING_GLOBALS" | awk -F'|' 'NF>=2{printf "%s ", $1}')
        backup_globals_if_missing "$BKDIR/tracking.conf" $keys
        for kv in $TRACKING_GLOBALS; do
            k="${kv%%|*}"; v="${kv#*|}"
            settings put global "$k" "$v" >/dev/null 2>&1 || true
        done
        if [ ! -f "$BKDIR/gms_disabled.txt" ]; then
            tmp="$BKDIR/gms_disabled.txt.tmp.$$"
            : > "$tmp"
            for comp in $GMS_TELEMETRY_COMPS; do
                pm disable "$comp" >/dev/null 2>&1 && printf '%s\n' "$comp" >> "$tmp"
            done
            atomic_move "$tmp" "$BKDIR/gms_disabled.txt" 0600
        fi
    else
        restore_globals_from_backup "$BKDIR/tracking.conf"
        restore_pkgs_from_backup "$BKDIR/gms_disabled.txt"
    fi
    printf '%s\n' "$GMS_TELEMETRY" > "$RTDIR/st.gms"
}

OEM_TELEMETRY_PKGS="com.oplus.statistics.rom com.nearme.statistics.rom com.oplus.logkit com.google.android.feedback"

apply_oem_telemetry() {
    mkdir -p "$BKDIR" "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.oem" ] && [ "$(cat "$RTDIR/st.oem" 2>/dev/null)" = "$OEM_TELEMETRY" ]; then
        return 0
    fi
    if [ "$OEM_TELEMETRY" = "1" ]; then
        if [ ! -f "$BKDIR/oem_disabled.txt" ]; then
            enabled_list=$(pm list packages -e 2>/dev/null)
            tmp="$BKDIR/oem_disabled.txt.tmp.$$"
            : > "$tmp"
            for pkg in $OEM_TELEMETRY_PKGS; do
                case "$enabled_list" in
                    *"package:$pkg"*)
                        pm disable-user --user 0 "$pkg" >/dev/null 2>&1 && printf '%s\n' "$pkg" >> "$tmp"
                        ;;
                esac
            done
            atomic_move "$tmp" "$BKDIR/oem_disabled.txt" 0600
        fi
    else
        restore_pkgs_from_backup "$BKDIR/oem_disabled.txt"
    fi
    printf '%s\n' "$OEM_TELEMETRY" > "$RTDIR/st.oem"
}

apply_trace_silencer() {
    mkdir -p "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.trace" ] && [ "$(cat "$RTDIR/st.trace" 2>/dev/null)" = "$TRACE_SILENCER" ]; then
        return 0
    fi
    if [ "$TRACE_SILENCER" = "1" ]; then
        [ -w /sys/kernel/tracing/tracing_on ] && echo 0 > /sys/kernel/tracing/tracing_on 2>/dev/null || true
        rp persist.traced.enable 0
        rp persist.vendor.ssr.enable_ramdumps 0
        rp persist.sys.offlinelog.kernel 0
        cmd activity logging disable-text >/dev/null 2>&1 || true
        cmd autofill set log_level off >/dev/null 2>&1 || true
        cmd display ab-logging-disable >/dev/null 2>&1 || true
        cmd display dmd-logging-disable >/dev/null 2>&1 || true
        cmd display dwb-logging-disable >/dev/null 2>&1 || true
        cmd input_method tracing stop >/dev/null 2>&1 || true
        cmd statusbar tracing stop >/dev/null 2>&1 || true
        cmd window logging disable >/dev/null 2>&1 || true
        cmd window tracing size 0 >/dev/null 2>&1 || true
        cmd wifi set-verbose-logging disabled >/dev/null 2>&1 || true
    else
        rp_del persist.traced.enable
        rp_del persist.vendor.ssr.enable_ramdumps
        rp_del persist.sys.offlinelog.kernel
    fi
    printf '%s\n' "$TRACE_SILENCER" > "$RTDIR/st.trace"
}

apply_dns() {
    mkdir -p "$BKDIR" "$RTDIR"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.dns" ] && [ "$(cat "$RTDIR/st.dns" 2>/dev/null)" = "$DNS_MODE" ]; then
        return 0
    fi
    case "$DNS_MODE" in
        stock)
            restore_globals_from_backup "$BKDIR/dns.conf" ;;
        adguard|cloudflare|quad9|off)
            backup_globals_if_missing "$BKDIR/dns.conf" private_dns_mode private_dns_specifier
            case "$DNS_MODE" in
                adguard) mode="hostname"; host="dns.adguard-dns.com" ;;
                cloudflare) mode="hostname"; host="security.cloudflare-dns.com" ;;
                quad9) mode="hostname"; host="dns.quad9.net" ;;
                off) mode="off"; host="" ;;
            esac
            settings put global private_dns_mode "$mode" >/dev/null 2>&1 || true
            if [ -n "$host" ]; then
                settings put global private_dns_specifier "$host" >/dev/null 2>&1 || true
            else
                settings delete global private_dns_specifier >/dev/null 2>&1 || true
            fi
            ;;
    esac
    printf '%s\n' "$DNS_MODE" > "$RTDIR/st.dns"
}

apply_refresh() {
    mkdir -p "$BKDIR" "$RTDIR"
    bk="$BKDIR/refresh.conf"
    if [ "${FORCE_APPLY:-0}" != "1" ] && [ -f "$RTDIR/st.refresh" ] && [ "$(cat "$RTDIR/st.refresh" 2>/dev/null)" = "$REFRESH_MODE" ]; then
        if [ "$REFRESH_MODE" = "stock" ] || grep -q '^secure:oplus_customize_screen_refresh_rate=' "$bk" 2>/dev/null; then
            return 0
        fi
    fi
    case "$REFRESH_MODE" in
        stock)
            if [ -f "$bk" ] && [ ! -L "$bk" ]; then
                while IFS='=' read -r k v; do
                    [ -n "$k" ] || continue
                    case "$k" in
                        system:*) restore_setting system "${k#system:}" "$v" ;;
                        secure:*) restore_setting secure "${k#secure:}" "$v" ;;
                        *) restore_setting system "$k" "$v" ;;
                    esac
                done < "$bk"
                rm -f "$bk"
            fi ;;
        max|eco)
            if [ ! -f "$bk" ] || [ -L "$bk" ]; then
                safe_rm_link "$bk"
                tmp="$bk.tmp.$$"
                {
                    printf 'system:min_refresh_rate=%s\n' "$(settings get system min_refresh_rate 2>/dev/null)"
                    printf 'system:peak_refresh_rate=%s\n' "$(settings get system peak_refresh_rate 2>/dev/null)"
                    printf 'secure:oplus_customize_screen_refresh_rate=%s\n' "$(settings get secure oplus_customize_screen_refresh_rate 2>/dev/null)"
                } > "$tmp"
                atomic_move "$tmp" "$bk" 0600
            elif ! grep -q '^secure:oplus_customize_screen_refresh_rate=' "$bk" 2>/dev/null; then
                tmp="$bk.tmp.$$"
                {
                    while IFS='=' read -r k v; do
                        case "$k" in
                            min_refresh_rate|peak_refresh_rate) printf 'system:%s=%s\n' "$k" "$v" ;;
                            *) [ -n "$k" ] && printf '%s=%s\n' "$k" "$v" ;;
                        esac
                    done < "$bk"
                    printf 'secure:oplus_customize_screen_refresh_rate=%s\n' "$(settings get secure oplus_customize_screen_refresh_rate 2>/dev/null)"
                } > "$tmp"
                atomic_move "$tmp" "$bk" 0600
            fi
            if [ "$REFRESH_MODE" = "max" ]; then
                max_hz=$(dumpsys display 2>/dev/null | sed -n 's/.*supportedRefreshRates \[\([0-9.]*\).*/\1/p' | head -n1)
                case "$max_hz" in ''|*[!0-9.]*) max_hz="120.0" ;; esac
                max_int=${max_hz%%.*}
                if [ "${max_int:-120}" -ge 140 ] 2>/dev/null; then
                    oplus_id=4
                elif [ "${max_int:-120}" -ge 115 ] 2>/dev/null; then
                    oplus_id=3
                elif [ "${max_int:-120}" -ge 85 ] 2>/dev/null; then
                    oplus_id=1
                else
                    oplus_id=2
                fi
                settings put secure oplus_customize_screen_refresh_rate "$oplus_id" >/dev/null 2>&1 || true
                settings put system peak_refresh_rate "$max_hz" >/dev/null 2>&1 || true
                settings put system min_refresh_rate "$max_hz" >/dev/null 2>&1 || true
            else
                settings put secure oplus_customize_screen_refresh_rate 2 >/dev/null 2>&1 || true
                settings put system min_refresh_rate 0 >/dev/null 2>&1 || true
                settings put system peak_refresh_rate 60.0 >/dev/null 2>&1 || true
            fi ;;
    esac
    printf '%s\n' "$REFRESH_MODE" > "$RTDIR/st.refresh"
}

apply_all() {
    [ "${2:-}" = "force" ] && FORCE_APPLY=1 || FORCE_APPLY=0
    load_conf
    gen_sysprop
    apply_core_props
    apply_red_one
    apply_aod
    apply_fast_doze
    apply_gms_telemetry
    apply_oem_telemetry
    apply_trace_silencer
    apply_dns
    apply_refresh
}

restart_ui() {
    killall com.android.systemui >/dev/null 2>&1 || true
    am force-stop com.oplus.aod >/dev/null 2>&1 || true
    am force-stop com.oplus.wallpapers >/dev/null 2>&1 || true
}

read_mah() {
    raw=$(cat "$1" 2>/dev/null | tr -d '\r\n')
    case "$raw" in
        ''|*[!0-9]*) printf '' ;;
        *) [ "$raw" -gt 100000 ] && printf '%s' "$((raw / 1000))" || printf '%s' "$raw" ;;
    esac
}

read_bat_health() {
    soh=$(cat /sys/class/oplus_chg/battery/battery_soh 2>/dev/null | tr -d '\r\n')
    cyc=$(cat /sys/class/oplus_chg/battery/battery_cc 2>/dev/null | tr -d '\r\n')
    [ -n "$cyc" ] || cyc=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null | tr -d '\r\n')
    fcc=$(cat /sys/class/oplus_chg/battery/battery_fcc 2>/dev/null | tr -d '\r\n')
    [ -n "$fcc" ] || fcc=$(read_mah /sys/class/power_supply/battery/charge_full)
    cap_max=$(read_mah /sys/class/power_supply/battery/charge_full_design)
    [ -n "$cap_max" ] || cap_max=$(read_mah /sys/class/power_supply/battery/charge_full)
    [ -n "$cap_max" ] || cap_max="$fcc"
    if [ -z "$soh" ] && [ -n "$fcc" ] && [ -n "$cap_max" ] && [ "$cap_max" -gt 0 ] 2>/dev/null; then
        soh=$((fcc * 100 / cap_max))
    fi
    rm_mah=$(cat /sys/class/oplus_chg/battery/battery_rm 2>/dev/null | tr -d '\r\n')
    printf '{"soh":"%s","cycles":"%s","fcc":"%s","max":"%s","rm":"%s"}' \
        "${soh:-?}" "${cyc:-?}" "${fcc:-?}" "${cap_max:-?}" "${rm_mah:-?}"
}

cmd_status() {
    load_conf
    anim_live=$(getprop persist.sys.oplus.anim_level 2>/dev/null)
    classic_live=$(getprop persist.sys.oplus.classic_anim_level 2>/dev/null)
    ripple_prop=$(getprop persist.sys.requaza.charge_ripple 2>/dev/null)
    brand_live=$(getprop ro.oplus.image.system_ext.brand 2>/dev/null)
    red_one_sys=$(settings get system oneplus_red_one_enable 2>/dev/null)
    gauss_live=$(getprop debug.systemui.gaussblur_level 2>/dev/null)
    aod_ws=$(settings get secure oplus_keyguard_workshop_aod_support 2>/dev/null)
    dns_live=$(settings get global private_dns_mode 2>/dev/null)
    dns_host=$(settings get global private_dns_specifier 2>/dev/null)
    peak_hz=$(settings get system peak_refresh_rate 2>/dev/null)
    oplus_rr=$(settings get secure oplus_customize_screen_refresh_rate 2>/dev/null)
    afp_raw=$(timeout 6 content query --uri "$URI" --user 0 --projection featurename:parameters --where "featurename IN ('os.personalization.theme.inspiration_aod.disable','com.android.systemui.kg_light_os_level')" 2>/dev/null || echo "")
    if [ -z "$afp_raw" ]; then
        aod_insp_dis="BUSY"
        kg_los="BUSY"
    else
        aod_insp_dis=$(printf '%s\n' "$afp_raw" | awk 'index($0,"inspiration_aod.disable,"){s=$0;sub(/^.*parameters=/,"",s);sub(/, lists=.*$/,"",s);print s;f=1;exit}END{if(!f)print "ABSENT"}')
        kg_los=$(printf '%s\n' "$afp_raw" | awk 'index($0,"kg_light_os_level,"){s=$0;sub(/^.*parameters=/,"",s);sub(/, lists=.*$/,"",s);print s;f=1;exit}END{if(!f)print "ABSENT"}')
    fi
    model=$(getprop ro.product.model 2>/dev/null)
    sdk=$(getprop ro.build.version.sdk 2>/dev/null)
    bat=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "?")
    bat_health=$(read_bat_health)

    sysui_pid=$(pidof com.android.systemui 2>/dev/null | awk '{print $1}')
    zygisk_map=0
    if [ -n "$sysui_pid" ] && grep -qE "oplus_anim3_fp_wave|arm64-v8a\.so" "/proc/$sysui_pid/maps" 2>/dev/null; then
        zygisk_map=1
    elif grep -q "oplus_anim3_fp_wave" /data/adb/zygisksu/modules_info 2>/dev/null; then
        zygisk_map=2
    fi

    wl_json="[]"
    if [ -s "$WLFILE" ] && [ ! -L "$WLFILE" ]; then
        wl_json=$(awk '
            /^[[:space:]]*($|#)/ { next }
            { gsub(/[[:space:]]/, ""); if ($0 ~ /^[A-Za-z0-9._]+$/) items[++n] = "\"" $0 "\"" }
            END {
                printf "["
                for (i = 1; i <= n; i++) printf "%s%s", (i > 1 ? "," : ""), items[i]
                printf "]"
            }
        ' "$WLFILE")
    fi

    orig_b=$(read_orig_brand)
    aod_applied=$(cat "$RTDIR/st.aod" 2>/dev/null || printf '%s' "$AOD_SMOOTH")
    ver=$(sed -n 's/^version=//p' "$MODDIR/module.prop" 2>/dev/null | head -n1 | tr -d '\r\n')
    red_merged_old=0
    [ -d /data/adb/modules/oneplus_red_one_clock ] && [ ! -e /data/adb/modules/oneplus_red_one_clock/remove ] && red_merged_old=1

    printf '{'
    printf '"config":{"ANIM_LEVEL":"%s","FINGERPRINT_WAVE":"%s","CHARGE_RIPPLE":"%s","AOD_SMOOTH":"%s","RED_ONE_CLOCK":"%s","UI_BLUR":"%s","FAST_DOZE":"%s","GMS_TELEMETRY":"%s","OEM_TELEMETRY":"%s","TRACE_SILENCER":"%s","DNS_MODE":"%s","REFRESH_MODE":"%s"},' \
        "$ANIM_LEVEL" "$FINGERPRINT_WAVE" "$CHARGE_RIPPLE" "$AOD_SMOOTH" "$RED_ONE_CLOCK" "$UI_BLUR" "$FAST_DOZE" "$GMS_TELEMETRY" "$OEM_TELEMETRY" "$TRACE_SILENCER" "$DNS_MODE" "$REFRESH_MODE"
    printf '"whitelist":%s,' "$wl_json"
    printf '"bat_health":%s,' "$bat_health"
    printf '"live":{"version":"%s","model":"%s","sdk":"%s","battery":"%s","anim_level":"%s","classic_anim":"%s","charge_ripple":"%s","brand":"%s","orig_brand":"%s","red_one_sys":"%s","gauss":"%s","aod_workshop":"%s","aod_applied":"%s","aod_insp_dis":"%s","kg_light_os":"%s","dns_mode":"%s","dns_host":"%s","peak_hz":"%s","oplus_rr":"%s","zygisk_state":%s,"old_red_clock_installed":%s}' \
        "${ver:-v3.0.3}" "$model" "$sdk" "$bat" "$anim_live" "$classic_live" "$ripple_prop" "$brand_live" "$orig_b" "$red_one_sys" "$gauss_live" "$aod_ws" "$aod_applied" "$aod_insp_dis" "$kg_los" "${dns_live:-?}" "${dns_host:-null}" "${peak_hz:-?}" "${oplus_rr:-?}" "$zygisk_map" "$red_merged_old"
    printf '}\n'
}

cmd_wakelocks() {
    pkgs_tmp="$RTDIR/pkgs.list.tmp.$$"
    mkdir -p "$RTDIR"
    safe_rm_link "$pkgs_tmp"
    [ -r /data/system/packages.list ] && awk '{print $2, $1}' /data/system/packages.list > "$pkgs_tmp" 2>/dev/null || : > "$pkgs_tmp"
    dumpsys batterystats 2>/dev/null | awk -v pfile="$pkgs_tmp" '
        BEGIN {
            uidmap["0"] = "root"
            uidmap["1000"] = "android.system"
            uidmap["1001"] = "android.radio"
            while ((getline line < pfile) > 0) {
                split(line, f, " ")
                u = int(f[1]); pkg = f[2]
                user = int(u / 100000); appid = u % 100000
                if (appid >= 10000) tag = "u" user "a" (appid - 10000)
                else tag = u ""
                if (!(tag in uidmap)) uidmap[tag] = pkg
            }
            close(pfile)
        }
        /All partial wake locks:/ { in_sec = 1; next }
        in_sec && /^[[:space:]]*$/ { exit }
        in_sec && /Wake lock / {
            sub(/^[[:space:]]*Wake lock /, "")
            sp = index($0, " ")
            if (sp <= 0) next
            uid = substr($0, 1, sp - 1)
            rest = substr($0, sp + 1)
            col = index(rest, ": ")
            if (col <= 0) next
            tag = substr(rest, 1, col - 1)
            dur = substr(rest, col + 2)
            sub(/ max=.*$/, "", dur)
            sub(/ realtime.*$/, "", dur)
            gsub(/["\\]/, "", tag); gsub(/["\\]/, "", dur)
            pkg = (uid in uidmap) ? uidmap[uid] : ("uid:" uid)
            items[++n] = sprintf("{\"uid\":\"%s\",\"pkg\":\"%s\",\"tag\":\"%s\",\"dur\":\"%s\"}", uid, pkg, tag, dur)
            if (n >= 8) exit
        }
        END {
            printf "["
            for (i = 1; i <= n; i++) printf "%s%s", (i > 1 ? "," : ""), items[i]
            printf "]\n"
        }
    '
    rm -f "$pkgs_tmp"
}

cmd_check_update() {
    url=$(sed -n 's/^updateJson=//p' "$MODDIR/module.prop" 2>/dev/null | head -n1 | tr -d '\r\n')
    cur_ver=$(sed -n 's/^version=//p' "$MODDIR/module.prop" 2>/dev/null | head -n1 | tr -d '\r\n')
    cur_code=$(sed -n 's/^versionCode=//p' "$MODDIR/module.prop" 2>/dev/null | head -n1 | tr -d '\r\n')
    case "$url" in
        https://*) ;;
        *) printf '{"ok":0,"error":"no_url"}\n'; return 0 ;;
    esac
    body=""
    if [ -x /system/bin/curl ]; then
        body=$(/system/bin/curl -fsSL --max-time 6 "$url" 2>/dev/null) || body=""
    fi
    if [ -z "$body" ] && [ -x /data/adb/ksu/bin/busybox ]; then
        body=$(/data/adb/ksu/bin/busybox wget -qO- -T 6 "$url" 2>/dev/null) || body=""
    fi
    if [ -z "$body" ]; then
        printf '{"ok":0,"error":"offline"}\n'
        return 0
    fi
    r_ver=$(printf '%s\n' "$body" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
    r_code=$(printf '%s\n' "$body" | sed -n 's/.*"versionCode"[[:space:]]*:[[:space:]]*\([0-9]*\).*/\1/p' | head -n1)
    r_zip=$(printf '%s\n' "$body" | sed -n 's/.*"zipUrl"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
    case "$r_code" in ''|*[!0-9]*) r_code=0 ;; esac
    case "$cur_code" in ''|*[!0-9]*) cur_code=0 ;; esac
    has=0
    [ "$r_code" -gt "$cur_code" ] 2>/dev/null && has=1
    printf '{"ok":1,"current_version":"%s","current_code":%s,"remote_version":"%s","remote_code":%s,"has_update":%s,"zip_url":"%s"}\n' \
        "$cur_ver" "$cur_code" "${r_ver:-?}" "$r_code" "$has" "$r_zip"
}

cmd_export_conf() {
    load_conf
    save_conf
    tmp="${EXPORT_FILE}.tmp.$$"
    safe_rm_link "$tmp"
    safe_rm_link "$EXPORT_FILE"
    {
        echo "# REQUAZA_BOX_BACKUP_V1"
        cat "$CONF"
        echo "#WHITELIST#"
        if [ -s "$WLFILE" ] && [ ! -L "$WLFILE" ]; then
            while IFS= read -r pkg || [ -n "$pkg" ]; do
                pkg=$(printf '%s' "$pkg" | tr -d ' \t\r')
                validate_pkg "$pkg" && printf '%s\n' "$pkg"
            done < "$WLFILE"
        fi
    } > "$tmp"
    mv -f "$tmp" "$EXPORT_FILE"
    chmod 0644 "$EXPORT_FILE" 2>/dev/null || true
    printf 'EXPORTED:%s\n' "$EXPORT_FILE"
}

cmd_import_conf() {
    [ -f "$EXPORT_FILE" ] && [ ! -L "$EXPORT_FILE" ] || { echo "NOT_FOUND"; exit 1; }
    hdr=$(head -n 1 "$EXPORT_FILE" 2>/dev/null | tr -d '\r')
    [ "$hdr" = "# REQUAZA_BOX_BACKUP_V1" ] || { echo "BAD_FORMAT"; exit 1; }
    load_conf
    in_wl=0
    wl_tmp="$WLFILE.tmp.$$"
    safe_rm_link "$wl_tmp"
    : > "$wl_tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        line=$(printf '%s' "$line" | tr -d '\r')
        case "$line" in
            "# REQUAZA_BOX_BACKUP_V1"|"") continue ;;
            "#WHITELIST#") in_wl=1; continue ;;
        esac
        if [ "$in_wl" = "1" ]; then
            pkg=$(printf '%s' "$line" | tr -d ' \t')
            validate_pkg "$pkg" && printf '%s\n' "$pkg" >> "$wl_tmp"
        else
            k="${line%%=*}"; v="${line#*=}"
            validate_setting "$k" "$v" && eval "$k=\$v"
        fi
    done < "$EXPORT_FILE"
    save_conf
    atomic_move "$wl_tmp" "$WLFILE" 0644
    apply_all "" force
    echo "IMPORTED"
}

cmd_summary() {
    load_conf
    ver=$(sed -n 's/^version=//p' "$MODDIR/module.prop" 2>/dev/null | head -n1 | tr -d '\r\n')
    model=$(getprop ro.product.model 2>/dev/null)
    sdk=$(getprop ro.build.version.sdk 2>/dev/null)
    bat=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null || echo "?")
    anim_live=$(getprop persist.sys.oplus.anim_level 2>/dev/null)
    classic_live=$(getprop persist.sys.oplus.classic_anim_level 2>/dev/null)
    brand_live=$(getprop ro.oplus.image.system_ext.brand 2>/dev/null)
    peak_hz=$(settings get system peak_refresh_rate 2>/dev/null)
    peak_hz=${peak_hz%%.*}
    dns_live=$(settings get global private_dns_mode 2>/dev/null)
    wl_cnt=0
    [ -s "$WLFILE" ] && wl_cnt=$(awk '!/^[[:space:]]*($|#)/{c++}END{print c+0}' "$WLFILE")
    sysui_pid=$(pidof com.android.systemui 2>/dev/null | awk '{print $1}')
    z_txt="STANDBY (Soft Restart needed)"
    if [ -n "$sysui_pid" ] && grep -qE "oplus_anim3_fp_wave|arm64-v8a\.so" "/proc/$sysui_pid/maps" 2>/dev/null; then
        [ "$CHARGE_RIPPLE" = "1" ] && z_txt="ACTIVE in SystemUI" || z_txt="Loaded (Ripple OFF)"
    elif grep -q "oplus_anim3_fp_wave" /data/adb/zygisksu/modules_info 2>/dev/null; then
        z_txt="PENDING (Reload SystemUI)"
    fi
    soh=$(cat /sys/class/oplus_chg/battery/battery_soh 2>/dev/null | tr -d '\r\n')
    cyc=$(cat /sys/class/oplus_chg/battery/battery_cc 2>/dev/null | tr -d '\r\n')
    [ -n "$cyc" ] || cyc=$(cat /sys/class/power_supply/battery/cycle_count 2>/dev/null | tr -d '\r\n')
    fcc=$(cat /sys/class/oplus_chg/battery/battery_fcc 2>/dev/null | tr -d '\r\n')
    [ -n "$fcc" ] || fcc=$(read_mah /sys/class/power_supply/battery/charge_full)
    cap_max=$(read_mah /sys/class/power_supply/battery/charge_full_design)
    [ -n "$cap_max" ] || cap_max="$fcc"

    printf '  Version     : %s · %s (SDK %s)\n' "${ver:-v3.0.3}" "${model:-?}" "${sdk:-?}"
    printf '  Battery     : %s%% · SOH %s%% · %s cycles · %s/%s mAh\n' "${bat:-?}" "${soh:-?}" "${cyc:-?}" "${fcc:-?}" "${cap_max:-?}"
    printf '  Motion      : Anim L%s · Refresh %s (%sHz) · Blurs %s\n' "${anim_live:-$ANIM_LEVEL}" "$REFRESH_MODE" "${peak_hz:-?}" "$UI_BLUR"
    printf '  Visuals     : FP Wave %s · Charging Ripple %s\n' "$([ "$classic_live" = "1" ] && echo ON || echo OFF)" "$z_txt"
    printf '  Lockscreen  : Red 1 Clock %s (brand: %s) · Smooth AOD %s\n' "$([ "$RED_ONE_CLOCK" = "1" ] && echo ON || echo OFF)" "${brand_live:-?}" "$([ "$AOD_SMOOTH" = "1" ] && echo ON || echo OFF)"
    printf '  Privacy/Net : Doze %s (%s exempt) · GMS %s · OEM %s · DNS %s\n' "$([ "$FAST_DOZE" = "1" ] && echo ON || echo OFF)" "$wl_cnt" "$([ "$GMS_TELEMETRY" = "1" ] && echo ON || echo OFF)" "$([ "$OEM_TELEMETRY" = "1" ] && echo ON || echo OFF)" "${dns_live:-$DNS_MODE}"
}

case "${1:-status}" in
    status)
        cmd_status ;;
    set)
        load_conf
        key="$2"; val="$3"
        validate_setting "$key" "$val" || exit 1
        eval "$key=\$val"
        save_conf
        gen_sysprop
        case "$key" in
            REFRESH_MODE) apply_refresh; echo "APPLIED_LIVE" ;;
            DNS_MODE) apply_dns; echo "APPLIED_LIVE" ;;
            FAST_DOZE) apply_fast_doze; echo "APPLIED_LIVE" ;;
            GMS_TELEMETRY) apply_gms_telemetry; echo "APPLIED_LIVE" ;;
            OEM_TELEMETRY) apply_oem_telemetry; echo "APPLIED_LIVE" ;;
            TRACE_SILENCER) apply_trace_silencer; echo "APPLIED_LIVE" ;;
            *) echo "SAVED_NEED_UI" ;;
        esac ;;
    apply)
        apply_all "$@"
        echo "APPLIED" ;;
    restart_ui)
        restart_ui
        echo "RESTARTED" ;;
    soft_restart)
        (sleep 1; setprop ctl.restart zygote) >/dev/null 2>&1 &
        echo "RESTARTING" ;;
    gen_sysprop)
        gen_sysprop ;;
    post_fs)
        load_conf
        gen_sysprop
        [ "$AOD_SMOOTH" = "1" ] && bind_xml_aod || true ;;
    wakelocks)
        cmd_wakelocks ;;
    summary)
        cmd_summary ;;
    check_update)
        cmd_check_update ;;
    export_conf)
        cmd_export_conf ;;
    import_conf)
        cmd_import_conf ;;
    restore)
        unbind_xml_aod
        restore_afp
        RED_ONE_CLOCK=0; apply_red_one
        FAST_DOZE=0; apply_fast_doze
        GMS_TELEMETRY=0; apply_gms_telemetry
        OEM_TELEMETRY=0; apply_oem_telemetry
        TRACE_SILENCER=0; apply_trace_silencer
        DNS_MODE=stock; apply_dns
        REFRESH_MODE=stock; apply_refresh
        rp persist.sys.oplus.anim_level 3
        rp persist.sys.oplus.upgrade_anim_level 3
        rp_del persist.sys.oplus.classic_anim_level
        rp_del persist.sys.requaza.charge_ripple
        rp_del persist.sys.wallpaperanimation.enable
        rp debug.systemui.gaussblur_level 3
        rp ro.oplus.display.disable.volume_blur 1
        rp ro.launcher.blur.appLaunch 0
        rp persist.sys.oplus.systemui.dynamic_blur false
        rp persist.sys.drag.blur 0
        rp persist.sys.oost.launcher_force_blur 0
        echo "RESTORED" ;;
    wl_add)
        pkg=$(printf '%s' "${2:-}" | tr -d ' \t\r')
        validate_pkg "$pkg" || { echo "INVALID"; exit 1; }
        safe_rm_link "$WLFILE"
        tmp="$WLFILE.tmp.$$"
        { [ -f "$WLFILE" ] && cat "$WLFILE"; } > "$tmp"
        if ! grep -qxF "$pkg" "$tmp" 2>/dev/null; then
            printf '%s\n' "$pkg" >> "$tmp"
        fi
        atomic_move "$tmp" "$WLFILE" 0644
        dumpsys deviceidle whitelist +"$pkg" >/dev/null 2>&1 || true
        am set-standby-bucket "$pkg" active >/dev/null 2>&1 || true
        appops set "$pkg" RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1 || true
        echo "ADDED" ;;
    wl_del)
        pkg=$(printf '%s' "${2:-}" | tr -d ' \t\r')
        [ -n "$pkg" ] && [ -f "$WLFILE" ] && [ ! -L "$WLFILE" ] || { echo "OK"; exit 0; }
        tmp="$WLFILE.tmp.$$"
        awk -v p="$pkg" '$0 != p { print }' "$WLFILE" > "$tmp" && atomic_move "$tmp" "$WLFILE" 0644
        dumpsys deviceidle whitelist -"$pkg" >/dev/null 2>&1 || true
        echo "REMOVED" ;;
    wl_apps)
        pm list packages -3 2>/dev/null | sed 's/^package://' | sort ;;
    *)
        echo "Usage: control.sh status|set|apply|restart_ui|soft_restart|wakelocks|check_update|export_conf|import_conf|wl_add|wl_del|wl_apps|restore" >&2
        exit 1 ;;
esac
