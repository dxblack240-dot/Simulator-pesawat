class_name AircraftController3D
extends CharacterBody3D

## Kontroler pesawat 3D low-poly dengan kamera orbit anti-tembus tanah, tekstur pesawat detail, lihat belakang, dan fisika penerbangan lengkap.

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
signal camera_mode_changed(is_cockpit: bool)

enum CameraMode { CHASE_NEAR, CHASE_FAR, COCKPIT }
var camera_mode: CameraMode = CameraMode.CHASE_NEAR
var _tree_hit_cooldown: float = 0.0

var data: AircraftData
var flight_state: FlightState = FlightState.GROUND_STOPPED

var engine_on: bool = false
var throttle: float = 0.0
var speed: float = 0.0
var altitude: float = 0.0 # Ketinggian relatif di atas tanah (skala ft)
var vertical_speed: float = 0.0
var fuel: float = 100.0
var max_fuel: float = 100.0
var hull: float = 100.0
var max_hull: float = 100.0
var heading_deg: float = 0.0
var landing_assist: bool = true
var pilot_controlled: bool = true

var _touch_steer: float = 0.0
var _touch_throttle_active: bool = false
var _brake_touch: bool = false
var _manual_zoom_offset: float = 0.0
var _camera_trauma: float = 0.0
var _low_fuel_notified: bool = false
var _distance_accum_km: float = 0.0
var _world_manager: WorldManager3D = null
var _bank_angle: float = 0.0
var _pitch_angle: float = 0.0
var _turb_time: float = 0.0

# Kontrol kamera sentuh: geser kiri/kanan/putar + tahan untuk lihat ke belakang (180 deg)
var _cam_touch_idx: int = -1
var _cam_mouse_held: bool = false
var _cam_touch_start: Vector2 = Vector2.ZERO
var _cam_touch_moved: bool = false
var _cam_hold_time: float = 0.0
var _cam_idle_time: float = 0.0
var _look_back: bool = false
var _cam_orbit_yaw: float = 0.0
var _cam_orbit_pitch: float = 0.0
var _smooth_yaw: float = 0.0
var _smooth_pitch: float = 0.0

@onready var visual_pivot: Node3D = $VisualPivot
@onready var plane_mesh: MeshInstance3D = $VisualPivot/PlaneMesh
@onready var livery_decal: MeshInstance3D = $VisualPivot/LiveryDecal
@onready var propeller_node: Node3D = $VisualPivot/PropellerNode
@onready var trail_left: CPUParticles3D = $VisualPivot/TrailLeft
@onready var trail_right: CPUParticles3D = $VisualPivot/TrailRight
@onready var camera_rig: Node3D = $CameraRig
@onready var chase_camera: Camera3D = $CameraRig/ChaseCamera
@onready var cockpit_camera: Camera3D = $VisualPivot/CockpitCamera


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	load_active_aircraft()
	GameManager.aircraft_changed.connect(_on_aircraft_changed)
	GameManager.livery_changed.connect(_on_livery_changed)
	GameManager.settings_changed.connect(_apply_camera_perf_settings)
	_apply_camera_perf_settings()


