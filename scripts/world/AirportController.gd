class_name AirportController
extends Node2D

## Visual dan deteksi zona bandara (Runway, Taxiway, Apron, Hangar, Terminal, Refuel/Repair Pad).

var data: AirportData
var is_gps_target: bool = false
var _pulse_time: float = 0.0

@onready var name_label: Label = $NameLabel


func setup(airport_data: AirportData) -> void:
	data = airport_data
	global_position = data.world_position
	rotation = deg_to_rad(data.runway_angle_deg)
	name_label.text = "%s (%s)" % [data.display_name, data.code]
	name_label.rotation = -rotation
	queue_redraw()


func _process(delta: float) -> void:
	if is_gps_target:
		_pulse_time += delta * 4.0
		queue_redraw()


func set_gps_target(active: bool) -> void:
	if is_gps_target != active:
		is_gps_target = active
		queue_redraw()


func is_point_on_runway(world_pos: Vector2) -> bool:
	var local := to_local(world_pos)
	var half_w := data.runway_width * 0.52
	var half_l := data.runway_length * 0.52
	return absf(local.x) <= half_w and absf(local.y) <= half_l


func is_point_near_runway(world_pos: Vector2) -> bool:
	var local := to_local(world_pos)
	return absf(local.x) <= data.runway_width * 2.2 and absf(local.y) <= data.runway_length * 0.95


func is_aligned_with_runway(heading_deg: float) -> bool:
	# Runway mengarah sepanjang sumbu lokal Y (heading = runway_angle_deg atau +180)
	var rwy_deg := fposmod(data.runway_angle_deg, 360.0)
	var diff_fwd := absf(MathUtils.angle_diff_deg(heading_deg, rwy_deg))
	var diff_rev := absf(MathUtils.angle_diff_deg(heading_deg, fposmod(rwy_deg + 180.0, 360.0)))
	return minf(diff_fwd, diff_rev) <= 32.0


func is_in_service_zone(world_pos: Vector2) -> bool:
	var local := to_local(world_pos)
	# Apron & refuel pad berada di sisi kanan runway (local.x antara +95 dan +340)
	return local.x >= 70.0 and local.x <= 360.0 and absf(local.y) <= 280.0


func get_spawn_position() -> Vector2:
	# Posisi awal di ujung selatan runway menghadap arah takeoff
	return to_global(Vector2(0.0, data.runway_length * 0.36))


func _draw() -> void:
	if data == null:
		return

	var rw := data.runway_width
	var rl := data.runway_length
	var half_w := rw * 0.5
	var half_l := rl * 0.5

	# Bahu landasan
	draw_rect(Rect2(-half_w - 18.0, -half_l - 24.0, rw + 36.0, rl + 48.0), Color(0.28, 0.32, 0.28, 0.85))
	# Aspal Runway
	draw_rect(Rect2(-half_w, -half_l, rw, rl), Color(0.18, 0.20, 0.23, 1.0))
	# Garis tepi putih
	draw_rect(Rect2(-half_w + 6.0, -half_l + 6.0, rw - 12.0, rl - 12.0), Color(0.92, 0.94, 0.96, 0.85), false, 3.0)

	# Threshold stripes di kedua ujung
	for side: float in [-1.0, 1.0]:
		var y_base: float = side * (half_l - 42.0)
		for i in range(-3, 4):
			if i == 0:
				continue
			draw_rect(Rect2(float(i) * 14.0 - 4.0, y_base - 18.0, 8.0, 36.0), Color(0.96, 0.96, 0.96))

	# Centerline dashes
	var y_pos := -half_l + 90.0
	while y_pos < half_l - 90.0:
		draw_rect(Rect2(-3.0, y_pos, 6.0, 36.0), Color(0.96, 0.96, 0.96, 0.9))
		y_pos += 72.0

	# Taxiway menghubungkan runway ke apron
	draw_rect(Rect2(half_w, -190.0, 100.0, 56.0), Color(0.22, 0.24, 0.28))
	draw_rect(Rect2(half_w, 134.0, 100.0, 56.0), Color(0.22, 0.24, 0.28))
	draw_line(Vector2(half_w + 10.0, -162.0), Vector2(half_w + 100.0, -162.0), Color(0.95, 0.78, 0.16), 3.0)
	draw_line(Vector2(half_w + 10.0, 162.0), Vector2(half_w + 100.0, 162.0), Color(0.95, 0.78, 0.16), 3.0)

	# Apron / Area Parkir
	var apron_x := half_w + 90.0
	draw_rect(Rect2(apron_x, -230.0, 210.0, 460.0), Color(0.25, 0.27, 0.31))
	draw_rect(Rect2(apron_x, -230.0, 210.0, 460.0), Color(0.45, 0.48, 0.52), false, 3.0)

	# Marka Parkir Kuning
	for py: float in [-110.0, 0.0, 110.0]:
		draw_line(Vector2(apron_x + 35.0, py), Vector2(apron_x + 115.0, py), Color(0.96, 0.80, 0.18), 3.0)

	# Refuel & Repair Pad
	draw_rect(Rect2(apron_x + 25.0, -45.0, 95.0, 90.0), Color(0.14, 0.56, 0.34, 0.45))
	draw_rect(Rect2(apron_x + 25.0, -45.0, 95.0, 90.0), Color(0.28, 0.90, 0.48, 0.9), false, 3.0)

	# Terminal Building
	draw_rect(Rect2(apron_x + 145.0, -170.0, 56.0, 150.0), Color(0.78, 0.84, 0.90))
	draw_rect(Rect2(apron_x + 145.0, -170.0, 56.0, 150.0), Color(0.16, 0.24, 0.34), false, 3.0)

	# Hangar (jika ada)
	if data.has_hangar:
		draw_rect(Rect2(apron_x + 135.0, 40.0, 68.0, 125.0), Color(0.32, 0.42, 0.56))
		draw_rect(Rect2(apron_x + 135.0, 40.0, 68.0, 125.0), Color(0.14, 0.18, 0.24), false, 3.0)

	# Indikator Lampu Approach jika jadi target GPS
	if is_gps_target:
		var pulse := 0.5 + 0.5 * sin(_pulse_time)
		var glow := Color(0.22, 0.95, 0.48, 0.4 + 0.55 * pulse)
		draw_circle(Vector2(0.0, -half_l - 65.0), 18.0, glow)
		draw_circle(Vector2(0.0, half_l + 65.0), 18.0, glow)
