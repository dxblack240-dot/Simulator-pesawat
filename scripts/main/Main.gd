extends Node

## Root controller SKYBOUND 3D Low-Poly yang menyambungkan dunia terbuka 3D, pesawat 3D, HUD, misi, hangar, dan seluruh menu.

var _world_manager: WorldManager3D
var _aircraft: AircraftController3D
var _current_service_airport: AirportData = null

@onready var world_root: Node3D = $WorldRoot
@onready var safe_margin: MarginContainer = $UILayer/SafeMargin
@onready var hud: HUDController = $UILayer/SafeMargin/HUD
@onready var main_menu: MainMenu = $UILayer/SafeMargin/MainMenu
@onready var hangar_menu: HangarMenu = $UILayer/SafeMargin/HangarMenu
@onready var mission_board: MissionBoard = $UILayer/SafeMargin/MissionBoard
@onready var world_map: WorldMapScreen = $UILayer/SafeMargin/WorldMapScreen
@onready var pause_menu: PauseMenu = $UILayer/SafeMargin/PauseMenu
@onready var settings_menu: SettingsMenu = $UILayer/SafeMargin/SettingsMenu

const WORLD_MANAGER_SCENE := preload("res://scenes/world/WorldManager3D.tscn")
const AIRCRAFT_SCENE := preload("res://scenes/aircraft/Aircraft3D.tscn")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_setup_world_and_aircraft()
	_connect_ui_signals()
	_show_main_menu()


func _process(_delta: float) -> void:
	if GameManager.current_state == GameManager.GameState.FLIGHT and _aircraft != null:
		MissionManager.update_exploration_progress(_aircraft.get_global_position_2d())
		if Input.is_action_just_pressed("toggle_map"):
			_open_world_map()
		if Input.is_action_just_pressed("pause"):
			_open_pause_menu()


func _setup_world_and_aircraft() -> void:
	_world_manager = WORLD_MANAGER_SCENE.instantiate() as WorldManager3D
	world_root.add_child(_world_manager)

	_aircraft = AIRCRAFT_SCENE.instantiate() as AircraftController3D
	world_root.add_child(_aircraft)
	_aircraft.set_world_manager(_world_manager)
	_world_manager.set_target_aircraft(_aircraft)
	hud.bind_aircraft(_aircraft)

	_world_manager.entered_service_zone.connect(_on_entered_service_zone)
	_world_manager.exited_service_zone.connect(_on_exited_service_zone)
	_world_manager.airport_discovered.connect(_on_airport_discovered)
	_world_manager.environment_status_changed.connect(hud.set_environment_status)
	hud.set_environment_status(_world_manager.get_time_label(), _world_manager.get_weather_label())

	_aircraft.landed.connect(_on_aircraft_landed)
	_spawn_at_airport(GameManager.current_airport_id)


func _connect_ui_signals() -> void:
	main_menu.play_pressed.connect(_start_flight)
	main_menu.hangar_pressed.connect(func() -> void: hangar_menu.open_hangar())
	main_menu.map_pressed.connect(_open_world_map)
	main_menu.settings_pressed.connect(func() -> void: settings_menu.open_settings())

	hud.open_map_requested.connect(_open_world_map)
	hud.open_pause_requested.connect(_open_pause_menu)
	hud.open_hangar_requested.connect(func() -> void:
		GameManager.set_state(GameManager.GameState.PAUSED)
		hangar_menu.open_hangar()
	)
	hud.open_missions_requested.connect(func() -> void:
		if _current_service_airport != null:
			GameManager.set_state(GameManager.GameState.PAUSED)
			mission_board.open_board(_current_service_airport)
	)
	hud.recover_requested.connect(_recover_to_nearest_airport)

	hangar_menu.closed.connect(func() -> void:
		if not main_menu.visible:
			GameManager.set_state(GameManager.GameState.FLIGHT)
	)
	mission_board.closed.connect(func() -> void:
		if not main_menu.visible:
			GameManager.set_state(GameManager.GameState.FLIGHT)
	)
	mission_board.mission_selected.connect(func(_m: MissionData) -> void:
		_world_manager.update_gps_visuals(GameManager.gps_target_airport_id)
		hud.show_toast("Misi diterima! Ikuti GPS ke tujuan.")
	)

	world_map.gps_target_selected.connect(func(ap_id: String) -> void:
		_world_manager.update_gps_visuals(ap_id)
	)
	world_map.closed.connect(func() -> void:
		if not main_menu.visible:
			GameManager.set_state(GameManager.GameState.FLIGHT)
	)

	pause_menu.resume_pressed.connect(func() -> void:
		GameManager.set_state(GameManager.GameState.FLIGHT)
	)
	pause_menu.restart_pressed.connect(_recover_to_nearest_airport)
	pause_menu.settings_pressed.connect(func() -> void: settings_menu.open_settings())
	pause_menu.main_menu_pressed.connect(_show_main_menu)

	settings_menu.closed.connect(func() -> void:
		if not main_menu.visible and not pause_menu.visible:
			GameManager.set_state(GameManager.GameState.FLIGHT)
	)


