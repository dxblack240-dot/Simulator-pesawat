# Game Design Document (GDD) — SKYBOUND: Open World Flight Simulator

## 1. Konsep Inti & Visi
- **Judul:** SKYBOUND — Open World Flight Simulator
- **Genre:** 2D Top-Down Open World Flight & Aviation Management Simulator
- **Engine & Platform:** Godot Engine 4.x (GDScript 2.0) | Android (Landscape, Multi-Touchscreen)
- **Gaya Visual:** 2D Top-Down HD Semi-Realistic Cartoon — palet cerah berkarakter dengan bayangan pesawat dinamis yang membesar/menjauh sesuai ketinggian, awan parallax semi-transparan, efek air berkilau, dan marka landasan pacu yang jelas terbaca di layar ponsel.
- **Target Pengalaman:** Pemain merasakan kebebasan menjelajahi dunia terbuka yang luas dari udara, lepas landas dan mendarat mulus di berbagai bandara, mengelola bahan bakar dan kondisi pesawat, serta membangun karier pilot melalui 8 tipe misi untuk membuka armada pesawat yang lebih besar dan cepat.

---

## 2. Core Gameplay Loop
1. **Persiapan di Bandara (Hangar / Apron):** Pilih pesawat, cek bahan bakar/kondisi, atau ambil misi dari papan misi.
2. **Taxi & Takeoff:** Nyalakan mesin (*Engine On*), arahkan pesawat ke landasan pacu (*Runway*), naikkan *Throttle* hingga melewati kecepatan lepas landas (*Takeoff Speed*), lalu naik ke ketinggian jelajah (*Cruise Altitude*).
3. **Navigasi Open World:** Ikuti kompas, GPS/waypoint, dan Minimap melintasi berbagai bioma (laut, pulau, kota, gurun, pegunungan, hutan, danau, sungai) sambil menjaga kecepatan di atas batas *Stall* dan memantau bahan bakar.
4. **Approach & Landing:** Aktifkan *Landing Assist* jika perlu, turunkan throttle dan kecepatan, sejajarkan pesawat dengan runway bandara tujuan, sentuh landasan pada ketinggian & kecepatan aman, lalu gunakan rem (*Brake*) hingga berhenti di zona parkir/apron.
5. **Reward & Progresi:** Terima uang misi, buka bandara baru, isi ulang bahan bakar/perbaikan, beli atau tingkatkan (*upgrade*) 6 jenis pesawat.

---

## 3. Armada Pesawat (6 Tipe Pesawat)

Setiap pesawat memiliki profil fisika, efisiensi bahan bakar, kapasitas, dan biaya operasional yang unik:

| No | Nama Pesawat | Kategori | Harga Buka | Max Speed | Takeoff / Stall | Turn & Rudder | Kapasitas Bahan Bakar | Peran Utama |
|----|--------------|----------|------------|-----------|-----------------|---------------|-----------------------|-------------|
| 1 | **SkyHopper C-12** | Small Cessna | Gratis (Starter) | 320 kt (skala game) | 95 / 70 | Sangat Lincah | 100 L (hemat) | Belajar terbang, eksplorasi jarak dekat, airstrip kecil |
| 2 | **AeroProp T-24** | Propeller Plane | $2,500 | 390 | 110 / 80 | Lincah | 160 L | Pengiriman cepat antar kota & pulau |
| 3 | **Horizon Airliner 180** | Passenger Plane | $8,000 | 520 | 145 / 105 | Sedang-Stabil | 320 L | Misi penumpang regional & antar kota besar |
| 4 | **Atlas Hauler C-400** | Cargo Plane | $14,000 | 470 | 150 / 110 | Berat & Stabil | 400 L | Misi kargo berat berbayaran tinggi |
| 5 | **Valkyrie Executive** | Private Jet | $26,000 | 680 | 165 / 115 | Responsif Cepat | 280 L | Misi VIP cepat & timed delivery |
| 6 | **StratoLiner 790** | Commercial Jet | $50,000 | 760 | 185 / 125 | Lambat saat lambat, stabil saat cepat | 600 L | Misi jarak jauh lintas benua & kapasitas maksimal |

