extends Node

## Sistem penyimpanan JSON atomik (tmp -> bak -> rename) dengan semua 10 pesawat terbuka, kustomisasi livery, serta pengaturan FPS & Android low-end.

const SAVE_PATH := "user://skybound_save.json"
const TEMP_PATH := "user://skybound_save.json.tmp"
const BACKUP_PATH := "user://skybound_save.json.bak"
const SCHEMA_VERSION := 2

const ALL_AIRCRAFT_IDS := [
	"cessna_c12", "prop_t24", "amphibian_cl415", "regional_atr72",
	"passenger_h180", "cargo_c400", "private_v9", "fighter_f16",
	"commercial_s790", "heavy_an225"
]


func get_default_data() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"money": 5000,
		"selected_aircraft_id": "cessna_c12",
		"copilot_animal": "Garuda",
		"unlocked_aircraft": ALL_AIRCRAFT_IDS.duplicate(),
		"aircraft_upgrades": {
			"cessna_c12": {"engine": 0, "fuel": 0, "handling": 0, "armor": 0}
		},
		"livery": {
			"primary": "#F5F7FA",
			"accent": "#E62E2D",
			"text": "PK-SKY",
			"graffiti": "Garuda Wings"
		},
		"unlocked_airports": ["cgk_soetta", "hlp_halim", "yia_yogya", "sub_juanda", "dps_bali"],
		"current_airport_id": "cgk_soetta",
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
			"landing_assist": true,
			"target_fps": 60,
			"low_end_mode": true,
			"show_fps": true
		}
	}


func save_data(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["schema_version"] = SCHEMA_VERSION
	var json_text := JSON.stringify(payload, "\t")

	var f := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("SaveManager: Gagal membuka file sementara untuk menulis.")
		return false
	f.store_string(json_text)
	f.flush()
	f.close()

	var dir := DirAccess.open("user://")
	if dir == null:
		return false

	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(BACKUP_PATH):
			dir.remove("skybound_save.json.bak")
		dir.rename("skybound_save.json", "skybound_save.json.bak")

	var err := dir.rename("skybound_save.json.tmp", "skybound_save.json")
	if err != OK:
		push_warning("SaveManager: Gagal mengganti nama file save utama.")
		return false
	return true


func load_data() -> Dictionary:
	var loaded := _try_read_json(SAVE_PATH)
	if loaded.is_empty() and FileAccess.file_exists(BACKUP_PATH):
		loaded = _try_read_json(BACKUP_PATH)
	if loaded.is_empty():
		return get_default_data()
	return _migrate_and_sanitize(loaded)


func _try_read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	return json.data as Dictionary


func _migrate_and_sanitize(raw: Dictionary) -> Dictionary:
	var defaults := get_default_data()
	var result := defaults.duplicate(true)

	result["schema_version"] = SCHEMA_VERSION
	result["money"] = maxi(0, int(raw.get("money", defaults["money"])))
	result["selected_aircraft_id"] = str(raw.get("selected_aircraft_id", defaults["selected_aircraft_id"]))
	result["copilot_animal"] = str(raw.get("copilot_animal", defaults["copilot_animal"]))
	var cur_ap := str(raw.get("current_airport_id", defaults["current_airport_id"]))
	if cur_ap == "skyhaven_intl":
		cur_ap = "cgk_soetta"
	result["current_airport_id"] = cur_ap

	# Pastikan semua 10 pesawat selalu terbuka
	result["unlocked_aircraft"] = ALL_AIRCRAFT_IDS.duplicate()

	if raw.get("unlocked_airports") is Array:
		var ap_arr: Array[String] = []
		for ap in raw["unlocked_airports"]:
			ap_arr.append(str(ap))
		if not ap_arr.has("cgk_soetta"):
			ap_arr.append("cgk_soetta")
		result["unlocked_airports"] = ap_arr

	if raw.get("aircraft_upgrades") is Dictionary:
		result["aircraft_upgrades"] = (raw["aircraft_upgrades"] as Dictionary).duplicate(true)

	if raw.get("livery") is Dictionary:
		var liv: Dictionary = raw["livery"]
		for k in defaults["livery"].keys():
			if liv.has(k):
				result["livery"][k] = liv[k]

	if raw.get("stats") is Dictionary:
		var st: Dictionary = raw["stats"]
		for k in defaults["stats"].keys():
			if st.has(k):
				result["stats"][k] = st[k]

	if raw.get("settings") is Dictionary:
		var cfg: Dictionary = raw["settings"]
		for k in defaults["settings"].keys():
			if cfg.has(k):
				result["settings"][k] = cfg[k]

	var fps_val := int(result["settings"].get("target_fps", 60))
	if fps_val != 30 and fps_val != 60 and fps_val != 90:
		result["settings"]["target_fps"] = 60

	return result
