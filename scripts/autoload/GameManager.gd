extends Node

## Singleton pusat untuk 10 pesawat (semua terbuka), kustomisasi livery/teks/grafiti, ekonomi, dan bandara Indonesia.

enum GameState {
	MENU,
	FLIGHT,
	PAUSED,
	CRASHED,
	HANGAR
}

signal state_changed(new_state: GameState)
signal money_changed(new_money: int)
signal aircraft_changed(aircraft_id: String)
signal livery_changed()
signal copilot_changed(species: String)
signal airport_unlocked(airport_id: String)
signal stats_changed()
signal settings_changed()

var current_state: GameState = GameState.MENU
var money: int = 5000
var selected_aircraft_id: String = "cessna_c12"
var copilot_animal: String = "Garuda"
var unlocked_aircraft: Array[String] = []
var aircraft_upgrades: Dictionary = {}
var unlocked_airports: Array[String] = ["cgk_soetta", "hlp_halim", "yia_yogya", "sub_juanda", "dps_bali"]
var current_airport_id: String = "cgk_soetta"
var gps_target_airport_id: String = ""

var livery: Dictionary = {
	"primary": "#F5F7FA",
	"accent": "#E62E2D",
	"text": "PK-SKY",
	"graffiti": "Garuda Wings"
}

var stats: Dictionary = {
	"total_flights": 0,
	"total_distance_km": 0.0,
	"missions_completed": 0,
	"smooth_landings": 0
}

var settings: Dictionary = {
	"master_vol": 0.85,
	"music_vol": 0.65,
	"sfx_vol": 0.85,
	"touch_sensitivity": 1.0,
	"landing_assist": true,
	"target_fps": 60,
	"low_end_mode": true,
	"show_fps": true
}

var aircraft_catalog: Array[AircraftData] = []
var airport_catalog: Array[AirportData] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_default_aircraft_catalog()
	load_game()


func load_game() -> void:
	var data := SaveManager.load_data()
	money = int(data.get("money", 5000))
	selected_aircraft_id = str(data.get("selected_aircraft_id", "cessna_c12"))
	copilot_animal = str(data.get("copilot_animal", "Garuda"))
	current_airport_id = str(data.get("current_airport_id", "cgk_soetta"))

	# Unlock semua 10 pesawat
	unlocked_aircraft.clear()
	for ac in aircraft_catalog:
		unlocked_aircraft.append(ac.id)

	unlocked_airports.clear()
	for ap in data.get("unlocked_airports", ["cgk_soetta", "hlp_halim", "yia_yogya", "sub_juanda", "dps_bali"]):
		unlocked_airports.append(str(ap))

	aircraft_upgrades = (data.get("aircraft_upgrades", {}) as Dictionary).duplicate(true)
	livery = (data.get("livery", livery) as Dictionary).duplicate(true)
	stats = (data.get("stats", stats) as Dictionary).duplicate(true)
	settings = (data.get("settings", settings) as Dictionary).duplicate(true)

	AudioManager.apply_settings(settings)
	apply_performance_settings()
	money_changed.emit(money)
	aircraft_changed.emit(selected_aircraft_id)
	livery_changed.emit()
	settings_changed.emit()


func save_game() -> void:
	var payload := {
		"money": money,
		"selected_aircraft_id": selected_aircraft_id,
		"copilot_animal": copilot_animal,
		"unlocked_aircraft": unlocked_aircraft,
		"aircraft_upgrades": aircraft_upgrades,
		"livery": livery,
		"unlocked_airports": unlocked_airports,
		"current_airport_id": current_airport_id,
		"stats": stats,
		"settings": settings
	}
	SaveManager.save_data(payload)


func update_livery(primary_hex: String, accent_hex: String, text_str: String, graffiti_name: String) -> void:
	livery["primary"] = primary_hex
	livery["accent"] = accent_hex
	livery["text"] = text_str.strip_edges().substr(0, 10)
	livery["graffiti"] = graffiti_name
	livery_changed.emit()
	save_game()


func get_livery_primary_color() -> Color:
	return Color(str(livery.get("primary", "#F5F7FA")))


func get_livery_accent_color() -> Color:
	return Color(str(livery.get("accent", "#E62E2D")))


func set_copilot_animal(species: String) -> void:
	copilot_animal = species
	copilot_changed.emit(species)
	save_game()


