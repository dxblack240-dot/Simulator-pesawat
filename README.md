# SKYBOUND — Open World Flight Simulator

Game simulasi penerbangan **2D Top-Down Open World** untuk **Godot Engine 4.x (GDScript 2.0)** yang dirancang khusus untuk perangkat **Android (Landscape, Multi-Touch)**.

## Fitur Utama
- **6 Tipe Pesawat:** *SkyHopper C-12* (Small Cessna), *AeroProp T-24* (Propeller), *Horizon Airliner 180* (Passenger), *Atlas Hauler C-400* (Cargo), *Valkyrie Executive* (Private Jet), dan *StratoLiner 790* (Commercial Jet), lengkap dengan 4 jalur *upgrade* (Engine, Fuel, Handling, Armor).
- **Sistem Penerbangan Lengkap:** Engine On/Off, Throttle Slider kontinu, Steering & Rudder darat, Rem (*Brake*), Takeoff, Climb/Cruise, Landing, *Landing Assist*, *Stall Warning*, konsumsi bahan bakar, dan deteksi *Crash* / tabrakan gunung.
- **Dunia Terbuka Deterministik & 12 Bandara:** 8 bioma/landmark (*Ocean*, *Beach*, *River*, *Mountain*, *Desert*, *City*, *Forest*, *Plains*) dengan *chunk streaming* & *object pooling* (`3x3` chunk aktif), serta 12 bandara (*International*, *Regional*, *Small Airstrip*) lengkap dengan runway, taxiway, apron, terminal, hangar, dan zona *Refuel/Repair*.
- **8 Tipe Misi & Ekonomi:** *Passenger Transport*, *Cargo Delivery*, *Intercity Flight*, *Long-Haul Flight*, *Target Airport Landing*, *Region Exploration*, *Timed Delivery*, dan *Simple Emergency*.
- **Kontrol Android Multi-Touch & Navigasi:** Virtual Joystick kiri + Throttle Slider kanan simultan, Minimap radar, dan World Map interaktif dengan GPS Waypoint.
- **Audio & Save Otomatis:** Audio mesin/angin adaptif prosedural (tanpa dependensi file eksternal) serta penyimpanan JSON atomik (`user://skybound_save.json`).

## Cara Membuka di Godot 4
1. Ekstrak arsip proyek `SkyboundFlightSim_Godot4_Android.zip`.
2. Buka **Godot Engine 4.4+** (atau 4.3–4.8) → klik **Import** → pilih `project.godot`.
3. Tekan **F5** untuk menjalankan di desktop (mendukung keyboard `WASD`/Panah + `Space` Brake + `E` Engine + `L` Assist + `M` Map, maupun klik/sentuh layar).
4. Untuk ekspor Android, lihat `ANDROID_BUILD_REPORT.md`.


## Low-Poly 3D Airport & Aircraft Asset Pack (Starter)

A separate 3D showcase and procedural starter pack is included for the aircraft/airport visual direction:

- Preview: `scenes/showcase/AirportAssetShowcase.tscn`
- Assets and builder: `assets/3d/airport_lowpoly_pack/`
- Implementation order, skills, references and QA gates: `docs/ASSET_PACK_IMPLEMENTATION.md`

This is kept separate from the configured 2D main game scene to avoid changing the existing flight simulation and Android touch controls.

## Character On-Foot & Aircraft Entry/Exit Update

The 3D flight scene now includes a lightweight third-person character mode:
- Exit the aircraft only when it is stopped on the ground.
- Walk around the airport with `WASD` or the Android on-screen D-pad.
- Enter the parked aircraft within interaction range using `F` or the HUD button.
- Flight and walking controls switch automatically; flight physics are gated while on foot.
- The world-streaming focus follows the character outside the aircraft.

See `docs/ON_FOOT_AND_AIRCRAFT_INTERACTION.md` for interaction rules and the QA checklist.
