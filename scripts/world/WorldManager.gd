class_name WorldManager
extends Node2D

## Pengelola streaming chunk dunia terbuka, pooling chunk/awan, dan 12 bandara SKYBOUND.

signal entered_service_zone(airport: AirportData)
signal exited_service_zone()
signal airport_discovered(airport: AirportData)

const ACTIVE_CHUNK_RADIUS := 1 # 3x3 chunk aktif di sekitar pesawat
const CLOUD_COUNT := 18

@export var chunk_scene: PackedScene
@export var airport_scene: PackedScene

var generator: WorldGenerator
var _active_chunks: Dictionary = {} # Vector2i -> WorldChunk
var _chunk_pool: Array[WorldChunk] = []
var _airports: Dictionary = {} # String -> AirportController
var _clouds: Array[Sprite2D] = []
var _cloud_velocities: Array[Vector2] = []

var _target_aircraft: Node2D = null
var _last_chunk: Vector2i = Vector2i(99999, 99999)
var _current_service_airport_id: String = ""

@onready var chunks_root: Node2D = $ChunksRoot
@onready var airports_root: Node2D = $AirportsRoot
@onready var clouds_root: Node2D = $CloudsRoot


func _ready() -> void:
	generator = WorldGenerator.new()
	GameManager.airport_catalog = generator.get_airports()
	_spawn_airports()
	_spawn_cloud_pool()
	update_gps_visuals(GameManager.gps_target_airport_id)


func set_target_aircraft(ac: Node2D) -> void:
	_target_aircraft = ac
	_last_chunk = Vector2i(99999, 99999)
	if _target_aircraft != null:
		_update_chunks(_target_aircraft.global_position)


func _process(delta: float) -> void:
	if _target_aircraft == null:
		return
	var pos := _target_aircraft.global_position
	_update_chunks(pos)
	_update_airport_culling_and_zones(pos)
	_update_clouds(pos, delta)


func _update_chunks(world_pos: Vector2) -> void:
	var cx := int(floor(world_pos.x / WorldGenerator.CHUNK_SIZE))
	var cy := int(floor(world_pos.y / WorldGenerator.CHUNK_SIZE))
	var center := Vector2i(cx, cy)
	if center == _last_chunk:
		return
	_last_chunk = center

	var needed: Dictionary = {}
	for dy in range(-ACTIVE_CHUNK_RADIUS, ACTIVE_CHUNK_RADIUS + 1):
		for dx in range(-ACTIVE_CHUNK_RADIUS, ACTIVE_CHUNK_RADIUS + 1):
			var c := Vector2i(cx + dx, cy + dy)
			needed[c] = true

	# Kembalikan chunk di luar radius ke pool
	var to_remove: Array[Vector2i] = []
	for key in _active_chunks.keys():
		if not needed.has(key):
			to_remove.append(key)

	for key in to_remove:
		var ch: WorldChunk = _active_chunks[key]
		_active_chunks.erase(key)
		ch.visible = false
		_chunk_pool.append(ch)

	# Aktifkan chunk baru dari pool atau instantiate
	for key in needed.keys():
		if not _active_chunks.has(key):
			var ch: WorldChunk = _acquire_chunk()
			ch.visible = true
			ch.setup_chunk(key.x, key.y, generator)
			_active_chunks[key] = ch


func _acquire_chunk() -> WorldChunk:
	if not _chunk_pool.is_empty():
		return _chunk_pool.pop_back()
	var inst: WorldChunk = chunk_scene.instantiate() as WorldChunk
	chunks_root.add_child(inst)
	return inst


func _spawn_airports() -> void:
	for ap_data in generator.get_airports():
		var ap_node := airport_scene.instantiate() as AirportController
		airports_root.add_child(ap_node)
		ap_node.setup(ap_data)
		_airports[ap_data.id] = ap_node


func _spawn_cloud_pool() -> void:
	var cloud_tex := ProceduralTextures.get_soft_circle_texture(96, Color(1.0, 1.0, 1.0, 0.34))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8080
	for _i in range(CLOUD_COUNT):
		var sp := Sprite2D.new()
		sp.texture = cloud_tex
		sp.scale = Vector2(rng.randf_range(2.2, 4.8), rng.randf_range(1.4, 3.0))
		sp.position = Vector2(rng.randf_range(-1800.0, 1800.0), rng.randf_range(-1400.0, 1400.0))
		clouds_root.add_child(sp)
		_clouds.append(sp)
		_cloud_velocities.append(Vector2(rng.randf_range(14.0, 34.0), rng.randf_range(-6.0, 8.0)))


func _update_clouds(center_pos: Vector2, delta: float) -> void:
	var wrap_r := 2200.0
	for i in range(_clouds.size()):
		var sp := _clouds[i]
		sp.position += _cloud_velocities[i] * delta
		var rel := sp.position - center_pos
		if rel.x > wrap_r:
			sp.position.x -= wrap_r * 2.0
		elif rel.x < -wrap_r:
			sp.position.x += wrap_r * 2.0
		if rel.y > wrap_r:
			sp.position.y -= wrap_r * 2.0
		elif rel.y < -wrap_r:
			sp.position.y += wrap_r * 2.0


func _update_airport_culling_and_zones(pos: Vector2) -> void:
	var found_service_ap: AirportData = null
	for ap_id in _airports.keys():
		var ap: AirportController = _airports[ap_id]
		var dist := pos.distance_to(ap.global_position)
		ap.visible = dist < 5200.0
		if ap.visible and ap.is_in_service_zone(pos):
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
		var ap: AirportController = _airports[ap_id]
		ap.set_gps_target(ap_id == target_airport_id)


func get_runway_info_at(world_pos: Vector2, heading_deg: float) -> Dictionary:
	for ap_id in _airports.keys():
		var ap: AirportController = _airports[ap_id]
		if ap.global_position.distance_to(world_pos) > 2200.0:
			continue
		if ap.is_point_on_runway(world_pos):
			var aligned := ap.is_aligned_with_runway(heading_deg)
			if not GameManager.is_airport_unlocked(ap.data.id):
				if GameManager.unlock_airport(ap.data.id, ap.data.unlock_reward):
					airport_discovered.emit(ap.data)
			return {
				"on_runway": true,
				"near_runway": true,
				"aligned": aligned,
				"airport_id": ap.data.id
			}
		elif ap.is_point_near_runway(world_pos):
			return {
				"on_runway": false,
				"near_runway": true,
				"aligned": ap.is_aligned_with_runway(heading_deg),
				"airport_id": ap.data.id
			}
	return {"on_runway": false, "near_runway": false, "aligned": false, "airport_id": ""}


func get_terrain_elevation_at(world_pos: Vector2) -> float:
	return generator.get_terrain_elevation_at(world_pos)


func get_airport_controller(airport_id: String) -> AirportController:
	return _airports.get(airport_id, null)


func get_nearest_airport(world_pos: Vector2) -> AirportData:
	var best: AirportData = null
	var best_dist := INF
	for ap_id in _airports.keys():
		var ap: AirportController = _airports[ap_id]
		var d := world_pos.distance_to(ap.global_position)
		if d < best_dist:
			best_dist = d
			best = ap.data
	return best


func get_biome_at(world_pos: Vector2) -> String:
	return str(generator.sample_biome_at(world_pos).get("biome", "Plains"))
