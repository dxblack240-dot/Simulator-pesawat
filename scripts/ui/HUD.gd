class_name HUDController
extends Control

## HUD bergaya minimalis dengan odometer Speed/Altitude, status waktu/cuaca otomatis, dan ko-pilot hewan unik.

signal open_map_requested()
signal open_pause_requested()
signal open_hangar_requested()
signal open_missions_requested()
signal recover_requested()
signal interact_requested()
signal on_foot_move_changed(value: Vector2)

var _aircraft: AircraftController3D = null
var _service_airport: AirportData = null
var _last_weather_callout: String = ""

@onready var fuel_bar: ProgressBar = $BottomLeftPanel/FuelVBox/FuelBar
@onready var speed_digits: Label = $BottomLeftPanel/SpeedVBox/SpeedDigits
@onready var alt_digits: Label = $BottomLeftPanel/AltVBox/AltDigits

@onready var gps_label: Label = $TopLeftInfo/GpsLabel
@onready var mission_label: Label = $TopLeftInfo/MissionLabel
@onready var money_label: Label = $TopLeftInfo/MoneyLabel
@onready var fps_label: Label = $TopLeftInfo/FpsLabel
@onready var env_label: Label = $TopLeftInfo/EnvLabel
var _fps_accum: float = 0.0

@onready var copilot_box: PanelContainer = $CopilotBox
@onready var copilot_tex: TextureRect = $CopilotBox/HBox/CopilotTex
@onready var copilot_label: Label = $CopilotBox/HBox/CopilotLabel

@onready var warning_label: Label = $WarningLabel
@onready var toast_label: Label = $ToastLabel

@onready var joystick: FlightVirtualJoystick = $ControlsLayer/VirtualJoystick
@onready var throttle_slider: ThrottleSlider = $ControlsLayer/ThrottleSlider

@onready var engine_btn: Button = $ControlsLayer/RightButtons/EngineBtn
@onready var brake_btn: Button = $ControlsLayer/RightButtons/BrakeBtn
@onready var assist_btn: Button = $ControlsLayer/RightButtons/AssistBtn
@onready var cam_btn: Button = $TopRightBtns/CamBtn
@onready var map_btn: Button = $TopRightBtns/MapBtn
@onready var pause_btn: Button = $TopRightBtns/PauseBtn

@onready var service_panel: PanelContainer = $ServicePanel
@onready var service_title: Label = $ServicePanel/HBox/ServiceTitle
@onready var refuel_btn: Button = $ServicePanel/HBox/RefuelBtn
@onready var repair_btn: Button = $ServicePanel/HBox/RepairBtn
@onready var missions_btn: Button = $ServicePanel/HBox/MissionsBtn
@onready var hangar_btn: Button = $ServicePanel/HBox/HangarBtn

@onready var minimap: Minimap = $Minimap
@onready var cockpit_overlay: Control = $CockpitOverlay
@onready var crash_panel: PanelContainer = $CrashPanel
@onready var crash_reason_label: Label = $CrashPanel/VBox/CrashReasonLabel
@onready var recover_btn: Button = $CrashPanel/VBox/RecoverBtn
@onready var walk_controls: Control = $ControlsLayer/OnFootControls
@onready var interact_btn: Button = $ControlsLayer/InteractBtn
var _walk_buttons: Dictionary = {"forward": false, "back": false, "left": false, "right": false}


