# Technical Design Document (TDD) — SKYBOUND: Open World Flight Simulator

## 1. Spesifikasi Proyek & Pengaturan Godot 4
- **Engine:** Godot Engine 4.x (kompatibel Godot 4.3 – 4.8; standar GDScript 2.0)
- **Viewport & Scaling (`project.godot`):**
  - `window/size/viewport_width = 1280`
  - `window/size/viewport_height = 720`
  - `window/stretch/mode = "canvas_items"`
  - `window/stretch/aspect = "expand"`
  - `window/handheld/orientation = 0` (Landscape)
  - `input_devices/pointing/emulate_touch_from_mouse = true` (untuk kemudahan uji di desktop/editor)
- **Renderer Target Android:** `gl_compatibility` (Compatibility Renderer) sebagai default aman untuk perangkat Android entry-level hingga menengah (30–60 FPS konsisten, penggunaan VRAM/RAM minimal).

---

## 2. Arsitektur Folder (`res://`)

```text
res://
├── project.godot
├── export_presets.cfg
├── icon.svg
├── docs/
│   ├── REFERENCES.md
│   ├── GDD.md
│   └── TDD.md
├── assets/
│   ├── audio/            # Procedural/WAV SFX & menu BGM generator/files
│   ├── fonts/            # Theme resources
│   └── textures/         # Sprite pesawat, tileset/decal bandara, partikel, ikon UI (atau procedural Vector/Image)
├── data/
│   └── aircraft/         # 6 file .tres AircraftData (Cessna, Propeller, Passenger, Cargo, PrivateJet, CommercialJet)
├── scenes/
│   ├── main/             # Main.tscn (root manager)
│   ├── ui/               # MainMenu, HUD, PauseMenu, HangarMenu, WorldMapScreen, MissionBoard, SettingsMenu
│   ├── aircraft/         # Aircraft.tscn (CharacterBody2D + visuals + shadow + particles)
│   └── world/            # WorldManager.tscn, WorldChunk.tscn, Airport.tscn, CloudLayer.tscn
└── scripts/
    ├── autoload/         # GameManager.gd, AudioManager.gd, SaveManager.gd, MissionManager.gd
    ├── data/             # AircraftData.gd, AirportData.gd, MissionData.gd
    ├── aircraft/         # AircraftController.gd, FlightPhysics.gd
    ├── world/            # WorldManager.gd, WorldChunk.gd, AirportController.gd, WorldGenerator.gd
    ├── ui/               # HUDController.gd, VirtualJoystick.gd, ThrottleSlider.gd, Minimap.gd, WorldMapUI.gd, ...
    └── utils/            # MathUtils.gd, ProceduralAudio.gd, ProceduralTextures.gd
```

---

## 3. Autoloads (Singletons) & Tanggung Jawab

1. **`GameManager`**
   - Mengelola *game state* (`MENU`, `FLIGHT`, `PAUSED`, `CRASHED`, `HANGAR`).
   - Menyimpan referensi pesawat aktif, daftar pesawat terbuka, level upgrade tiap pesawat, uang (`money`), bandara terbuka (`unlocked_airports`), statistik penerbangan (`total_distance`, `total_flights`, `missions_completed`, `smooth_landings`), serta *settings* (volume Master/Music/SFX, `touch_sensitivity`, `landing_assist_enabled`).
   - Memancarkan sinyal perubahan state (`money_changed`, `aircraft_changed`, `stats_changed`, `settings_changed`) agar HUD selalu *event-driven*.
2. **`MissionManager`**
   - Menghasilkan dan mengelola 8 tipe misi secara dinamis berdasarkan bandara asal, bandara tujuan, dan pesawat yang dimiliki.
   - Melacak progres misi aktif (waypoint yang dilewati, timer untuk *Timed Delivery*, skor pendaratan untuk *Passenger Transport*, status *Emergency*).
3. **`SaveManager`**
   - Menyimpan & memuat progres pemain ke `user://skybound_save.json` menggunakan pola penulisan atomik (`.tmp` -> backup `.bak` -> rename).
   - Memiliki field `schema_version: int = 1`, validasi tipe data saat load, dan *fallback* ke backup atau state awal aman jika file korup.
4. **`AudioManager`**
   - Mengatur bus audio (`Master`, `Music`, `SFX`, `Engine`, `UI`), konversi slider linear kuadratik ke dB, serta pemutaran suara mesin dinamis (pitch & volume berdasar `throttle` dan `speed`) + peringatan (`stall`, `low_fuel`).

---

## 4. Model Data (`.tres` & `Resource`)