func set_state(new_state: GameState) -> void:
	current_state = new_state
	get_tree().paused = (new_state == GameState.PAUSED)
	AudioManager.play_menu_music(new_state == GameState.MENU or new_state == GameState.HANGAR)
	if new_state != GameState.FLIGHT:
		AudioManager.stop_flight_audio()
	state_changed.emit(new_state)


func add_money(amount: int) -> void:
	money = maxi(0, money + amount)
	money_changed.emit(money)
	save_game()


func spend_money(amount: int) -> bool:
	if amount < 0 or money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	save_game()
	return true


func get_aircraft_data(aircraft_id: String = "") -> AircraftData:
	var target_id := selected_aircraft_id if aircraft_id.is_empty() else aircraft_id
	for ac in aircraft_catalog:
		if ac.id == target_id:
			return ac
	return aircraft_catalog[0]


func get_upgrade_levels(aircraft_id: String = "") -> Dictionary:
	var target_id := selected_aircraft_id if aircraft_id.is_empty() else aircraft_id
	if not aircraft_upgrades.has(target_id):
		aircraft_upgrades[target_id] = {"engine": 0, "fuel": 0, "handling": 0, "armor": 0}
	return aircraft_upgrades[target_id]


func is_aircraft_unlocked(_aircraft_id: String) -> bool:
	return true


func select_aircraft(aircraft_id: String) -> bool:
	selected_aircraft_id = aircraft_id
	var ac := get_aircraft_data(aircraft_id)
	AudioManager.set_engine_type(ac.is_jet)
	aircraft_changed.emit(aircraft_id)
	save_game()
	return true


func buy_aircraft(aircraft_id: String) -> bool:
	return select_aircraft(aircraft_id)


func get_upgrade_cost(aircraft_id: String, stat_key: String) -> int:
	var lvls := get_upgrade_levels(aircraft_id)
	var current_lvl := int(lvls.get(stat_key, 0))
	if current_lvl >= 3:
		return -1
	var ac := get_aircraft_data(aircraft_id)
	var base := maxi(350, int(ac.price * 0.12))
	return base * (current_lvl + 1)


func upgrade_aircraft(aircraft_id: String, stat_key: String) -> bool:
	var cost := get_upgrade_cost(aircraft_id, stat_key)
	if cost <= 0 or not spend_money(cost):
		return false
	var lvls := get_upgrade_levels(aircraft_id)
	lvls[stat_key] = int(lvls.get(stat_key, 0)) + 1
	aircraft_upgrades[aircraft_id] = lvls
	save_game()
	aircraft_changed.emit(aircraft_id)
	return true


func is_airport_unlocked(airport_id: String) -> bool:
	return unlocked_airports.has(airport_id)


func unlock_airport(airport_id: String, reward: int = 0) -> bool:
	if is_airport_unlocked(airport_id):
		return false
	unlocked_airports.append(airport_id)
	if reward > 0:
		add_money(reward)
	else:
		save_game()
	airport_unlocked.emit(airport_id)
	return true


func record_flight_stats(distance_km: float, smooth_landing: bool = false, flight_finished: bool = false) -> void:
	stats["total_distance_km"] = float(stats.get("total_distance_km", 0.0)) + maxf(0.0, distance_km)
	if flight_finished:
		stats["total_flights"] = int(stats.get("total_flights", 0)) + 1
	if smooth_landing:
		stats["smooth_landings"] = int(stats.get("smooth_landings", 0)) + 1
	stats_changed.emit()
	save_game()


func update_setting(key: String, value: Variant) -> void:
	settings[key] = value
	AudioManager.apply_settings(settings)
	apply_performance_settings()
	settings_changed.emit()
	save_game()


func apply_performance_settings() -> void:
	var fps := int(settings.get("target_fps", 60))
	if fps != 30 and fps != 60 and fps != 90:
		fps = 60
	Engine.max_fps = fps
	var is_low := bool(settings.get("low_end_mode", true))
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = 0.75 if is_low else 1.0
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED


