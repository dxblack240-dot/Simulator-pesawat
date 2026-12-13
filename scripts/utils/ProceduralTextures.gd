class_name ProceduralTextures
extends RefCounted

## Generator tekstur 2D semi-realistic cartoon dengan caching agar hemat RAM di Android.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_soft_circle_texture(size: int = 64, color: Color = Color.WHITE) -> ImageTexture:
	var key := "circle_%d_%s" % [size, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	var radius := float(size) * 0.48
	for y in range(size):
		for x in range(size):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center) / radius
			var a := clampf(1.0 - d * d, 0.0, 1.0)
			img.set_pixel(x, y, Color(color.r, color.g, color.b, color.a * a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_aircraft_texture(category: String, primary: Color, accent: Color) -> ImageTexture:
	var key := "plane_%s_%s_%s" % [category, primary.to_html(), accent.to_html()]
	if _cache.has(key):
		return _cache[key]

	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var outline := Color(0.08, 0.12, 0.18, 1.0)
	var glass := Color(0.22, 0.65, 0.92, 0.95)
	var metal := Color(0.75, 0.80, 0.86, 1.0)

	# Pesawat menghadap ke ATAS (-Y)
	match category:
		"Small Cessna":
			_draw_rect_sym(img, 64, 62, 100, 12, accent) # Sayap lebar tinggi
			_draw_rect_sym(img, 64, 102, 34, 9, accent) # Tailplane
			_draw_capsule_v(img, 64, 24, 108, 9, primary, outline) # Fuselage
			_draw_rect_sym(img, 64, 44, 10, 12, glass) # Cockpit
			_draw_rect_sym(img, 64, 18, 8, 5, metal) # Cowling
		"Propeller Plane":
			_draw_taper_wing(img, 64, 60, 106, 16, 10, primary, accent)
			_draw_rect_sym(img, 64, 104, 38, 9, accent)
			_draw_capsule_v(img, 64, 20, 110, 10, primary, outline)
			_draw_rect_sym(img, 42, 50, 7, 14, metal) # Twin engine left
			_draw_rect_sym(img, 86, 50, 7, 14, metal) # Twin engine right
			_draw_rect_sym(img, 64, 40, 11, 13, glass)
		"Passenger Plane":
			_draw_swept_wing(img, 64, 56, 110, 20, 18, primary, accent)
			_draw_swept_wing(img, 64, 102, 40, 10, 8, accent, accent)
			_draw_capsule_v(img, 64, 14, 114, 12, primary, outline)
			_draw_rect_sym(img, 42, 58, 8, 15, metal)
			_draw_rect_sym(img, 86, 58, 8, 15, metal)
			_draw_rect_sym(img, 64, 26, 12, 9, glass)
		"Cargo Plane":
			_draw_taper_wing(img, 64, 58, 116, 22, 13, primary, accent)
			_draw_rect_sym(img, 64, 106, 46, 11, accent)
			_draw_capsule_v(img, 64, 16, 112, 16, primary, outline)
			_draw_rect_sym(img, 36, 52, 8, 14, metal)
			_draw_rect_sym(img, 92, 52, 8, 14, metal)
			_draw_rect_sym(img, 64, 26, 16, 10, glass)
		"Private Jet":
			_draw_swept_wing(img, 64, 62, 94, 17, 22, primary, accent)
			_draw_swept_wing(img, 64, 102, 36, 9, 9, accent, accent)
			_draw_capsule_v(img, 64, 14, 112, 9, primary, outline)
			_draw_rect_sym(img, 54, 88, 6, 14, metal)
			_draw_rect_sym(img, 74, 88, 6, 14, metal)
			_draw_rect_sym(img, 64, 28, 10, 12, glass)
		_:
			# Commercial Jet
			_draw_swept_wing(img, 64, 54, 120, 22, 24, primary, accent)
			_draw_swept_wing(img, 64, 104, 44, 11, 10, accent, accent)
			_draw_capsule_v(img, 64, 10, 118, 14, primary, outline)
			_draw_rect_sym(img, 34, 58, 9, 16, metal)
			_draw_rect_sym(img, 94, 58, 9, 16, metal)
			_draw_rect_sym(img, 64, 22, 14, 10, glass)

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _draw_rect_sym(img: Image, cx: int, cy: int, w: int, h: int, col: Color) -> void:
	var x0 := maxi(0, cx - w / 2)
	var x1 := mini(img.get_width() - 1, cx + w / 2)
	var y0 := maxi(0, cy - h / 2)
	var y1 := mini(img.get_height() - 1, cy + h / 2)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			img.set_pixel(x, y, col)


static func _draw_taper_wing(img: Image, cx: int, cy: int, span: int, root_chord: int, tip_chord: int, col: Color, tip_col: Color) -> void:
	var half_span := span / 2
	for dx in range(-half_span, half_span + 1):
		var t := absf(float(dx)) / maxf(float(half_span), 1.0)
		var chord := int(round(lerpf(float(root_chord), float(tip_chord), t)))
		var c := tip_col if t > 0.82 else col
		for dy in range(-chord / 2, chord / 2 + 1):
			var px := cx + dx
			var py := cy + dy
			if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
				img.set_pixel(px, py, c)


static func _draw_swept_wing(img: Image, cx: int, cy: int, span: int, root_chord: int, sweep: int, col: Color, tip_col: Color) -> void:
	var half_span := span / 2
	for dx in range(-half_span, half_span + 1):
		var t := absf(float(dx)) / maxf(float(half_span), 1.0)
		var chord := int(round(lerpf(float(root_chord), float(root_chord) * 0.45, t)))
		var offset_y := int(round(t * float(sweep)))
		var c := tip_col if t > 0.84 else col
		for dy in range(-chord / 2, chord / 2 + 1):
			var px := cx + dx
			var py := cy + offset_y + dy
			if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
				img.set_pixel(px, py, c)


static func _draw_capsule_v(img: Image, cx: int, y_top: int, y_bot: int, half_w: int, col: Color, outline: Color) -> void:
	for y in range(maxi(0, y_top), mini(img.get_height(), y_bot + 1)):
		var t_nose := clampf(float(y - y_top) / 16.0, 0.0, 1.0)
		var t_tail := clampf(float(y_bot - y) / 14.0, 0.0, 1.0)
		var w := int(round(float(half_w) * minf(sqrt(t_nose), sqrt(t_tail))))
		w = maxi(w, 2)
		for dx in range(-w - 1, w + 2):
			var px := cx + dx
			if px >= 0 and px < img.get_width():
				if abs(dx) >= w:
					img.set_pixel(px, y, outline)
				else:
					img.set_pixel(px, y, col)


static func create_livery_decal_texture(text: String, graffiti: String, accent: Color) -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Gambar pola grafiti pada sayap / badan pesawat
	match graffiti:
		"Flames":
			for i in range(6):
				var cx := 35 + i * 36
				_fill_tri(img, Vector2(cx - 18, 118), Vector2(cx + 18, 118), Vector2(cx + 6, 36 + (i % 2) * 18), Color(1.0, 0.45, 0.10, 0.88))
				_fill_tri(img, Vector2(cx - 9, 118), Vector2(cx + 9, 118), Vector2(cx + 2, 62), Color(1.0, 0.85, 0.20, 0.92))
		"Lightning":
			_fill_tri(img, Vector2(40, 20), Vector2(128, 66), Vector2(96, 66), Color(1.0, 0.88, 0.18, 0.92))
			_fill_tri(img, Vector2(110, 58), Vector2(215, 108), Vector2(150, 62), accent)
		"Racing Stripes":
			_draw_rect_sym(img, 128, 36, 220, 14, accent)
			_draw_rect_sym(img, 128, 92, 220, 14, accent)
		"Garuda Wings":
			for k in range(4):
				var off := k * 14
				_fill_tri(img, Vector2(128, 72 + off * 0.4), Vector2(24 + off, 24 + off), Vector2(40 + off, 42 + off), accent)
				_fill_tri(img, Vector2(128, 72 + off * 0.4), Vector2(232 - off, 24 + off), Vector2(216 - off, 42 + off), accent)
		"Starburst":
			for a_i in range(8):
				var a := float(a_i) * PI * 0.25
				var tip := Vector2(128, 64) + Vector2(cos(a), sin(a)) * 54.0
				var p1 := Vector2(128, 64) + Vector2(cos(a + 0.16), sin(a + 0.16)) * 16.0
				var p2 := Vector2(128, 64) + Vector2(cos(a - 0.16), sin(a - 0.16)) * 16.0
				_fill_tri(img, p1, p2, tip, accent)

	# Gambar teks kustom sederhana (pixel bitmap 5x7) di bagian tengah
	var clean := text.strip_edges().to_upper().substr(0, 10)
	if not clean.is_empty():
		_draw_pixel_text(img, clean, 128, 64, 3, Color(0.10, 0.14, 0.22, 0.95))

	return ImageTexture.create_from_image(img)


static func _fill_tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var min_x := maxi(0, int(floor(minf(a.x, minf(b.x, c.x)))))
	var max_x := mini(img.get_width() - 1, int(ceil(maxf(a.x, maxf(b.x, c.x)))))
	var min_y := maxi(0, int(floor(minf(a.y, minf(b.y, c.y)))))
	var max_y := mini(img.get_height() - 1, int(ceil(maxf(a.y, maxf(b.y, c.y)))))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			if Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), a, b, c):
				img.set_pixel(x, y, col)


