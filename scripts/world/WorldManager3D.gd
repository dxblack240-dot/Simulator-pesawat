class_name WorldManager3D
extends Node3D

## Pengelola dunia 3D low-poly dengan siklus hari otomatis (Pagi/Siang/Sore Senja/Malam),
## cuaca otomatis (Kemarau/Hujan/Hujan Badai Petir/Hujan Salju), chunk streaming, dan optimasi Android low-end.

signal entered_service_zone(airport: AirportData)
signal exited_service_zone()
signal airport_discovered(airport: AirportData)
signal environment_status_changed(time_label: String, weather_label: String)

enum WeatherType { KEMARAU, HUJAN, BADAI_PETIR, SALJU }

const CLOUD_CLUSTER_COUNT := 18
const PUFFS_PER_CLUSTER := 10
const CLOUD_ALPHA_LEVELS := 8
const DAY_CYCLE_DURATION := 240.0 # 4 menit per 1 hari penuh
const WEATHER_DURATION := 65.0
const WEATHER_NAMES := ["Kemarau", "Hujan", "Hujan Badai Petir", "Hujan Salju"]

@export var chunk_scene: PackedScene
@export var airport_scene: PackedScene

var generator: WorldGenerator
var _active_chunks: Dictionary = {} # Vector2i -> WorldChunk3D
var _chunk_pool: Array[WorldChunk3D] = []
var _chunk_build_queue: Array[Vector2i] = []
var _airports: Dictionary = {} # String -> AirportController3D

# Awan 3D bergaya asap tertiup angin dengan 8 material terkuantisasi
var _cloud_puffs: Array[Dictionary] = []
var _cloud_mats: Array[StandardMaterial3D] = []
var _cluster_centers: Array[Vector3] = []
var _cluster_vels: Array[Vector3] = []
var _wind_dir: Vector3 = Vector3(1.0, 0.0, 0.25).normalized()
var _wind_time: float = 0.0
var _prev_plane_pos: Vector3 = Vector3.ZERO

# Siklus hari & cuaca otomatis
var _day_time: float = 0.30 # Mulai pagi cerah
var _weather: WeatherType = WeatherType.KEMARAU
var _weather_timer: float = 0.0
var _lightning_flash: float = 0.0
var _lightning_cooldown: float = 5.0
var _last_time_label: String = ""
var _last_weather_label: String = ""
var _sky_mat: ProceduralSkyMaterial = null
var _env_res: Environment = null
var _rain_particles: CPUParticles3D = null
var _snow_particles: CPUParticles3D = null

var _target_aircraft: Node3D = null
var _last_chunk: Vector2i = Vector2i(99999, 99999)
var _current_service_airport_id: String = ""
var _low_end_mode: bool = true

@onready var chunks_root: Node3D = $ChunksRoot
@onready var airports_root: Node3D = $AirportsRoot
@onready var clouds_root: Node3D = $CloudsRoot
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var sun_light: DirectionalLight3D = $DirectionalLight3D


func _ready() -> void:
	generator = WorldGenerator.new()
	GameManager.airport_catalog = generator.get_airports()
	_low_end_mode = bool(GameManager.settings.get("low_end_mode", true))
	GameManager.settings_changed.connect(_on_settings_changed)
	_init_environment_and_weather()
	_spawn_airports()
	_spawn_volumetric_clouds()
	update_gps_visuals(GameManager.gps_target_airport_id)
	_update_day_and_weather(0.0)


func _init_environment_and_weather() -> void:
	if world_env != null and world_env.environment != null:
		_env_res = world_env.environment
		if _env_res.sky != null and _env_res.sky.sky_material is ProceduralSkyMaterial:
			_sky_mat = _env_res.sky.sky_material as ProceduralSkyMaterial

	_rain_particles = _create_weather_particles(true)
	_snow_particles = _create_weather_particles(false)
	add_child(_rain_particles)
	add_child(_snow_particles)
	_apply_weather_particle_budget()


func _create_weather_particles(is_rain: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 45 if _low_end_mode else 95
	p.lifetime = 0.85 if is_rain else 2.2
	p.preprocess = 0.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(26.0, 2.0, 26.0)
	p.direction = Vector3(-0.18, -1.0, 0.08).normalized()
	p.spread = 8.0 if is_rain else 28.0
	p.gravity = Vector3(0.0, -18.0 if is_rain else -2.8, 0.0)
	p.initial_velocity_min = 24.0 if is_rain else 4.0
	p.initial_velocity_max = 32.0 if is_rain else 7.5
	p.local_coords = false

	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 1.35, 0.05) if is_rain else Vector3(0.24, 0.24, 0.24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.86, 1.0, 0.52) if is_rain else Color(0.96, 0.98, 1.0, 0.82)
	bm.material = mat
	p.mesh = bm
	return p


