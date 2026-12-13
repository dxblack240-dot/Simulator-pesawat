class_name WorldGenerator
extends RefCounted

## Generator dunia terbuka skala luas Kepulauan Indonesia (Sumatra, Jawa, Bali, Kalimantan, Sulawesi, Maluku, Papua) + 16 Bandara Nusantara.

const CHUNK_SIZE := 2048.0
const CHUNK_TEX_RES := 64
const WORLD_SEED := 202604
const CHUNK_SIZE_3D := 256.0
const WORLD_TO_3D := 0.125 # 2048 px -> 256 m
const WORLD_SPAN := 64000.0 # -32000 .. +32000 (8 km x 8 km dunia 3D)

var _elev_noise: FastNoiseLite
var _moist_noise: FastNoiseLite
var _river_noise: FastNoiseLite
var _airports: Array[AirportData] = []
var _tex_cache: Dictionary = {}
var _tex_order: Array[Vector2i] = []
const MAX_CACHED_CHUNKS := 25

# Siluet pulau utama Indonesia (pos_2d, radius_x, radius_y, rot_deg)
const INDONESIA_ISLANDS := [
	# Sumatra
	[Vector2(-22000, -10000), 6800.0, 2600.0, 42.0],
	[Vector2(-15000, -3000), 6200.0, 2700.0, 40.0],
	# Batam / Riau
	[Vector2(-14500, -10500), 1700.0, 1400.0, 0.0],
	# Jawa (Pusat awal di sekitar Jakarta CGK)
	[Vector2(-5200, 4800), 4800.0, 1850.0, 6.0],
	[Vector2(1800, 5600), 4600.0, 1750.0, 4.0],
	# Bali & Lombok & Komodo (Nusa Tenggara)
	[Vector2(7400, 6400), 1650.0, 1100.0, 0.0],
	[Vector2(10200, 6600), 1550.0, 1050.0, 0.0],
	[Vector2(14200, 7200), 1950.0, 1150.0, -5.0],
	# Kalimantan
	[Vector2(-5800, -6800), 4800.0, 4200.0, -10.0],
	[Vector2(-1200, -5200), 4600.0, 4400.0, 12.0],
	# Sulawesi
	[Vector2(7600, -1800), 2600.0, 4200.0, 18.0],
	[Vector2(11400, -7600), 2600.0, 1600.0, -25.0],
	# Maluku (Ambon)
	[Vector2(17400, 1200), 2200.0, 1800.0, 15.0],
	# Papua
	[Vector2(21800, -2600), 3400.0, 2400.0, -15.0],
	[Vector2(26800, -400), 5800.0, 3400.0, 14.0]
]


func _init() -> void:
	_elev_noise = FastNoiseLite.new()
	_elev_noise.seed = WORLD_SEED
	_elev_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_elev_noise.frequency = 0.00022
	_elev_noise.fractal_octaves = 4

	_moist_noise = FastNoiseLite.new()
	_moist_noise.seed = WORLD_SEED + 777
	_moist_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_moist_noise.frequency = 0.00018
	_moist_noise.fractal_octaves = 3

	_river_noise = FastNoiseLite.new()
	_river_noise.seed = WORLD_SEED + 1999
	_river_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_river_noise.frequency = 0.00025
	_river_noise.fractal_octaves = 2

	_airports = build_airports()


