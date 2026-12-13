class_name AircraftController
extends CharacterBody2D

## Kontroler fisika penerbangan 2D top-down, bahan bakar, stall, takeoff/landing, kamera, dan VFX.

enum FlightState {
	GROUND_STOPPED,
	TAXIING,
	TAKEOFF_ROLL,
	AIRBORNE,
	LANDING_APPROACH,
	STALLING,
	CRASHED
}

signal flight_state_changed(new_state: FlightState)
signal telemetry_updated(speed: float, altitude: float, fuel: float, max_fuel: float, hull: float, max_hull: float, heading_deg: float, throttle: float, engine_on: bool, is_stalling: bool)
signal landed(smooth: bool, on_runway: bool, airport_id: String)
signal crashed(reason: String)
signal low_fuel_warning()

@export var camera_lookahead_distance: float = 140.0
@export var camera_smooth_rate: float = 6.5

var data: AircraftData
var flight_state: FlightState = FlightState.GROUND_STOPPED

var engine_on: bool = false
var throttle: float = 0.0
var speed: float = 0.0
var altitude: float = 0.0
var vertical_speed: float = 0.0
var fuel: float = 100.0
var max_fuel: float = 100.0
var hull: float = 100.0
var max_hull: float = 100.0
var heading_deg: float = 0.0 # 0 = Utara (-Y), 90 = Timur (+X)
var landing_assist: bool = true

var _touch_steer: float = 0.0
var _touch_throttle_active: bool = false
var _touch_throttle_val: float = 0.0
var _brake_touch: bool = false
var _manual_zoom_offset: float = 0.0
var _camera_trauma: float = 0.0
var _low_fuel_notified: bool = false
var _distance_accum_km: float = 0.0
var _world_manager: Node = null

@onready var visual_root: Node2D = $VisualRoot
@onready var shadow_sprite: Sprite2D = $ShadowSprite
@onready var plane_sprite: Sprite2D = $VisualRoot/PlaneSprite
@onready var propeller_visual: Node2D = $VisualRoot/PropellerVisual
@onready var contrail_particles: CPUParticles2D = $VisualRoot/ContrailParticles
@onready var dust_particles: CPUParticles2D = $DustParticles
@onready var crash_particles: CPUParticles2D = $CrashParticles
@onready var water_spray_particles: CPUParticles2D = $WaterSprayParticles
@onready var flight_camera: Camera2D = $FlightCamera


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_setup_particle_textures()
	load_active_aircraft()
	GameManager.aircraft_changed.connect(_on_aircraft_changed)


func _setup_particle_textures() -> void:
	var puff_tex := ProceduralTextures.get_soft_circle_texture(32, Color(0.95, 0.97, 1.0, 0.75))
	contrail_particles.texture = puff_tex
	dust_particles.texture = ProceduralTextures.get_soft_circle_texture(24, Color(0.82, 0.76, 0.65, 0.8))
	crash_particles.texture = ProceduralTextures.get_soft_circle_texture(32, Color(1.0, 0.45, 0.15, 0.9))
	water_spray_particles.texture = ProceduralTextures.get_soft_circle_texture(24, Color(0.75, 0.92, 1.0, 0.7))
	shadow_sprite.texture = ProceduralTextures.get_soft_circle_texture(64, Color(0.0, 0.0, 0.0, 0.42))


func set_world_manager(wm: Node) -> void:
	_world_manager = wm


func load_active_aircraft() -> void:
	data = GameManager.get_aircraft_data()
	var lvls := GameManager.get_upgrade_levels(data.id)
	max_fuel = data.get_effective_fuel_capacity(int(lvls.get("fuel", 0)))
	fuel = max_fuel
	max_hull = data.get_effective_max_hull(int(lvls.get("armor", 0)))
	hull = max_hull
	_low_fuel_notified = false

	plane_sprite.texture = ProceduralTextures.get_aircraft_texture(data.category, data.primary_color, data.accent_color)
	visual_root.scale = Vector2.ONE * data.sprite_scale
	propeller_visual.visible = not data.is_jet
	AudioManager.set_engine_type(data.is_jet)
	landing_assist = bool(GameManager.settings.get("landing_assist", true))
	_emit_telemetry()


func _on_aircraft_changed(_aircraft_id: String) -> void:
	load_active_aircraft()


func reset_at_airport(world_pos: Vector2, start_heading_deg: float) -> void:
	global_position = world_pos
	heading_deg = fposmod(start_heading_deg, 360.0)
	speed = 0.0
	altitude = 0.0
	vertical_speed = 0.0
	throttle = 0.0
	engine_on = false
	hull = max_hull
	fuel = max_fuel
	_low_fuel_notified = false
	_camera_trauma = 0.0
	crash_particles.emitting = false
	_set_flight_state(FlightState.GROUND_STOPPED)
	_update_visuals(0.016)
	_emit_telemetry()