func _apply_weather_particle_budget() -> void:
	var rain_amt := 45 if _low_end_mode else 95
	var snow_amt := 36 if _low_end_mode else 78
	if _rain_particles != null:
		_rain_particles.amount = rain_amt
	if _snow_particles != null:
		_snow_particles.amount = snow_amt


func _on_settings_changed() -> void:
	var new_low := bool(GameManager.settings.get("low_end_mode", true))
	if new_low != _low_end_mode:
		_low_end_mode = new_low
		_apply_weather_particle_budget()
		_last_chunk = Vector2i(99999, 99999)
		if _target_aircraft != null:
			_queue_chunks(_target_aircraft.global_position, true)


func set_target_aircraft(ac: Node3D) -> void:
	_target_aircraft = ac
	_last_chunk = Vector2i(99999, 99999)
	if _target_aircraft != null:
		_prev_plane_pos = _target_aircraft.global_position
		_queue_chunks(_target_aircraft.global_position, true)


func _process(delta: float) -> void:
	_update_day_and_weather(delta)
	if _target_aircraft == null:
		return
	var pos3d := _target_aircraft.global_position
	_queue_chunks(pos3d, false)
	_process_chunk_queue(1)
	_update_airports_and_zones(pos3d)
	_update_clouds(pos3d, delta)
	_update_weather_particle_positions(pos3d)
	_prev_plane_pos = pos3d


func _update_weather_particle_positions(plane_pos: Vector3) -> void:
	var p_origin := plane_pos + Vector3(0.0, 18.0, 0.0)
	if _rain_particles != null:
		_rain_particles.global_position = p_origin
	if _snow_particles != null:
		_snow_particles.global_position = p_origin