func _unhandled_input(event: InputEvent) -> void:
	if not pilot_controlled:
		return
	if GameManager.current_state != GameManager.GameState.FLIGHT:
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _cam_touch_idx == -1:
			_cam_touch_idx = te.index
			_cam_touch_start = te.position
			_cam_touch_moved = false
			_cam_hold_time = 0.0
			_cam_idle_time = 0.0
		elif not te.pressed and te.index == _cam_touch_idx:
			_cam_touch_idx = -1
			_look_back = false
			_cam_hold_time = 0.0
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _cam_touch_idx:
			if de.position.distance_to(_cam_touch_start) > 12.0:
				_cam_touch_moved = true
				_look_back = false
			_cam_orbit_yaw = wrapf(_cam_orbit_yaw - de.relative.x * 0.0065, -PI, PI)
			# Batasi pitch agar kamera tidak turun ke bawah tanah/air
			_cam_orbit_pitch = clampf(_cam_orbit_pitch - de.relative.y * 0.0045, -0.55, 0.22)
			_cam_idle_time = 0.0
	elif event is InputEventMouseButton and _cam_touch_idx == -1:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_cam_mouse_held = true
				_cam_touch_start = mb.position
				_cam_touch_moved = false
				_cam_hold_time = 0.0
				_cam_idle_time = 0.0
			else:
				_cam_mouse_held = false
				_look_back = false
				_cam_hold_time = 0.0
	elif event is InputEventMouseMotion and _cam_mouse_held and _cam_touch_idx == -1:
		var mm := event as InputEventMouseMotion
		if mm.position.distance_to(_cam_touch_start) > 12.0:
			_cam_touch_moved = true
			_look_back = false
		_cam_orbit_yaw = wrapf(_cam_orbit_yaw - mm.relative.x * 0.0065, -PI, PI)
		_cam_orbit_pitch = clampf(_cam_orbit_pitch - mm.relative.y * 0.0045, -0.55, 0.22)
		_cam_idle_time = 0.0


func set_world_manager(wm: WorldManager3D) -> void:
	_world_manager = wm


func set_pilot_controlled(active: bool) -> void:
	pilot_controlled = active
	if not active:
		_touch_steer = 0.0
		_touch_throttle_active = false
		_brake_touch = false


func get_global_position_2d() -> Vector2:
	return WorldGenerator.to_2d_pos(global_position)


func load_active_aircraft() -> void:
	data = GameManager.get_aircraft_data()
	var lvls := GameManager.get_upgrade_levels(data.id)
	max_fuel = data.get_effective_fuel_capacity(int(lvls.get("fuel", 0)))
	fuel = max_fuel
	max_hull = data.get_effective_max_hull(int(lvls.get("armor", 0)))
	hull = max_hull
	_low_fuel_notified = false

	_apply_livery_visuals()

	propeller_node.visible = not data.is_jet
	AudioManager.set_engine_type(data.is_jet)
	landing_assist = bool(GameManager.settings.get("landing_assist", true))
	_emit_telemetry()


func _apply_livery_visuals() -> void:
	if data == null:
		return
	var primary_col := GameManager.get_livery_primary_color()
	var accent_col := GameManager.get_livery_accent_color()

	plane_mesh.mesh = ProceduralMeshes3D.get_aircraft_mesh(data.category, primary_col, accent_col)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = ProceduralTextures.get_aircraft_detail_texture()
	mat.roughness = 0.36
	mat.metallic = 0.16
	plane_mesh.material_override = mat

	var txt := str(GameManager.livery.get("text", "")).strip_edges()
	var graf := str(GameManager.livery.get("graffiti", "None"))
	if txt.is_empty() and graf == "None":
		livery_decal.visible = false
	else:
		livery_decal.visible = (camera_mode != CameraMode.COCKPIT)
		var decal_tex := ProceduralTextures.create_livery_decal_texture(txt, graf, accent_col)
		var d_mat := StandardMaterial3D.new()
		d_mat.albedo_texture = decal_tex
		d_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		d_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		d_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		livery_decal.material_override = d_mat


func _on_aircraft_changed(_id: String) -> void:
	load_active_aircraft()


func _on_livery_changed() -> void:
	_apply_livery_visuals()


func _apply_camera_perf_settings() -> void:
	var is_low := bool(GameManager.settings.get("low_end_mode", true))
	var far_dist := 900.0 if is_low else 1600.0
	chase_camera.far = far_dist
	cockpit_camera.far = far_dist
	var p_amt := 12 if is_low else 28
	trail_left.amount = p_amt
	trail_right.amount = p_amt


