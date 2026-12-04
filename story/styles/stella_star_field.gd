extends Node2D

## 漂浮星尘：明亮星辉金/纯白微粒缓慢上浮，营造通透的星塔空气感。

var stars: Array = []
var _seeded := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	# 加法混合避免透明 SubViewport 抗锯齿边缘发灰发黑。
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	_seed()


func _seed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	stars.clear()
	for i in 30:
		stars.append({
			"pos": Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 720.0)),
			"speed": rng.randf_range(7.0, 22.0),
			"size": rng.randf_range(1.8, 4.2),
			"phase": rng.randf_range(0.0, TAU),
			"gold": rng.randf() < 0.55,
		})
	_seeded = true


func _process(delta: float) -> void:
	if not _seeded:
		return
	for s in stars:
		s.pos.y -= s.speed * delta
		if s.pos.y < -4.0:
			s.pos.y = 724.0
			s.pos.x = randf_range(0.0, 1280.0)
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s in stars:
		var tw := 0.5 + 0.5 * sin(t * 2.0 + s.phase)
		var a := 0.22 + 0.38 * tw
		var size: float = s.size
		var pos: Vector2 = s.pos
		var gold: bool = s.gold

		# 外圈低透明柔光 + 内核纯白/暖金微点，形成清透晶莹的双层星芒。
		var glow_col := Color(1.0, 0.86, 0.56, a * 0.10) if gold else Color(0.62, 0.86, 1.0, a * 0.12)
		draw_circle(pos, size * 2.2, glow_col)
		var body_col := Color(1.0, 0.89, 0.60, a * 0.30) if gold else Color(0.82, 0.95, 1.0, a * 0.32)
		draw_circle(pos, size, body_col)
		var core_col := Color(1.0, 0.97, 0.82, minf(a + 0.20, 1.0)) if gold else Color(1.0, 1.0, 1.0, minf(a + 0.25, 1.0))
		draw_circle(pos, maxf(size * 0.42, 1.0), core_col)

		# 四向细星芒，让尘埃在明亮背景上依然清晰而不显脏。
		var ray := size * 1.9
		var ray_col := Color(1.0, 0.92, 0.70, a * 0.45) if gold else Color(0.86, 0.96, 1.0, a * 0.48)
		draw_line(pos - Vector2(ray, 0.0), pos + Vector2(ray, 0.0), ray_col, 1.0, true)
		draw_line(pos - Vector2(0.0, ray), pos + Vector2(0.0, ray), ray_col, 1.0, true)