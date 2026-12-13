class_name ProceduralMeshes3D
extends RefCounted

## Generator mesh 3D low-poly detail tinggi dengan UV mapping untuk 10 pesawat, pohon pinus rimbun, bangunan detail, awan, dan hewan unik nonmanusia.

static var _cache: Dictionary = {}


static func get_pine_tree_mesh() -> ArrayMesh:
	if _cache.has("pine_tree_v2"):
		return _cache["pine_tree_v2"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Akar & batang kayu bertekstur
	_add_cone(st, Vector3(0, 0, 0), 0.62, 0.34, 2.5, 8, Color(0.42, 0.28, 0.18))
	# 4 tingkat kanopi pinus rimbun
	_add_cone(st, Vector3(0, 1.5, 0), 2.75, 0.45, 3.2, 8, Color(0.28, 0.40, 0.22))
	_add_cone(st, Vector3(0, 3.1, 0), 2.25, 0.35, 3.0, 8, Color(0.32, 0.45, 0.25))
	_add_cone(st, Vector3(0, 4.7, 0), 1.65, 0.22, 2.7, 8, Color(0.36, 0.50, 0.29))
	_add_cone(st, Vector3(0, 6.2, 0), 1.05, 0.0, 2.2, 8, Color(0.42, 0.55, 0.34))

	st.generate_normals()
	var mesh := st.commit()
	_cache["pine_tree_v2"] = mesh
	return mesh


static func get_house_mesh() -> ArrayMesh:
	if _cache.has("house_v2"):
		return _cache["house_v2"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Fondasi batu & dinding hangat bertekstur
	_add_box(st, Vector3(0, 0.2, 0), Vector3(5.2, 0.4, 6.2), Color(0.45, 0.46, 0.48))
	_add_box(st, Vector3(0, 2.0, 0), Vector3(4.8, 3.2, 5.8), Color(0.95, 0.93, 0.89))
	# Pintu kayu + kusen & jendela kaca berbingkai di depan/belakang/samping
	_add_box(st, Vector3(0, 1.25, 2.94), Vector3(1.15, 2.1, 0.12), Color(0.36, 0.23, 0.16))
	for sx: float in [-1.45, 1.45]:
		_add_box(st, Vector3(sx, 2.2, 2.94), Vector3(0.95, 0.95, 0.12), Color(0.22, 0.38, 0.52))
		_add_box(st, Vector3(sx, 2.2, -2.94), Vector3(0.95, 0.95, 0.12), Color(0.22, 0.38, 0.52))
	for sz: float in [-1.4, 1.4]:
		_add_box(st, Vector3(-2.44, 2.2, sz), Vector3(0.12, 0.95, 0.95), Color(0.22, 0.38, 0.52))
		_add_box(st, Vector3(2.44, 2.2, sz), Vector3(0.12, 0.95, 0.95), Color(0.22, 0.38, 0.52))

	# Cerobong asap & atap pelana genteng
	_add_box(st, Vector3(1.3, 4.9, -1.2), Vector3(0.7, 1.8, 0.7), Color(0.55, 0.32, 0.28))
	var rw := 2.95
	var rh := 2.0
	var rl := 3.25
	var base_y := 3.6
	var roof_col := Color(0.42, 0.26, 0.24)
	var gable_col := Color(0.90, 0.88, 0.84)
	_add_quad(st, Vector3(-rw, base_y, -rl), Vector3(0, base_y + rh, -rl), Vector3(0, base_y + rh, rl), Vector3(-rw, base_y, rl), roof_col)
	_add_quad(st, Vector3(0, base_y + rh, -rl), Vector3(rw, base_y, -rl), Vector3(rw, base_y, rl), Vector3(0, base_y + rh, rl), roof_col)
	_add_tri(st, Vector3(-rw, base_y, rl), Vector3(0, base_y + rh, rl), Vector3(rw, base_y, rl), gable_col)
	_add_tri(st, Vector3(rw, base_y, -rl), Vector3(0, base_y + rh, -rl), Vector3(-rw, base_y, -rl), gable_col)

	st.generate_normals()
	var mesh := st.commit()
	_cache["house_v2"] = mesh
	return mesh


static func get_tower_mesh() -> ArrayMesh:
	if _cache.has("tower_v2"):
		return _cache["tower_v2"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Basis bangunan bawah + menara beton + dek observasi kaca + atap radar
	_add_box(st, Vector3(0, 1.4, 0), Vector3(5.6, 2.8, 5.6), Color(0.84, 0.86, 0.90))
	_add_box(st, Vector3(0, 6.8, 0), Vector3(2.9, 8.6, 2.9), Color(0.90, 0.91, 0.94))
	_add_box(st, Vector3(0, 12.2, 0), Vector3(4.9, 2.2, 4.9), Color(0.16, 0.34, 0.48))
	_add_box(st, Vector3(0, 13.5, 0), Vector3(5.4, 0.55, 5.4), Color(0.86, 0.26, 0.22))
	_add_box(st, Vector3(0, 14.8, 0), Vector3(0.32, 2.2, 0.32), Color(0.75, 0.78, 0.82))
	_add_box(st, Vector3(0, 15.8, 0), Vector3(1.8, 0.35, 0.25), Color(0.92, 0.94, 0.98))
	st.generate_normals()
	var mesh := st.commit()
	_cache["tower_v2"] = mesh
	return mesh


static func get_cloud_puff_mesh() -> ArrayMesh:
	if _cache.has("cloud_puff"):
		return _cache["cloud_puff"]
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 1.45
	sm.radial_segments = 10
	sm.rings = 6
	var arrays := sm.get_mesh_arrays()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache["cloud_puff"] = mesh
	return mesh


static func get_animal_mesh(species: String) -> ArrayMesh:
	var key := "animal_%s" % species
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	match species:
		"Komodo":
			var c_body := Color(0.36, 0.42, 0.28)
			var c_belly := Color(0.55, 0.56, 0.38)
			_add_box(st, Vector3(0, 0.55, 0), Vector3(0.9, 0.65, 2.4), c_body)
			_add_box(st, Vector3(0, 0.62, -1.5), Vector3(0.7, 0.52, 0.95), c_body)
			_add_cone(st, Vector3(0, 0.48, 1.2), 0.36, 0.06, 2.0, 6, c_belly, Vector3(1, 0, 0), PI * 0.5)
			for lx: float in [-0.48, 0.48]:
				for lz: float in [-0.8, 0.8]:
					_add_box(st, Vector3(lx, 0.26, lz), Vector3(0.24, 0.52, 0.28), c_belly)
		"Garuda":
			var c_gold := Color(0.88, 0.62, 0.16)
			var c_head := Color(0.96, 0.94, 0.86)
			var c_tip := Color(0.24, 0.16, 0.10)
			_add_box(st, Vector3(0, 0.9, 0), Vector3(0.75, 0.75, 1.4), c_gold)
			_add_box(st, Vector3(0, 1.45, -0.55), Vector3(0.52, 0.55, 0.6), c_head)
			_add_box(st, Vector3(0, 1.40, -0.95), Vector3(0.22, 0.20, 0.35), Color(0.95, 0.55, 0.12))
			_add_box(st, Vector3(0, 1.05, 0.1), Vector3(3.6, 0.14, 0.95), c_gold)
			_add_box(st, Vector3(-1.7, 1.05, 0.1), Vector3(0.55, 0.16, 0.95), c_tip)
			_add_box(st, Vector3(1.7, 1.05, 0.1), Vector3(0.55, 0.16, 0.95), c_tip)
		"Gajah":
			var c_grey := Color(0.48, 0.51, 0.55)
			var c_ivory := Color(0.95, 0.92, 0.82)
			_add_box(st, Vector3(0, 1.5, 0.1), Vector3(1.5, 1.45, 2.3), c_grey)
			_add_box(st, Vector3(0, 1.85, -1.25), Vector3(1.15, 1.1, 1.05), c_grey)
			_add_box(st, Vector3(-0.82, 1.9, -1.1), Vector3(0.18, 0.95, 0.85), c_grey)
			_add_box(st, Vector3(0.82, 1.9, -1.1), Vector3(0.18, 0.95, 0.85), c_grey)
			_add_box(st, Vector3(0, 1.15, -1.9), Vector3(0.32, 1.25, 0.32), c_grey)
			_add_box(st, Vector3(-0.32, 1.45, -1.85), Vector3(0.12, 0.14, 0.65), c_ivory)
			_add_box(st, Vector3(0.32, 1.45, -1.85), Vector3(0.12, 0.14, 0.65), c_ivory)
			for lx: float in [-0.52, 0.52]:
				for lz: float in [-0.75, 0.95]:
					_add_box(st, Vector3(lx, 0.55, lz), Vector3(0.42, 1.1, 0.42), c_grey)
		_:
			# Rusa Rimba
			var c_deer := Color(0.68, 0.45, 0.24)
			var c_antler := Color(0.88, 0.82, 0.70)
			_add_box(st, Vector3(0, 1.05, 0), Vector3(0.7, 0.72, 1.65), c_deer)
			_add_box(st, Vector3(0, 1.55, -0.75), Vector3(0.42, 0.65, 0.55), c_deer)
			_add_box(st, Vector3(-0.28, 2.1, -0.7), Vector3(0.12, 0.55, 0.25), c_antler)
			_add_box(st, Vector3(0.28, 2.1, -0.7), Vector3(0.12, 0.55, 0.25), c_antler)
			for lx: float in [-0.24, 0.24]:
				for lz: float in [-0.55, 0.6]:
					_add_box(st, Vector3(lx, 0.45, lz), Vector3(0.18, 0.9, 0.18), c_deer)

	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func get_aircraft_mesh(category: String, primary: Color, accent: Color) -> ArrayMesh:
	var key := "ac3d_v3_%s_%s_%s" % [category, primary.to_html(), accent.to_html()]
	if _cache.has(key):
		return _cache[key]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var body_col := primary
	var glass_col := Color(0.10, 0.17, 0.26)
	var frame_col := Color(0.88, 0.90, 0.94)
	var eng_col := Color(0.86, 0.88, 0.92)
	var intake_col := Color(0.09, 0.11, 0.15)
	var dark_col := Color(0.14, 0.16, 0.20)
	var strut_col := Color(0.65, 0.68, 0.74)

	match category:
		"Amphibian":
			_add_box(st, Vector3(0, 0.1, 0.0), Vector3(1.5, 1.35, 6.2), body_col)
			_add_cone(st, Vector3(0, 0.05, -3.1), 0.72, 0.18, 1.4, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.58, -2.1), Vector3(1.2, 0.52, 1.3), glass_col)
			_add_box(st, Vector3(0, 0.82, 0.1), Vector3(12.2, 0.22, 1.8), body_col)
			_add_box(st, Vector3(-4.6, -0.35, 0.1), Vector3(0.45, 0.4, 1.8), accent)
			_add_box(st, Vector3(4.6, -0.35, 0.1), Vector3(0.45, 0.4, 1.8), accent)
			for sx: float in [-2.4, 2.4]:
				_add_box(st, Vector3(sx, 0.95, -0.6), Vector3(0.72, 0.72, 1.9), eng_col)
				_add_box(st, Vector3(sx, 0.95, -1.58), Vector3(0.46, 0.46, 0.1), intake_col)
			_add_box(st, Vector3(0, 1.1, 3.0), Vector3(4.2, 0.16, 0.9), accent)
			_add_box(st, Vector3(0, 0.95, 2.9), Vector3(0.18, 1.65, 1.1), accent)
		"Regional Turboprop":
			_add_box(st, Vector3(0, 0.05, 0.0), Vector3(1.55, 1.45, 7.6), body_col)
			_add_cone(st, Vector3(0, 0.0, -3.8), 0.75, 0.14, 1.5, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.48, -3.1), Vector3(1.2, 0.52, 1.3), glass_col)
			_add_box(st, Vector3(0, 0.75, 0.2), Vector3(12.8, 0.22, 1.75), body_col)
			_add_box(st, Vector3(-6.4, 0.98, 0.2), Vector3(0.15, 0.6, 1.2), accent)
			_add_box(st, Vector3(6.4, 0.98, 0.2), Vector3(0.15, 0.6, 1.2), accent)
			for sx: float in [-2.6, 2.6]:
				_add_box(st, Vector3(sx, 0.58, -0.5), Vector3(0.75, 0.75, 2.0), eng_col)
				_add_box(st, Vector3(sx, 0.58, -1.52), Vector3(0.48, 0.48, 0.1), intake_col)
			_add_box(st, Vector3(0, 1.45, 3.6), Vector3(4.0, 0.16, 0.95), accent)
			_add_box(st, Vector3(0, 0.95, 3.5), Vector3(0.20, 1.85, 1.2), accent)
		"Fighter Jet":
			_add_box(st, Vector3(0, 0.0, 0.0), Vector3(1.05, 0.85, 6.4), body_col)
			_add_cone(st, Vector3(0, 0.0, -3.2), 0.50, 0.06, 1.7, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.45, -1.6), Vector3(0.75, 0.48, 1.8), glass_col)
			_add_box(st, Vector3(0, -0.05, 0.6), Vector3(7.6, 0.14, 2.6), body_col)
			_add_box(st, Vector3(-3.8, -0.05, 0.6), Vector3(0.18, 0.18, 2.6), accent)
			_add_box(st, Vector3(3.8, -0.05, 0.6), Vector3(0.18, 0.18, 2.6), accent)
			_add_box(st, Vector3(0, -0.05, 2.8), Vector3(3.8, 0.12, 1.2), accent)
			_add_box(st, Vector3(0, 0.95, 2.7), Vector3(0.16, 1.65, 1.3), accent)
		"Super Cargo":
			_add_box(st, Vector3(0, 0.2, 0.0), Vector3(2.8, 2.4, 11.4), body_col)
			_add_cone(st, Vector3(0, 0.1, -5.7), 1.35, 0.22, 2.1, 10, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.95, -4.5), Vector3(2.0, 0.75, 1.5), glass_col)
			_add_box(st, Vector3(0, 1.15, 0.2), Vector3(18.8, 0.34, 2.8), body_col)
			for sx: float in [-6.4, -4.4, -2.4, 2.4, 4.4, 6.4]:
				_add_box(st, Vector3(sx, 0.65, -0.7), Vector3(0.75, 0.75, 2.0), eng_col)
				_add_box(st, Vector3(sx, 0.65, -1.72), Vector3(0.50, 0.50, 0.1), intake_col)
			_add_box(st, Vector3(0, 0.55, 5.2), Vector3(6.8, 0.24, 1.4), accent)
			_add_box(st, Vector3(-3.3, 1.55, 5.2), Vector3(0.24, 2.0, 1.3), accent)
			_add_box(st, Vector3(3.3, 1.55, 5.2), Vector3(0.24, 2.0, 1.3), accent)
		"Small Cessna":
			_add_box(st, Vector3(0, 0.0, 0.2), Vector3(1.15, 1.05, 4.4), body_col)
			_add_cone(st, Vector3(0, 0.0, -2.0), 0.56, 0.18, 1.25, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_cone(st, Vector3(0, 0.05, 2.4), 0.52, 0.16, 2.0, 8, body_col, Vector3(1, 0, 0), PI * 0.5)
			_add_box(st, Vector3(0, 0.45, -0.75), Vector3(1.0, 0.52, 1.45), glass_col)
			_add_box(st, Vector3(0, 0.55, -0.75), Vector3(0.08, 0.54, 1.48), frame_col)
			_add_box(st, Vector3(0, 0.62, -0.2), Vector3(9.8, 0.16, 1.35), body_col)
			_add_box(st, Vector3(-4.85, 0.62, -0.2), Vector3(0.35, 0.18, 1.35), accent)
			_add_box(st, Vector3(4.85, 0.62, -0.2), Vector3(0.35, 0.18, 1.35), accent)
			_add_box(st, Vector3(0, 0.22, 3.6), Vector3(3.3, 0.12, 0.78), accent)
			_add_box(st, Vector3(0, 0.85, 3.5), Vector3(0.14, 1.35, 0.95), accent)
		"Propeller Plane":
			_add_box(st, Vector3(0, 0.0, 0.0), Vector3(1.3, 1.15, 5.2), body_col)
			_add_cone(st, Vector3(0, 0.0, -2.6), 0.62, 0.12, 1.4, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.48, -1.1), Vector3(1.12, 0.54, 1.55), glass_col)
			_add_box(st, Vector3(0, 0.05, -0.1), Vector3(11.2, 0.20, 1.65), body_col)
			for sx: float in [-2.6, 2.6]:
				_add_box(st, Vector3(sx, 0.12, -0.75), Vector3(0.75, 0.72, 1.9), eng_col)
				_add_box(st, Vector3(sx, 0.12, -1.72), Vector3(0.45, 0.45, 0.12), intake_col)
			_add_box(st, Vector3(0, 0.22, 2.8), Vector3(3.9, 0.14, 0.88), accent)
			_add_box(st, Vector3(0, 0.95, 2.75), Vector3(0.16, 1.55, 1.05), accent)
		"Cargo Plane":
			_add_box(st, Vector3(0, 0.15, 0.0), Vector3(2.2, 1.9, 7.8), body_col)
			_add_cone(st, Vector3(0, 0.1, -3.9), 1.05, 0.25, 1.4, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.75, -3.3), Vector3(1.75, 0.7, 1.3), glass_col)
			_add_box(st, Vector3(0, 0.85, -0.1), Vector3(14.2, 0.26, 2.1), body_col)
			for sx: float in [-4.5, -2.3, 2.3, 4.5]:
				_add_box(st, Vector3(sx, 0.58, -0.8), Vector3(0.72, 0.72, 1.85), eng_col)
				_add_box(st, Vector3(sx, 0.58, -1.75), Vector3(0.46, 0.46, 0.1), intake_col)
			_add_box(st, Vector3(0, 0.45, 3.7), Vector3(5.2, 0.18, 1.15), accent)
			_add_box(st, Vector3(0, 1.6, 3.6), Vector3(0.24, 2.4, 1.5), accent)
		"Private Jet":
			_add_box(st, Vector3(0, 0.0, 0.0), Vector3(1.25, 1.2, 6.4), body_col)
			_add_cone(st, Vector3(0, 0.0, -3.2), 0.62, 0.10, 1.5, 8, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.45, -2.3), Vector3(1.02, 0.50, 1.35), glass_col)
			_add_box(st, Vector3(0, -0.08, 0.3), Vector3(10.4, 0.18, 1.55), body_col)
			_add_box(st, Vector3(-5.2, 0.35, 0.3), Vector3(0.14, 0.85, 0.9), accent)
			_add_box(st, Vector3(5.2, 0.35, 0.3), Vector3(0.14, 0.85, 0.9), accent)
			for sx: float in [-1.1, 1.1]:
				_add_box(st, Vector3(sx, 0.35, 1.9), Vector3(0.68, 0.68, 1.75), eng_col)
				_add_box(st, Vector3(sx, 0.35, 1.0), Vector3(0.50, 0.50, 0.12), intake_col)
			_add_box(st, Vector3(0, 1.35, 3.0), Vector3(3.6, 0.15, 0.85), accent)
			_add_box(st, Vector3(0, 0.78, 2.9), Vector3(0.18, 1.45, 1.05), accent)
		_:
			_add_box(st, Vector3(0, 0.0, 0.0), Vector3(1.75, 1.75, 8.6), body_col)
			_add_cone(st, Vector3(0, 0.0, -4.3), 0.88, 0.14, 1.75, 10, body_col, Vector3(1, 0, 0), -PI * 0.5)
			_add_box(st, Vector3(0, 0.52, -3.6), Vector3(1.35, 0.58, 1.35), glass_col)
			_add_box(st, Vector3(0, -0.15, 0.25), Vector3(14.2, 0.24, 2.15), body_col)
			_add_box(st, Vector3(-7.1, 0.32, 0.25), Vector3(0.16, 0.95, 1.05), accent)
			_add_box(st, Vector3(7.1, 0.32, 0.25), Vector3(0.16, 0.95, 1.05), accent)
			for sx: float in [-3.3, 3.3]:
				_add_box(st, Vector3(sx, -0.45, -0.45), Vector3(0.95, 0.95, 2.2), eng_col)
				_add_box(st, Vector3(sx, -0.45, -1.58), Vector3(0.70, 0.70, 0.12), intake_col)
			_add_box(st, Vector3(0, 0.28, 3.9), Vector3(4.8, 0.16, 1.05), accent)
			_add_box(st, Vector3(0, 1.35, 3.8), Vector3(0.22, 2.1, 1.35), accent)

	# Tiang & Roda pendarat detail seperti di foto referensi
	_add_box(st, Vector3(0, -0.58, -1.9), Vector3(0.10, 0.42, 0.10), strut_col)
	_add_box(st, Vector3(0, -0.82, -1.9), Vector3(0.24, 0.36, 0.36), dark_col)
	_add_box(st, Vector3(-1.05, -0.58, 0.4), Vector3(0.10, 0.42, 0.10), strut_col)
	_add_box(st, Vector3(-1.05, -0.82, 0.4), Vector3(0.26, 0.38, 0.38), dark_col)
	_add_box(st, Vector3(1.05, -0.58, 0.4), Vector3(0.10, 0.42, 0.10), strut_col)
	_add_box(st, Vector3(1.05, -0.82, 0.4), Vector3(0.26, 0.38, 0.38), dark_col)

	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(c)


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(d)


