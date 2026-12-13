extends Node3D

## SKYBOUND original low-poly airport/aviation starter pack.
## All geometry is assembled from lightweight Godot primitive meshes at runtime.

const MAT := {
	"grass": Color("#587b45"), "concrete": Color("#858b91"), "asphalt": Color("#353b43"),
	"white": Color("#e8edf2"), "red": Color("#d94b3e"), "yellow": Color("#f2c94c"),
	"blue": Color("#467da8"), "navy": Color("#263746"), "glass": Color("#6d9eae"),
	"sand": Color("#c7ad7c"), "green": Color("#3f6948"), "dark": Color("#20262c"),
	"orange": Color("#ed8738"), "metal": Color("#aeb7bd")
}

func _ready() -> void:
	build_showcase()

func material(key: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = MAT.get(key, Color.WHITE)
	m.roughness = 0.82
	return m

func box(parent: Node3D, label: String, pos: Vector3, size: Vector3, color_key: String, bevel_segments: int = 1) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.material_override = material(color_key)
	n.position = pos
	parent.add_child(n)
	return n

func cylinder(parent: Node3D, label: String, pos: Vector3, radius: float, height: float, color_key: String, sides: int = 8) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	n.mesh = mesh
	n.material_override = material(color_key)
	n.position = pos
	parent.add_child(n)
	return n

func sphere(parent: Node3D, label: String, pos: Vector3, scale_value: Vector3, color_key: String, rings: int = 5, radial: int = 8) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = label
	var mesh := SphereMesh.new()
	mesh.radial_segments = radial
	mesh.rings = rings
	n.mesh = mesh
	n.material_override = material(color_key)
	n.position = pos
	n.scale = scale_value
	parent.add_child(n)
	return n

func make_prop_plane(parent: Node3D, label: String, pos: Vector3, body_color: String, wing_color: String, biplane: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = label
	root.position = pos
	parent.add_child(root)
	box(root, "Fuselage", Vector3(0, 0.15, 0), Vector3(0.72, 0.65, 4.5), body_color)
	sphere(root, "Nose", Vector3(0, 0.12, -2.15), Vector3(0.38, 0.36, 0.48), "dark")
	box(root, "MainWing", Vector3(0, 0.45, -0.15), Vector3(7.0, 0.16, 1.25), wing_color)
	box(root, "TailWing", Vector3(0, 0.48, 1.75), Vector3(2.5, 0.13, 0.65), wing_color)
	box(root, "Fin", Vector3(0, 0.8, 1.65), Vector3(0.16, 1.1, 0.75), body_color)
	box(root, "Cockpit", Vector3(0, 0.55, -0.45), Vector3(0.52, 0.42, 0.9), "glass")
	if biplane:
		box(root, "UpperWing", Vector3(0, 1.22, 0.15), Vector3(7.0, 0.14, 1.15), wing_color)
		for side in [-1.0, 1.0]:
			box(root, "WingStrut", Vector3(side * 1.8, 0.83, 0.1), Vector3(0.08, 0.9, 0.08), "dark")
	cylinder(root, "PropellerHub", Vector3(0, 0.15, -2.5), 0.16, 0.3, "metal", 8).rotation_degrees.x = 90
	box(root, "Propeller", Vector3(0, 0.15, -2.7), Vector3(0.12, 2.2, 0.12), "dark")
	for side in [-1.0, 1.0]:
		cylinder(root, "LandingGear", Vector3(side * 1.0, -0.45, 0.45), 0.07, 0.9, "metal", 6)
		sphere(root, "Wheel", Vector3(side * 1.0, -0.9, 0.45), Vector3(0.22, 0.22, 0.12), "dark", 4, 8)
	return root

func make_jet(parent: Node3D, label: String, pos: Vector3, body_color: String) -> Node3D:
	var root := Node3D.new()
	root.name = label
	root.position = pos
	parent.add_child(root)
	box(root, "Fuselage", Vector3(0, 0.05, 0), Vector3(0.8, 0.72, 6.2), body_color)
	sphere(root, "Nose", Vector3(0, 0.02, -3.05), Vector3(0.38, 0.34, 0.65), "metal")
	box(root, "Canopy", Vector3(0, 0.48, -1.0), Vector3(0.58, 0.32, 1.25), "glass")
	var wing := box(root, "SweptWing", Vector3(0, 0.0, 0.05), Vector3(8.0, 0.18, 2.15), body_color)
	wing.rotation_degrees.y = 0
	box(root, "Tailplane", Vector3(0, 0.35, 2.35), Vector3(3.2, 0.14, 0.8), body_color)
	for side in [-1.0, 1.0]:
		var fin := box(root, "TwinFin", Vector3(side * 0.48, 0.78, 2.2), Vector3(0.14, 1.25, 1.0), body_color)
		fin.rotation_degrees.x = -12
		cylinder(root, "EnginePod", Vector3(side * 0.65, -0.05, 2.1), 0.32, 2.0, "dark", 8).rotation_degrees.x = 90
	return root

func make_helicopter(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "LowPolyRescueHelicopter"
	root.position = pos
	parent.add_child(root)
	box(root, "Cabin", Vector3(0, 0.2, 0), Vector3(1.8, 1.25, 2.6), "green")
	box(root, "CockpitGlass", Vector3(0, 0.45, -1.0), Vector3(1.5, 0.75, 0.65), "glass")
	box(root, "TailBoom", Vector3(0, 0.25, 2.0), Vector3(0.28, 0.3, 2.8), "green")
	box(root, "TailFin", Vector3(0, 0.75, 3.25), Vector3(0.16, 1.0, 0.6), "green")
	cylinder(root, "RotorMast", Vector3(0, 1.1, 0), 0.12, 0.9, "metal")
	box(root, "MainRotor", Vector3(0, 1.65, 0), Vector3(7.0, 0.08, 0.18), "dark")
	box(root, "TailRotor", Vector3(0, 0.55, 3.3), Vector3(0.12, 1.4, 0.12), "dark")
	for side in [-1.0, 1.0]:
		cylinder(root, "SkidSupport", Vector3(side * 0.65, -0.65, 0.2), 0.07, 1.2, "metal", 6)
		box(root, "Skid", Vector3(side * 0.72, -1.2, 0.15), Vector3(0.12, 0.12, 3.0), "dark")
	return root

func make_hangar(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "LargeAircraftHangar"
	root.position = pos
	parent.add_child(root)
	box(root, "HangarBody", Vector3(0, 3.0, 0), Vector3(15, 6, 18), "metal")
	box(root, "OpenDoor", Vector3(0, 2.0, -9.08), Vector3(10, 4, 0.16), "dark")
	box(root, "Roof", Vector3(0, 6.25, 0), Vector3(16, 0.35, 19), "white")
	for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		box(root, "RoofRib", Vector3(x, 6.5, 0), Vector3(0.16, 0.22, 18.5), "concrete")
	return root

func make_control_tower(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "AirTrafficControlTower"
	root.position = pos
	parent.add_child(root)
	box(root, "TowerBase", Vector3(0, 2.2, 0), Vector3(4.2, 4.4, 4.2), "sand")
	box(root, "Cabin", Vector3(0, 5.1, 0), Vector3(6.0, 1.6, 6.0), "glass")
	box(root, "Roof", Vector3(0, 6.0, 0), Vector3(6.5, 0.25, 6.5), "orange")
	cylinder(root, "Antenna", Vector3(0, 7.2, 0), 0.06, 2.2, "metal", 6)
	return root

func make_terminal(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "RegionalAirportTerminal"
	root.position = pos
	parent.add_child(root)
	box(root, "TerminalBuilding", Vector3(0, 1.7, 0), Vector3(18, 3.4, 8), "white")
	box(root, "GlassFacade", Vector3(0, 1.55, -4.08), Vector3(15, 2.2, 0.12), "glass")
	box(root, "FlatRoof", Vector3(0, 3.55, 0), Vector3(19, 0.3, 9), "metal")
	return root

func make_tent(parent: Node3D, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "DesertBaseTent"
	root.position = pos
	parent.add_child(root)
	box(root, "TentBody", Vector3(0, 0.8, 0), Vector3(4.2, 1.6, 5), "sand")
	var roof := box(root, "TentRoof", Vector3(0, 1.75, 0), Vector3(4.8, 0.22, 5.5), "orange")
	roof.rotation_degrees.z = 8
	return root

func build_showcase() -> void:
	var ground := box(self, "AirportApron", Vector3(0, -0.3, 0), Vector3(150, 0.5, 120), "concrete")
	box(self, "Runway", Vector3(0, -0.02, -28), Vector3(18, 0.08, 76), "asphalt")
	for z in range(-62, 8, 8):
		box(self, "RunwayCenterMark", Vector3(0, 0.04, z), Vector3(0.55, 0.025, 3.2), "white")
	box(self, "Taxiway", Vector3(18, 0.02, 5), Vector3(34, 0.08, 8), "asphalt")
	box(self, "ApronMarking", Vector3(28, 0.08, 16), Vector3(24, 0.04, 0.35), "yellow")
	make_hangar(self, Vector3(-35, 0, -25))
	make_terminal(self, Vector3(34, 0, 30))
	make_control_tower(self, Vector3(48, 0, -12))
	make_tent(self, Vector3(-48, 0, 36))
	make_tent(self, Vector3(-38, 0, 43))
	make_prop_plane(self, "LowPolyCessna", Vector3(-12, 1.0, 8), "white", "red")
	make_prop_plane(self, "LowPolyBiplane", Vector3(28, 1.0, -12), "green", "yellow", true)
	make_jet(self, "LowPolyTwinEngineJet", Vector3(0, 1.0, -42), "white")
	make_jet(self, "LowPolyFighterJet", Vector3(48, 1.0, 8), "metal")
	make_helicopter(self, Vector3(-45, 1.0, -5))
	# ground support props
	box(self, "FuelTruckBody", Vector3(20, 0.75, 25), Vector3(4.5, 1.5, 2.2), "orange")
	cylinder(self, "FuelTank", Vector3(20, 1.8, 25), 1.05, 3.2, "metal", 10).rotation_degrees.z = 90
	box(self, "CargoContainer", Vector3(-55, 1.1, 12), Vector3(8, 2.2, 3), "blue")
	for x in [-58.0, -48.0, -38.0]:
		box(self, "ParkingBayLine", Vector3(x, 0.08, 18), Vector3(0.18, 0.03, 8), "yellow")
	# windsock pole and fabric
	cylinder(self, "WindsockPole", Vector3(62, 3.0, 38), 0.09, 6.0, "metal", 6)
	box(self, "Windsock", Vector3(62, 5.7, 36.6), Vector3(0.35, 0.35, 3.0), "red")
	# Lighting and camera are included so this scene can be previewed standalone.
	var sun := DirectionalLight3D.new()
	sun.name = "ShowcaseSun"
	sun.rotation_degrees = Vector3(-52, -28, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a9c2d6")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c5d0")
	env.ambient_light_energy = 0.65
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var camera := Camera3D.new()
	camera.name = "ShowcaseCamera"
	camera.position = Vector3(105, 100, 125)
	camera.look_at(Vector3(0, 0, 0), Vector3.UP)
	camera.fov = 48
	camera.current = true
	add_child(camera)
