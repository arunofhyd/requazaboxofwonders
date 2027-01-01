# Requaza's Box of Wonders — Changelog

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