### Sistem Penerbangan & Fisika Pesawat
- **Engine On/Off:** Mesin harus menyala sebelum throttle menghasilkan dorongan. Mematikan mesin di udara membuat pesawat meluncur (*glide*) dan kehilangan kecepatan/ketinggian perlahan.
- **Throttle Slider (0%–100%):** Mengatur target dorongan mesin secara kontinu.
- **Steering & Rudder:** Belok halus dengan radius belok bergantung pada kecepatan; pada kecepatan rendah di darat (*taxiing*), *rudder* tetap memungkinkan manuver di apron/runway.
- **Altitude Simulasi (0 ft – 35,000 ft skala game):**
  - `0 ft` (Ground/Taxi): Pesawat berada di tanah; tabrakan dengan bangunan/gunung berisiko rusak, mendarat di luar runway menyebabkan getaran/kerusakan tinggi.
  - `Takeoff`: Saat kecepatan >= `takeoff_speed` dan throttle cukup, pesawat otomatis naik bertahap (atau dengan tombol/mode *Climb*).
  - `Cruise`: Bayangan pesawat bergeser ke bawah-kanan dan mengecil; pesawat melewati pepohonan/kota dengan aman, namun gunung tinggi tetap menjadi bahaya pada ketinggian rendah.
  - `Landing`: Menurunkan throttle di dekat runway (atau mengaktifkan *Landing Assist*) menurunkan ketinggian secara halus menuju `0 ft`.
- **Stall Sederhana:** Jika di udara kecepatan turun di bawah `stall_speed`, muncul peringatan `STALL!`, pesawat bergetar, kontrol melemah, dan ketinggian turun cepat hingga throttle dinaikkan.
- **Crash Detection:** Mendarat terlalu keras (kecepatan vertikal/horizontal berlebih), menabrak gunung saat ketinggian rendah, atau kehabisan bahan bakar dan jatuh di luar landasan memicu status *Crash* (dengan opsi *Recover to Nearest Airport* dengan biaya perbaikan).

---

## 4. Dunia Terbuka (Open World), Bioma & Bandara

Dunia SKYBOUND membentang luas berbasis *chunk streaming* deterministik (misalnya grid `16x16` sampai `24x24` chunk, tiap chunk `2048x2048` px, dengan 10+ bandara utama terhubung):

- **Bioma & Landmark:**
  1. **Lautan & Pantai (Ocean & Coastline):** Perairan biru dengan ombak animasi dan garis pantai berpasir.
  2. **Kepulauan Tropis (Islands):** Pulau-pulau dengan airstrip kecil dan resor.
  3. **Kota Besar & Kota Kecil (Metropolis & Towns):** Jaringan jalan, gedung bertingkat, lampu kota.
  4. **Pegunungan (Mountains):** Puncak bersalju/berbatu (memerlukan ketinggian aman untuk melintas).
  5. **Hutan (Forests):** Hamparan kanopi hijau lebat.
  6. **Gurun (Desert):** Bukit pasir dan ngarai kering.
  7. **Danau & Sungai (Lakes & Rivers):** Aliran air yang membelah daratan sebagai penunjuk visual alami.
- **Jenis Bandara:**
  - **International Airport** (Landasan panjang, 2 runway, hangar besar, terminal, apron luas, zona refuel & repair).
  - **Regional Airport** (Landasan menengah, terminal & apron standar, refuel).
  - **Small Airstrip** (Landasan pendek di pulau/gurun/hutan; cocok untuk Cessna & Propeller, menantang bagi Jet besar).
- **Fasilitas Bandara (Interaktif di Ground):**
  - **Runway:** Jalur lepas landas & mendarat dengan marka garis tengah dan lampu tepi.
  - **Taxiway & Apron:** Jalur penghubung dari runway ke area parkir.
  - **Hangar & Terminal:** Area penerimaan misi & pemilihan/upgrade pesawat.
  - **Refueling & Repair Pad:** Zona bertanda khusus; berhenti di sini memunculkan tombol cepat **Refuel** & **Repair**.

---

## 5. Sistem Misi & Ekonomi (8 Tipe Misi)

