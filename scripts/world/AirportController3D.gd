class_name AirportController3D
extends Node3D

## Bandara 3D low-poly bertekstur detail (bangunan, menara kontrol, rumah desa, dan aspal runway).

var data: AirportData
var is_gps_target: bool = false
static var _shared_bld_mat: StandardMaterial3D = null
static var _shared_rwy_mat: StandardMaterial3D = null

@onready var pin_label: Label3D = $PinRoot/DistanceLabel
@onready var pin_root: Node3D = $PinRoot
@onready var houses_root: Node3D = $HousesRoot
@onready var runway_mesh: MeshInstance3D = $RunwayMesh


static func _ensure_materials() -> void:
	if _shared_bld_mat == null:
		_shared_bld_mat = StandardMaterial3D.new()
		_shared_bld_mat.vertex_color_use_as_albedo = true
		_shared_bld_mat.albedo_texture = ProceduralTextures.get_building_detail_texture()
		_shared_bld_mat.roughness = 0.84
	if _shared_rwy_mat == null:
		_shared_rwy_mat = StandardMaterial3D.new()
		_shared_rwy_mat.vertex_color_use_as_albedo = true
		_shared_rwy_mat.albedo_texture = ProceduralTextures.get_runway_asphalt_texture()
		_shared_rwy_mat.roughness = 0.90


func setup(airport_data: AirportData) -> void:
	_ensure_materials()
	data = airport_data
	global_position = WorldGenerator.to_3d_pos(data.world_position, 3.32)
	rotation.y = -deg_to_rad(data.runway_angle_deg)
	_build_runway_geometry()
	_build_village_and_facilities()
	update_pin_distance(0.0)


func _build_runway_geometry() -> void:
	var rw := data.runway_width * WorldGenerator.WORLD_TO_3D
	var rl := data.runway_length * WorldGenerator.WORLD_TO_3D
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Bahu & Aspal Runway bertekstur
	_add_flat_quad(st, Vector3(0, 0.02, 0), rw + 3.0, rl + 4.0, Color(0.26, 0.29, 0.26))
	_add_flat_quad(st, Vector3(0, 0.05, 0), rw, rl, Color(0.17, 0.19, 0.23))

	# Threshold stripes di kedua ujung
	for side: float in [-1.0, 1.0]:
		var zb := side * (rl * 0.45)
		for idx in range(-3, 4):
			if idx != 0:
				_add_flat_quad(st, Vector3(float(idx) * 1.8, 0.08, zb), 0.85, 4.5, Color(0.95, 0.95, 0.95))

	# Garis tengah putih putus-putus
	var z := -rl * 0.40
	while z < rl * 0.40:
		_add_flat_quad(st, Vector3(0, 0.08, z), 0.7, 5.5, Color(0.95, 0.95, 0.95))
		z += 11.0

	# Taxiway & Apron di sisi kanan
	_add_flat_quad(st, Vector3(rw * 0.5 + 14.0, 0.04, 0), 22.0, 48.0, Color(0.25, 0.27, 0.31))
	_add_flat_quad(st, Vector3(rw * 0.5 + 12.0, 0.07, 0), 9.0, 9.0, Color(0.22, 0.78, 0.42))

	# Gedung Terminal & Hangar bertekstur
	_add_box(st, Vector3(rw * 0.5 + 22.0, 2.2, -12.0), Vector3(6.5, 4.4, 16.0), Color(0.86, 0.89, 0.93))
	_add_box(st, Vector3(rw * 0.5 + 18.6, 2.3, -12.0), Vector3(0.3, 1.8, 12.0), Color(0.20, 0.36, 0.52))
	if data.has_hangar:
		_add_box(st, Vector3(rw * 0.5 + 21.0, 2.6, 12.0), Vector3(8.5, 5.2, 14.0), Color(0.34, 0.44, 0.58))
		_add_box(st, Vector3(rw * 0.5 + 21.0, 5.4, 12.0), Vector3(8.9, 0.5, 14.4), Color(0.22, 0.25, 0.30))

	st.generate_normals()
	runway_mesh.mesh = st.commit()
	runway_mesh.material_override = _shared_rwy_mat