### `AircraftData` (`scripts/data/AircraftData.gd`)
```gdscript
class_name AircraftData extends Resource
@export var id: String
@export var display_name: String
@export var category: String # "Cessna", "Propeller", "Passenger", "Cargo", "PrivateJet", "CommercialJet"
@export var price: int
@export var max_speed: float
@export var min_cruise_speed: float
@export var takeoff_speed: float
@export var stall_speed: float
@export var acceleration: float
@export var deceleration: float
@export var brake_power: float
@export var turn_rate_deg: float
@export var rudder_ground_turn_deg: float
@export var climb_rate: float
@export var max_altitude: float
@export var fuel_capacity: float
@export var fuel_consumption_per_sec: float
@export var engine_efficiency: float
@export var min_runway_length: float
@export var cargo_capacity: int
@export var passenger_capacity: int
@export var primary_color: Color
@export var accent_color: Color
```

---

## 5. Model Fisika Penerbangan 2D Top-Down (`AircraftController.gd`)

Menggunakan `CharacterBody2D` dengan `motion_mode = CharacterBody2D.MOTION_MODE_FLOATING`:
- **Status Penerbangan (`FlightState`):** `GROUND_STOPPED`, `TAXIING`, `TAKEOFF_ROLL`, `AIRBORNE`, `LANDING_APPROACH`, `STALLING`, `CRASHED`.
- **Dinamika Kecepatan:**
  - `target_speed = throttle * effective_max_speed` (jika `engine_on == true`, else melambat karena *aerodynamic drag*).
  - Percepatan & perlambatan halus berbasis `dt`, ditambah pengurangan cepat saat `brake_pressed` di darat (`altitude <= 5.0`).
- **Dinamika Arah (Steering + Rudder):**
  - Di darat (`altitude < 10.0`): kecepatan putar menggunakan `rudder_ground_turn_deg` saat `speed > 5.0`.
  - Di udara: laju belok proporsional terhadap `turn_rate_deg * steering_input`, dengan *bank visual tilt* (skala X sprite sedikit menyempit & rotasi halus) dan pergeseran bayangan.
- **Dinamika Ketinggian (`altitude`, `0.0` – `max_altitude`):**
  - Saat `altitude == 0` dan `speed >= takeoff_speed` dan `throttle > 0.55`: transisi ke `AIRBORNE`, `altitude` naik sesuai `climb_rate`.
  - Saat `throttle < 0.30` atau **Landing Assist** aktif di dekat runway sejajar: `altitude` turun terarah menuju `0.0`.
  - **Stall Check:** Jika `altitude > 20.0` dan `speed < stall_speed`: aktifkan status `STALLING`, turun cepat (`sink_rate`), getaran kamera ringan, dan suara alarm.
  - **Touchdown Evaluation:** Saat `altitude` menyentuh `0.0`:
    - Cek apakah posisi berada di dalam area `Runway` bandara dan arah pesawat searah runway (toleransi sudut <= 30°), serta kecepatan mendarat aman (`<= takeoff_speed * 1.25`).
    - Jika terpenuhi -> **Safe/Smooth Landing**; jika di luar runway atau terlalu cepat -> kerusakan HP pesawat (atau *Crash* jika fatal).
- **Konsumsi Bahan Bakar:**
  - `consumption = (base_rate * (0.2 + 0.8 * throttle)) / engine_efficiency * dt`.
  - Jika `fuel <= 0`: `engine_on = false` otomatis, pesawat meluncur turun (*emergency glide*).

---

## 6. Arsitektur Open World & Chunk Streaming (`WorldManager.gd` & `WorldGenerator.gd`)

- **Sistem Koordinat Dunia:**
  - Ukuran 1 Chunk = `2048 x 2048` px.
  - Dunia terbentang dalam radius `-12` s/d `+12` chunk (`25 x 25` chunk = `51,200 x 51,200` px ruang terbang mulus).
- **Generasi Deterministik Ber-Seed:**
  - `WorldGenerator` menggunakan *2D value/simplex-like noise* deterministik berbasis fungsi hash integer/sin-free atau `FastNoiseLite` bawaan Godot 4 untuk menentukan ketinggian (*elevation*) dan kelembaban (*moisture*) setiap titik.
  - Memetakan nilai ke bioma: **Laut**, **Pantai**, **Kepulauan**, **Hutan**, **Kota**, **Gurun**, **Danau/Sungai**, **Pegunungan**.
  - **12 Bandara Tetap (Named Airports)** ditempatkan pada koordinat deterministik di seluruh dunia (International, Regional, dan Small Airstrip) sehingga rute misi, World Map, dan GPS selalu konsisten dan akurat.
