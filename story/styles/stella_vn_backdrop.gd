@tool
extends "res://addons/dialogic/Modules/Background/dialogic_background.gd"

const VN_SKY_PALETTES := {
	"camp": {"top": Color(0.42, 0.68, 0.96), "mid": Color(0.75, 0.88, 0.99), "bottom": Color(1.0, 0.89, 0.72), "glow": Color(1.0, 0.83, 0.50), "sparkle": 0.85},
	"corridor": {"top": Color(0.24, 0.50, 0.82), "mid": Color(0.54, 0.78, 0.94), "bottom": Color(0.80, 0.94, 0.98), "glow": Color(0.50, 0.88, 1.0), "sparkle": 1.0},
	"twilight": {"top": Color(0.34, 0.32, 0.62), "mid": Color(0.76, 0.60, 0.78), "bottom": Color(1.0, 0.82, 0.62), "glow": Color(1.0, 0.70, 0.42), "sparkle": 0.78},
	"white_room": {"top": Color(0.66, 0.84, 0.98), "mid": Color(0.90, 0.96, 1.0), "bottom": Color(1.0, 1.0, 1.0), "glow": Color(1.0, 0.95, 0.76), "sparkle": 0.68},
}
const AMBIENCE := {
	"camp": [Color(1, 1, 1, 0), Color(1.0, 0.78, 0.42, 0.24), 0.0],
	"corridor": [Color(0.18, 0.42, 0.72, 0.14), Color(0.52, 0.86, 0.98, 0.28), 0.0],
	"twilight": [Color(0.42, 0.32, 0.62, 0.10), Color(1.0, 0.64, 0.38, 0.26), 0.0],
	"white_room": [Color(0.72, 0.88, 1.0, 0.08), Color(1.0, 0.97, 0.84, 0.20), 0.0],
	"photo": [Color(1, 1, 1, 0), Color(0.62, 0.86, 1.0, 0.05), 0.0],
	"fog": [Color(0.95, 0.98, 1.0, 0.0), Color(0.95, 0.98, 1.0, 0.16), 0.72],
}
static var _grad_cache: Dictionary = {}

var sky_rect: ColorRect = null
var sky_mat: ShaderMaterial = null
var ambience_rect: TextureRect = null
var fog_rect: TextureRect = null
var bg_image_a: TextureRect = null
var bg_image_b: TextureRect = null
var _photo_front: TextureRect = null
var _photo_back: TextureRect = null
var _photo_tween: Tween = null
var current_mood := ""
var current_photo := ""

func _ready() -> void:
	if Engine.is_editor_hint(): return
	_sync_viewport_size()
	var v := get_viewport()
	if v != null and not v.size_changed.is_connected(_sync_viewport_size):
		v.size_changed.connect(_sync_viewport_size)
	call_deferred("_sync_viewport_size")
	var root: Control = $Root
	sky_rect = StellaBackdrop.attach(root, "tower")
	if sky_rect != null and sky_rect.material is ShaderMaterial:
		sky_mat = (sky_rect.material as ShaderMaterial).duplicate() as ShaderMaterial
		sky_rect.material = sky_mat
	_apply_sky(VN_SKY_PALETTES["camp"])
	bg_image_a = _make_rect(root, "BgImageA", TextureRect.STRETCH_KEEP_ASPECT_COVERED, Color(1, 1, 1, 0))
	bg_image_b = _make_rect(root, "BgImageB", TextureRect.STRETCH_KEEP_ASPECT_COVERED, Color(1, 1, 1, 0))
	_photo_front = bg_image_a; _photo_back = bg_image_b
	ambience_rect = _make_rect(root, "Ambience", TextureRect.STRETCH_SCALE, Color.WHITE)
	ambience_rect.texture = _grad_tex("camp")
	fog_rect = _make_rect(root, "Fog", TextureRect.STRETCH_SCALE, Color.WHITE)
	fog_rect.texture = _grad_tex("fog")

func _sync_viewport_size() -> void:
	if not is_inside_tree(): return
	var root := get_node_or_null("Root") as Control
	if root == null: return
	var vp := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2.ZERO
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = viewport_container.size if is_instance_valid(viewport_container) else Vector2.ZERO
	if vp.x <= 0.0 or vp.y <= 0.0: vp = Vector2(1280, 720)
	root.grow_horizontal = Control.GROW_DIRECTION_END
	root.grow_vertical = Control.GROW_DIRECTION_END
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2.ZERO
	root.size = vp

func _should_do_background_update(_argument: String) -> bool: return true

