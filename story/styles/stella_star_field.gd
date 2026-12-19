extends Node2D

var _pos := PackedVector2Array()
var _spd := PackedFloat32Array()
var _sz := PackedFloat32Array()
var _ph := PackedFloat32Array()
var _gold := PackedByteArray()

func _vp_size() -> Vector2:
	var sz := get_viewport_rect().size
	return sz if sz.x > 0.0 and sz.y > 0.0 else Vector2(1280.0, 720.0)

func _ready() -> void:
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless": set_process(false); return
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; material = mat
	var rng := RandomNumberGenerator.new(); rng.randomize()
	var sz := _vp_size()
	for _i in 30:
		_pos.append(Vector2(rng.randf_range(0.0, sz.x), rng.randf_range(0.0, sz.y)))
		_spd.append(rng.randf_range(7.0, 22.0)); _sz.append(rng.randf_range(1.8, 4.2))
		_ph.append(rng.randf_range(0.0, TAU)); _gold.append(1 if rng.randf() < 0.55 else 0)

func _process(delta: float) -> void:
	if not visible or _pos.is_empty(): return
	var sz := _vp_size()
	for i in _pos.size():
		var p := _pos[i]; p.y -= _spd[i] * delta
		if p.y < -4.0: p = Vector2(randf_range(0.0, sz.x), sz.y + 4.0)
		_pos[i] = p
	queue_redraw()

func _draw() -> void:
	if _pos.is_empty(): return
	var t := Time.get_ticks_msec() * 0.002
	for i in _pos.size():
		var a := 0.22 + 0.38 * (0.5 + 0.5 * sin(t + _ph[i]))
		var s := _sz[i]; var p := _pos[i]; var g := _gold[i] == 1; var r := s * 1.9
		draw_circle(p, s * 2.2, Color(1.0, 0.86, 0.56, a * 0.10) if g else Color(0.62, 0.86, 1.0, a * 0.12))
		draw_circle(p, s, Color(1.0, 0.89, 0.60, a * 0.30) if g else Color(0.82, 0.95, 1.0, a * 0.32))
		draw_circle(p, maxf(s * 0.42, 1.0), Color(1.0, 0.97, 0.82, minf(a + 0.20, 1.0)) if g else Color(1.0, 1.0, 1.0, minf(a + 0.25, 1.0)))
		var rc := Color(1.0, 0.92, 0.70, a * 0.45) if g else Color(0.86, 0.96, 1.0, a * 0.48)
		draw_line(p - Vector2(r, 0.0), p + Vector2(r, 0.0), rc, 1.0, true)
		draw_line(p - Vector2(0.0, r), p + Vector2(0.0, r), rc, 1.0, true)