static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	var p := [
		center + Vector3(-h.x, -h.y, -h.z),
		center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x, h.y, -h.z),
		center + Vector3(-h.x, h.y, -h.z),
		center + Vector3(-h.x, -h.y, h.z),
		center + Vector3(h.x, -h.y, h.z),
		center + Vector3(h.x, h.y, h.z),
		center + Vector3(-h.x, h.y, h.z)
	]
	var faces := [
		[0, 1, 2, 3], [5, 4, 7, 6],
		[4, 0, 3, 7], [1, 5, 6, 2],
		[3, 2, 6, 7], [4, 5, 1, 0]
	]
	st.set_color(col)
	for f in faces:
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p[f[0]])
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p[f[1]])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p[f[2]])
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p[f[0]])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p[f[2]])
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p[f[3]])


static func _add_cone(st: SurfaceTool, base_center: Vector3, r_bot: float, r_top: float, height: float, sides: int, col: Color, rot_axis: Vector3 = Vector3.UP, rot_angle: float = 0.0) -> void:
	st.set_color(col)
	var basis := Basis(rot_axis.normalized(), rot_angle) if absf(rot_angle) > 0.001 else Basis.IDENTITY
	for i in range(sides):
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		var a0 := TAU * u0
		var a1 := TAU * u1
		var b0 := base_center + basis * Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var b1 := base_center + basis * Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var t0 := base_center + basis * Vector3(cos(a0) * r_top, height, sin(a0) * r_top)
		var t1 := base_center + basis * Vector3(cos(a1) * r_top, height, sin(a1) * r_top)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b0)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
		if r_top > 0.01:
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b1)
			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t0)
			st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t1)
