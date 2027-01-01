# Requaza's Box of Wonders — Changelog

## v3.0.4
- **Universal Loading Indicators:** Added inline pure-CSS loading spinners + paint yields across all async actions (Private DNS, Refresh Rate, Animation Level, Blurs, all toggle switches, Whitelist Add/Remove/Browse, Restore, Soft Restart, Wakelock Radar, OTA Check, Backup/Import, and Apply & Reload SystemUI).

## v3.0.3
- **Persistent Pending Changes Dock:** Shows an accented pending-changes bar (`Pending: ...`) and pending count right on `Apply & Reload SystemUI` whenever SystemUI/motion toggles differ from active props/runtime state, persisting even across WebUI reloads until applied.

## v3.0.2
- **Standalone Battery Card:** Moved battery metrics into a dedicated **Battery** box (`HEALTH`, `CYCLES`, and `EST CAP / MAX` mAh).
- **Live-Apply System Toggles & ColorOS Refresh Sync:** Tapping `Refresh Rate`, `Private DNS`, `Fast Doze`, `GMS Trim`, `OEM Trim`, or `Trace Silencer` now applies live immediately; `Refresh Rate` syncs ColorOS's `oplus_customize_screen_refresh_rate` setting (`0` Auto / `2` 60Hz / `3` 120Hz) alongside AOSP `DisplayManager`.
- **WebUI Spinners & Action Summary:** Added pure-CSS loading spinners to `Wakelock Radar`, `Check Updates`, `Export`, and `Import`; upgraded `action.sh` to print a readable 6-line live system audit.

## v3.0.1
- **Security Hardening:** Strict package & config key validation (`validate_pkg`, `validate_setting`), symlink guards (`safe_rm_link`), and atomic file writes across `control.sh`.
- **KernelSU Action (`action.sh`):** Tapping the module Run button applies the active profile and prints live status.
- **In-WebUI OTA Check:** Reads `updateJson` directly to show an update pill when a newer release exists.
- **Battery Health & Wakelock Radar:** Reads kernel battery health (`SOH %`, cycles, `FCC mAh`) and maps top partial wakelocks to app packages.
- **OEM Analytics Blocker:** Safely disables non-persistent OPlus/Google analytics loggers (`com.oplus.statistics.rom`, `com.oplus.logkit`, `com.google.android.feedback`) with stock restore.
- **Private DNS & Refresh Rate Presets:** Switch `Private DNS` (`Stock`, `AdGuard`, `Cloudflare`, `Quad9`, `Off`) and `Refresh Rate` (`Stock`, `Max`, `60Hz Eco`) cleanly.
- **Backup / Import + Temp-Root Soft Restart:** Export/import `config.conf` + Doze whitelist to `/sdcard/Download/requaza_box_backup.conf`, plus Zygote soft-restart helper.
- Clarified Charging Water Ripple description works on any animation level.

## v3.0.0
- Added KernelSU / Magisk OTA `updateJson` support (`update.json` + `changelog.md`).
- Added automated GitHub Release workflow for tagged builds (`v*`).
- Improved stock hardware brand detection (`ro.product.brand` fallback) across OPPO, OnePlus, and Realme devices before backing up `orig_brand.txt`.
- Displays active module version dynamically in the WebUI header (`Requaza // Box · v3.0.0`).

## v2.1.0
- Rebranded to **Requaza's Box of Wonders** with streamlined ArtCraft-inspired Dark/Light (`THEME`) WebUI and single `Apply & Reload SystemUI` flow.
- Added **Doze Exempt Apps** whitelist manager (`wl_add`, `wl_del`, `wl_apps`) with app picker.
- Integrated custom **Zygisk v4** `arm64-v8a.so` hook (`RequazaZygisk`) restoring `OplusChargeAnimImpl.allowWaterWave()` charging water ripple while keeping Level 3 battery motion.
- Integrated **OnePlus Red "1" Clock**, **Smooth AOD & Unlock** tweaks, **Battery vs Glass** blur toggle, **Fast Doze**, **GMS Telemetry Blocker**, and **Trace Silencer**.

## v1.0.0
- Initial 6-file Level 3 battery + wavy fingerprint (`persist.sys.oplus.classic_anim_level=1`) module with Level 3 scrim blur locks.