func _ready() -> void:
	warning_label.visible = false
	walk_controls.visible = false
	interact_btn.visible = false
	toast_label.visible = false
	service_panel.visible = false
	crash_panel.visible = false

	joystick.steering_changed.connect(_on_joystick_steer)
	interact_btn.pressed.connect(func() -> void: interact_requested.emit())
	_bind_walk_button($ControlsLayer/OnFootControls/ForwardBtn, "forward")
	_bind_walk_button($ControlsLayer/OnFootControls/BackBtn, "back")
	_bind_walk_button($ControlsLayer/OnFootControls/LeftBtn, "left")
	_bind_walk_button($ControlsLayer/OnFootControls/RightBtn, "right")
	throttle_slider.throttle_changed.connect(_on_throttle_changed)

	engine_btn.pressed.connect(func() -> void:
		if _aircraft != null:
			_aircraft.toggle_engine()
	)
	brake_btn.button_down.connect(func() -> void:
		if _aircraft != null:
			_aircraft.set_brake_pressed(true)
	)
	brake_btn.button_up.connect(func() -> void:
		if _aircraft != null:
			_aircraft.set_brake_pressed(false)
	)
	assist_btn.pressed.connect(func() -> void:
		if _aircraft != null:
			_aircraft.toggle_landing_assist()
			_refresh_assist_button()
	)
	cam_btn.pressed.connect(func() -> void:
		if _aircraft != null:
			_aircraft.cycle_camera_zoom()
	)
	map_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_map_requested.emit()
	)
	pause_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_pause_requested.emit()
	)

	refuel_btn.pressed.connect(_on_refuel_pressed)
	repair_btn.pressed.connect(_on_repair_pressed)
	missions_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_missions_requested.emit()
	)
	hangar_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		open_hangar_requested.emit()
	)
	recover_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		crash_panel.visible = false
		recover_requested.emit()
	)

	GameManager.money_changed.connect(_on_money_changed)
	GameManager.copilot_changed.connect(_on_copilot_changed)
	MissionManager.mission_accepted.connect(_on_mission_changed)
	MissionManager.mission_updated.connect(_on_mission_changed)
	MissionManager.mission_completed.connect(_on_mission_completed)
	MissionManager.mission_failed.connect(_on_mission_failed)

	GameManager.settings_changed.connect(_refresh_fps_visibility)
	_refresh_fps_visibility()
	_refresh_copilot_visuals("Siap memandu penerbangan Nusantara!")
	_on_money_changed(GameManager.money)
	_refresh_mission_banner()


func _process(delta: float) -> void:
	if not fps_label.visible:
		return
	_fps_accum += delta
	if _fps_accum >= 0.45:
		_fps_accum = 0.0
		fps_label.text = "FPS: %d / %d" % [int(Engine.get_frames_per_second()), int(GameManager.settings.get("target_fps", 60))]


func _refresh_fps_visibility() -> void:
	fps_label.visible = bool(GameManager.settings.get("show_fps", true))


func set_environment_status(time_label: String, weather_label: String) -> void:
	env_label.text = "%s • %s" % [time_label, weather_label]
	if weather_label != _last_weather_callout:
		_last_weather_callout = weather_label
		match weather_label:
			"Hujan":
				show_copilot_callout("Hujan turun! Jarak pandang sedikit berkurang.")
			"Hujan Badai Petir":
				show_copilot_callout("Awas badai petir! Pegang kendali stabil.")
			"Hujan Salju":
				show_copilot_callout("Salju turun! Nikmati pemandangan puncak.")
			"Kemarau":
				show_copilot_callout("Langit cerah kemarau, jarak pandang sempurna!")


func _on_copilot_changed(_species: String) -> void:
	_refresh_copilot_visuals("Siap bertugas di kokpit!")


func _refresh_copilot_visuals(msg: String) -> void:
	var sp := GameManager.copilot_animal
	copilot_tex.texture = ProceduralTextures.get_animal_mascot_texture(sp)
	copilot_label.text = "%s: %s" % [sp, msg]


func show_copilot_callout(msg: String) -> void:
	_refresh_copilot_visuals(msg)


func bind_aircraft(ac: AircraftController3D) -> void:
	_aircraft = ac
	if not ac.telemetry_updated.is_connected(_on_telemetry):
		ac.telemetry_updated.connect(_on_telemetry)
	if not ac.crashed.is_connected(_on_aircraft_crashed):
		ac.crashed.connect(_on_aircraft_crashed)
	if not ac.landed.is_connected(_on_aircraft_landed):
		ac.landed.connect(_on_aircraft_landed)
	if not ac.camera_mode_changed.is_connected(_on_camera_mode_changed):
		ac.camera_mode_changed.connect(_on_camera_mode_changed)
	_refresh_assist_button()


