# Requaza's Box of Wonders

All-in-one KernelSU & Magisk module for **ColorOS / OxygenOS / Realme UI** devices that keeps lightweight **Level 3** battery animations while selectively bringing back flagship visuals, lockscreen tweaks, privacy controls, and battery optimizations via a clean **WebUI**.

## Features

- **Animation Level (`1 / 2 / 3`) & Refresh Rate (`Stock / Max / 60Hz Eco`)**: Tune global motion tier and lock min/peak refresh rate.
- **Wavy Fingerprint Ripple**: Enables fluid wavy fingerprint animation (`persist.sys.oplus.classic_anim_level=1`) on any animation level.
- **Zygisk Charging Water Ripple**: Native Zygisk v4 hook (`arm64-v8a.so`) that returns `anim_level=1` selectively to `OplusChargeAnimImpl.allowWaterWave()` inside `com.android.systemui` on any animation level.
- **Smooth AOD & Unlock Transitions**: Unlocks `com.oplus.aod.canvas`, panoramic AOD, wallpaper blur/matting, and removes software LightOS locks via `AppFeatureProvider` + `com.oplus.app-features.xml` bind mount. *(Note: hardware LTPO panel seamless morph still depends on display panel HAL support — e.g. `oplus_keyguard_workshop_aod_support=0` on devices whose panel driver reports `feature=[0]`.)*
- **OnePlus Red "1" Lockscreen Clock**: Spoofs `ro.oplus.image.system_ext.brand=oneplus` + `oneplus_red_one_enable=1` while backing up stock brand (`orig_brand.txt`) for clean revert.
- **Blur Control (`Battery` vs `Glass`)**: Toggle SystemUI/volume/launcher blur between battery-saving off (`gaussblur_level=3`) and flagship translucent glass (`1`).
- **Battery, Privacy & DNS Suite**:
  - Frosty-inspired **Fast Doze**, **GMS Telemetry Blocker**, **OEM Analytics Blocker**, and **Trace Silencer**.
  - **Private DNS Presets** (`Stock Auto`, `AdGuard`, `Cloudflare`, `Quad9`, `Off`) with clean stock restore.
  - Interactive **Doze Exempt Apps** whitelist configurable from the WebUI (`0` apps exempt by default).
- **Kernel Battery Health, Wakelock Radar & Config Backup**:
  - Displays kernel battery `SOH %`, charge cycles, and capacity (`FCC`), plus on-tap **Wakelock Radar** mapped to app packages.
  - **Export / Import** settings & whitelist (`/sdcard/Download/requaza_box_backup.conf`), **Action button** (`action.sh`), in-WebUI **OTA check**, temp-root safe **Soft Restart**, and one-tap **Restore Stock**.

## Compatibility

- Designed for **ARM64** devices running **ColorOS / OxygenOS / Realme UI** with **KernelSU** (or **Magisk** + Zygisk / Zygisk Next).
- Stock OnePlus devices already ship with `brand=oneplus` so the Red 1 toggle is only needed on OPPO/Realme devices.

## OTA Updates

`module.prop` points `updateJson` to [`update.json`](https://raw.githubusercontent.com/arunofhyd/requazaboxofwonders/main/update.json). When a higher `versionCode` is published, KernelSU / Magisk displays an **Update** button directly on the module card and preserves `config.conf`, `doze_whitelist.txt`, and `backup/` across flashes.

**Author:** Requaza (`Telegram @Requaza`)
