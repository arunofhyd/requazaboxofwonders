<div align="center">

# ✨ Requaza's Box of Wonders

### Battery-First ColorOS / OxygenOS / Realme UI Customization & Power Suite

[![Release](https://img.shields.io/github/v/release/arunofhyd/requazaboxofwonders?style=flat-square&color=111827)](https://github.com/arunofhyd/requazaboxofwonders/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/arunofhyd/requazaboxofwonders/total?style=flat-square&color=2563eb)](https://github.com/arunofhyd/requazaboxofwonders/releases)
[![KernelSU](https://img.shields.io/badge/KernelSU-Supported-2ea043?style=flat-square)](https://github.com/tiann/KernelSU)
[![Magisk](https://img.shields.io/badge/Magisk-Zygisk-00B0FF?style=flat-square)](https://github.com/topjohnwu/Magisk)
[![APatch](https://img.shields.io/badge/APatch-Supported-f97316?style=flat-square)](https://github.com/bmax121/APatch)
[![Telegram](https://img.shields.io/badge/Telegram-%40Requaza-26A5E4?style=flat-square&logo=telegram&logoColor=white)](https://t.me/Requaza)

[Features](#features) • [Installation](#installation) • [How Controls Work](#live-apply-vs-systemui-reload) • [Compatibility](#compatibility) • [OTA Updates](#ota-updates) • [FAQ](#faq)

</div>

---

## Overview

**Requaza's Box of Wonders** lets you keep stock **Level 3** battery efficiency without giving up flagship animations, lockscreen styling, or smart battery optimizations — all controlled through a clean, dark/light-themed **WebUI** with zero PC required after flashing.

---

## Features

### Visuals, Motion & Display

| Feature | What It Does | Requirement |
|---------|--------------|-------------|
| 🎚️ **Animation Level (`1 / 2 / 3`)** | Switch global ColorOS motion between **Flagship (`1`)**, **Balanced (`2`)**, and **Battery (`3`)** anytime. | Apply & Reload UI |
| 🌊 **Wavy Fingerprint Ripple** | Enables fluid optical fingerprint ripples (`classic_anim_level=1`) on **any animation level**. | Apply & Reload UI |
| ⚡ **Charging Water Ripple** | Native **Zygisk v4** (`arm64-v8a.so`) hook inside `com.android.systemui` restoring plug-in water ripples on **any animation level**. | Zygisk + Soft Restart / Reboot |
| ✨ **Smooth AOD & Unlock** | Unlocks AOD Canvas, panoramic AOD, wallpaper blur/matting, and removes LightOS limits via `AppFeatureProvider` + `com.oplus.app-features.xml` bind mount. | Apply & Reload UI |
| 🔴 **OnePlus Red "1" Clock** | Spoofs `ro.oplus.image.system_ext.brand=oneplus` & sets `oneplus_red_one_enable=1` while backing up your original brand (`orig_brand.txt`). | Apply & Reload UI |
| 🫧 **Blur Profile (`Battery` / `Glass`)** | Toggle between **Battery Blurs** (low GPU load) and **Glass Blurs** (full live SystemUI/launcher blurs). | Apply & Reload UI |
| 🔄 **Refresh Rate Presets** | Switch between **Stock Auto**, **Lock Max Hz**, and **60Hz Eco** while keeping ColorOS Settings (`oplus_customize_screen_refresh_rate`) in sync. | Instant Live Apply |

### Battery, Privacy & Diagnostics

| Feature | What It Does | Safety |
|---------|--------------|--------|
| 🔋 **Dedicated Battery Box** | Shows real kernel **Battery Health (`SOH %`)**, **Charge Cycles**, and **Estimated Capacity / Design Max (`mAh`)**. | Read-only telemetry |
| 😴 **Fast Deep Doze** | Shortens idle delays and enables app freezer + Wi-Fi scan throttling while honoring your exempt list. | Safe (auto-backed up) |
| 🛡️ **Doze Exempt Apps (`Whitelist`)** | Starts empty (`0` apps). Add any browser, messenger, or work app manually or via the **Browse** picker so Doze never kills it. | Per-user whitelist |
| 📊 **GMS Telemetry Trim** | Stops Google Play Services ad/analytics uploaders (`Analytics`, `Clearcut`, `Eastworld`, etc.). | **Push, Maps & Pay keep working** |
| 🧩 **OEM Analytics Trim** | Disables non-persistent telemetry loggers (`DCS Stats`, `LogKit`, `Google Feedback`). Leaves `Athena`, `Olc`, and OTA untouched. | Safe & reversible |
| 🔇 **Trace & Log Silencer** | Disables kernel `ftrace`, ramdumps, and noisy verbose framework debug logs to reduce background I/O. | Safe & reversible |
| 🌐 **Private DNS Presets** | One-tap encrypted DNS (`Stock`, `AdGuard`, `Cloudflare`, `Quad9`, `Off`) for battery-free tracker/ad filtering. | Instant Live Apply |
| 📡 **Wakelock Radar** | Scans partial wake locks from `dumpsys batterystats` mapped to readable package names to spot battery drainers fast. | On-demand scan |

### Utilities & Recovery

- ▶️ **KernelSU Action Button (`action.sh`)**: Tap the Play/Run button on the module card to re-apply your saved profile and print a clean 6-line live status & battery audit.
- 💾 **Export / Import Backup**: Save or restore your config + exempt app list to `/sdcard/Download/requaza_box_backup.conf`.
- 🔍 **In-WebUI OTA Check**: Checks `updateJson` cleanly over HTTPS and surfaces a **`NEW vX.Y.Z`** badge when an update drops.
- 🔁 **Soft Restart (Temp-Root Safe)**: Restarts Android userspace (`zygote`) safely without doing a full hardware reboot that drops temp root.
- ♻️ **One-Tap Restore Stock**: Cleanly reverts brand spoofing, Red 1 clock, AOD overrides, Doze, telemetry trims, DNS, refresh rate, and blurs back to saved stock defaults.

---

## Live-Apply vs SystemUI Reload

- **Applies instantly on tap (no UI reload needed):** `Refresh Rate`, `Private DNS`, `Fast Deep Doze`, `GMS Telemetry Trim`, `OEM Analytics Trim`, `Trace & Log Silencer`, and **Doze Exempt Apps**.
- **Batched until you tap `Apply & Reload SystemUI`:** `Animation Level`, `Wavy Fingerprint`, `Charging Water Ripple`, `Smooth AOD & Unlock`, `OnePlus Red "1" Clock`, and `Blurs`.

---

## Compatibility

- **Supported Platforms:** **ARM64** devices running **OPPO ColorOS**, **OnePlus OxygenOS**, or **Realme UI** on **KernelSU** / **Magisk** / **APatch** (with Zygisk / Zygisk Next for charging ripple).
- **OnePlus Devices:** Stock OnePlus ROMs already ship with `brand=oneplus`, so the **OnePlus Red "1" Clock** spoof isn't needed there (`orig_brand` stays safe).
- **Hardware Note on Smooth AOD (`aod_workshop`):** Software AOD canvas, wallpaper depth blur/matting, and LightOS removal apply cleanly across ColorOS devices. Hardware seamless LTPO panel morphing (`oplus_keyguard_workshop_aod_support`) still depends on the device's display panel HAL (`IDisplayPanelFeature`).

---

## Installation

1. Download the latest `Requaza_Box_of_Wonders_v*.zip` from [Releases](https://github.com/arunofhyd/requazaboxofwonders/releases/latest).
2. Flash in **KernelSU**, **Magisk** (with Zygisk enabled), or **APatch**.
3. Reboot (or **Soft Restart** if you are on temporary root).
4. Open **WebUI** from your root manager to configure toggles.

> [!NOTE]
> **Magisk users:** Install [KsuWebUI](https://github.com/KOWX712/KsuWebUIStandalone/releases) or [WebUI-X](https://github.com/MMRLApp/WebUI-X-Portable/releases) to open the WebUI.

> [!TIP]
> **Upgrading from an older version or standalone `oneplus_red_one_clock`?** Upgrading automatically preserves `config.conf`, `doze_whitelist.txt`, and `backup/` (`orig_brand.txt`, `stock_red_one.txt`).

---

## OTA Updates

[module.prop](module.prop) points `updateJson` to [`update.json`](https://raw.githubusercontent.com/arunofhyd/requazaboxofwonders/main/update.json). When a newer release is published, KernelSU/Magisk displays an **Update** button directly on the module card (and WebUI shows an update pill), keeping all your settings and Doze whitelist intact.

---

## FAQ

<details>
<summary><b>Will Doze Exempt Apps ship with pre-added personal apps?</b></summary>

No. `doze_whitelist.txt` ships completely empty (`0` apps) cleanly for everyone. Only apps you manually add stay preserved across your own upgrades.

</details>

<details>
<summary><b>If I do a full reboot on Temp Root, what stays vs what resets?</b></summary>

- **Stays without root:** Persistent `persist.sys.*` properties (`anim_level`, `classic_anim_level`), Fast Doze & Doze Exempt Apps, GMS/OEM disabled components, Private DNS, Refresh Rate, and `AppFeatureProvider` database flags.
- **Needs root re-applied:** Zygisk Charging Water Ripple hook (`arm64-v8a.so`), `ro.oplus.image.system_ext.brand=oneplus` (Red 1 Clock), `debug.*` props, and the `com.oplus.app-features.xml` bind mount. Once you re-enable temp root and Soft Restart, everything loads right back automatically.

</details>

<details>
<summary><b>How do I completely return to stock?</b></summary>

Tap **`Restore`** inside WebUI (or uninstall the module in KernelSU/Magisk, which automatically runs `uninstall.sh` -> `control.sh restore`) before rebooting.

</details>

---

**Author:** Requaza · **Telegram:** [@Requaza](https://t.me/Requaza)
