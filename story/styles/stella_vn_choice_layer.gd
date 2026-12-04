@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

## 星塔选项图层：亮色圆角卡片按钮（悬停星蓝高亮），为后续分支演出预留。

const ChoiceButtonScript = preload("res://addons/dialogic/Modules/Choice/node_choice_button.gd")

var _ui_font: Font = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_ui_font = UITheme.font()
	_build()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size = Vector2(620, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(box)

	for i in range(6):
		var b: Button = ChoiceButtonScript.new()
		b.name = "DialogicNode_ChoiceButton"
		b.custom_minimum_size = Vector2(560, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", _ui_font)
		b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", UITheme.TEXT)
		b.add_theme_color_override("font_hover_color", UITheme.CYAN)
		b.add_theme_color_override("font_pressed_color", Color("#1450B0"))
		b.add_theme_stylebox_override("normal", _btn_box(Color(1.0, 1.0, 1.0, 0.92), Color(0.22, 0.56, 0.96, 0.3)))
		b.add_theme_stylebox_override("hover", _btn_box(Color(0.92, 0.97, 1.0, 0.98), Color(0.22, 0.56, 0.96, 0.75)))
		b.add_theme_stylebox_override("pressed", _btn_box(Color(0.84, 0.93, 1.0, 0.98), Color(0.22, 0.56, 0.96, 1.0)))
		b.add_theme_stylebox_override("focus", _btn_box(Color(0.92, 0.97, 1.0, 0.98), Color(0.22, 0.56, 0.96, 0.75)))
		box.add_child(b)


func _btn_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	s.shadow_size = 6
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.1)
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s