func _update_day_and_weather(delta: float) -> void:
	_day_time = fmod(_day_time + delta / DAY_CYCLE_DURATION, 1.0)
	_weather_timer += delta
	if _weather_timer >= WEATHER_DURATION:
		_weather_timer = 0.0
		_weather = ((int(_weather) + 1) % 4) as WeatherType

	# Petir saat Hujan Badai Petir
	if _weather == WeatherType.BADAI_PETIR:
		_lightning_cooldown -= delta
		if _lightning_cooldown <= 0.0:
			_lightning_flash = 1.0
			_lightning_cooldown = randf_range(3.5, 8.5)
	_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.5)

	# Pencahayaan berdasarkan fase hari:
	# 0.00-0.20 Malam, 0.20-0.38 Pagi, 0.38-0.68 Siang, 0.68-0.84 Sore Senja, 0.84-1.00 Malam
	var t_label := get_time_label()
	var w_label := get_weather_label()
	if t_label != _last_time_label or w_label != _last_weather_label:
		_last_time_label = t_label
		_last_weather_label = w_label
		environment_status_changed.emit(t_label, w_label)

	var sky_top := Color(0.55, 0.72, 0.88)
	var sky_hor := Color(0.76, 0.83, 0.90)
	var sun_col := Color(1.0, 0.96, 0.90)
	var sun_energy := 1.15
	var amb_col := Color(0.78, 0.84, 0.90)
	var amb_energy := 0.65
	var sun_pitch := -45.0

	if _day_time >= 0.20 and _day_time < 0.38:
		# Pagi
		var u := (_day_time - 0.20) / 0.18
		sky_top = Color(0.24, 0.36, 0.58).lerp(Color(0.52, 0.72, 0.90), u)
		sky_hor = Color(0.88, 0.62, 0.45).lerp(Color(0.78, 0.86, 0.94), u)
		sun_col = Color(1.0, 0.72, 0.48).lerp(Color(1.0, 0.95, 0.88), u)
		sun_energy = lerpf(0.55, 1.10, u)
		amb_energy = lerpf(0.45, 0.65, u)
		sun_pitch = lerpf(-12.0, -48.0, u)
	elif _day_time >= 0.38 and _day_time < 0.68:
		# Siang
		var u := (_day_time - 0.38) / 0.30
		sky_top = Color(0.48, 0.70, 0.92)
		sky_hor = Color(0.76, 0.85, 0.94)
		sun_col = Color(1.0, 0.98, 0.92)
		sun_energy = 1.22
		amb_energy = 0.70
		sun_pitch = lerpf(-48.0, -72.0, sin(u * PI))
	elif _day_time >= 0.68 and _day_time < 0.84:
		# Sore Senja
		var u := (_day_time - 0.68) / 0.16
		sky_top = Color(0.48, 0.68, 0.90).lerp(Color(0.26, 0.22, 0.42), u)
		sky_hor = Color(0.86, 0.68, 0.54).lerp(Color(0.95, 0.45, 0.28), sin(u * PI))
		sun_col = Color(1.0, 0.75, 0.48).lerp(Color(0.96, 0.42, 0.26), u)
		sun_energy = lerpf(1.05, 0.38, u)
		amb_col = Color(0.82, 0.72, 0.68).lerp(Color(0.35, 0.34, 0.50), u)
		amb_energy = lerpf(0.62, 0.38, u)
		sun_pitch = lerpf(-42.0, -8.0, u)
	else:
		# Malam
		sky_top = Color(0.05, 0.08, 0.16)
		sky_hor = Color(0.11, 0.16, 0.28)
		sun_col = Color(0.55, 0.66, 0.90) # Cahaya bulan lembut
		sun_energy = 0.34
		amb_col = Color(0.22, 0.28, 0.42)
		amb_energy = 0.34
		sun_pitch = -32.0

	# Modifikasi oleh cuaca otomatis
	var fog_dens := 0.0011 if _low_end_mode else 0.0009
	var overcast := 0.0
	var cloud_tint := Color(0.97, 0.985, 1.0)
	match _weather:
		WeatherType.KEMARAU:
			fog_dens = 0.0008
			overcast = 0.0
		WeatherType.HUJAN:
			fog_dens = 0.0022
			overcast = 0.45
			cloud_tint = Color(0.72, 0.76, 0.82)
		WeatherType.BADAI_PETIR:
			fog_dens = 0.0032
			overcast = 0.72
			cloud_tint = Color(0.45, 0.48, 0.56)
		WeatherType.SALJU:
			fog_dens = 0.0026
			overcast = 0.55
			cloud_tint = Color(0.92, 0.95, 1.0)

	if overcast > 0.0:
		var grey_sky := Color(0.44, 0.49, 0.56) if _day_time >= 0.20 and _day_time < 0.84 else Color(0.08, 0.10, 0.15)
		sky_top = sky_top.lerp(grey_sky, overcast)
		sky_hor = sky_hor.lerp(grey_sky.lightened(0.14), overcast)
		sun_energy *= (1.0 - overcast * 0.45)

	if _lightning_flash > 0.01:
		sun_energy += _lightning_flash * 2.1
		amb_energy += _lightning_flash * 0.85
		sky_hor = sky_hor.lerp(Color(0.88, 0.92, 1.0), _lightning_flash * 0.65)

	if sun_light != null:
		sun_light.rotation_degrees = Vector3(sun_pitch, 32.0, 0.0)
		sun_light.light_color = sun_col
		sun_light.light_energy = sun_energy

	if _sky_mat != null:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_hor
		_sky_mat.ground_horizon_color = sky_hor
		_sky_mat.ground_bottom_color = sky_hor.darkened(0.42)

	if _env_res != null:
		_env_res.ambient_light_color = amb_col
		_env_res.ambient_light_energy = amb_energy
		_env_res.fog_light_color = sky_hor
		_env_res.fog_density = fog_dens

	for mat in _cloud_mats:
		mat.albedo_color = Color(cloud_tint.r, cloud_tint.g, cloud_tint.b, mat.albedo_color.a)

	if _rain_particles != null:
		_rain_particles.emitting = (_weather == WeatherType.HUJAN or _weather == WeatherType.BADAI_PETIR)
	if _snow_particles != null:
		_snow_particles.emitting = (_weather == WeatherType.SALJU)


func get_time_label() -> String:
	if _day_time >= 0.20 and _day_time < 0.38:
		return "Pagi"
	elif _day_time >= 0.38 and _day_time < 0.68:
		return "Siang"
	elif _day_time >= 0.68 and _day_time < 0.84:
		return "Sore Senja"
	return "Malam"


