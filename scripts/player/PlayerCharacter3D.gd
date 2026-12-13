class_name PlayerCharacter3D
extends CharacterBody3D

## Karakter on-foot ringan untuk eksplorasi apron/bandara. Kontrol keyboard dan input vektor UI.
@export var walk_speed: float = 5.2
@export var acceleration: float = 18.0
@export var turn_speed: float = 10.0
var movement_input: Vector2 = Vector2.ZERO
var input_enabled: bool = false
var world_manager: WorldManager3D = null
@onready var visual_root: Node3D = $VisualRoot
@onready var camera_pivot: Node3D = $CameraPivot
@onready var follow_camera: Camera3D = $CameraPivot/FollowCamera
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	visible = false
	set_physics_process(false)
	follow_camera.current = false

func set_world_manager(manager: WorldManager3D) -> void:
	world_manager = manager

func set_active(active: bool) -> void:
	input_enabled = active
	visible = active
	collision_shape.set_deferred("disabled", not active)
	set_physics_process(active)
	if active:
		follow_camera.make_current()
	else:
		follow_camera.current = false
		movement_input = Vector2.ZERO

func set_move_input(value: Vector2) -> void:
	movement_input = value.limit_length(1.0)

func _physics_process(delta: float) -> void:
	if not input_enabled or GameManager.current_state != GameManager.GameState.FLIGHT:
		velocity = Vector3.ZERO
		return
	var keyboard := Input.get_vector("walk_left", "walk_right", "walk_forward", "walk_backward")
	var move_2d := movement_input if movement_input.length() > 0.05 else keyboard
	var desired := Vector3(move_2d.x, 0.0, move_2d.y)
	if desired.length_squared() > 0.001:
		desired = desired.normalized()
		var target_yaw := atan2(-desired.x, -desired.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, clampf(turn_speed * delta, 0.0, 1.0))
		camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, target_yaw, clampf(5.0 * delta, 0.0, 1.0))
	velocity.x = move_toward(velocity.x, desired.x * walk_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z * walk_speed, acceleration * delta)
	var ground_y: float = global_position.y
	if world_manager != null:
		ground_y = world_manager.get_ground_height_at_3d(global_position) + 0.95
	velocity.y = (ground_y - global_position.y) * 8.0
	move_and_slide()
