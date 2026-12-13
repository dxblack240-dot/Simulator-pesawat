class_name WorldChunk3D
extends Node3D

## Chunk medan 3D low-poly dengan tekstur pohon baru, hutan lebat (dense forest), dan karakter hewan unik nonmanusia.

var chunk_coords: Vector2i = Vector2i.ZERO
var tree_colliders: Array[Vector4] = [] # Vector4(world_x, base_y, world_z, tree_height)

static var _shared_terrain_mat: StandardMaterial3D = null
static var _shared_water_mat: StandardMaterial3D = null
static var _shared_tree_mat: StandardMaterial3D = null
static var _shared_animal_mat: StandardMaterial3D = null
static var _shared_water_plane: PlaneMesh = null

@onready var terrain_mesh_inst: MeshInstance3D = $TerrainMesh
@onready var water_mesh_inst: MeshInstance3D = $WaterMesh
@onready var trees_multimesh: MultiMeshInstance3D = $TreesMultiMesh
@onready var animals_multimesh: MultiMeshInstance3D = $AnimalsMultiMesh


static func _ensure_shared_resources() -> void:
	if _shared_terrain_mat != null:
		return
	_shared_terrain_mat = StandardMaterial3D.new()
	_shared_terrain_mat.vertex_color_use_as_albedo = true
	_shared_terrain_mat.roughness = 0.90
	_shared_terrain_mat.metallic = 0.02

	_shared_water_mat = StandardMaterial3D.new()
	_shared_water_mat.albedo_color = Color(0.32, 0.47, 0.59, 0.92)
	_shared_water_mat.roughness = 0.24
	_shared_water_mat.metallic = 0.14
	_shared_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_shared_tree_mat = StandardMaterial3D.new()
	_shared_tree_mat.vertex_color_use_as_albedo = true
	_shared_tree_mat.albedo_texture = ProceduralTextures.get_foliage_bark_texture()
	_shared_tree_mat.roughness = 0.85

	_shared_animal_mat = StandardMaterial3D.new()
	_shared_animal_mat.vertex_color_use_as_albedo = true
	_shared_animal_mat.roughness = 0.78

	_shared_water_plane = PlaneMesh.new()
	_shared_water_plane.size = Vector2(WorldGenerator.CHUNK_SIZE_3D, WorldGenerator.CHUNK_SIZE_3D)


func _ready() -> void:
	_ensure_shared_resources()
	water_mesh_inst.mesh = _shared_water_plane
	water_mesh_inst.position = Vector3(WorldGenerator.CHUNK_SIZE_3D * 0.5, 0.0, WorldGenerator.CHUNK_SIZE_3D * 0.5)
	water_mesh_inst.material_override = _shared_water_mat