func get_weather_label() -> String:
	return WEATHER_NAMES[int(_weather)]


func is_storm_active() -> bool:
	return _weather == WeatherType.BADAI_PETIR


func _queue_chunks(pos3d: Vector3, immediate: bool) -> void:
	var cx := int(floor(pos3d.x / WorldGenerator.CHUNK_SIZE_3D))
	var cy := int(floor(pos3d.z / WorldGenerator.CHUNK_SIZE_3D))
	var center := Vector2i(cx, cy)
	if center == _last_chunk:
		return
	_last_chunk = center

	var radius := 1 if _low_end_mode else 2
	var needed: Dictionary = {}
	var needed_list: Array[Vector2i] = []
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var k := Vector2i(cx + dx, cy + dy)
			needed[k] = true
			needed_list.append(k)

	needed_list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(center) < b.distance_squared_to(center)
	)

	var to_remove: Array[Vector2i] = []
	for key in _active_chunks.keys():
		if not needed.has(key):
			to_remove.append(key)

	for key in to_remove:
		var ch: WorldChunk3D = _active_chunks[key]
		_active_chunks.erase(key)
		ch.visible = false
		_chunk_pool.append(ch)

	_chunk_build_queue.clear()
	for key in needed_list:
		if not _active_chunks.has(key):
			_chunk_build_queue.append(key)

	if immediate:
		_process_chunk_queue(_chunk_build_queue.size())


func _process_chunk_queue(budget: int) -> void:
	var grid_res := 20 if _low_end_mode else 32
	var tree_dens := 0.08 if _low_end_mode else 0.11
	var built := 0
	while not _chunk_build_queue.is_empty() and built < budget:
		var key: Vector2i = _chunk_build_queue.pop_front()
		if _active_chunks.has(key):
			continue
		var ch := _acquire_chunk()
		ch.visible = true
		ch.setup_chunk(key.x, key.y, generator, grid_res, tree_dens)
		_active_chunks[key] = ch
		built += 1


func _acquire_chunk() -> WorldChunk3D:
	if not _chunk_pool.is_empty():
		return _chunk_pool.pop_back()
	var inst := chunk_scene.instantiate() as WorldChunk3D
	chunks_root.add_child(inst)
	return inst


func _spawn_airports() -> void:
	for ap_data in generator.get_airports():
		var ap_node := airport_scene.instantiate() as AirportController3D
		airports_root.add_child(ap_node)
		ap_node.setup(ap_data)
		_airports[ap_data.id] = ap_node


func _spawn_volumetric_clouds() -> void:
	_cloud_mats.clear()
	for lvl in range(CLOUD_ALPHA_LEVELS):
		var a := lerpf(0.08, 0.78, float(lvl) / float(CLOUD_ALPHA_LEVELS - 1))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.97, 0.985, 1.0, a)
		mat.roughness = 0.98
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_cloud_mats.append(mat)

	var puff_mesh := ProceduralMeshes3D.get_cloud_puff_mesh()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242

	for c_idx in range(CLOUD_CLUSTER_COUNT):
		var c_pos := Vector3(rng.randf_range(-420.0, 420.0), rng.randf_range(28.0, 56.0), rng.randf_range(-420.0, 420.0))
		_cluster_centers.append(c_pos)
		var speed_wind := rng.randf_range(3.2, 6.8)
		_cluster_vels.append(_wind_dir * speed_wind + Vector3(0.0, 0.0, rng.randf_range(-0.8, 0.8)))

		for p_idx in range(PUFFS_PER_CLUSTER):
			var mesh_inst := MeshInstance3D.new()
			mesh_inst.mesh = puff_mesh
			mesh_inst.material_override = _cloud_mats[CLOUD_ALPHA_LEVELS - 1]
			mesh_inst.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
			clouds_root.add_child(mesh_inst)

			var offset := Vector3(rng.randf_range(-20.0, 20.0), rng.randf_range(-3.2, 4.8), rng.randf_range(-15.0, 15.0))
			var sx := rng.randf_range(8.5, 16.0)
			var sy := rng.randf_range(4.2, 8.2)
			var sz := rng.randf_range(8.5, 15.0)
			var base_scale := Vector3(sx, sy, sz)
			mesh_inst.scale = base_scale

			_cloud_puffs.append({
				"node": mesh_inst,
				"home_offset": offset,
				"cluster_idx": c_idx,
				"base_scale": base_scale,
				"part_vel": Vector3.ZERO,
				"part_offset": Vector3.ZERO,
				"shrink": 1.0,
				"alpha": 0.78,
				"mat_idx": CLOUD_ALPHA_LEVELS - 1,
				"phase": rng.randf_range(0.0, TAU),
				"rot_speed": rng.randf_range(-0.18, 0.18)
			})