static func _draw_pixel_text(img: Image, txt: String, cx: int, cy: int, scale: int, col: Color) -> void:
	var font_map := {
		"A": [0x7C,0x12,0x11,0x12,0x7C], "B": [0x7F,0x49,0x49,0x49,0x36], "C": [0x3E,0x41,0x41,0x41,0x22],
		"D": [0x7F,0x41,0x41,0x22,0x1C], "E": [0x7F,0x49,0x49,0x49,0x41], "F": [0x7F,0x09,0x09,0x09,0x01],
		"G": [0x3E,0x41,0x49,0x49,0x7A], "H": [0x7F,0x08,0x08,0x08,0x7F], "I": [0x00,0x41,0x7F,0x41,0x00],
		"J": [0x20,0x40,0x41,0x3F,0x01], "K": [0x7F,0x08,0x14,0x22,0x41], "L": [0x7F,0x40,0x40,0x40,0x40],
		"M": [0x7F,0x02,0x0C,0x02,0x7F], "N": [0x7F,0x04,0x08,0x10,0x7F], "O": [0x3E,0x41,0x41,0x41,0x3E],
		"P": [0x7F,0x09,0x09,0x09,0x06], "Q": [0x3E,0x41,0x51,0x21,0x5E], "R": [0x7F,0x09,0x19,0x29,0x46],
		"S": [0x46,0x49,0x49,0x49,0x31], "T": [0x01,0x01,0x7F,0x01,0x01], "U": [0x3F,0x40,0x40,0x40,0x3F],
		"V": [0x1F,0x20,0x40,0x20,0x1F], "W": [0x3F,0x40,0x38,0x40,0x3F], "X": [0x63,0x14,0x08,0x14,0x63],
		"Y": [0x07,0x08,0x70,0x08,0x07], "Z": [0x61,0x51,0x49,0x45,0x43],
		"0": [0x3E,0x51,0x49,0x45,0x3E], "1": [0x00,0x42,0x7F,0x40,0x00], "2": [0x42,0x61,0x51,0x49,0x46],
		"3": [0x21,0x41,0x45,0x4B,0x31], "4": [0x18,0x14,0x12,0x7F,0x10], "5": [0x27,0x45,0x45,0x45,0x39],
		"6": [0x3C,0x4A,0x49,0x49,0x30], "7": [0x01,0x71,0x09,0x05,0x03], "8": [0x36,0x49,0x49,0x49,0x36],
		"9": [0x06,0x49,0x49,0x29,0x1E], "-": [0x08,0x08,0x08,0x08,0x08], " ": [0x00,0x00,0x00,0x00,0x00]
	}
	var char_w := 6 * scale
	var total_w := txt.length() * char_w
	var start_x := cx - total_w / 2
	var start_y := cy - (7 * scale) / 2
	for i in range(txt.length()):
		var ch := txt[i]
		var cols: Array = font_map.get(ch, font_map[" "])
		for col_i in range(5):
			var bits := int(cols[col_i])
			for row_i in range(7):
				if (bits & (1 << row_i)) != 0:
					var px := start_x + i * char_w + col_i * scale
					var py := start_y + row_i * scale
					for dy in range(scale):
						for dx in range(scale):
							if px + dx >= 0 and px + dx < img.get_width() and py + dy >= 0 and py + dy < img.get_height():
								img.set_pixel(px + dx, py + dy, col)