func set_service_airport(ap: AirportData) -> void:
	_service_airport = ap
	if ap == null:
		service_panel.visible = false
	else:
		service_title.text = ap.display_name
		hangar_btn.visible = ap.has_hangar
		repair_btn.visible = ap.has_repair
		service_panel.visible = true


func show_toast(msg: String, duration: float = 2.6) -> void:
	toast_label.text = msg
	toast_label.visible = true
	get_tree().create_timer(duration).timeout.connect(func() -> void:
		if is_instance_valid(toast_label) and toast_label.text == msg:
			toast_label.visible = false
	)



func set_on_foot_mode(active: bool) -> void:
	joystick.visible = not active
	throttle_slider.visible = not active
	$ControlsLayer/RightButtons.visible = not active
	walk_controls.visible = active
	interact_btn.visible = true
	interact_btn.text = "MASUK PESAWAT" if active else "KELUAR PESAWAT"
	if active:
		interact_btn.text = "MASUK PESAWAT"
	else:
		for key: String in _walk_buttons.keys():
			_walk_buttons[key] = false
		on_foot_move_changed.emit(Vector2.ZERO)

func _bind_walk_button(button: Button, direction: String) -> void:
	button.button_down.connect(func() -> void:
		_walk_buttons[direction] = true
		_emit_walk_vector()
	)
	button.button_up.connect(func() -> void:
		_walk_buttons[direction] = false
		_emit_walk_vector()
	)

func _emit_walk_vector() -> void:
	var v := Vector2.ZERO
	v.x = (1.0 if _walk_buttons["right"] else 0.0) - (1.0 if _walk_buttons["left"] else 0.0)
	v.y = (1.0 if _walk_buttons["back"] else 0.0) - (1.0 if _walk_buttons["forward"] else 0.0)
	on_foot_move_changed.emit(v.normalized() if v.length() > 1.0 else v)

func set_interact_label(value: String) -> void:
	interact_btn.text = value

func _on_joystick_steer(val: float) -> void:
	if _aircraft != null:
		_aircraft.set_touch_steering(val)


func _on_throttle_changed(val: float, active: bool) -> void:
	if _aircraft != null:
		if active and not _aircraft.engine_on and val > 0.08 and _aircraft.fuel > 0.0:
			_aircraft.engine_on = true
		_aircraft.set_touch_throttle(val, active)


func _format_odometer(val: int) -> String:
	var s := "%04d" % clampi(val, 0, 9999)
	return "%s %s %s %s" % [s[0], s[1], s[2], s[3]]


func _on_telemetry(spd: float, alt: float, fuel: float, max_fuel: float, _hull: float, _max_hull: float, hdg: float, thr: float, eng: bool, stalling: bool) -> void:
	speed_digits.text = _format_odometer(int(round(spd)))
	alt_digits.text = _format_odometer(int(round(alt)))

	var fuel_pct := (fuel / maxf(max_fuel, 1.0)) * 100.0
	fuel_bar.value = fuel_pct
	fuel_bar.modulate = Color(0.95, 0.55, 0.18) if fuel_pct <= 28.0 else Color(0.32, 0.84, 0.25)

	throttle_slider.set_display_value(thr)
	engine_btn.text = "ENG: ON" if eng else "ENG: OFF"
	engine_btn.modulate = Color(0.75, 1.0, 0.8) if eng else Color(1.0, 0.8, 0.8)

	if stalling:
		warning_label.text = "⚠ STALL! NAIKKAN THROTTLE!"
		warning_label.visible = true
	elif fuel_pct <= 15.0 and fuel > 0.0:
		warning_label.text = "⚠ LOW FUEL!"
		warning_label.visible = true
	elif fuel <= 0.0:
		warning_label.text = "⚠ FUEL HABIS — GLIDE!"
		warning_label.visible = true
	else:
		warning_label.visible = false
	walk_controls.visible = false
	interact_btn.visible = false

	if _aircraft != null:
		var p2d := _aircraft.get_global_position_2d()
		_update_gps_label(p2d)
		minimap.update_radar(p2d, hdg)


