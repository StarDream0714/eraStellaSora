@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

const ChoiceButtonScript = preload("res://addons/dialogic/Modules/Choice/node_choice_button.gd")

func _ready() -> void:
	if Engine.is_editor_hint(): return
	var font := UITheme.font()
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(cc)
	var box := UI.vbox(cc, 10); box.custom_minimum_size = Vector2(620, 0); box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sn := UI.box(Color(1, 1, 1, 0.92), Color(0.22, 0.56, 0.96, 0.3), 14, 18, 12, 2, 6, Color(0.12, 0.28, 0.52, 0.1), 3)
	var sh := UI.box(Color(0.92, 0.97, 1.0, 0.98), Color(0.22, 0.56, 0.96, 0.75), 14, 18, 12, 2, 6, Color(0.12, 0.28, 0.52, 0.1), 3)
	var sp := UI.box(Color(0.84, 0.93, 1.0, 0.98), Color(0.22, 0.56, 0.96, 1.0), 14, 18, 12, 2, 6, Color(0.12, 0.28, 0.52, 0.1), 3)
	for _i in range(6):
		var b: Button = ChoiceButtonScript.new(); b.name = "DialogicNode_ChoiceButton"
		b.custom_minimum_size = Vector2(560, 52); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", 17)
		b.add_theme_color_override("font_color", UITheme.TEXT); b.add_theme_color_override("font_hover_color", UITheme.CYAN); b.add_theme_color_override("font_pressed_color", Color("#1450B0"))
		b.add_theme_stylebox_override("normal", sn); b.add_theme_stylebox_override("hover", sh)
		b.add_theme_stylebox_override("pressed", sp); b.add_theme_stylebox_override("focus", sh)
		box.add_child(b)
