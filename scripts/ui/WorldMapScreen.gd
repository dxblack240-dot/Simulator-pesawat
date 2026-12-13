class_name WorldMapScreen
extends Control

## Peta dunia interaktif Kepulauan Indonesia menampilkan 16 bandara Nusantara, posisi pesawat, dan GPS Waypoint.

signal closed()
signal gps_target_selected(airport_id: String)

var _aircraft_pos: Vector2 = Vector2.ZERO
var _aircraft_heading: float = 0.0
var _selected_airport: AirportData = null

@onready var map_canvas: Control = $Panel/HBox/MapCanvas
@onready var info_title: Label = $Panel/HBox/SidePanel/InfoTitle
@onready var info_details: Label = $Panel/HBox/SidePanel/InfoDetails
@onready var set_gps_btn: Button = $Panel/HBox/SidePanel/SetGpsBtn
@onready var close_btn: Button = $Panel/HBox/SidePanel/CloseBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	map_canvas.draw.connect(_on_map_canvas_draw)
	map_canvas.gui_input.connect(_on_map_canvas_gui_input)
	set_gps_btn.pressed.connect(_on_set_gps_pressed)
	close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		visible = false
		closed.emit()
	)
	if not GameManager.airport_catalog.is_empty():
		_select_airport(GameManager.airport_catalog[0])


func open_map(aircraft_pos: Vector2, aircraft_heading: float) -> void:
	_aircraft_pos = aircraft_pos
	_aircraft_heading = aircraft_heading
	visible = true
	if _selected_airport == null and not GameManager.airport_catalog.is_empty():
		_select_airport(GameManager.airport_catalog[0])
	else:
		_refresh_info_card()
	map_canvas.queue_redraw()


func _world_to_canvas(wp: Vector2) -> Vector2:
	var s := map_canvas.size
	var norm := (wp / WorldGenerator.WORLD_SPAN) + Vector2(0.5, 0.5)
	return Vector2(clampf(norm.x, 0.04, 0.96) * s.x, clampf(norm.y, 0.04, 0.96) * s.y)


func _on_map_canvas_gui_input(event: InputEvent) -> void:
	var click_pos := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		click_pos = (event as InputEventScreenTouch).position
		pressed = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		click_pos = (event as InputEventMouseButton).position
		pressed = true

	if not pressed:
		return

	var best_ap: AirportData = null
	var best_dist := 44.0
	for ap in GameManager.airport_catalog:
		var p := _world_to_canvas(ap.world_position)
		var d := p.distance_to(click_pos)
		if d < best_dist:
			best_dist = d
			best_ap = ap

	if best_ap != null:
		AudioManager.play_ui_click()
		_select_airport(best_ap)
		map_canvas.queue_redraw()


func _select_airport(ap: AirportData) -> void:
	_selected_airport = ap
	_refresh_info_card()


func _refresh_info_card() -> void:
	if _selected_airport == null:
		info_title.text = "Pilih Bandara"
		info_details.text = "Ketuk titik bandara di peta Indonesia untuk melihat detail dan mengatur GPS."
		set_gps_btn.disabled = true
		return

	var unlocked := GameManager.is_airport_unlocked(_selected_airport.id)
	var dist := _aircraft_pos.distance_to(_selected_airport.world_position)
	info_title.text = "%s (%s)" % [_selected_airport.display_name, _selected_airport.code]
	info_details.text = "Kelas: %s\nWilayah: %s\nJarak: %s\nStatus: %s\nRunway: %dm" % [
		_selected_airport.get_class_label(),
		_selected_airport.biome,
		MathUtils.format_distance(dist),
		"Terbuka" if unlocked else "Terkunci (Mendarat untuk membuka)",
		int(_selected_airport.runway_length)
	]
	set_gps_btn.disabled = false


