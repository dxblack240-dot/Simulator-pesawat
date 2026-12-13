class_name Minimap
extends Control

## Minimap taktis ala Mobile Legends: bisa diketuk untuk memperbesar/memperkecil, menampilkan siluet pulau Indonesia & 16 bandara.

@export var compact_range_px: float = 14000.0
@export var expanded_range_px: float = 38000.0

var _aircraft_pos: Vector2 = Vector2.ZERO
var _aircraft_heading: float = 0.0
var _is_expanded: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func update_radar(pos: Vector2, heading_deg: float) -> void:
	_aircraft_pos = pos
	_aircraft_heading = heading_deg
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		tapped = true

	if tapped:
		accept_event()
		_toggle_expand()


func _toggle_expand() -> void:
	_is_expanded = not _is_expanded
	AudioManager.play_ui_click()
	var target_left := -344.0 if _is_expanded else -168.0
	var target_bottom := 284.0 if _is_expanded else 108.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "offset_left", target_left, 0.22)
	tw.tween_property(self, "offset_bottom", target_bottom, 0.22)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.48
	var radar_range := expanded_range_px if _is_expanded else compact_range_px

	if _is_expanded:
		var box := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		draw_rect(box, Color(0.05, 0.14, 0.25, 0.88))
		draw_rect(box, Color(0.45, 0.78, 1.0, 0.85), false, 2.5)
	else:
		draw_circle(center, radius, Color(0.06, 0.13, 0.22, 0.82))
		draw_circle(center, radius * 0.5, Color(0.25, 0.55, 0.78, 0.20))
		draw_arc(center, radius, 0.0, TAU, 36, Color(0.45, 0.78, 1.0, 0.80), 2.5)

	# Siluet pulau Indonesia relatif terhadap posisi pesawat
	for isl_raw in WorldGenerator.INDONESIA_ISLANDS:
		var isl: Array = isl_raw
		var ipos: Vector2 = isl[0]
		var rx: float = float(isl[1])
		var ry: float = float(isl[2])
		var rot: float = deg_to_rad(float(isl[3]))
		var rel_p := (ipos - _aircraft_pos) / radar_range * radius
		if rel_p.length() > radius * 1.6:
			continue
		var s_rx := (rx / radar_range) * radius
		var s_ry := (ry / radar_range) * radius
		if s_rx < 2.0 and s_ry < 2.0:
			continue
		var pts := PackedVector2Array()
		for k in range(14):
			var a := float(k) / 14.0 * TAU
			var local_pt := Vector2(cos(a) * s_rx, sin(a) * s_ry).rotated(rot)
			pts.append(center + rel_p + local_pt)
		draw_colored_polygon(pts, Color(0.38, 0.54, 0.34, 0.62))

	# Garis GPS jika ada target
	var font := ThemeDB.fallback_font
	if not GameManager.gps_target_airport_id.is_empty():
		for ap in GameManager.airport_catalog:
			if ap.id == GameManager.gps_target_airport_id:
				var rel_t := (ap.world_position - _aircraft_pos) / radar_range * radius
				if not _is_expanded and rel_t.length() > radius - 6.0:
					rel_t = rel_t.normalized() * (radius - 6.0)
				draw_line(center, center + rel_t, Color(0.25, 0.95, 0.55, 0.7), 1.8)
				break

	# Titik Bandara Nusantara
	for ap in GameManager.airport_catalog:
		var rel := ap.world_position - _aircraft_pos
		var scaled := rel / radar_range * radius
		var is_target := (ap.id == GameManager.gps_target_airport_id)
		if _is_expanded:
			if absf(scaled.x) > size.x * 0.46 or absf(scaled.y) > size.y * 0.46:
				if not is_target:
					continue
				scaled.x = clampf(scaled.x, -size.x * 0.44, size.x * 0.44)
				scaled.y = clampf(scaled.y, -size.y * 0.44, size.y * 0.44)
		else:
			if scaled.length() > radius - 6.0:
				if not is_target:
					continue
				scaled = scaled.normalized() * (radius - 5.0)
		var dot_pos := center + scaled
		var col := Color(0.25, 0.95, 0.55) if is_target else (Color(0.95, 0.85, 0.30) if GameManager.is_airport_unlocked(ap.id) else Color(0.65, 0.70, 0.78))
		draw_circle(dot_pos, 5.0 if is_target else 3.5, col)
		if _is_expanded and font != null:
			draw_string(font, dot_pos + Vector2(6, 4), ap.code, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.98, 1.0, 0.92))

	# Panah pesawat di tengah
	var dir := Vector2.UP.rotated(deg_to_rad(_aircraft_heading))
	var right := dir.rotated(PI * 0.5)
	var pts_ac := PackedVector2Array([
		center + dir * 9.0,
		center - dir * 6.0 + right * 6.0,
		center - dir * 3.0,
		center - dir * 6.0 - right * 6.0
	])
	draw_colored_polygon(pts_ac, Color(1.0, 0.32, 0.28))

	# Petunjuk kecil perbesar/perkecil
	if font != null:
		var hint := "[-]" if _is_expanded else "[+]"
		draw_string(font, Vector2(size.x - 24.0, size.y - 6.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.95, 1.0, 0.85))