func _make_rect(parent: Node, n: String, mode: TextureRect.StretchMode, mod: Color) -> TextureRect:
	var r := TextureRect.new(); r.name = n; r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = mode
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.modulate = mod; parent.add_child(r); return r

func _update_background(argument: String, time: float) -> void:
	_sync_viewport_size()
	var dur := maxf(time, 0.05); var arg := argument.strip_edges(); var photo := ""
	if arg.begins_with("res://") and arg.get_extension().to_lower() == "png" and ResourceLoader.exists(arg): photo = arg
	elif arg.begins_with("bg_"):
		var p := "res://assets/backgrounds/%s.png" % arg
		if ResourceLoader.exists(p): photo = p
	if photo != "": _crossfade_photo(photo, dur); current_mood = ""; return
	if current_photo != "" or (_photo_front != null and _photo_front.texture != null):
		if sky_rect != null: sky_rect.visible = true
		if _photo_front != null and _photo_front.texture != null:
			if _photo_tween != null and _photo_tween.is_valid(): _photo_tween.kill()
			_photo_tween = create_tween(); _photo_tween.tween_property(_photo_front, "modulate:a", 0.0, dur)
		current_photo = ""
	var mood := argument if VN_SKY_PALETTES.has(argument) else "camp"
	if current_mood.is_empty():
		if sky_rect != null: sky_rect.visible = true
		_apply_sky(VN_SKY_PALETTES[mood]); ambience_rect.texture = _grad_tex(mood); current_mood = mood; return
	if mood == current_mood: return
	var from_cfg: Dictionary = VN_SKY_PALETTES.get(current_mood, VN_SKY_PALETTES["camp"]) as Dictionary
	var to_cfg: Dictionary = VN_SKY_PALETTES[mood] as Dictionary
	if sky_rect != null: sky_rect.visible = true
	ambience_rect.texture = _grad_tex(mood)
	create_tween().tween_method(func(t: float) -> void:
		_apply_sky({"top": (from_cfg["top"] as Color).lerp(to_cfg["top"] as Color, t), "mid": (from_cfg["mid"] as Color).lerp(to_cfg["mid"] as Color, t), "bottom": (from_cfg["bottom"] as Color).lerp(to_cfg["bottom"] as Color, t), "glow": (from_cfg["glow"] as Color).lerp(to_cfg["glow"] as Color, t), "sparkle": lerpf(float(from_cfg["sparkle"]), float(to_cfg["sparkle"]), t)})
	, 0.0, 1.0, dur)
	current_mood = mood

func _crossfade_photo(path: String, time: float) -> void:
	_sync_viewport_size()
	if current_photo == path: return
	var tex := UIIcons.load_tex(path)
	if tex == null: return
	if sky_rect != null: sky_rect.visible = false
	ambience_rect.texture = _grad_tex("photo")
	var back := _photo_back; back.texture = tex; back.show()
	if _photo_tween != null and _photo_tween.is_valid(): _photo_tween.kill()
	if current_photo == "": back.modulate.a = 1.0
	else:
		back.modulate.a = 0.0; _photo_tween = create_tween().set_parallel(true)
		_photo_tween.tween_property(back, "modulate:a", 1.0, time)
		if _photo_front != null and _photo_front != back and _photo_front.texture != null:
			_photo_tween.tween_property(_photo_front, "modulate:a", 0.0, time)
	_photo_front = back; _photo_back = bg_image_b if _photo_front == bg_image_a else bg_image_a; current_photo = path

func _apply_sky(cfg: Dictionary) -> void:
	if sky_mat == null: return
	for k in ["top", "mid", "bottom"]: sky_mat.set_shader_parameter("color_" + k, cfg[k])
	sky_mat.set_shader_parameter("glow_color", cfg["glow"])
	sky_mat.set_shader_parameter("sparkle_strength", cfg["sparkle"])

static func _grad_tex(key: String) -> GradientTexture2D:
	if _grad_cache.has(key): return _grad_cache[key] as GradientTexture2D
	var a: Array = AMBIENCE.get(key, AMBIENCE["camp"]) as Array
	var tex := GradientTexture2D.new(); var g := Gradient.new()
	g.colors = PackedColorArray([a[0] as Color, a[1] as Color]); g.offsets = PackedFloat32Array([float(a[2]), 1.0])
	tex.gradient = g; tex.fill_from = Vector2(0.5, 0.0); tex.fill_to = Vector2(0.5, 1.0)
	_grad_cache[key] = tex; return tex
