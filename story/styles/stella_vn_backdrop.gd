@tool
extends "res://addons/dialogic/Modules/Background/dialogic_background.gd"

## 星塔旅人氛围背景：优先展示 1280x720 官方实景图（双层淡入淡出切景），
## 旧渐变关键字（camp/corridor/twilight/white_room）保留星塔天空着色器作为兜底。

## VN 专属明亮渐变调色板：保留清透光感，同时给每一幕饱满、可区分的梦幻色彩层次。
const VN_SKY_PALETTES := {
	"camp": {
		"top": Color(0.42, 0.68, 0.96),
		"mid": Color(0.75, 0.88, 0.99),
		"bottom": Color(1.0, 0.89, 0.72),
		"glow": Color(1.0, 0.83, 0.50),
		"sparkle": 0.85,
	},
	"corridor": {
		"top": Color(0.24, 0.50, 0.82),
		"mid": Color(0.54, 0.78, 0.94),
		"bottom": Color(0.80, 0.94, 0.98),
		"glow": Color(0.50, 0.88, 1.0),
		"sparkle": 1.0,
	},
	"twilight": {
		"top": Color(0.34, 0.32, 0.62),
		"mid": Color(0.76, 0.60, 0.78),
		"bottom": Color(1.0, 0.82, 0.62),
		"glow": Color(1.0, 0.70, 0.42),
		"sparkle": 0.78,
	},
	"white_room": {
		"top": Color(0.66, 0.84, 0.98),
		"mid": Color(0.90, 0.96, 1.0),
		"bottom": Color(1.0, 1.0, 1.0),
		"glow": Color(1.0, 0.95, 0.76),
		"sparkle": 0.68,
	},
}

## 各氛围的光效层（顶部透明 → 底部晕染，保持明快通透不发黑）。
const AMBIENCE := {
	"camp": {"top": Color(1, 1, 1, 0), "bottom": Color(1.0, 0.78, 0.42, 0.24)},
	"corridor": {"top": Color(0.18, 0.42, 0.72, 0.14), "bottom": Color(0.52, 0.86, 0.98, 0.28)},
	"twilight": {"top": Color(0.42, 0.32, 0.62, 0.10), "bottom": Color(1.0, 0.64, 0.38, 0.26)},
	"white_room": {"top": Color(0.72, 0.88, 1.0, 0.08), "bottom": Color(1.0, 0.97, 0.84, 0.20)},
}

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
	if Engine.is_editor_hint():
		return
	_build_layers()


func _should_do_background_update(_argument: String) -> bool:
	return true


func _build_layers() -> void:
	var root: Control = $Root
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var vp_size := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280, 720)
	root.size = vp_size if vp_size.x > 0.0 and vp_size.y > 0.0 else Vector2(1280, 720)

	sky_rect = StellaBackdrop.attach(root, "tower")
	if sky_rect != null and sky_rect.material is ShaderMaterial:
		sky_mat = sky_rect.material
	_apply_sky(VN_SKY_PALETTES["camp"])

	bg_image_a = _make_photo_rect("BgImageA")
	root.add_child(bg_image_a)
	bg_image_b = _make_photo_rect("BgImageB")
	root.add_child(bg_image_b)
	_photo_front = bg_image_a
	_photo_back = bg_image_b

	ambience_rect = TextureRect.new()
	ambience_rect.name = "Ambience"
	ambience_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	ambience_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ambience_rect.stretch_mode = TextureRect.STRETCH_SCALE
	ambience_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ambience_rect)
	_apply_ambience(AMBIENCE["camp"])

	fog_rect = TextureRect.new()
	fog_rect.name = "Fog"
	fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fog_rect.stretch_mode = TextureRect.STRETCH_SCALE
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fog_rect)
	_apply_fog()