static func get_aircraft_detail_texture() -> ImageTexture:
	var key := "ac_detail_panel_v1"
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for y in range(size):
		for x in range(size):
			var v := 0.96 + rng.randf_range(-0.015, 0.015)
			# Garis panel bodi pesawat yang halus seperti di foto referensi
			if x % 32 == 0 or y % 32 == 0:
				v -= 0.09
			elif (x % 32 == 1 and y % 8 == 0) or (y % 32 == 1 and x % 8 == 0):
				v -= 0.04
			img.set_pixel(x, y, Color(v, v, minf(1.0, v + 0.01), 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_building_detail_texture() -> ImageTexture:
	var key := "bld_detail_v1"
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	for y in range(size):
		for x in range(size):
			var base := 0.94 + rng.randf_range(-0.04, 0.03)
			# Garis bata / panel dinding halus
			if y % 16 == 0:
				base -= 0.08
			elif ((y / 16) % 2 == 0 and x % 32 == 0) or ((y / 16) % 2 == 1 and (x + 16) % 32 == 0):
				base -= 0.06
			# Bingkai jendela berulang halus di blok kuadran tengah
			var mx := x % 64
			var my := y % 64
			if mx >= 18 and mx <= 46 and my >= 18 and my <= 46:
				if mx == 18 or mx == 46 or my == 18 or my == 46 or mx == 32 or my == 32:
					base *= 0.72
				else:
					base *= 0.86
			img.set_pixel(x, y, Color(base, base, base, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_runway_asphalt_texture() -> ImageTexture:
	var key := "rwy_asphalt_v1"
	if _cache.has(key):
		return _cache[key]
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7721
	for y in range(size):
		for x in range(size):
			var g := 0.90 + rng.randf_range(-0.08, 0.08)
			if x % 64 == 0:
				g -= 0.05
			img.set_pixel(x, y, Color(g, g, g, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_foliage_bark_texture() -> ImageTexture:
	var key := "foliage_bark_v1"
	if _cache.has(key):
		return _cache[key]
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5541
	for y in range(size):
		for x in range(size):
			var n := rng.randf_range(-0.10, 0.08)
			var streak := -0.06 if (x + y * 2) % 7 == 0 else 0.02
			var v := clampf(0.92 + n + streak, 0.65, 1.0)
			img.set_pixel(x, y, Color(v, minf(1.0, v + 0.03), v * 0.94, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_animal_mascot_texture(species: String) -> ImageTexture:
	var key := "mascot_%s" % species
	if _cache.has(key):
		return _cache[key]
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.10, 0.16, 0.26, 1.0))
	var body_c := Color(0.92, 0.72, 0.22)
	var acc_c := Color(0.98, 0.94, 0.84)
	match species:
		"Komodo":
			body_c = Color(0.38, 0.52, 0.28)
			acc_c = Color(0.76, 0.84, 0.42)
		"Otan":
			body_c = Color(0.82, 0.42, 0.16)
			acc_c = Color(0.95, 0.74, 0.54)
		"Rusa":
			body_c = Color(0.68, 0.46, 0.26)
			acc_c = Color(0.92, 0.86, 0.74)
		_:
			body_c = Color(0.88, 0.62, 0.16)
			acc_c = Color(0.98, 0.95, 0.88)
	_draw_rect_sym(img, 32, 34, 30, 26, body_c)
	_draw_rect_sym(img, 32, 22, 22, 16, acc_c)
	_draw_rect_sym(img, 24, 21, 5, 5, Color(0.1, 0.12, 0.16))
	_draw_rect_sym(img, 40, 21, 5, 5, Color(0.1, 0.12, 0.16))
	_draw_rect_sym(img, 32, 27, 8, 5, Color(0.94, 0.52, 0.14))
	# Kacamata pilot (aviator goggles)
	_draw_rect_sym(img, 24, 15, 10, 6, Color(0.24, 0.75, 0.96))
	_draw_rect_sym(img, 40, 15, 10, 6, Color(0.24, 0.75, 0.96))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
