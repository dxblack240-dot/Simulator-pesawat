class_name FlightVirtualJoystick
extends Control

## Joystick virtual multi-touch untuk kemudi pesawat (kiri layar Android Landscape).

signal steering_changed(value: float)

@export var max_radius: float = 72.0
@export var deadzone: float = 0.12

var _touch_index: int = -1
var _center: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _current_steer: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_center = size * 0.5


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_center = size * 0.5
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			if _touch_index == -1 and get_global_rect().has_point(ev.position):
				_touch_index = ev.index
				_update_knob(ev.position - global_position)
				get_viewport().set_input_as_handled()
		elif ev.index == _touch_index:
			_release()
			get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _touch_index:
			_update_knob(ev.position - global_position)
			get_viewport().set_input_as_handled()


func _update_knob(local_pos: Vector2) -> void:
	var delta := local_pos - _center
	if delta.length() > max_radius:
		delta = delta.normalized() * max_radius
	_knob_offset = delta
	var norm := MathUtils.apply_radial_deadzone(delta / maxf(max_radius, 1.0), deadzone)
	var new_steer := clampf(norm.x, -1.0, 1.0)
	if not is_equal_approx(new_steer, _current_steer):
		_current_steer = new_steer
		steering_changed.emit(_current_steer)
	queue_redraw()


func _release() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	if not is_zero_approx(_current_steer):
		_current_steer = 0.0
		steering_changed.emit(0.0)
	queue_redraw()


func _draw() -> void:
	_center = size * 0.5
	draw_circle(_center, max_radius, Color(0.08, 0.14, 0.22, 0.42))
	draw_arc(_center, max_radius, 0.0, TAU, 36, Color(0.75, 0.88, 1.0, 0.55), 3.0)
	# Garis bantu kiri/kanan
	draw_line(_center + Vector2(-max_radius * 0.65, 0), _center + Vector2(max_radius * 0.65, 0), Color(1, 1, 1, 0.16), 2.0)
	# Knob tengah
	var knob_pos := _center + _knob_offset
	var knob_col := Color(0.24, 0.72, 1.0, 0.88) if _touch_index != -1 else Color(0.92, 0.96, 1.0, 0.72)
	draw_circle(knob_pos, 26.0, knob_col)
	draw_arc(knob_pos, 26.0, 0.0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
