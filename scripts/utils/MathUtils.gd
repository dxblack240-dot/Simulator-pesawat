class_name MathUtils
extends RefCounted

## Utilitas matematika untuk fisika penerbangan, kamera, input, dan format HUD.


static func exp_smooth(current: float, target: float, rate: float, dt: float) -> float:
	return lerpf(current, target, 1.0 - exp(-rate * dt))


static func exp_smooth_vec2(current: Vector2, target: Vector2, rate: float, dt: float) -> Vector2:
	return current.lerp(target, 1.0 - exp(-rate * dt))


static func apply_radial_deadzone(vec: Vector2, deadzone: float = 0.12) -> Vector2:
	var mag: float = vec.length()
	if mag <= deadzone:
		return Vector2.ZERO
	var scaled: float = clampf((mag - deadzone) / maxf(1.0 - deadzone, 0.0001), 0.0, 1.0)
	return vec.normalized() * scaled


static func angle_diff_deg(a_deg: float, b_deg: float) -> float:
	var diff: float = fposmod(b_deg - a_deg + 180.0, 360.0) - 180.0
	return diff


static func heading_from_vector_deg(dir: Vector2) -> float:
	## Mengonversi vektor arah Godot (0 rad = kanan, -PI/2 = atas/Utara) ke kompas 0..359 deg (0 = Utara).
	if dir.length_squared() < 0.0001:
		return 0.0
	var rad: float = dir.angle()
	var compass: float = fposmod(rad_to_deg(rad) + 90.0, 360.0)
	return compass


static func pixels_to_km(px: float) -> float:
	## Skala dunia: 250 px = 1 km simulasi.
	return px / 250.0


static func format_distance(px: float) -> String:
	var km: float = pixels_to_km(px)
	if km < 1.0:
		return "%d m" % int(round(km * 1000.0))
	return "%.1f km" % km


static func format_money(amount: int) -> String:
	var s: String = str(abs(amount))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-$" + out) if amount < 0 else ("$" + out)
