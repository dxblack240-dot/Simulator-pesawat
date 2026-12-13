# Daftar Referensi — SKYBOUND: Open World Flight Simulator

Dokumen ini mencatat seluruh referensi teknis, desain mekanik, dokumentasi resmi Godot Engine 4, dan *agent skills* yang telah dipelajari sebelum implementasi **SKYBOUND — OPEN WORLD FLIGHT SIMULATOR**. Seluruh referensi digunakan murni sebagai inspirasi arsitektur, mekanik, dan praktik terbaik (tidak menyalin aset atau kode berhak cipta).

---

## 1. Dokumentasi Resmi Godot Engine 4

| No | Nama Referensi | URL Sumber | Informasi yang Dipelajari | Penerapan di SKYBOUND |
|----|----------------|------------|---------------------------|------------------------|
| 1 | **Introduction to 2D (Godot 4 Stable)** | `https://docs.godotengine.org/en/stable/tutorials/2d/introduction_to_2d.html` | Struktur node 2D (`Node2D`, `CharacterBody2D`, `Camera2D`, `CanvasLayer`), sistem koordinat piksel 2D, dan pemisahan layer dunia vs UI. | Memisahkan layer `WorldRoot` (chunk daratan, bandara, pesawat, VFX, awan) dengan `HUDLayer` (`CanvasLayer`) agar kontrol sentuh dan instrumen penerbangan tetap stabil di layar. |
| 2 | **Camera2D Class Reference** | `https://docs.godotengine.org/en/stable/classes/class_camera2d.html` | Properti `position_smoothing_enabled`, `position_smoothing_speed`, `zoom`, `limit_*`, serta `get_screen_center_position()` untuk posisi kamera aktual setelah smoothing/batas. | Kamera pesawat menggunakan *velocity look-ahead* + zoom dinamis berbasis kecepatan/ketinggian agar pilot melihat lebih jauh ke depan saat terbang cepat dan lebih dekat saat taxi/mendarat. |
| 3 | **Using InputEvent** | `https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html` | Alur propagasi input Godot (`_input`, `_gui_input`, `_unhandled_input`) sehingga sentuhan pada HUD tidak bocor menjadi input kontrol dunia. | Memastikan tombol HUD/slider throttle dan joystick virtual mengonsumsi event sentuh terlebih dahulu (`accept_event()` / `_gui_input`) tanpa mengganggu tombol jeda atau peta. |
| 4 | **InputEventScreenTouch** | `https://docs.godotengine.org/en/stable/classes/class_inputeventscreentouch.html` | Tracking `index`, `position`, dan `pressed` untuk multi-touch simultan di Android. | Mengizinkan dua jari bekerja bersamaan: ibu jari kiri menggerakkan virtual steering/joystick sementara ibu jari kanan menggeser throttle slider atau menekan rem/engine. |
| 5 | **InputEventScreenDrag** | `https://docs.godotengine.org/en/stable/classes/class_inputeventscreendrag.html` | Perbedaan `relative`/`velocity` terhadap `screen_relative`/`screen_velocity` yang independen terhadap *content scale factor*. | Menghitung delta drag pada throttle slider dan steering secara konsisten di berbagai ukuran & DPI layar Android tanpa sensitivitas melompat. |

---

## 2. Referensi Mekanik Flight Simulator & Open Source (GitHub)