func _on_set_gps_pressed() -> void:
	if _selected_airport == null:
		return
	GameManager.gps_target_airport_id = _selected_airport.id
	AudioManager.play_ui_click()
	gps_target_selected.emit(_selected_airport.id)
	map_canvas.queue_redraw()


func _on_map_canvas_draw() -> void:
	var s := map_canvas.size
	map_canvas.draw_rect(Rect2(Vector2.ZERO, s), Color(0.07, 0.17, 0.30, 1.0))

	# Grid koordinat
	for i in range(1, 8):
		var gx := s.x * float(i) / 8.0
		var gy := s.y * float(i) / 8.0
		map_canvas.draw_line(Vector2(gx, 0), Vector2(gx, s.y), Color(0.3, 0.55, 0.78, 0.14), 1.0)
		map_canvas.draw_line(Vector2(0, gy), Vector2(s.x, gy), Color(0.3, 0.55, 0.78, 0.14), 1.0)

	# Siluet Kepulauan Indonesia
	for isl_raw in WorldGenerator.INDONESIA_ISLANDS:
		var isl: Array = isl_raw
		var ipos: Vector2 = isl[0]
		var rx: float = float(isl[1])
		var ry: float = float(isl[2])
		var rot: float = deg_to_rad(float(isl[3]))
		var c := _world_to_canvas(ipos)
		var sx := (rx / WorldGenerator.WORLD_SPAN) * s.x
		var sy := (ry / WorldGenerator.WORLD_SPAN) * s.y
		var pts := PackedVector2Array()
		for k in range(20):
			var a := float(k) / 20.0 * TAU
			pts.append(c + Vector2(cos(a) * sx, sin(a) * sy).rotated(rot))
		map_canvas.draw_colored_polygon(pts, Color(0.36, 0.53, 0.32, 0.85))
		map_canvas.draw_polyline(pts, Color(0.76, 0.70, 0.52, 0.65), 1.5, true)

	# Garis GPS dari pesawat ke target
	var p_pos := _world_to_canvas(_aircraft_pos)
	if not GameManager.gps_target_airport_id.is_empty():
		for ap in GameManager.airport_catalog:
			if ap.id == GameManager.gps_target_airport_id:
				map_canvas.draw_line(p_pos, _world_to_canvas(ap.world_position), Color(0.25, 0.95, 0.55, 0.8), 2.5)
				break

	# Titik 16 Bandara Nusantara + kode IATA
	var font := ThemeDB.fallback_font
	for ap in GameManager.airport_catalog:
		var pt := _world_to_canvas(ap.world_position)
		var is_sel := (_selected_airport != null and ap.id == _selected_airport.id)
		var is_gps := (ap.id == GameManager.gps_target_airport_id)
		var unlocked := GameManager.is_airport_unlocked(ap.id)

		var col := Color(0.25, 0.95, 0.55) if is_gps else (Color(0.98, 0.84, 0.28) if unlocked else Color(0.75, 0.80, 0.88))
		var r := 8.0 if ap.airport_class == AirportData.AirportClass.INTERNATIONAL else (6.5 if ap.airport_class == AirportData.AirportClass.REGIONAL else 5.0)
		map_canvas.draw_circle(pt, r, col)
		if is_sel:
			map_canvas.draw_arc(pt, r + 5.0, 0.0, TAU, 24, Color(1, 1, 1), 2.5)
		if font != null:
			map_canvas.draw_string(font, pt + Vector2(9, 4), ap.code, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.92))

	# Posisi Pesawat
	var dir := Vector2.UP.rotated(deg_to_rad(_aircraft_heading))
	var right := dir.rotated(PI * 0.5)
	var arrow := PackedVector2Array([
		p_pos + dir * 11.0,
		p_pos - dir * 7.0 + right * 7.0,
		p_pos - dir * 3.0,
		p_pos - dir * 7.0 - right * 7.0
	])
	map_canvas.draw_colored_polygon(arrow, Color(1.0, 0.32, 0.28))
