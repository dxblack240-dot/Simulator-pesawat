class_name ThrottleSlider
extends Control

## Slider throttle vertikal multi-touch (kanan layar Android Landscape).

signal throttle_changed(value: float, active: bool)

var _touch_index: int = -1
var _value: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_display_value(v: float) -> void:
	if _touch_index == -1:
		_value = clampf(v, 0.0, 1.0)
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			if _touch_index == -1 and get_global_rect().has_point(ev.position):
				_touch_index = ev.index
				_update_from_global(ev.position)
				get_viewport().set_input_as_handled()
		elif ev.index == _touch_index:
			_touch_index = -1
			throttle_changed.emit(_value, false)
			queue_redraw()
			get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _touch_index:
			_update_from_global(ev.position)
			get_viewport().set_input_as_handled()


func _update_from_global(global_pos: Vector2) -> void:
	var local_y := global_pos.y - global_position.y
	var pad := 18.0
	var track_h := maxf(size.y - pad * 2.0, 1.0)
	var t := 1.0 - clampf((local_y - pad) / track_h, 0.0, 1.0)
	_value = t
	throttle_changed.emit(_value, true)
	queue_redraw()


func _draw() -> void:
	var pad := 18.0
	var track_x := size.x * 0.5
	var top_y := pad
	var bot_y := size.y - pad
	var track_h := maxf(bot_y - top_y, 1.0)

	# Latar kapsul
	draw_rect(Rect2(4.0, 4.0, size.x - 8.0, size.y - 8.0), Color(0.08, 0.14, 0.22, 0.55))
	draw_rect(Rect2(4.0, 4.0, size.x - 8.0, size.y - 8.0), Color(0.75, 0.88, 1.0, 0.45), false, 2.0)

	# Rel tengah
	draw_rect(Rect2(track_x - 6.0, top_y, 12.0, track_h), Color(0.16, 0.22, 0.30, 0.9))

	# Garis batas Takeoff (55%)
	var takeoff_y := bot_y - track_h * 0.55
	draw_line(Vector2(10.0, takeoff_y), Vector2(size.x - 10.0, takeoff_y), Color(1.0, 0.82, 0.25, 0.7), 2.0)

	# Isi bar aktif
	var fill_h := track_h * _value
	var fill_col := Color(0.22, 0.86, 0.48, 0.9) if _value < 0.85 else Color(1.0, 0.52, 0.18, 0.95)
	draw_rect(Rect2(track_x - 6.0, bot_y - fill_h, 12.0, fill_h), fill_col)

	# Handle knob
	var knob_y := bot_y - fill_h
	draw_rect(Rect2(10.0, knob_y - 12.0, size.x - 20.0, 24.0), Color(0.95, 0.97, 1.0, 0.95))
	draw_rect(Rect2(10.0, knob_y - 12.0, size.x - 20.0, 24.0), Color(0.12, 0.22, 0.34, 1.0), false, 2.0)
