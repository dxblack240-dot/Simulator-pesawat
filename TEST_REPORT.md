# Test Report — SKYBOUND: Open World Flight Simulator

## 1. Pengujian Statis yang Dijalankan (PASSED)
Seluruh pemeriksaan berikut benar-benar dijalankan pada direktori proyek `SkyboundFlightSim/`:

| Pemeriksaan | Alat / Metode | Hasil | Detail |
|-------------|---------------|-------|--------|
| Validasi Struktur Godot 4 | `check_godot_project.py` | **PASS** | `Summary: 0 errors, 0 warnings in 46 files checked` |
| Audit Referensi `res://` | Skrip audit Python | **PASS** | `47` file diperiksa (`.gd`, `.tscn`, `.tres`, `.godot`, `.cfg`); `0` referensi `res://` hilang |
| Audit Kompatibilitas Godot 4 | Skrip audit Python | **PASS** | `0` sisa sintaks Godot 3.x (`KinematicBody2D`, `onready var`, `export var`, `yield`, `OS.get_ticks_msec`) |

## 2. Pengujian Runtime & Perangkat (NOT TESTED IN SANDBOX)
Karena lingkungan sandbox tidak memiliki binary `godot` / `godot4` maupun Android SDK/perangkat fisik, skenario berikut **belum dijalankan secara langsung** dan perlu diverifikasi di Godot Editor / perangkat Android Anda:
- [ ] Peluncuran scene `Main.tscn` di Godot 4 Editor (`F5`) dan uji terbang lepas landas/mendarat di bandara `SKY`.
- [ ] Uji multi-touch simultan (Virtual Joystick kiri + Throttle Slider kanan) pada layar sentuh Android fisik.
- [ ] Uji profil FPS (target 30–60 FPS) dan konsumsi RAM pada perangkat Android kelas entry-level/menengah.
- [ ] Uji simpan/muat `user://skybound_save.json` lintas sesi di Android.