static func build_airports() -> Array[AirportData]:
	var list: Array[AirportData] = []
	var defs := [
		{"id": "cgk_soetta", "name": "Soekarno-Hatta Int'l (Jakarta)", "code": "CGK", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Jawa Barat", "pos": Vector2(-8200, 4200), "ang": 70.0, "len": 1450.0, "w": 155.0, "hangar": true, "rep": true, "open": true, "rew": 0},
		{"id": "hlp_halim", "name": "Halim Perdanakusuma", "code": "HLP", "cls": AirportData.AirportClass.REGIONAL, "biome": "Jakarta", "pos": Vector2(-6400, 4600), "ang": 60.0, "len": 1050.0, "w": 130.0, "hangar": true, "rep": true, "open": true, "rew": 0},
		{"id": "yia_yogya", "name": "Yogyakarta Int'l (YIA)", "code": "YIA", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Jawa Tengah", "pos": Vector2(-2400, 5400), "ang": 110.0, "len": 1250.0, "w": 140.0, "hangar": true, "rep": true, "open": true, "rew": 0},
		{"id": "sub_juanda", "name": "Juanda Int'l (Surabaya)", "code": "SUB", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Jawa Timur", "pos": Vector2(2600, 5500), "ang": 100.0, "len": 1350.0, "w": 145.0, "hangar": true, "rep": true, "open": true, "rew": 0},
		{"id": "dps_bali", "name": "I Gusti Ngurah Rai (Bali)", "code": "DPS", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Bali", "pos": Vector2(7400, 6400), "ang": 90.0, "len": 1300.0, "w": 140.0, "hangar": true, "rep": true, "open": true, "rew": 0},
		{"id": "lop_lombok", "name": "Lombok Int'l (NTB)", "code": "LOP", "cls": AirportData.AirportClass.REGIONAL, "biome": "Lombok", "pos": Vector2(10200, 6600), "ang": 130.0, "len": 980.0, "w": 120.0, "hangar": true, "rep": true, "open": false, "rew": 450},
		{"id": "lbj_komodo", "name": "Komodo Airport (Labuan Bajo)", "code": "LBJ", "cls": AirportData.AirportClass.AIRSTRIP, "biome": "Nusa Tenggara", "pos": Vector2(14200, 7200), "ang": -20.0, "len": 760.0, "w": 105.0, "hangar": false, "rep": true, "open": false, "rew": 600},
		{"id": "kno_medan", "name": "Kualanamu Int'l (Medan)", "code": "KNO", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Sumatra Utara", "pos": Vector2(-23500, -11200), "ang": 45.0, "len": 1420.0, "w": 150.0, "hangar": true, "rep": true, "open": false, "rew": 850},
		{"id": "bth_batam", "name": "Hang Nadim (Batam)", "code": "BTH", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Kep. Riau", "pos": Vector2(-14500, -10500), "ang": 40.0, "len": 1350.0, "w": 145.0, "hangar": true, "rep": true, "open": false, "rew": 650},
		{"id": "plm_palembang", "name": "Sultan Mahmud B. II (Palembang)", "code": "PLM", "cls": AirportData.AirportClass.REGIONAL, "biome": "Sumatra Selatan", "pos": Vector2(-13800, -1800), "ang": 115.0, "len": 1020.0, "w": 125.0, "hangar": true, "rep": true, "open": false, "rew": 550},
		{"id": "pnk_pontianak", "name": "Supadio (Pontianak)", "code": "PNK", "cls": AirportData.AirportClass.REGIONAL, "biome": "Kalimantan Barat", "pos": Vector2(-7800, -6800), "ang": 150.0, "len": 1000.0, "w": 125.0, "hangar": true, "rep": true, "open": false, "rew": 550},
		{"id": "bpn_balikpapan", "name": "Sepinggan Int'l (Balikpapan)", "code": "BPN", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Kalimantan Timur", "pos": Vector2(400, -5400), "ang": 70.0, "len": 1280.0, "w": 140.0, "hangar": true, "rep": true, "open": false, "rew": 650},
		{"id": "upg_makassar", "name": "Sultan Hasanuddin (Makassar)", "code": "UPG", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Sulawesi Selatan", "pos": Vector2(7400, 400), "ang": 30.0, "len": 1380.0, "w": 150.0, "hangar": true, "rep": true, "open": false, "rew": 700},
		{"id": "mdc_manado", "name": "Sam Ratulangi (Manado)", "code": "MDC", "cls": AirportData.AirportClass.REGIONAL, "biome": "Sulawesi Utara", "pos": Vector2(11800, -7800), "ang": 0.0, "len": 1020.0, "w": 125.0, "hangar": true, "rep": true, "open": false, "rew": 700},
		{"id": "amq_ambon", "name": "Pattimura (Ambon)", "code": "AMQ", "cls": AirportData.AirportClass.REGIONAL, "biome": "Maluku", "pos": Vector2(17400, 1200), "ang": 40.0, "len": 960.0, "w": 120.0, "hangar": true, "rep": true, "open": false, "rew": 750},
		{"id": "djj_jayapura", "name": "Sentani Int'l (Jayapura)", "code": "DJJ", "cls": AirportData.AirportClass.INTERNATIONAL, "biome": "Papua", "pos": Vector2(27600, -1400), "ang": 120.0, "len": 1350.0, "w": 145.0, "hangar": true, "rep": true, "open": false, "rew": 1000}
	]
	for d in defs:
		var ap := AirportData.new()
		ap.id = d["id"]
		ap.display_name = d["name"]
		ap.code = d["code"]
		ap.airport_class = d["cls"]
		ap.biome = d["biome"]
		ap.world_position = d["pos"]
		ap.runway_angle_deg = d["ang"]
		ap.runway_length = d["len"]
		ap.runway_width = d["w"]
		ap.has_hangar = d["hangar"]
		ap.has_repair = d["rep"]
		ap.unlocked_by_default = d["open"]
		ap.unlock_reward = d["rew"]
		list.append(ap)
	return list


func get_airports() -> Array[AirportData]:
	return _airports


static func to_3d_pos(pos_2d: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(pos_2d.x * WORLD_TO_3D, y, pos_2d.y * WORLD_TO_3D)


static func to_2d_pos(pos_3d: Vector3) -> Vector2:
	return Vector2(pos_3d.x / WORLD_TO_3D, pos_3d.z / WORLD_TO_3D)


func _island_mask(wp: Vector2) -> float:
	# Mengembalikan nilai positif di daratan pulau Indonesia, negatif di laut lepas
	var best := -1.0
	for isl in INDONESIA_ISLANDS:
		var center: Vector2 = isl[0]
		var rx: float = float(isl[1])
		var ry: float = float(isl[2])
		var ang: float = deg_to_rad(float(isl[3]))
		var rel := (wp - center).rotated(-ang)
		var norm_d := sqrt((rel.x / rx) * (rel.x / rx) + (rel.y / ry) * (rel.y / ry))
		var mask := 1.0 - norm_d
		if mask > best:
			best = mask
	return best


func get_height_3d(x3d: float, z3d: float) -> float:
	var wp := Vector2(x3d / WORLD_TO_3D, z3d / WORLD_TO_3D)
	for ap in _airports:
		var d := wp.distance_to(ap.world_position)
		if d < 1200.0:
			return 3.2
		elif d < 1750.0:
			var blend := clampf((d - 1200.0) / 550.0, 0.0, 1.0)
			return lerpf(3.2, _raw_height_3d(wp), blend)
	return _raw_height_3d(wp)


func _raw_height_3d(wp: Vector2) -> float:
	var isl := _island_mask(wp)
	var e := _elev_noise.get_noise_2d(wp.x, wp.y)
	var r := absf(_river_noise.get_noise_2d(wp.x, wp.y))

	var land_val := isl * 0.85 + e * 0.35
	if land_val < 0.02:
		return -2.5
	if r < 0.028 and land_val < 0.45:
		return -1.0
	if land_val < 0.12:
		return lerpf(0.0, 2.2, (land_val - 0.02) / 0.10)
	if land_val > 0.56:
		return 12.0 + pow((land_val - 0.56) / 0.45, 1.35) * 38.0
	return lerpf(2.2, 12.0, clampf((land_val - 0.12) / 0.44, 0.0, 1.0))


func sample_biome_at(world_pos: Vector2) -> Dictionary:
	var h := _raw_height_3d(world_pos)
	if h <= 0.0:
		return {"biome": "Ocean", "color": Color(0.11, 0.42, 0.72), "elevation": 0.0}
	if h < 2.2:
		return {"biome": "Beach", "color": Color(0.89, 0.82, 0.58), "elevation": 0.0}
	if h > 16.0:
		return {"biome": "Mountain", "color": Color(0.68, 0.66, 0.65), "elevation": h * 80.0}
	return {"biome": "Forest", "color": Color(0.35, 0.62, 0.32), "elevation": 0.0}


func get_terrain_elevation_at(world_pos: Vector2) -> float:
	return float(sample_biome_at(world_pos).get("elevation", 0.0))


func get_stylized_color_3d(h: float, slope: float, m: float) -> Color:
	if h <= 0.1:
		return Color(0.32, 0.47, 0.59)
	if h < 2.2:
		return Color(0.83, 0.67, 0.48)
	if slope > 0.44:
		return Color(0.70, 0.67, 0.66) if h > 11.0 else Color(0.55, 0.42, 0.32)
	if h > 16.5:
		return Color(0.75, 0.73, 0.72)
	if m < -0.20:
		return Color(0.76, 0.64, 0.45)
	return Color(0.53, 0.59, 0.35)
