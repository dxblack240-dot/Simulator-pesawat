# Development Report — SKYBOUND: Open World Flight Simulator

## Ringkasan Pelaksanaan Bertahap (FASE 1 – FASE 10)
Proyek ini dibangun secara bertahap dan terstruktur dari riset hingga pengemasan:

1. **FASE 1 — Research & Planning:** Riset dokumentasi resmi Godot 4, referensi open-source simulasi penerbangan (`rlefko/flight-simulator`, `jeanjerome/OpenSkyFlight`, `adithya-s-k/RCForge`), serta *agent skills* (`awesome-gamedev-agent-skills`), menghasilkan `docs/REFERENCES.md`, `docs/GDD.md`, dan `docs/TDD.md`.
2. **FASE 2 — Project Foundation:** Konfigurasi `project.godot` (`GL Compatibility`, `1280x720` `canvas_items/expand` Landscape), layout bus audio (`default_bus_layout.tres`), 4 *autoload* (`SaveManager`, `AudioManager`, `GameManager`, `MissionManager`), serta generator tekstur & audio prosedural.
3. **FASE 3 — Core Airplane & Flight System:** Implementasi 6 resource pesawat (`.tres`) dan `AircraftController.gd` (`CharacterBody2D` `MOTION_MODE_FLOATING`) mencakup *throttle*, *rudder*, *takeoff*, *landing*, *stall*, bahan bakar, *crash*, *FlightCamera* look-ahead, dan partikel VFX.
4. **FASE 4 — Open World & Airports:** `WorldGenerator.gd` berbasis `FastNoiseLite`, `WorldChunk` pooling (`3x3` aktif), `AirportController` dengan runway/taxiway/apron/hangar/terminal/refuel pad untuk 12 bandara, dan awan parallax.
5. **FASE 5 — Navigation, HUD & Multi-Touch Controls:** `VirtualJoystick` kiri & `ThrottleSlider` kanan dengan pelacakan `touch_index` independen, `Minimap` radar, `WorldMapScreen` interaktif, dan `HUD` *event-driven*.
6. **FASE 6 — Mission, Economy, Hangar & Menus:** Generator 8 tipe misi di `MissionManager.gd`, `MissionBoard`, `HangarMenu` (beli & upgrade 6 pesawat), `MainMenu`, `PauseMenu`, `SettingsMenu`, dan integrasi penuh di `Main.gd`.
7. **FASE 7 & 8 — Android Optimization & Export Config:** Penambahan `MAX_CACHED_CHUNKS = 25` pada `WorldGenerator.gd`, efek *WaterSprayParticles*, `export_presets.cfg` Android ARM64/ARMv7, serta `.github/workflows/build_android.yml`.
8. **FASE 9 & 10 — Verification, Documentation & Packaging:** Audit statis 47 file (`0` missing `res://`, `0` API Godot 3.x), penyusunan laporan akhir, dan pengemasan ZIP siap impor.

## Keputusan Teknis Utama
- **Self-Contained Procedural Assets:** Tekstur pesawat/partikel dan audio mesin/angin/SFX dibuat secara prosedural dengan caching agar proyek 100% portabel, ringan di RAM Android (3 GB+), dan bebas risiko aset hilang.
- **Chunk Streaming + Bounded Cache:** Menggabungkan *chunk pooling* (`3x3` aktif) dan batas cache 25 tekstur untuk menjaga stabilitas 30–60 FPS di perangkat Android entry-level hingga menengah.

## Update Tambahan — Character On-Foot & Aircraft Interaction

- `PlayerCharacter3D.tscn` + `PlayerCharacter3D.gd`: karakter third-person berbasis `CharacterBody3D`, collision capsule, kamera follow, terrain-height following, keyboard WASD, dan input D-pad Android.
- `Main.gd`: state enter/exit, validasi pesawat berhenti/grounded/engine OFF saat masuk maupun keluar, spawn karakter di samping pesawat, dan perpindahan target world streaming.
- `AircraftController3D.gd`: `pilot_controlled` gate untuk menghentikan input dan simulasi pesawat saat karakter berjalan.
- `HUD.gd` + `HUD.tscn`: tombol keluar/masuk pesawat, D-pad sentuh, dan pergantian otomatis antara flight controls dan on-foot controls.
- Verifikasi paket: semua referensi `res://` yang terdeteksi tersedia dan ZIP lulus `unzip -t`. Pengujian parser/runtime Godot serta perangkat Android belum dijalankan karena executable Godot tidak tersedia di lingkungan build.