func reset_at_airport(pos_2d: Vector2, start_heading_deg: float) -> void:
	var ground_y := 3.4
	if _world_manager != null:
		var p3 := WorldGenerator.to_3d_pos(pos_2d, 0.0)
		ground_y = maxf(3.3, _world_manager.get_ground_height_at_3d(p3) + 0.9)
	global_position = WorldGenerator.to_3d_pos(pos_2d, ground_y)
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
	_bank_angle = 0.0
	_pitch_angle = 0.0
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	_look_back = false
	_set_flight_state(FlightState.GROUND_STOPPED)
	_update_visuals_and_camera(0.016)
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
		throttle = clampf(val, 0.0, 1.0)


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
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = 0.0
	_look_back = false
	match camera_mode:
		CameraMode.CHASE_NEAR:
			camera_mode = CameraMode.CHASE_FAR
			_manual_zoom_offset = 7.5
			chase_camera.current = true
			cockpit_camera.current = false
			plane_mesh.visible = true
			_apply_livery_visuals()
			camera_mode_changed.emit(false)
		CameraMode.CHASE_FAR:
			camera_mode = CameraMode.COCKPIT
			cockpit_camera.current = true
			chase_camera.current = false
			plane_mesh.visible = false
			livery_decal.visible = false
			camera_mode_changed.emit(true)
		CameraMode.COCKPIT:
			camera_mode = CameraMode.CHASE_NEAR
			_manual_zoom_offset = 0.0
			chase_camera.current = true
			cockpit_camera.current = false
			plane_mesh.visible = true
			_apply_livery_visuals()
			camera_mode_changed.emit(false)
	AudioManager.play_ui_click()