1. **Passenger Transport:** Angkut penumpang dari Bandara A ke Bandara B dengan pendaratan mulus (bonus *Smooth Landing*).
2. **Cargo Delivery:** Kirim kargo berat antar bandara; memerlukan pesawat dengan kapasitas cukup.
3. **Intercity Flight:** Rute pendek-menengah menghubungkan dua kota berdekatan.
4. **Long-Haul Flight:** Rute jarak jauh lintas bioma/lautan dengan manajemen bahan bakar ketat.
5. **Target Airport Landing:** Misi presisi mendarat di airstrip terpencil (pulau/pegunungan).
6. **Region Exploration:** Terbang melewati beberapa *checkpoint/waypoint* di atas bioma tertentu (misal survei gunung & danau) lalu kembali mendarat.
7. **Timed Delivery:** Pengiriman ekspres dengan batas waktu ketat dan bonus kecepatan.
8. **Simple Emergency:** Misi darurat (suplai medis ke pulau terpencil atau pendaratan darurat karena kondisi kritis) dengan bayaran tinggi.

### Ekonomi & Progresi
- **Mata Uang ($):** Didapat dari menyelesaikan misi dan eksplorasi bandara baru.
- **Pengeluaran:** Pembelian bahan bakar (per liter), biaya perbaikan kerusakan akibat pendaratan keras/tabrakan, pembelian pesawat baru, dan *upgrade* pesawat (Engine Power, Fuel Tank, Aerodynamics/Handling, Armor/Landing Gear — masing-masing hingga Level 3).
- **Unlock Bandara:** Bandara besar awal sudah terbuka; bandara/airstrip terpencil terbuka saat pemain pertama kali mendarat di sana atau menyelesaikan misi terkait.

---

## 6. Kontrol Android (Landscape Multi-Touch) & Antarmuka (UI/UX)

- **Tata Letak Kontrol Penerbangan (Multi-Touch):**
  - **Sisi Kiri:** Virtual Steering / Joystick 2D (mengatur arah belok pesawat, disertai *deadzone* dan sensitivitas yang dapat diatur di Settings).
  - **Sisi Kanan:** Throttle Slider vertikal (0%–100%), tombol **Brake**, tombol **Engine On/Off**, dan tombol **Landing Assist** (muncul/aktif jelas saat mendekati bandara).
  - **Bar Atas / Sudut:** Indikator **Speed**, **Altitude**, **Fuel %**, **Compass / Heading**, **Distance & Arah Waypoint**, **Money ($)**, serta tombol **Minimap/World Map**, **Camera Zoom**, dan **Pause**.
- **Menu Utama & Layar:**
  - **Main Menu:** Play / Continue, Hangar (Aircraft & Upgrades), World Map Preview, Settings (Audio, Touch Sensitivity, Landing Assist Toggle), Exit.
  - **In-Game HUD:** Bersih, transparan secukupnya, mendukung *Safe Area* (notch Android), dan tidak menutupi area tengah pesawat.
  - **Pause Menu:** Resume, Restart at Nearest Airport, Hangar/Missions (saat parkir), Settings, Main Menu.
  - **Aircraft / Hangar Menu:** Statistik 6 pesawat (Speed, Handling, Fuel, Price), tombol Buy/Select/Upgrade.
  - **World Map Screen:** Peta dunia interaktif dengan ikon semua bandara, posisi pesawat, rute misi aktif, serta kemampuan *tap* bandara untuk memasang **GPS Waypoint**.

---

## 7. Audio & Efek Visual (VFX)
- **Audio:** Suara mesin baling-baling vs jet (pitch & volume berubah dinamis sesuai Throttle), suara angin di ketinggian, suara takeoff & sentuhan roda mendarat, alarm *STALL* / *LOW FUEL*, klik UI, dan musik latar menu yang tenang.
- **VFX:** Putaran baling-baling (*propeller spin*), jejak asap tipis / *contrail* saat kecepatan tinggi, debu landasan saat *touchdown*, percikan/gelombang air ringan saat terbang rendah di atas laut, awan parallax berlapis, efek ledakan/asap saat *crash*, dan *camera shake* halus saat *stall*, *touchdown*, atau tabrakan.