func setup_chunk(cx: int, cy: int, generator: WorldGenerator, grid_res: int = 32, tree_density: float = 0.11) -> void:
	_ensure_shared_resources()
	chunk_coords = Vector2i(cx, cy)
	tree_colliders.clear()

	var csize := WorldGenerator.CHUNK_SIZE_3D
	position = Vector3(float(cx) * csize, 0.0, float(cy) * csize)

	var step := csize / float(grid_res)
	var cols := grid_res + 1
	var heights := PackedFloat32Array()
	heights.resize(cols * cols)

	for gz in range(cols):
		for gx in range(cols):
			var wx := position.x + float(gx) * step
			var wz := position.z + float(gz) * step
			heights[gz * cols + gx] = generator.get_height_3d(wx, wz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for gz in range(cols):
		for gx in range(cols):
			var idx := gz * cols + gx
			var h := heights[idx]
			var h_r := heights[gz * cols + mini(gx + 1, GRID_RES_CLAMP(grid_res))]
			var h_d := heights[mini(gz + 1, GRID_RES_CLAMP(grid_res)) * cols + gx]
			var slope := maxf(absf(h - h_r), absf(h - h_d)) / maxf(step, 1.0)
			var wp := WorldGenerator.to_2d_pos(position + Vector3(float(gx) * step, 0.0, float(gz) * step))
			var moist := generator._moist_noise.get_noise_2d(wp.x, wp.y)
			st.set_color(generator.get_stylized_color_3d(h, slope, moist))
			st.add_vertex(Vector3(float(gx) * step, h, float(gz) * step))

	for gz in range(grid_res):
		for gx in range(grid_res):
			var i00 := gz * cols + gx
			var i10 := i00 + 1
			var i01 := (gz + 1) * cols + gx
			var i11 := i01 + 1
			st.add_index(i00)
			st.add_index(i10)
			st.add_index(i11)
			st.add_index(i00)
			st.add_index(i11)
			st.add_index(i01)

	st.generate_normals()
	terrain_mesh_inst.mesh = st.commit()
	terrain_mesh_inst.material_override = _shared_terrain_mat

	# Pohon pinus + zona Hutan Lebat (berdasarkan kelembapan) + hewan unik nonmanusia
	var tree_transforms: Array[Transform3D] = []
	var animal_transforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(cx, cy)) ^ WorldGenerator.WORLD_SEED

	for gz in range(grid_res):
		for gx in range(grid_res):
			var h00 := heights[gz * cols + gx]
			var h11 := heights[(gz + 1) * cols + gx + 1]
			var avg_h := (h00 + h11) * 0.5
			var slope := absf(h00 - h11) / maxf(step, 1.0)
			var wx := position.x + (float(gx) + 0.5) * step
			var wz := position.z + (float(gz) + 0.5) * step
			var wp_mid := WorldGenerator.to_2d_pos(Vector3(wx, 0.0, wz))

			if avg_h > 2.6 and avg_h < 16.5 and slope < 0.36:
				var near_ap := false
				for ap in generator.get_airports():
					if wp_mid.distance_to(ap.world_position) < 1150.0:
						near_ap = true
						break
				if not near_ap:
					var moist := generator._moist_noise.get_noise_2d(wp_mid.x, wp_mid.y)
					var is_dense_forest := moist > 0.14
					var eff_dens := (tree_density * 3.1) if is_dense_forest else tree_density
					if rng.randf() < eff_dens:
						var cluster_cnt := rng.randi_range(2, 3) if is_dense_forest else 1
						for _c in range(cluster_cnt):
							var lx := float(gx) * step + rng.randf_range(0.10, 0.90) * step
							var lz := float(gz) * step + rng.randf_range(0.10, 0.90) * step
							var s := rng.randf_range(0.85, 1.55)
							var base_y := generator.get_height_3d(position.x + lx, position.z + lz)
							var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(lx, base_y - 0.15, lz))
							tree_transforms.append(xf)
							tree_colliders.append(Vector4(position.x + lx, base_y, position.z + lz, 7.6 * s))
					elif rng.randf() < 0.025 and animal_transforms.size() < 6:
						# Munculkan hewan unik nonmanusia di alam terbuka / pinggir hutan
						var lx_a := float(gx) * step + rng.randf_range(0.2, 0.8) * step
						var lz_a := float(gz) * step + rng.randf_range(0.2, 0.8) * step
						var base_y_a := generator.get_height_3d(position.x + lx_a, position.z + lz_a)
						var a_scale := rng.randf_range(1.3, 1.8)
						var a_xf := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(a_scale, a_scale, a_scale)), Vector3(lx_a, base_y_a, lz_a))
						animal_transforms.append(a_xf)

	var mm := trees_multimesh.multimesh
	if mm == null:
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ProceduralMeshes3D.get_pine_tree_mesh()
		trees_multimesh.multimesh = mm
	mm.instance_count = tree_transforms.size()
	for i in range(tree_transforms.size()):
		mm.set_instance_transform(i, tree_transforms[i])
	trees_multimesh.material_override = _shared_tree_mat

	# Hewan unik deterministik per chunk (Komodo, Rusa, Gajah, Garuda)
	var species_list := ["Komodo", "Rusa", "Gajah", "Garuda"]
	var chosen_species: String = species_list[abs(cx * 7 + cy * 13) % species_list.size()]
	var amm := animals_multimesh.multimesh
	if amm == null:
		amm = MultiMesh.new()
		amm.transform_format = MultiMesh.TRANSFORM_3D
		animals_multimesh.multimesh = amm
	amm.mesh = ProceduralMeshes3D.get_animal_mesh(chosen_species)
	amm.instance_count = animal_transforms.size()
	for i in range(animal_transforms.size()):
		amm.set_instance_transform(i, animal_transforms[i])
	animals_multimesh.material_override = _shared_animal_mat


static func GRID_RES_CLAMP(g: int) -> int:
	return g