func add_trauma(amount: float) -> void:
	_camera_trauma = clampf(_camera_trauma + amount, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if not pilot_controlled:
		return
	if GameManager.current_state != GameManager.GameState.FLIGHT:
		return
	if flight_state == FlightState.CRASHED:
		_update_visuals_and_camera(delta)
		return

	_handle_keyboard_inputs(delta)
	_step_physics(delta)
	_update_visuals_and_camera(delta)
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

	var on_ground := altitude <= 2.0
	var target_speed := eff_max_speed * throttle if engine_on else 0.0
	if on_ground and braking:
		speed = maxf(0.0, speed - data.brake_power * delta)
	elif speed < target_speed:
		speed = minf(target_speed, speed + eff_accel * delta)
	else:
		var drag := data.deceleration * (1.25 if on_ground else 0.55)
		speed = maxf(target_speed, speed - drag * delta)

	if on_ground:
		if speed > 4.0:
			heading_deg = fposmod(heading_deg + steer * data.rudder_ground_turn_deg * clampf(speed / 60.0, 0.25, 1.0) * delta, 360.0)
	else:
		heading_deg = fposmod(heading_deg + steer * eff_turn * clampf(speed / data.stall_speed, 0.35, 1.15) * delta, 360.0)

	# Gerak 3D (WORLD_TO_3D * speed)
	var fwd := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(heading_deg))
	var speed_3d := speed * WorldGenerator.WORLD_TO_3D
	var prev_2d := get_global_position_2d()
	global_position += fwd * speed_3d * delta

	var moved_km := MathUtils.pixels_to_km(get_global_position_2d().distance_to(prev_2d))
	_distance_accum_km += moved_km
	if _distance_accum_km >= 0.5:
		GameManager.record_flight_stats(_distance_accum_km, false, false)
		_distance_accum_km = 0.0

	var pos2d := get_global_position_2d()
	var runway_info := _world_manager.get_runway_info_at_2d(pos2d, heading_deg) if _world_manager != null else {"on_runway": true, "near_runway": true, "aligned": true, "airport_id": "cgk_soetta"}
	var near_runway: bool = bool(runway_info.get("near_runway", false))

	var prev_alt := altitude
	if on_ground:
		altitude = 0.0
		vertical_speed = 0.0
		if engine_on and speed >= data.takeoff_speed and throttle >= 0.55:
			vertical_speed = data.climb_rate * 0.65
			altitude += vertical_speed * delta
			_set_flight_state(FlightState.AIRBORNE)
		elif speed > 5.0:
			_set_flight_state(FlightState.TAKEOFF_ROLL if speed >= data.takeoff_speed * 0.6 else FlightState.TAXIING)
		else:
			_set_flight_state(FlightState.GROUND_STOPPED)
	else:
		if speed < data.stall_speed:
			vertical_speed = MathUtils.exp_smooth(vertical_speed, -580.0, 3.5, delta)
			_set_flight_state(FlightState.STALLING)
			AudioManager.play_warning()
			add_trauma(0.18 * delta)
		elif landing_assist and near_runway and throttle < 0.45:
			vertical_speed = MathUtils.exp_smooth(vertical_speed, -240.0, 4.0, delta)
			_set_flight_state(FlightState.LANDING_APPROACH)
		elif throttle >= 0.52 and speed >= data.takeoff_speed:
			var target_vs := data.climb_rate * clampf((throttle - 0.50) * 2.0, 0.0, 1.0)
			if altitude >= data.max_altitude:
				target_vs = 0.0
			vertical_speed = MathUtils.exp_smooth(vertical_speed, target_vs, 3.0, delta)
			_set_flight_state(FlightState.AIRBORNE)
		else:
			var target_vs := -220.0 * clampf(1.0 - throttle * 2.0, 0.15, 1.0)
			vertical_speed = MathUtils.exp_smooth(vertical_speed, target_vs, 3.0, delta)
			_set_flight_state(FlightState.LANDING_APPROACH if vertical_speed < -40.0 else FlightState.AIRBORNE)

		altitude = clampf(altitude + vertical_speed * delta, 0.0, data.max_altitude)
		if prev_alt > 2.0 and altitude <= 0.0:
			_handle_touchdown(runway_info)

	# Sinkronkan ketinggian Y 3D dengan terrain di bawah pesawat
	var ground_h := _world_manager.get_ground_height_at_3d(global_position) if _world_manager != null else 3.2
	var target_y := ground_h + 0.9 + altitude * 0.045
	global_position.y = MathUtils.exp_smooth(global_position.y, target_y, 8.0, delta)

	# Fisik tabrakan pohon pinus
	if _tree_hit_cooldown > 0.0:
		_tree_hit_cooldown = maxf(0.0, _tree_hit_cooldown - delta)
	elif speed > 35.0 and _world_manager != null and _world_manager.check_tree_collision_3d(global_position, 2.6):
		_tree_hit_cooldown = 0.65
		hull = maxf(0.0, hull - 28.0)
		speed *= 0.62
		add_trauma(0.75)
		AudioManager.play_warning()
		if hull <= 0.0:
			_trigger_crash("Menabrak pepohonan!")

	# Animasi sudut bank & pitch (+ turbulensi ringan saat badai petir)
	_turb_time += delta
	var storm_bank := 0.0
	var storm_pitch := 0.0
	if _world_manager != null and _world_manager.is_storm_active() and altitude > 10.0:
		storm_bank = sin(_turb_time * 5.2) * 0.06
		storm_pitch = cos(_turb_time * 4.1) * 0.03
		add_trauma(0.04 * delta)

	var target_bank := -steer * (0.48 if altitude > 6.0 else 0.04) + storm_bank
	var target_pitch := (clampf(vertical_speed / 900.0, -0.32, 0.35) if altitude > 2.0 else 0.0) + storm_pitch
	_bank_angle = MathUtils.exp_smooth(_bank_angle, target_bank, 6.0, delta)
	_pitch_angle = MathUtils.exp_smooth(_pitch_angle, target_pitch, 5.0, delta)

	AudioManager.update_flight_audio(engine_on, throttle, clampf(speed / maxf(eff_max_speed, 1.0), 0.0, 1.0), altitude)


func _handle_touchdown(runway_info: Dictionary) -> void:
	var on_rwy: bool = bool(runway_info.get("on_runway", false))
	var aligned: bool = bool(runway_info.get("aligned", false))
	var ap_id: String = str(runway_info.get("airport_id", ""))
	var safe_speed := speed <= data.takeoff_speed * 1.45
	var soft_vs := absf(vertical_speed) <= 360.0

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
	AudioManager.stop_flight_audio()
	AudioManager.play_crash()
	crashed.emit(reason)


