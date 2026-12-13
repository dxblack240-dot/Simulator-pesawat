# Android Build Report — SKYBOUND: Open World Flight Simulator

## 1. Status Konfigurasi Ekspor
- **File Preset:** `export_presets.cfg` (`preset.0` — Android)
- **Package ID:** `com.skybound.flightsim`
- **Renderer:** `gl_compatibility` (dioptimalkan untuk kompatibilitas GPU Android luas)
- **Orientasi:** Landscape (`screen/immersive_mode=true`, `window/handheld/orientation=0`)
- **Arsitektur Target:** `armeabi-v7a` dan `arm64-v8a`
- **Filter Ekspor:** Mengecualikan `docs/*`, `tests/*`, `.github/*` agar ukuran APK minimal.
- **Status Kompilasi APK di Sandbox:** **NOT BUILT IN SANDBOX** (Godot binary & Android SDK tidak tersedia di lingkungan VM ini).

## 2. Cara Membangun APK Android

### Opsi A — Melalui Godot Engine 4 Editor (Lokal)
1. Buka proyek di **Godot 4.4+** dan pastikan **Android Export Templates** terpasang (`Editor -> Manage Export Templates`).
2. Pastikan Android SDK & `debug.keystore` sudah dikonfigurasi di `Editor -> Editor Settings -> Export -> Android`.
3. Buka `Project -> Export -> Android` → klik **Export Project** → simpan sebagai `build/skybound_android.apk`.

### Opsi B — Otomatis via GitHub Actions
Proyek telah menyertakan `.github/workflows/build_android.yml`. Cukup unggah isi folder `SkyboundFlightSim/` ke repositori GitHub Anda, lalu jalankan workflow **Build Android APK** di tab **Actions** untuk mengunduh artefak `skybound-android-apk`.