func _show_main_menu() -> void:
	main_menu.visible = true
	hud.visible = false
	pause_menu.visible = false
	world_map.visible = false
	hangar_menu.visible = false
	mission_board.visible = false
	settings_menu.visible = false
	GameManager.set_state(GameManager.GameState.MENU)


func _start_flight() -> void:
	main_menu.visible = false
	hud.visible = true
	_spawn_at_airport(GameManager.current_airport_id)
	GameManager.set_state(GameManager.GameState.FLIGHT)


func _open_world_map() -> void:
	if not main_menu.visible:
		GameManager.set_state(GameManager.GameState.PAUSED)
	world_map.open_map(_aircraft.get_global_position_2d(), _aircraft.heading_deg)


func _open_pause_menu() -> void:
	GameManager.set_state(GameManager.GameState.PAUSED)
	pause_menu.visible = true


func _spawn_at_airport(airport_id: String) -> void:
	var ap_ctrl := _world_manager.get_airport_controller(airport_id)
	if ap_ctrl == null:
		ap_ctrl = _world_manager.get_airport_controller("cgk_soetta")
	if ap_ctrl != null:
		_aircraft.reset_at_airport(ap_ctrl.get_spawn_position_2d(), ap_ctrl.data.runway_angle_deg)
	else:
		_aircraft.reset_at_airport(Vector2.ZERO, 0.0)


func _recover_to_nearest_airport() -> void:
	var nearest := _world_manager.get_nearest_airport(_aircraft.get_global_position_2d())
	if nearest != null:
		GameManager.current_airport_id = nearest.id
		_spawn_at_airport(nearest.id)
		hud.show_toast("Dievakuasi ke %s" % nearest.display_name)
	GameManager.set_state(GameManager.GameState.FLIGHT)


func _on_entered_service_zone(ap: AirportData) -> void:
	_current_service_airport = ap
	GameManager.current_airport_id = ap.id
	hud.set_service_airport(ap)


func _on_exited_service_zone() -> void:
	_current_service_airport = null
	hud.set_service_airport(null)


func _on_airport_discovered(ap: AirportData) -> void:
	hud.show_toast("Bandara Baru Terbuka: %s (+%s)" % [ap.display_name, MathUtils.format_money(ap.unlock_reward)], 3.5)


func _on_aircraft_landed(smooth: bool, on_runway: bool, airport_id: String) -> void:
	if on_runway and not airport_id.is_empty():
		GameManager.current_airport_id = airport_id
		MissionManager.on_aircraft_landed(airport_id, smooth)


func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var win := Rect2(Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()))
	if win.size.x <= 0.0 or win.size.y <= 0.0:
		return
	var inner := safe.intersection(win)
	var to_ui := get_viewport().get_visible_rect().size / win.size
	safe_margin.add_theme_constant_override("margin_left", maxi(0, int((inner.position.x - win.position.x) * to_ui.x)))
	safe_margin.add_theme_constant_override("margin_top", maxi(0, int((inner.position.y - win.position.y) * to_ui.y)))
	safe_margin.add_theme_constant_override("margin_right", maxi(0, int((win.end.x - inner.end.x) * to_ui.x)))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(0, int((win.end.y - inner.end.y) * to_ui.y)))