func _set_flight_state(new_state: FlightState) -> void:
	if flight_state != new_state:
		flight_state = new_state
		flight_state_changed.emit(new_state)


func _update_visuals_and_camera(delta: float) -> void:
	rotation.y = -deg_to_rad(heading_deg)
	visual_pivot.rotation = Vector3(_pitch_angle, 0.0, _bank_angle)

	if propeller_node.visible:
		var rpm := (16.0 + throttle * 45.0) if engine_on else (speed * 0.1)
		propeller_node.rotation.z += rpm * delta

	var show_trails := altitude > 45.0 and speed > data.takeoff_speed * 0.9
	trail_left.emitting = show_trails
	trail_right.emitting = show_trails

	# Logika tekan-tahan untuk lihat ke belakang & orbit kamera sentuh
	var touching := (_cam_touch_idx != -1) or _cam_mouse_held
	if touching:
		if not _cam_touch_moved:
			_cam_hold_time += delta
			if _cam_hold_time >= 0.22:
				_look_back = true
	else:
		_cam_idle_time += delta
		if _cam_idle_time > 1.8 and speed > 15.0:
			_cam_orbit_yaw = MathUtils.exp_smooth(_cam_orbit_yaw, 0.0, 1.5, delta)
			_cam_orbit_pitch = MathUtils.exp_smooth(_cam_orbit_pitch, 0.0, 1.5, delta)

	var target_yaw := PI if _look_back else _cam_orbit_yaw
	var target_pitch := 0.04 if _look_back else _cam_orbit_pitch
	_smooth_yaw = lerp_angle(_smooth_yaw, target_yaw, 1.0 - exp(-10.0 * delta))
	_smooth_pitch = MathUtils.exp_smooth(_smooth_pitch, target_pitch, 10.0, delta)

	# Kamera chase dengan orbit sentuh 360 derajat + anti-tembus tanah/air
	var spd_t := clampf(speed / maxf(data.max_speed, 1.0), 0.0, 1.0)
	var base_dist := 18.0 + spd_t * 6.0 + _manual_zoom_offset
	var base_h := 6.5 + spd_t * 3.0
	var local_offset := Vector3(0.0, base_h, base_dist)
	local_offset = local_offset.rotated(Vector3.RIGHT, _smooth_pitch)
	local_offset = local_offset.rotated(Vector3.UP, _smooth_yaw)
	chase_camera.position = chase_camera.position.lerp(local_offset, 1.0 - exp(-8.0 * delta))

	# Pastikan posisi dunia kamera selalu di atas permukaan tanah/laut
	if _world_manager != null:
		var cam_world := chase_camera.global_position
		var cam_ground_h := _world_manager.get_ground_height_at_3d(cam_world)
		var min_cam_y := maxf(2.2, cam_ground_h + 2.2)
		if cam_world.y < min_cam_y:
			cam_world.y = min_cam_y
			chase_camera.global_position = cam_world

	chase_camera.look_at(global_position + Vector3(0, 1.2, 0), Vector3.UP)

	# Kamera kokpit juga bisa menoleh kiri/kanan/belakang
	cockpit_camera.rotation = Vector3(clampf(_smooth_pitch, -0.45, 0.25), _smooth_yaw, 0.0)

	if _camera_trauma > 0.0:
		_camera_trauma = maxf(0.0, _camera_trauma - 1.8 * delta)
		var s := _camera_trauma * _camera_trauma * 0.8
		chase_camera.h_offset = randf_range(-s, s)
		chase_camera.v_offset = randf_range(-s, s)
	else:
		chase_camera.h_offset = 0.0
		chase_camera.v_offset = 0.0


func _emit_telemetry() -> void:
	telemetry_updated.emit(speed, altitude, fuel, max_fuel, hull, max_hull, heading_deg, throttle, engine_on, flight_state == FlightState.STALLING)
