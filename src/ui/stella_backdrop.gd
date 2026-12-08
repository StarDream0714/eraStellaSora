class_name StellaBackdrop
extends RefCounted

const SHADER_PATH := "res://assets/shaders/stella_sky.gdshader"
const MOODS := {
	"title": [Color("#9ED2FF"), Color("#DFF1FF"), Color("#FFFBF2"), Color("#FFF0C2"), 0.55],
	"tower": [Color("#BCDFFF"), Color("#E4F2FE"), Color("#F8FBFF"), Color("#FFF5D6"), 0.42],
	"battle": [Color("#B2D8FF"), Color("#DFEEFD"), Color("#F3F7FD"), Color("#E6F4FF"), 0.48],
	"shop": [Color("#D2E6FF"), Color("#F7F3E7"), Color("#FFFDF7"), Color("#FFEBB8"), 0.45],
	"campfire": [Color("#D6DBFF"), Color("#FBE7D7"), Color("#FFF8F0"), Color("#FFD6A5"), 0.50],
	"event": [Color("#C9DBFF"), Color("#EAE8FF"), Color("#F8FBFF"), Color("#FFF0D8"), 0.50],
	"white_room": [Color("#DFEEFF"), Color("#F6FAFF"), Color("#FFFFFF"), Color("#FFF9E6"), 0.62],
}
static var _shader_cache: Shader = null
static var _mat_cache: Dictionary = {}

static func attach(parent: Control, mood: String = "tower") -> ColorRect:
	var key := mood if MOODS.has(mood) else "tower"
	var cfg: Array = MOODS[key]
	var bg := ColorRect.new()
	bg.name = "StellaBackdrop"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = cfg[1]
	if DisplayServer.get_name() != "headless":
		if _shader_cache == null and ResourceLoader.exists(SHADER_PATH):
			_shader_cache = load(SHADER_PATH) as Shader
		if _shader_cache != null:
			if not _mat_cache.has(key):
				var mat := ShaderMaterial.new()
				mat.shader = _shader_cache
				mat.set_shader_parameter("color_top", cfg[0])
				mat.set_shader_parameter("color_mid", cfg[1])
				mat.set_shader_parameter("color_bottom", cfg[2])
				mat.set_shader_parameter("glow_color", cfg[3])
				mat.set_shader_parameter("sparkle_strength", float(cfg[4]))
				_mat_cache[key] = mat
			bg.material = _mat_cache[key] as ShaderMaterial
	parent.add_child(bg)
	return bg