func _update_clouds(plane_pos: Vector3, delta: float) -> void:
	_wind_time += delta
	var plane_vel := (plane_pos - _prev_plane_pos) / maxf(delta, 0.001)
	var plane_dir := plane_vel.normalized() if plane_vel.length_squared() > 1.0 else Vector3.FORWARD

	var active_clusters := 9 if _low_end_mode else CLOUD_CLUSTER_COUNT
	var wrap_r := 360.0 if _low_end_mode else 560.0
	var cull_dist_sq := (320.0 if _low_end_mode else 520.0)
	cull_dist_sq *= cull_dist_sq

	var wind_boost := 1.65 if is_storm_active() else 1.0
	for i in range(active_clusters):
		var gust := (1.0 + 0.22 * sin(_wind_time * 0.4 + float(i))) * wind_boost
		var cp: Vector3 = _cluster_centers[i] + _cluster_vels[i] * gust * delta
		if cp.x - plane_pos.x > wrap_r:
			cp.x -= wrap_r * 2.0
		elif cp.x - plane_pos.x < -wrap_r:
			cp.x += wrap_r * 2.0
		if cp.z - plane_pos.z > wrap_r:
			cp.z -= wrap_r * 2.0
		elif cp.z - plane_pos.z < -wrap_r:
			cp.z += wrap_r * 2.0
		_cluster_centers[i] = cp

	var part_radius := 20.0
	for puff in _cloud_puffs:
		var c_idx: int = int(puff["cluster_idx"])
		var node: MeshInstance3D = puff["node"]
		if c_idx >= active_clusters:
			if node.visible:
				node.visible = false
			continue

		var phase: float = float(puff["phase"])
		var billow := Vector3(
			sin(_wind_time * 0.65 + phase) * 1.4,
			cos(_wind_time * 0.5 + phase * 1.3) * 0.65,
			sin(_wind_time * 0.45 + phase * 0.7) * 1.2
		)
		var home_pos: Vector3 = _cluster_centers[c_idx] + (puff["home_offset"] as Vector3) + billow
		var cur_part: Vector3 = puff["part_offset"]
		var puff_world := home_pos + cur_part
		var dist_sq := puff_world.distance_squared_to(plane_pos)
		if dist_sq > cull_dist_sq:
			if node.visible:
				node.visible = false
			continue
		if not node.visible:
			node.visible = true

		var cur_vel: Vector3 = puff["part_vel"]
		var cur_shrink: float = float(puff["shrink"])
		var cur_alpha: float = float(puff["alpha"])

		var d := sqrt(dist_sq)
		if d < part_radius:
			var away := puff_world - plane_pos
			if away.length_squared() < 0.01:
				away = Vector3(1, 0, 0)
			var away_n := away.normalized()
			var strength := 1.0 - (d / part_radius)
			var vortex := plane_dir.cross(away_n).normalized()
			var wake_force := (away_n * 24.0 + vortex * 14.0 + _wind_dir * 6.0) * strength
			cur_vel = cur_vel.lerp(wake_force, 1.0 - exp(-8.5 * delta))
			cur_shrink = MathUtils.exp_smooth(cur_shrink, maxf(0.28, 1.0 - strength * 0.68), 8.0, delta)
			cur_alpha = MathUtils.exp_smooth(cur_alpha, maxf(0.08, 0.78 - strength * 0.72), 9.0, delta)
			node.rotation.y += (float(puff["rot_speed"]) + 1.8 * strength) * delta
		else:
			cur_vel = cur_vel.lerp(-cur_part * 0.85, 1.0 - exp(-2.0 * delta))
			cur_shrink = MathUtils.exp_smooth(cur_shrink, 1.0, 1.4, delta)
			cur_alpha = MathUtils.exp_smooth(cur_alpha, 0.78, 1.5, delta)
			node.rotation.y += float(puff["rot_speed"]) * delta

		cur_part += cur_vel * delta
		if cur_part.length() > 26.0:
			cur_part = cur_part.normalized() * 26.0

		puff["part_vel"] = cur_vel
		puff["part_offset"] = cur_part
		puff["shrink"] = cur_shrink
		puff["alpha"] = cur_alpha

		node.position = home_pos + cur_part
		var stretch := 1.0 + clampf(cur_vel.length() * 0.025, 0.0, 0.45)
		var bs: Vector3 = puff["base_scale"]
		node.scale = Vector3(bs.x * cur_shrink * stretch, bs.y * cur_shrink, bs.z * cur_shrink * stretch)

		var target_mat_idx := clampi(int(round(((cur_alpha - 0.08) / 0.70) * float(CLOUD_ALPHA_LEVELS - 1))), 0, CLOUD_ALPHA_LEVELS - 1)
		if target_mat_idx != int(puff["mat_idx"]):
			puff["mat_idx"] = target_mat_idx
			node.material_override = _cloud_mats[target_mat_idx]


