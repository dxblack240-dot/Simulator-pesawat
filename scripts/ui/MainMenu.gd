class_name MainMenu
extends Control

## Menu Utama SKYBOUND (Play, Hangar, World Map, Settings, Exit).

signal play_pressed()
signal hangar_pressed()
signal map_pressed()
signal settings_pressed()

@onready var stats_label: Label = $CenterPanel/VBox/StatsLabel
@onready var play_btn: Button = $CenterPanel/VBox/PlayBtn
@onready var hangar_btn: Button = $CenterPanel/VBox/HangarBtn
@onready var map_btn: Button = $CenterPanel/VBox/MapBtn
@onready var settings_btn: Button = $CenterPanel/VBox/SettingsBtn
@onready var exit_btn: Button = $CenterPanel/VBox/ExitBtn


func _ready() -> void:
	play_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		play_pressed.emit()
	)
	hangar_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		hangar_pressed.emit()
	)
	map_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		map_pressed.emit()
	)
	settings_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		settings_pressed.emit()
	)
	exit_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		get_tree().quit()
	)
	GameManager.money_changed.connect(func(_m: int) -> void: refresh_stats())
	GameManager.aircraft_changed.connect(func(_a: String) -> void: refresh_stats())
	GameManager.stats_changed.connect(refresh_stats)
	refresh_stats()


func refresh_stats() -> void:
	var ac := GameManager.get_aircraft_data()
	var st := GameManager.stats
	stats_label.text = "Pesawat: %s  |  Saldo: %s\nPenerbangan: %d  |  Misi Selesai: %d  |  Jarak: %.1f km" % [
		ac.display_name,
		MathUtils.format_money(GameManager.money),
		int(st.get("total_flights", 0)),
		int(st.get("missions_completed", 0)),
		float(st.get("total_distance_km", 0.0))
	]