- **Streaming & Optimasi Android (30–60 FPS):**
  - Hanya **3x3 (atau 5x3) chunk** di sekitar posisi kamera/pesawat yang di-instantiate atau aktif di SceneTree (`ACTIVE_CHUNK_RADIUS = 1` atau `2`).
  - Chunk yang keluar dari radius dilepas kembali ke **Object Pool** (`chunk_pool`) untuk menghindari alokasi memori berulang dan *GC spike* di Android RAM 3 GB.
  - Awan & partikel asap menggunakan pool berukuran tetap (*fixed-size pool*).

---

## 7. Sistem Input Multi-Touch Android (`VirtualJoystick.gd` & `ThrottleSlider.gd`)

- Menggunakan `_input(event)` / `_gui_input(event)` dengan pelacakan `event.index`:
  - `VirtualJoystick`: Menangkap sentuhan pada area kiri layar (`touch_index` disimpan saat `pressed == true`, diperbarui saat `InputEventScreenDrag` dengan `index` yang sama, dilepas saat `pressed == false`). Output berupa `Vector2` ternormalisasi dengan *radial deadzone* (`0.12`) dan *touch_sensitivity* dari `GameManager`.
  - `ThrottleSlider`: Menangkap sentuhan pada area kanan layar secara independen berdasarkan `index` tersendiri, sehingga pilot dapat membelokkan pesawat dan menggeser throttle **secara bersamaan**.
  - Mendukung juga kontrol keyboard (`W/S` atau `Up/Down` untuk Throttle, `A/D` atau `Left/Right` untuk Steering, `Space` untuk Brake, `E` untuk Engine, `L` untuk Landing Assist, `M` untuk Map) agar mudah diuji di desktop/emulator.

---

## 8. Skema Save Data (`SaveManager.gd`)

File `user://skybound_save.json`:
```json
{
  "schema_version": 1,
  "money": 1200,
  "selected_aircraft_id": "cessna_c12",
  "unlocked_aircraft": ["cessna_c12"],
  "aircraft_upgrades": {
    "cessna_c12": { "engine": 0, "fuel": 0, "handling": 0, "armor": 0 }
  },
  "unlocked_airports": ["skyhaven_intl", "palm_coast_reg", "coral_strip"],
  "current_airport_id": "skyhaven_intl",
  "stats": {
    "total_flights": 0,
    "total_distance_km": 0.0,
    "missions_completed": 0,
    "smooth_landings": 0
  },
  "settings": {
    "master_vol": 0.85,
    "music_vol": 0.65,
    "sfx_vol": 0.85,
    "touch_sensitivity": 1.0,
    "landing_assist": true
  }
}
```

---

## 9. Roadmap Implementasi (FASE 2 – FASE 10)

- **FASE 2 — Project Foundation:** `project.godot`, struktur folder, bus audio, `GameManager`, `SaveManager`, `AudioManager`, generator tekstur & audio prosedural berkualitas tinggi (agar proyek 100% mandiri tanpa ketergantungan aset eksternal bermasalah).
- **FASE 3 — Core Airplane & Flight System:** `AircraftData` + 6 file `.tres`, `AircraftController.gd` (engine, throttle, steering, rudder, altitude, stall, fuel, takeoff/landing, crash), kamera dinamis, dan VFX pesawat.
- **FASE 4 — Open World & Airports:** `WorldGenerator` (FastNoiseLite + 8 bioma), `WorldChunk` pooling & streaming, 12 Bandara (runway, taxiway, apron, hangar, terminal, zona refuel/repair), deteksi landasan.
- **FASE 5 — Navigation, HUD & Controls:** `VirtualJoystick`, `ThrottleSlider`, tombol Engine/Brake/Camera/Map/Pause/Landing Assist, instrumen Speed/Alt/Fuel/Compass/GPS, Minimap, dan World Map interaktif.
- **FASE 6 — Mission, Economy & Progression:** `MissionManager` (8 tipe misi), Mission Board di bandara, ekonomi beli/upgrade 6 pesawat, unlock bandara, statistik penerbangan.
- **FASE 7 — Audio, VFX & Game Feel:** Audio mesin adaptif, angin, touchdown, warning, UI SFX, menu music, awan parallax, efek air, debu landasan, dan *camera shake*.
- **FASE 8 — Android Optimization & Export Config:** `export_presets.cfg`, *safe area* UI Android, tuning `chunk_pool` & `FastNoiseLite`, verifikasi target 30–60 FPS & RAM rendah.
- **FASE 9 — Testing & Verification:** Verifikasi statis dengan `check_godot_project.py`, audit sintaks GDScript, verifikasi alur sinyal/referensi scene, pelaporan jujur bagian yang perlu diuji di Godot Editor / perangkat Android.
- **FASE 10 — Final Documentation & Packaging:** `README.md`, `DEVELOPMENT_REPORT.md`, `TEST_REPORT.md`, `ANDROID_BUILD_REPORT.md`, dan arsip ZIP proyek siap impor Godot 4.