func check_tree_collision_3d(pos3d: Vector3, plane_radius: float = 2.6) -> bool:
	var cx := int(floor(pos3d.x / WorldGenerator.CHUNK_SIZE_3D))
	var cy := int(floor(pos3d.z / WorldGenerator.CHUNK_SIZE_3D))
	var key := Vector2i(cx, cy)
	if not _active_chunks.has(key):
		return false
	var ch: WorldChunk3D = _active_chunks[key]
	for t in ch.tree_colliders:
		var tree_h := t.w
		if pos3d.y <= t.y + tree_h and pos3d.y >= t.y - 1.0:
			var dx := pos3d.x - t.x
			var dz := pos3d.z - t.z
			if dx * dx + dz * dz <= (plane_radius + 1.6) * (plane_radius + 1.6):
				return true
	return false


func _update_airports_and_zones(pos3d: Vector3) -> void:
	var pos2d := WorldGenerator.to_2d_pos(pos3d)
	var ap_cull := 950.0 if _low_end_mode else 1400.0
	var found_service_ap: AirportData = null
	for ap_id in _airports.keys():
		var ap: AirportController3D = _airports[ap_id]
		var dist3d := pos3d.distance_to(ap.global_position)
		ap.visible = dist3d < ap_cull
		if ap.visible:
			ap.update_pin_distance(dist3d)
			if ap.is_in_service_zone_2d(pos2d):
				found_service_ap = ap.data

	if found_service_ap != null:
		if _current_service_airport_id != found_service_ap.id:
			_current_service_airport_id = found_service_ap.id
			entered_service_zone.emit(found_service_ap)
	elif not _current_service_airport_id.is_empty():
		_current_service_airport_id = ""
		exited_service_zone.emit()


func update_gps_visuals(target_airport_id: String) -> void:
	for ap_id in _airports.keys():
		var ap: AirportController3D = _airports[ap_id]
		ap.set_gps_target(ap_id == target_airport_id)


func get_runway_info_at_2d(pos2d: Vector2, heading_deg: float) -> Dictionary:
	for ap_id in _airports.keys():
		var ap: AirportController3D = _airports[ap_id]
		if ap.data.world_position.distance_to(pos2d) > 2200.0:
			continue
		if ap.is_point_on_runway_2d(pos2d):
			var aligned := ap.is_aligned_with_runway(heading_deg)
			if not GameManager.is_airport_unlocked(ap.data.id):
				if GameManager.unlock_airport(ap.data.id, ap.data.unlock_reward):
					airport_discovered.emit(ap.data)
			return {"on_runway": true, "near_runway": true, "aligned": aligned, "airport_id": ap.data.id}
		elif ap.is_point_near_runway_2d(pos2d):
			return {"on_runway": false, "near_runway": true, "aligned": ap.is_aligned_with_runway(heading_deg), "airport_id": ap.data.id}
	return {"on_runway": false, "near_runway": false, "aligned": false, "airport_id": ""}


func get_ground_height_at_3d(pos3d: Vector3) -> float:
	return maxf(0.0, generator.get_height_3d(pos3d.x, pos3d.z))


func get_airport_controller(airport_id: String) -> AirportController3D:
	return _airports.get(airport_id, null)


func get_nearest_airport(pos2d: Vector2) -> AirportData:
	var best: AirportData = null
	var best_dist := INF
	for ap_id in _airports.keys():
		var ap: AirportController3D = _airports[ap_id]
		var d := pos2d.distance_to(ap.data.world_position)
		if d < best_dist:
			best_dist = d
			best = ap.data
	return best
