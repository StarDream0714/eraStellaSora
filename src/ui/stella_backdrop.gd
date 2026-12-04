class_name StellaBackdrop
extends RefCounted

const SHADER_PATH := "res://assets/shaders/stella_sky.gdshader"

const MOODS := {
	"title": {
		"top": Color("#9ED2FF"),
		"mid": Color("#DFF1FF"),
		"bottom": Color("#FFFBF2"),
		"glow": Color("#FFF0C2"),
		"sparkle": 0.55,
	},
	"tower": {
		"top": Color("#BCDFFF"),
		"mid": Color("#E4F2FE"),
		"bottom": Color("#F8FBFF"),
		"glow": Color("#FFF5D6"),
		"sparkle": 0.42,
	},
	"battle": {
		"top": Color("#B2D8FF"),
		"mid": Color("#DFEEFD"),
		"bottom": Color("#F3F7FD"),
		"glow": Color("#E6F4FF"),
		"sparkle": 0.48,
	},
	"shop": {
		"top": Color("#D2E6FF"),
		"mid": Color("#F7F3E7"),
		"bottom": Color("#FFFDF7"),
		"glow": Color("#FFEBB8"),
		"sparkle": 0.45,
	},
	"campfire": {
		"top": Color("#D6DBFF"),
		"mid": Color("#FBE7D7"),
		"bottom": Color("#FFF8F0"),
		"glow": Color("#FFD6A5"),
		"sparkle": 0.50,
	},
	"event": {
		"top": Color("#C9DBFF"),
		"mid": Color("#EAE8FF"),
		"bottom": Color("#F8FBFF"),
		"glow": Color("#FFF0D8"),
		"sparkle": 0.50,
	},
	"white_room": {
		"top": Color("#DFEEFF"),
		"mid": Color("#F6FAFF"),
		"bottom": Color("#FFFFFF"),
		"glow": Color("#FFF9E6"),
		"sparkle": 0.62,
	},
}

static var _shader_cache: Shader = null

static func attach(parent: Control, mood: String = "tower") -> ColorRect:
	var bg := ColorRect.new()
	bg.name = "StellaBackdrop"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cfg: Dictionary = MOODS.get(mood, MOODS["tower"])
	bg.color = cfg["mid"]
	if DisplayServer.get_name() != "headless":
		if _shader_cache == null and ResourceLoader.exists(SHADER_PATH):
			_shader_cache = load(SHADER_PATH) as Shader
		if _shader_cache != null:
			var mat := ShaderMaterial.new()
			mat.shader = _shader_cache
			mat.set_shader_parameter("color_top", cfg["top"])
			mat.set_shader_parameter("color_mid", cfg["mid"])
			mat.set_shader_parameter("color_bottom", cfg["bottom"])
			mat.set_shader_parameter("glow_color", cfg["glow"])
			mat.set_shader_parameter("sparkle_strength", float(cfg["sparkle"]))
			bg.material = mat
	parent.add_child(bg)
	return bg