| No | Nama Referensi | URL Sumber | Informasi yang Dipelajari | Penerapan di SKYBOUND |
|----|----------------|------------|---------------------------|------------------------|
| 6 | **rlefko/flight-simulator** | `https://github.com/rlefko/flight-simulator` | Konsep aerodinamika simulasi penerbangan (stall/spin saat kecepatan di bawah batas angkat, perbedaan karakter mesin piston vs turboprop vs jet, manajemen bahan bakar, peringatan stall/GPWS, dan streaming terrain berbasis chunk/tile). | Diterapkan pada model fisika 2D top-down SKYBOUND: kurva *stall speed* per pesawat, efisiensi bahan bakar berbasis throttle & ketinggian, indikator peringatan *LOW FUEL* / *STALL*, serta dunia berbasis chunk deterministik. |
| 7 | **jeanjerome/OpenSkyFlight** | `https://github.com/jeanjerome/OpenSkyFlight` | Desain *minimap overlay* dengan marker pesawat dan zoom independen, navigasi waypoint/rute penerbangan antar bandara, serta HUD throttle/rem/landing gear. | Diterapkan pada sistem navigasi SKYBOUND: Minimap real-time di HUD, World Map interaktif untuk memilih bandara tujuan/waypoint, garis arah kompas, serta jarak dan ETA ke tujuan. |
| 8 | **adithya-s-k/RCForge** | `https://github.com/adithya-s-k/RCForge` | Pemisahan *aircraft configuration* berbasis data (parameter pesawat terpisah dari engine simulasi). | Setiap dari 6 jenis pesawat di SKYBOUND didefinisikan sebagai `Resource` (`.tres` / `AircraftData.gd`) sehingga mudah diseimbangkan, dibeli, dan di-upgrade tanpa mengubah kode fisika inti. |

---

## 3. Referensi `awesome-gamedev-agent-skills` (Lokal)

Skills berikut telah dibaca langsung dari `awesome-gamedev-agent-skills-main` untuk standar teknis Godot 4 & arsitektur Android:

| Skill | Aspek Utama yang Diterapkan |
|-------|------------------------------|
| `godot-nodes-scenes` | Komposisi node modular, sinyal ke atas / method ke bawah, pemisahan scene bandara, pesawat, chunk, dan UI. |
| `godot-gdscript` | *Static typing* ketat (`-> void`, `class_name`, `@export`), *signal-driven architecture*, hindari pola Godot 3.x. |
| `godot-2d-movement` | `CharacterBody2D` dengan `MOTION_MODE_FLOATING` untuk pergerakan top-down bebas arah + `move_and_slide()`. |
| `godot-physics` | Collision layer & mask terpisah (Ground/Runway, Obstacle/Mountain, AirportZone, FuelZone) dengan *fixed timestep* stabil. |
| `camera-systems` | Smoothing independen framerate (`1.0 - exp(-rate * dt)`), *look-ahead* sesuai vektor kecepatan, dan *trauma-based camera shake* ringan saat mendarat keras/tabrakan. |
| `input-systems` | `InputMap` terpadu + *radial deadzone* untuk joystick virtual dan multi-touch tracking per `index`. |
| `godot-ui-control` & `game-ui-ux` | `canvas_items` + `expand`, *safe area inset* untuk poni/notch Android, HUD berbasis sinyal (bukan polling tiap frame), dan *screen stack* untuk menu. |
| `procedural-gen` | Generasi chunk dunia deterministik menggunakan `RandomNumberGenerator` ber-seed per koordinat `(cx, cy)` sehingga hemat RAM dan konsisten setiap kali dikunjungi ulang. |
| `save-systems` | Penyimpanan JSON atomik (`.tmp` -> `.bak` -> rename) di `user://`, lengkap dengan field `version` untuk migrasi dan pemulihan jika korup. |
| `performance-optimization` | Target 30–60 FPS di Android: *chunk streaming* aktif radius kecil, *object pooling* partikel/awan/asap, dan *visibility culling*. |
| `audio-design` | Bus audio terpisah (`Master` <- `Music`, `SFX`, `Engine`, `UI`), mapping slider kuadratik ke dB (`linear_to_db`), variasi pitch mesin/angin dinamis. |
| `godot-export` | Konfigurasi `export_presets.cfg` Android (Landscape, GL Compatibility / Mobile renderer sesuai target perangkat, arsitektur `arm64-v8a` / `armeabi-v7a`, permission minimal). |
