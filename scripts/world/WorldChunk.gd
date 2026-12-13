class_name WorldChunk
extends Node2D

## Chunk dunia 2048x2048 yang dapat di-pool dan digambar ulang tanpa alokasi node berlebih.

var chunk_coords: Vector2i = Vector2i.ZERO
var _landmarks: Array[Dictionary] = []

@onready var terrain_sprite: Sprite2D = $TerrainSprite


func setup_chunk(cx: int, cy: int, generator: WorldGenerator) -> void:
	chunk_coords = Vector2i(cx, cy)
	position = Vector2(float(cx) * WorldGenerator.CHUNK_SIZE, float(cy) * WorldGenerator.CHUNK_SIZE)
	var tex := generator.generate_chunk_texture(cx, cy)
	terrain_sprite.texture = tex
	var scale_factor := WorldGenerator.CHUNK_SIZE / float(WorldGenerator.CHUNK_TEX_RES)
	terrain_sprite.scale = Vector2(scale_factor, scale_factor)
	_landmarks = generator.generate_chunk_landmarks(cx, cy)
	queue_redraw()


func _draw() -> void:
	for item in _landmarks:
		var p: Vector2 = item["pos"]
		var s: float = float(item["size"])
		var b: String = item["biome"]
		var v: int = int(item["variant"])
		match b:
			"Forest":
				draw_circle(p + Vector2(4, 5), s * 0.42, Color(0.08, 0.22, 0.10, 0.25))
				var tree_col := Color(0.12, 0.38, 0.16) if v == 0 else Color(0.16, 0.44, 0.20)
				draw_circle(p, s * 0.42, tree_col)
				draw_circle(p - Vector2(s * 0.1, s * 0.1), s * 0.22, Color(0.24, 0.56, 0.26, 0.8))
			"City":
				var rect := Rect2(p - Vector2(s * 0.45, s * 0.45), Vector2(s * 0.9, s * 0.9))
				draw_rect(Rect2(rect.position + Vector2(6, 6), rect.size), Color(0, 0, 0, 0.24))
				var b_col := Color(0.62, 0.66, 0.72) if v == 0 else (Color(0.52, 0.56, 0.62) if v == 1 else Color(0.72, 0.70, 0.64))
				draw_rect(rect, b_col)
				draw_rect(rect, Color(0.24, 0.28, 0.34), false, 2.0)
			"Mountain":
				var pts := PackedVector2Array([
					p + Vector2(0, -s * 0.65),
					p + Vector2(s * 0.6, s * 0.45),
					p + Vector2(-s * 0.6, s * 0.45)
				])
				draw_colored_polygon(pts, Color(0.36, 0.37, 0.40))
				var cap := PackedVector2Array([
					p + Vector2(0, -s * 0.65),
					p + Vector2(s * 0.22, -s * 0.22),
					p + Vector2(-s * 0.22, -s * 0.22)
				])
				draw_colored_polygon(cap, Color(0.92, 0.94, 0.98))
			"Desert":
				draw_arc(p, s * 0.55, 0.2, PI - 0.2, 10, Color(0.76, 0.63, 0.36, 0.55), 3.0)
			"Ocean":
				draw_arc(p, s * 0.45, 0.3, 1.8, 8, Color(0.65, 0.88, 1.0, 0.28), 2.0)