func refuel_full() -> void:
	fuel = max_fuel
	_low_fuel_notified = false
	_emit_telemetry()


func repair_full() -> void:
	hull = max_hull
	if flight_state == FlightState.CRASHED:
		_set_flight_state(FlightState.GROUND_STOPPED)
	_emit_telemetry()


func set_touch_steering(val: float) -> void:
	_touch_steer = clampf(val, -1.0, 1.0)


func set_touch_throttle(val: float, active: bool) -> void:
	_touch_throttle_active = active
	if active:
		_touch_throttle_val = clampf(val, 0.0, 1.0)
		throttle = _touch_throttle_val


func set_brake_pressed(pressed: bool) -> void:
	_brake_touch = pressed


func toggle_engine() -> void:
	if flight_state == FlightState.CRASHED:
		return
	if not engine_on and fuel <= 0.0:
		AudioManager.play_warning()
		return
	engine_on = not engine_on
	if not engine_on:
		throttle = 0.0
	AudioManager.play_ui_click()
	_emit_telemetry()


func toggle_landing_assist() -> void:
	landing_assist = not landing_assist
	AudioManager.play_ui_click()


func cycle_camera_zoom() -> void:
	if _manual_zoom_offset < -0.1:
		_manual_zoom_offset = 0.15
	elif _manual_zoom_offset > 0.1:
		_manual_zoom_offset = 0.0
	else:
		_manual_zoom_offset = -0.22
	AudioManager.play_ui_click()