func _build_village_and_facilities() -> void:
	for c in houses_root.get_children():
		c.queue_free()

	var rw := data.runway_width * WorldGenerator.WORLD_TO_3D

	# Menara Kontrol Bandara
	var tower := MeshInstance3D.new()
	tower.mesh = ProceduralMeshes3D.get_tower_mesh()
	tower.material_override = _shared_bld_mat
	tower.position = Vector3(rw * 0.5 + 23.0, 0.0, -2.0)
	houses_root.add_child(tower)

	# Klaster rumah beratap pelana & bertekstur detail
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data.id)
	var h_mesh := ProceduralMeshes3D.get_house_mesh()
	for i in range(10):
		var inst := MeshInstance3D.new()
		inst.mesh = h_mesh
		inst.material_override = _shared_bld_mat
		var side := -1.0 if i < 5 else 1.0
		inst.position = Vector3(side * (rw * 0.5 + rng.randf_range(30.0, 62.0)), 0.0, rng.randf_range(-58.0, 58.0))
		inst.rotation.y = rng.randf_range(-0.35, 0.35)
		houses_root.add_child(inst)


func update_pin_distance(dist_m: float) -> void:
	var show_pin := is_gps_target or dist_m < 950.0
	pin_root.visible = show_pin
	if not show_pin:
		return
	var km_val := int(round(dist_m))
	pin_label.text = "%s\n%d m" % [data.code, km_val]
	pin_label.modulate = Color(0.28, 0.96, 0.58) if is_gps_target else Color(0.96, 0.98, 1.0)


func set_gps_target(active: bool) -> void:
	is_gps_target = active


func get_spawn_position_2d() -> Vector2:
	var local_2d := Vector2(0.0, data.runway_length * 0.36).rotated(deg_to_rad(data.runway_angle_deg))
	return data.world_position + local_2d


func is_point_on_runway_2d(world_pos_2d: Vector2) -> bool:
	var rel := (world_pos_2d - data.world_position).rotated(-deg_to_rad(data.runway_angle_deg))
	return absf(rel.x) <= data.runway_width * 0.55 and absf(rel.y) <= data.runway_length * 0.55


func is_point_near_runway_2d(world_pos_2d: Vector2) -> bool:
	var rel := (world_pos_2d - data.world_position).rotated(-deg_to_rad(data.runway_angle_deg))
	return absf(rel.x) <= data.runway_width * 2.2 and absf(rel.y) <= data.runway_length * 0.95


func is_aligned_with_runway(heading_deg: float) -> bool:
	var rwy_deg := fposmod(data.runway_angle_deg, 360.0)
	var d1 := absf(MathUtils.angle_diff_deg(heading_deg, rwy_deg))
	var d2 := absf(MathUtils.angle_diff_deg(heading_deg, fposmod(rwy_deg + 180.0, 360.0)))
	return minf(d1, d2) <= 35.0


func is_in_service_zone_2d(world_pos_2d: Vector2) -> bool:
	var rel := (world_pos_2d - data.world_position).rotated(-deg_to_rad(data.runway_angle_deg))
	return rel.x >= 60.0 and rel.x <= 380.0 and absf(rel.y) <= 290.0


func _add_flat_quad(st: SurfaceTool, center: Vector3, w: float, l: float, col: Color) -> void:
	var hw := w * 0.5
	var hl := l * 0.5
	st.set_color(col)
	st.set_uv(Vector2(0, 0)); st.add_vertex(center + Vector3(-hw, 0, -hl))
	st.set_uv(Vector2(2, 0)); st.add_vertex(center + Vector3(hw, 0, -hl))
	st.set_uv(Vector2(2, 6)); st.add_vertex(center + Vector3(hw, 0, hl))
	st.set_uv(Vector2(0, 0)); st.add_vertex(center + Vector3(-hw, 0, -hl))
	st.set_uv(Vector2(2, 6)); st.add_vertex(center + Vector3(hw, 0, hl))
	st.set_uv(Vector2(0, 6)); st.add_vertex(center + Vector3(-hw, 0, hl))


func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var p := [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x, h.y, -h.z), center + Vector3(-h.x, h.y, -h.z),
		center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
		center + Vector3(h.x, h.y, h.z), center + Vector3(-h.x, h.y, h.z)
	]
	var faces := [[0,1,2,3],[5,4,7,6],[4,0,3,7],[1,5,6,2],[3,2,6,7],[4,5,1,0]]
	st.set_color(col)
	for f in faces:
		st.set_uv(Vector2(0, 1)); st.add_vertex(p[f[0]])
		st.set_uv(Vector2(1, 1)); st.add_vertex(p[f[1]])
		st.set_uv(Vector2(1, 0)); st.add_vertex(p[f[2]])
		st.set_uv(Vector2(0, 1)); st.add_vertex(p[f[0]])
		st.set_uv(Vector2(1, 0)); st.add_vertex(p[f[2]])
		st.set_uv(Vector2(0, 0)); st.add_vertex(p[f[3]])