func _update_gps_label(plane_pos: Vector2) -> void:
	var target_id := GameManager.gps_target_airport_id
	if target_id.is_empty():
		gps_label.text = "GPS: Bebas"
		return
	for ap in GameManager.airport_catalog:
		if ap.id == target_id:
			var dist := plane_pos.distance_to(ap.world_position)
			gps_label.text = "GPS: %s • %s" % [ap.code, MathUtils.format_distance(dist)]
			return


func _refresh_assist_button() -> void:
	if _aircraft == null:
		return
	assist_btn.text = "ASSIST: ON" if _aircraft.landing_assist else "ASSIST: OFF"


func _on_money_changed(new_money: int) -> void:
	money_label.text = MathUtils.format_money(new_money)


func _on_mission_changed(m: MissionData) -> void:
	_refresh_mission_banner()
	if m != null:
		show_copilot_callout("Misi aktif: %s!" % m.title)


func _on_mission_completed(m: MissionData, total_reward: int) -> void:
	_refresh_mission_banner()
	show_toast("Misi Selesai: %s (+%s)" % [m.title, MathUtils.format_money(total_reward)], 3.5)
	show_copilot_callout("Kerja bagus! Misi %s tuntas!" % m.title)


func _on_mission_failed(m: MissionData, reason: String) -> void:
	_refresh_mission_banner()
	show_toast("Misi Gagal (%s): %s" % [m.title, reason], 3.5)


func _refresh_mission_banner() -> void:
	var m := MissionManager.active_mission
	if m == null:
		mission_label.text = ""
		return
	if m.time_limit_sec > 0.0:
		mission_label.text = "Misi: %s (%ds)" % [m.title, maxi(0, int(ceil(m.time_remaining_sec)))]
	else:
		mission_label.text = "Misi: %s" % m.title


func _on_aircraft_landed(smooth: bool, on_runway: bool, _airport_id: String) -> void:
	if smooth:
		show_toast("Pendaratan Mulus! (+Smooth Landing)")
		show_copilot_callout("Pendaratan sangat mulus, Kapten!")
	elif on_runway:
		show_toast("Mendarat di Landasan")
		show_copilot_callout("Sudah mendarat dengan aman.")
	else:
		show_toast("Pendaratan Darurat di Luar Landasan!")


func _on_aircraft_crashed(reason: String) -> void:
	crash_reason_label.text = reason
	crash_panel.visible = true


func _on_refuel_pressed() -> void:
	if _aircraft == null:
		return
	var missing := _aircraft.max_fuel - _aircraft.fuel
	if missing <= 1.0:
		show_toast("Tangki sudah penuh.")
		return
	var cost := maxi(10, int(ceil(missing * 1.2)))
	if GameManager.spend_money(cost):
		_aircraft.refuel_full()
		AudioManager.play_ui_click()
		show_toast("Bahan bakar diisi penuh (-%s)" % MathUtils.format_money(cost))
	else:
		show_toast("Uang tidak cukup (%s)" % MathUtils.format_money(cost))


func _on_repair_pressed() -> void:
	if _aircraft == null:
		return
	var missing := _aircraft.max_hull - _aircraft.hull
	if missing <= 1.0:
		show_toast("Kondisi pesawat sudah 100%.")
		return
	var cost := maxi(25, int(ceil(missing * 3.0)))
	if GameManager.spend_money(cost):
		_aircraft.repair_full()
		AudioManager.play_ui_click()
		show_toast("Pesawat diperbaiki (-%s)" % MathUtils.format_money(cost))
	else:
		show_toast("Uang tidak cukup (%s)" % MathUtils.format_money(cost))


func _on_camera_mode_changed(is_cockpit: bool) -> void:
	cockpit_overlay.visible = is_cockpit