func _build_default_aircraft_catalog() -> void:
	aircraft_catalog.clear()
	var specs := [
		{
			"id": "cessna_c12", "name": "Cessna 172 Skyhawk", "cat": "Small Cessna", "price": 0,
			"desc": "Pesawat latih sipil ikonik paling populer di dunia, sangat stabil dan lincah di landasan pendek.",
			"max": 320.0, "cruise": 150.0, "takeoff": 95.0, "stall": 70.0,
			"acc": 92.0, "dec": 40.0, "brk": 150.0, "turn": 85.0, "rudder": 95.0,
			"climb": 420.0, "alt": 14000.0, "rwy": 500.0,
			"fuel": 100.0, "cons": 0.60, "eff": 1.20, "jet": false, "pax": 2, "cargo": 150,
			"c1": Color(0.96, 0.97, 0.99), "c2": Color(0.14, 0.45, 0.85), "scale": 0.85
		},
		{
			"id": "prop_t24", "name": "Beechcraft Baron G58", "cat": "Propeller Plane", "price": 2500,
			"desc": "Pesawat baling-baling bermesin ganda berkecepatan tinggi untuk rute antarkota dan kepulauan.",
			"max": 395.0, "cruise": 185.0, "takeoff": 110.0, "stall": 80.0,
			"acc": 105.0, "dec": 45.0, "brk": 165.0, "turn": 76.0, "rudder": 88.0,
			"climb": 520.0, "alt": 18000.0, "rwy": 650.0,
			"fuel": 160.0, "cons": 0.85, "eff": 1.12, "jet": false, "pax": 6, "cargo": 450,
			"c1": Color(0.95, 0.94, 0.90), "c2": Color(0.86, 0.34, 0.16), "scale": 0.95
		},
		{
			"id": "amphibian_cl415", "name": "Canadair CL-415", "cat": "Amphibian", "price": 4500,
			"desc": "Pesawat amfibi kepulauan Indonesia dengan dua turboprop tangguh untuk jalur laut & pulau.",
			"max": 380.0, "cruise": 190.0, "takeoff": 105.0, "stall": 76.0,
			"acc": 102.0, "dec": 46.0, "brk": 175.0, "turn": 78.0, "rudder": 90.0,
			"climb": 490.0, "alt": 19000.0, "rwy": 580.0,
			"fuel": 240.0, "cons": 0.95, "eff": 1.15, "jet": false, "pax": 14, "cargo": 900,
			"c1": Color(0.98, 0.82, 0.16), "c2": Color(0.84, 0.18, 0.14), "scale": 1.00
		},
		{
			"id": "regional_atr72", "name": "ATR 72-600", "cat": "Regional Turboprop", "price": 6500,
			"desc": "Pesawat perintis regional favorit di bandara-bandara Nusantara dengan efisiensi tinggi.",
			"max": 450.0, "cruise": 230.0, "takeoff": 128.0, "stall": 92.0,
			"acc": 110.0, "dec": 48.0, "brk": 185.0, "turn": 66.0, "rudder": 80.0,
			"climb": 580.0, "alt": 22000.0, "rwy": 760.0,
			"fuel": 280.0, "cons": 1.15, "eff": 1.18, "jet": false, "pax": 72, "cargo": 1100,
			"c1": Color(0.96, 0.97, 0.99), "c2": Color(0.08, 0.48, 0.78), "scale": 1.05
		},
		{
			"id": "passenger_h180", "name": "Airbus A320neo", "cat": "Passenger Plane", "price": 8000,
			"desc": "Pesawat penumpang komersial lorong tunggal dengan efisiensi bahan bakar dan stabilitas jelajah tinggi.",
			"max": 540.0, "cruise": 270.0, "takeoff": 145.0, "stall": 105.0,
			"acc": 124.0, "dec": 50.0, "brk": 195.0, "turn": 60.0, "rudder": 75.0,
			"climb": 690.0, "alt": 26000.0, "rwy": 900.0,
			"fuel": 340.0, "cons": 1.35, "eff": 1.08, "jet": true, "pax": 180, "cargo": 1500,
			"c1": Color(0.98, 0.98, 1.0), "c2": Color(0.08, 0.62, 0.56), "scale": 1.10
		},
		{
			"id": "cargo_c400", "name": "Lockheed C-130J Hercules", "cat": "Cargo Plane", "price": 14000,
			"desc": "Pesawat angkut taktis empat turboprop dengan kapasitas kargo besar dan ketahanan tinggi.",
			"max": 480.0, "cruise": 240.0, "takeoff": 150.0, "stall": 110.0,
			"acc": 98.0, "dec": 54.0, "brk": 215.0, "turn": 52.0, "rudder": 68.0,
			"climb": 550.0, "alt": 24000.0, "rwy": 950.0,
			"fuel": 440.0, "cons": 1.45, "eff": 1.02, "jet": false, "pax": 8, "cargo": 4800,
			"c1": Color(0.76, 0.80, 0.84), "c2": Color(0.92, 0.64, 0.12), "scale": 1.18
		},
		{
			"id": "private_v9", "name": "Gulfstream G650ER", "cat": "Private Jet", "price": 26000,
			"desc": "Jet bisnis jarak ultra-jauh berkecepatan tinggi dengan respons kemudi presisi.",
			"max": 690.0, "cruise": 350.0, "takeoff": 165.0, "stall": 115.0,
			"acc": 168.0, "dec": 62.0, "brk": 230.0, "turn": 72.0, "rudder": 85.0,
			"climb": 940.0, "alt": 34000.0, "rwy": 1000.0,
			"fuel": 320.0, "cons": 1.65, "eff": 1.10, "jet": true, "pax": 14, "cargo": 650,
			"c1": Color(0.96, 0.96, 0.98), "c2": Color(0.55, 0.16, 0.72), "scale": 1.00
		},
		{
			"id": "fighter_f16", "name": "F-16 Fighting Falcon", "cat": "Fighter Jet", "price": 35000,
			"desc": "Jet tempur supersonik ultra-lincah dengan akselerasi ekstrem dan manuver tajam.",
			"max": 920.0, "cruise": 460.0, "takeoff": 175.0, "stall": 120.0,
			"acc": 240.0, "dec": 70.0, "brk": 260.0, "turn": 115.0, "rudder": 105.0,
			"climb": 1400.0, "alt": 42000.0, "rwy": 820.0,
			"fuel": 280.0, "cons": 2.20, "eff": 0.95, "jet": true, "pax": 1, "cargo": 200,
			"c1": Color(0.56, 0.60, 0.65), "c2": Color(0.90, 0.24, 0.18), "scale": 0.92
		},
		{
			"id": "commercial_s790", "name": "Boeing 787-9 Dreamliner", "cat": "Commercial Jet", "price": 50000,
			"desc": "Pesawat jet komersial jarak jauh berbadan lebar dengan kecepatan jelajah dan kapasitas maksimal.",
			"max": 770.0, "cruise": 410.0, "takeoff": 185.0, "stall": 125.0,
			"acc": 158.0, "dec": 60.0, "brk": 250.0, "turn": 48.0, "rudder": 64.0,
			"climb": 880.0, "alt": 38000.0, "rwy": 1150.0,
			"fuel": 640.0, "cons": 2.05, "eff": 1.15, "jet": true, "pax": 280, "cargo": 3400,
			"c1": Color(0.98, 0.99, 1.0), "c2": Color(0.82, 0.16, 0.24), "scale": 1.28
		},
		{
			"id": "heavy_an225", "name": "Antonov An-225 Mriya", "cat": "Super Cargo", "price": 75000,
			"desc": "Pesawat kargo terbesar di dunia dengan enam mesin jet untuk misi logistik raksasa.",
			"max": 660.0, "cruise": 340.0, "takeoff": 205.0, "stall": 140.0,
			"acc": 120.0, "dec": 64.0, "brk": 280.0, "turn": 38.0, "rudder": 54.0,
			"climb": 620.0, "alt": 32000.0, "rwy": 1350.0,
			"fuel": 950.0, "cons": 2.65, "eff": 1.05, "jet": true, "pax": 6, "cargo": 12000,
			"c1": Color(0.95, 0.96, 0.98), "c2": Color(0.10, 0.42, 0.88), "scale": 1.42
		}
	]

	for s in specs:
		var ac := AircraftData.new()
		ac.id = s["id"]
		ac.display_name = s["name"]
		ac.category = s["cat"]
		ac.price = s["price"]
		ac.description = s["desc"]
		ac.max_speed = s["max"]
		ac.min_cruise_speed = s["cruise"]
		ac.takeoff_speed = s["takeoff"]
		ac.stall_speed = s["stall"]
		ac.acceleration = s["acc"]
		ac.deceleration = s["dec"]
		ac.brake_power = s["brk"]
		ac.turn_rate_deg = s["turn"]
		ac.rudder_ground_turn_deg = s["rudder"]
		ac.climb_rate = s["climb"]
		ac.max_altitude = s["alt"]
		ac.min_runway_length = s["rwy"]
		ac.fuel_capacity = s["fuel"]
		ac.fuel_consumption_per_sec = s["cons"]
		ac.engine_efficiency = s["eff"]
		ac.is_jet = s["jet"]
		ac.passenger_capacity = s["pax"]
		ac.cargo_capacity = s["cargo"]
		ac.primary_color = s["c1"]
		ac.accent_color = s["c2"]
		ac.sprite_scale = s["scale"]
		aircraft_catalog.append(ac)