func _make_photo_rect(n: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = n
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate = Color(1, 1, 1, 0)
	return r


func _update_background(argument: String, time: float) -> void:
	var dur := maxf(time, 0.05)
	var photo := _resolve_photo(argument)
	if photo != "":
		_crossfade_photo(photo, dur)
		current_mood = ""
		return

	# 旧渐变关键字兜底
	_fade_out_photo(dur)
	var mood: String = argument if VN_SKY_PALETTES.has(argument) else "camp"
	if current_mood.is_empty():
		_set_mood_instant(mood)
		current_mood = mood
		return
	if mood == current_mood:
		return
	_tween_mood(mood, dur)
	current_mood = mood


func _resolve_photo(argument: String) -> String:
	if argument == "":
		return ""
	var arg := argument.strip_edges()
	if arg.begins_with("res://") and arg.get_extension().to_lower() == "png":
		return arg if ResourceLoader.exists(arg) else ""
	if arg.begins_with("bg_"):
		var p := "res://assets/backgrounds/%s.png" % arg
		return p if ResourceLoader.exists(p) else ""
	return ""


func _crossfade_photo(path: String, time: float) -> void:
	if current_photo == path:
		return
	var tex := load(path) as Texture2D
	if tex == null:
		return

	if sky_rect != null:
		sky_rect.visible = false
	_apply_ambience_photo()

	var back := _photo_back
	back.texture = tex
	back.show()

	if _photo_tween != null and _photo_tween.is_valid():
		_photo_tween.kill()

	# 首次实景图：Dialogic 自身的 simple_fade 已负责整层淡入，
	# 这里直接令 TextureRect 不透明，避免外层与内层双重淡入。
	if current_photo == "":
		back.modulate.a = 1.0
		_photo_front = back
		_photo_back = bg_image_b if _photo_front == bg_image_a else bg_image_a
		current_photo = path
		return

	# 同一时间轴内从图 A 切到图 B：保留双 TextureRect 交叉淡入淡出补间。
	back.modulate.a = 0.0
	_photo_tween = create_tween()
	_photo_tween.set_parallel(true)
	_photo_tween.tween_property(back, "modulate:a", 1.0, time)
	if _photo_front != null and _photo_front != back and _photo_front.texture != null:
		_photo_tween.tween_property(_photo_front, "modulate:a", 0.0, time)

	_photo_front = back
	_photo_back = bg_image_b if _photo_front == bg_image_a else bg_image_a
	current_photo = path


func _fade_out_photo(time: float) -> void:
	if current_photo == "" and (_photo_front == null or _photo_front.texture == null):
		return
	if sky_rect != null:
		sky_rect.visible = true
	if _photo_front != null and _photo_front.texture != null:
		if _photo_tween != null and _photo_tween.is_valid():
			_photo_tween.kill()
		_photo_tween = create_tween()
		_photo_tween.tween_property(_photo_front, "modulate:a", 0.0, time)
	current_photo = ""


func _set_mood_instant(mood: String) -> void:
	var cfg: Dictionary = VN_SKY_PALETTES.get(mood, VN_SKY_PALETTES["camp"])
	if sky_rect != null:
		sky_rect.visible = true
	_apply_sky(cfg)
	_apply_ambience(AMBIENCE[mood])


func _tween_mood(mood: String, time: float) -> void:
	var from_cfg: Dictionary = VN_SKY_PALETTES.get(current_mood, VN_SKY_PALETTES["camp"])
	var to_cfg: Dictionary = VN_SKY_PALETTES.get(mood, VN_SKY_PALETTES["camp"])
	if sky_rect != null:
		sky_rect.visible = true
	_apply_ambience(AMBIENCE[mood])
	var tw := create_tween()
	tw.tween_method(_lerp_sky.bind(from_cfg, to_cfg), 0.0, 1.0, time)


func _lerp_sky(t: float, from_cfg: Dictionary, to_cfg: Dictionary) -> void:
	var c = {}
	c["top"] = (from_cfg["top"] as Color).lerp(to_cfg["top"], t)
	c["mid"] = (from_cfg["mid"] as Color).lerp(to_cfg["mid"], t)
	c["bottom"] = (from_cfg["bottom"] as Color).lerp(to_cfg["bottom"], t)
	c["glow"] = (from_cfg["glow"] as Color).lerp(to_cfg["glow"], t)
	c["sparkle"] = lerpf(float(from_cfg["sparkle"]), float(to_cfg["sparkle"]), t)
	_apply_sky(c)


func _apply_sky(cfg: Dictionary) -> void:
	if sky_mat == null:
		return
	sky_mat.set_shader_parameter("color_top", cfg["top"])
	sky_mat.set_shader_parameter("color_mid", cfg["mid"])
	sky_mat.set_shader_parameter("color_bottom", cfg["bottom"])
	sky_mat.set_shader_parameter("glow_color", cfg["glow"])
	sky_mat.set_shader_parameter("sparkle_strength", cfg["sparkle"])


func _apply_ambience(a: Dictionary) -> void:
	if ambience_rect == null:
		return
	var tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([a["top"], a["bottom"]])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	ambience_rect.texture = tex


## 实景图模式下仅保留极轻柔的边缘氛围光，不用厚色块遮盖实景画质。
func _apply_ambience_photo() -> void:
	if ambience_rect == null:
		return
	var tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.62, 0.86, 1.0, 0.05)])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	ambience_rect.texture = tex


## 极轻的柔和景深薄雾：上方完全透明，仅在画面最底部 0.72~1.0 处轻覆浅蓝白。
func _apply_fog() -> void:
	if fog_rect == null:
		return
	var tex := GradientTexture2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.95, 0.98, 1.0, 0.0), Color(0.95, 0.98, 1.0, 0.16)])
	grad.offsets = PackedFloat32Array([0.72, 1.0])
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	fog_rect.texture = tex