func add_trauma(amount: float) -> void:
	_camera_trauma = clampf(_camera_trauma + amount, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if GameManager.current_state != GameManager.GameState.FLIGHT:
		return
	if flight_state == FlightState.CRASHED:
		_update_camera(delta)
		return

	_handle_keyboard_inputs(delta)
	_step_physics(delta)
	_update_visuals(delta)
	_update_camera(delta)
	_emit_telemetry()


func _handle_keyboard_inputs(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_engine"):
		toggle_engine()
	if Input.is_action_just_pressed("toggle_landing_assist"):
		toggle_landing_assist()

	if not _touch_throttle_active:
		var t_axis := Input.get_axis("throttle_down", "throttle_up")
		if absf(t_axis) > 0.05:
			if not engine_on and t_axis > 0.0 and fuel > 0.0:
				engine_on = true
			throttle = clampf(throttle + t_axis * 0.65 * delta, 0.0, 1.0)


func _step_physics(delta: float) -> void:
	var lvls := GameManager.get_upgrade_levels(data.id)
	var eff_max_speed := data.get_effective_max_speed(int(lvls.get("engine", 0)))
	var eff_accel := data.get_effective_acceleration(int(lvls.get("engine", 0)))
	var eff_turn := data.get_effective_turn_rate(int(lvls.get("handling", 0)))
	var eff_rate := data.get_effective_efficiency(int(lvls.get("fuel", 0)))

	var kb_steer := Input.get_axis("steer_left", "steer_right")
	var steer := _touch_steer if absf(_touch_steer) > 0.02 else kb_steer
	var sens := float(GameManager.settings.get("touch_sensitivity", 1.0))
	steer = clampf(steer * sens, -1.0, 1.0)

	var braking := _brake_touch or Input.is_action_pressed("brake")

	# Bahan bakar
	if engine_on and fuel > 0.0:
		var burn := (data.fuel_consumption_per_sec * (0.18 + 0.82 * throttle)) / eff_rate * delta
		fuel = maxf(0.0, fuel - burn)
		if fuel <= max_fuel * 0.15 and not _low_fuel_notified:
			_low_fuel_notified = true
			low_fuel_warning.emit()
			AudioManager.play_warning()
		if fuel <= 0.0:
			engine_on = false
			throttle = 0.0
			AudioManager.play_warning()

	# Kecepatan horizontal
	var on_ground := altitude <= 2.0
	var target_speed := eff_max_speed * throttle if engine_on else 0.0
	if on_ground and braking:
		speed = maxf(0.0, speed - data.brake_power * delta)
	elif speed < target_speed:
		speed = minf(target_speed, speed + eff_accel * delta)
	else:
		var drag := data.deceleration * (1.25 if on_ground else 0.55)
		speed = maxf(target_speed, speed - drag * delta)

	# Steering / Rudder
	if on_ground:
		if speed > 4.0:
			var ground_turn_factor := clampf(speed / 60.0, 0.25, 1.0)
			heading_deg = fposmod(heading_deg + steer * data.rudder_ground_turn_deg * ground_turn_factor * delta, 360.0)
	else:
		var air_authority := clampf(speed / data.stall_speed, 0.35, 1.15)
		heading_deg = fposmod(heading_deg + steer * eff_turn * air_authority * delta, 360.0)

	# Gerak 2D
	var move_dir := Vector2.UP.rotated(deg_to_rad(heading_deg))
	velocity = move_dir * speed
	var prev_pos := global_position
	move_and_slide()
	var moved_km := MathUtils.pixels_to_km(global_position.distance_to(prev_pos))
	_distance_accum_km += moved_km
	if _distance_accum_km >= 0.5:
		GameManager.record_flight_stats(_distance_accum_km, false, false)
		_distance_accum_km = 0.0

	# Ketinggian, Takeoff, Stall & Landing
	var prev_alt := altitude
	var runway_info := _query_runway_under_plane()
	var near_runway: bool = bool(runway_info.get("near_runway", false))

	if on_ground:
		altitude = 0.0
		vertical_speed = 0.0
		if engine_on and speed >= data.takeoff_speed and throttle >= 0.55:
			vertical_speed = data.climb_rate * 0.65
			altitude += vertical_speed * delta
			_set_flight_state(FlightState.AIRBORNE)
		elif speed > 5.0:
			if speed >= data.takeoff_speed * 0.6:
				_set_flight_state(FlightState.TAKEOFF_ROLL)
			else:
				_set_flight_state(FlightState.TAXIING)
		else:
			_set_flight_state(FlightState.GROUND_STOPPED)
	else:
		var is_stall := speed < data.stall_speed
		if is_stall:
			vertical_speed = MathUtils.exp_smooth(vertical_speed, -580.0, 3.5, delta)
			_set_flight_state(FlightState.STALLING)
			AudioManager.play_warning()
			add_trauma(0.18 * delta)
		elif landing_assist and near_runway and throttle < 0.45:
			var target_vs := -240.0
			vertical_speed = MathUtils.exp_smooth(vertical_speed, target_vs, 4.0, delta)
			_set_flight_state(FlightState.LANDING_APPROACH)
		elif throttle >= 0.52 and speed >= data.takeoff_speed:
			var climb_ratio := clampf((throttle - 0.50) * 2.0, 0.0, 1.0)
			var target_vs := data.climb_rate * climb_ratio
			if altitude >= data.max_altitude:
				target_vs = 0.0
			vertical_speed = MathUtils.exp_smooth(vertical_speed, target_vs, 3.0, delta)
			_set_flight_state(FlightState.AIRBORNE)
		else:
			var target_vs := -220.0 * clampf(1.0 - throttle * 2.0, 0.15, 1.0)
			vertical_speed = MathUtils.exp_smooth(vertical_speed, target_vs, 3.0, delta)
			_set_flight_state(FlightState.LANDING_APPROACH if vertical_speed < -40.0 else FlightState.AIRBORNE)

		altitude = clampf(altitude + vertical_speed * delta, 0.0, data.max_altitude)

		# Cek sentuhan landasan (Touchdown)
		if prev_alt > 2.0 and altitude <= 0.0:
			_handle_touchdown(runway_info)

	# Cek bahaya gunung saat terbang rendah
	if _world_manager != null and _world_manager.has_method("get_terrain_elevation_at"):
		var terrain_h: float = float(_world_manager.call("get_terrain_elevation_at", global_position))
		if terrain_h > 0.0 and altitude < terrain_h and speed > 45.0:
			_trigger_crash("Menabrak pegunungan!")

	# Update Audio
	AudioManager.update_flight_audio(engine_on, throttle, clampf(speed / maxf(eff_max_speed, 1.0), 0.0, 1.0), altitude)


func _query_runway_under_plane() -> Dictionary:
	if _world_manager != null and _world_manager.has_method("get_runway_info_at"):
		return _world_manager.call("get_runway_info_at", global_position, heading_deg)
	# Default fallback untuk pengujian mandiri tanpa WorldManager
	return {"on_runway": true, "near_runway": true, "aligned": true, "airport_id": "skyhaven_intl"}


func _handle_touchdown(runway_info: Dictionary) -> void:
	var on_rwy: bool = bool(runway_info.get("on_runway", false))
	var aligned: bool = bool(runway_info.get("aligned", false))
	var ap_id: String = str(runway_info.get("airport_id", ""))
	var safe_speed := speed <= data.takeoff_speed * 1.45
	var soft_vs := absf(vertical_speed) <= 360.0

	dust_particles.restart()
	dust_particles.emitting = true
	AudioManager.play_touchdown()

	if on_rwy and aligned and safe_speed and soft_vs:
		add_trauma(0.18)
		GameManager.record_flight_stats(0.0, true, true)
		_set_flight_state(FlightState.TAXIING)
		landed.emit(true, true, ap_id)
	elif on_rwy and safe_speed:
		hull = maxf(0.0, hull - 12.0)
		add_trauma(0.35)
		GameManager.record_flight_stats(0.0, false, true)
		_set_flight_state(FlightState.TAXIING)
		landed.emit(false, true, ap_id)
	else:
		var dmg := 38.0 if on_rwy else 65.0
		if not safe_speed:
			dmg += 35.0
		hull = maxf(0.0, hull - dmg)
		add_trauma(0.65)
		if hull <= 0.0:
			_trigger_crash("Pendaratan keras di luar landasan!")
		else:
			speed *= 0.45
			_set_flight_state(FlightState.TAXIING)
			landed.emit(false, on_rwy, ap_id)


func _trigger_crash(reason: String) -> void:
	if flight_state == FlightState.CRASHED:
		return
	engine_on = false
	throttle = 0.0
	speed = 0.0
	altitude = 0.0
	hull = 0.0
	_set_flight_state(FlightState.CRASHED)
	add_trauma(1.0)
	crash_particles.restart()
	crash_particles.emitting = true
	AudioManager.stop_flight_audio()
	AudioManager.play_crash()
	crashed.emit(reason)


func _set_flight_state(new_state: FlightState) -> void:
	if flight_state != new_state:
		flight_state = new_state
		flight_state_changed.emit(new_state)


func _update_visuals(delta: float) -> void:
	var rot_rad := deg_to_rad(heading_deg)
	visual_root.rotation = rot_rad
	shadow_sprite.rotation = rot_rad

	# Efek ketinggian: pesawat sedikit membesar saat tinggi, bayangan menjauh & mengecil
	var alt_t := clampf(altitude / 12000.0, 0.0, 1.0)
	var bank_squeeze := 1.0 - absf(_touch_steer) * (0.14 if altitude > 10.0 else 0.02)
	var base_s := data.sprite_scale * lerpf(1.0, 1.18, alt_t)
	visual_root.scale = Vector2(base_s * bank_squeeze, base_s)

	shadow_sprite.position = Vector2(12.0, 14.0) + Vector2(95.0, 110.0) * alt_t
	shadow_sprite.scale = Vector2.ONE * data.sprite_scale * lerpf(0.95, 0.55, alt_t)
	shadow_sprite.modulate.a = lerpf(0.45, 0.16, alt_t)

	# Baling-baling berputar
	if propeller_visual.visible:
		var prop_rpm := (12.0 + throttle * 38.0) if engine_on else (speed * 0.08)
		propeller_visual.rotation += prop_rpm * delta

	# Jejak asap / contrail
	contrail_particles.emitting = (altitude > 800.0 and speed > data.takeoff_speed * 1.1)
	var over_water := false
	if altitude > 2.0 and altitude < 220.0 and speed > 65.0 and _world_manager != null and _world_manager.has_method("get_biome_at"):
		var b: String = str(_world_manager.call("get_biome_at", global_position))
		over_water = (b == "Ocean" or b == "River")
	water_spray_particles.emitting = over_water


func _update_camera(delta: float) -> void:
	var vel_dir := Vector2.UP.rotated(deg_to_rad(heading_deg))
	var speed_t := clampf(speed / maxf(data.max_speed, 1.0), 0.0, 1.0)
	var target_offset := vel_dir * camera_lookahead_distance * speed_t
	flight_camera.offset = MathUtils.exp_smooth_vec2(flight_camera.offset, target_offset, camera_smooth_rate, delta)

	var alt_t := clampf(altitude / 18000.0, 0.0, 1.0)
	var target_zoom := lerpf(1.12, 0.64, clampf(speed_t * 0.55 + alt_t * 0.45, 0.0, 1.0)) + _manual_zoom_offset
	target_zoom = clampf(target_zoom, 0.45, 1.35)
	var z := MathUtils.exp_smooth(flight_camera.zoom.x, target_zoom, 3.2, delta)
	flight_camera.zoom = Vector2(z, z)

	# Trauma shake
	if _camera_trauma > 0.0:
		_camera_trauma = maxf(0.0, _camera_trauma - 1.8 * delta)
		var shake := _camera_trauma * _camera_trauma * 16.0
		flight_camera.offset += Vector2(randf_range(-shake, shake), randf_range(-shake, shake))


func _emit_telemetry() -> void:
	telemetry_updated.emit(
		speed,
		altitude,
		fuel,
		max_fuel,
		hull,
		max_hull,
		heading_deg,
		throttle,
		engine_on,
		flight_state == FlightState.STALLING
	)
