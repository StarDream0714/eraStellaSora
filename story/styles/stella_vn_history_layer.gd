@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

var modal: Control = null
var list: VBoxContainer = null
var _ui_font: Font = null

func _ready() -> void:
	if Engine.is_editor_hint(): return
	_ui_font = UITheme.font()
	modal = Control.new(); modal.name = "HistoryModal"; modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP; modal.visible = false; add_child(modal)
	var mask := ColorRect.new(); mask.color = Color(0.09, 0.18, 0.34, 0.4)
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mask.mouse_filter = Control.MOUSE_FILTER_STOP; modal.add_child(mask)
	mask.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: mask.accept_event(); _on_close()
	)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); modal.add_child(cc)
	var card := UI.panel(cc, "", false, false, Vector2(900, 560))
	card.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.97), Color(0.22, 0.56, 0.96, 0.3), 20, 20, 18, 2, 16, Color(0.12, 0.28, 0.52, 0.14), 6))
	var v := UI.vbox(card, 10); var hdr := UI.hbox(v, 8)
	var tl := UI.lbl(hdr, "历史对话回看", 22, UITheme.GOLD, false, true); tl.add_theme_font_override("font", _ui_font)
	var close := UI.btn(hdr, "× 关闭", _on_close, "", Vector2(92, 38))
	close.add_theme_font_override("font", _ui_font); close.add_theme_font_size_override("font_size", 15); close.add_theme_color_override("font_color", UITheme.TEXT)
	close.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.9), Color(0.22, 0.56, 0.96, 0.3), 9, 12, 8))
	close.add_theme_stylebox_override("hover", UI.box(Color(0.93, 0.97, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.6), 9, 12, 8))
	close.add_theme_stylebox_override("pressed", UI.box(Color(0.85, 0.93, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.8), 9, 12, 8))
	UI.sep(v, Color(0.84, 0.9, 0.96, 0.8))
	list = UI.scroll_vbox(v, 6)[1] as VBoxContainer
	Dialogic.History.open_requested.connect(_on_open)
	Dialogic.History.close_requested.connect(_on_close)

func _on_open() -> void:
	Dialogic.paused = true; UI.clear(list)
	var esb := UI.box(Color(0.97, 0.985, 1.0, 0.7), Color(0.78, 0.88, 0.98, 0.6), 12, 14, 10)
	var nsb := UI.box(Color(0.9, 0.96, 1.0, 0.9), Color(0.22, 0.56, 0.96, 0.35), 999, 10, 3)
	for info in Dialogic.History.get_simple_history():
		var et := str(info.get("event_type", ""))
		if et != "Text" and et != "Choice": continue
		var p := UI.panel(list, "", true); p.add_theme_stylebox_override("panel", esb)
		if et == "Choice":
			UI.lbl(p, "→ " + str(info.get("text", "")), 15, UITheme.CYAN).add_theme_font_override("font", _ui_font)
		else:
			var v := UI.vbox(p, 4); var ch := str(info.get("character", ""))
			if ch != "":
				if "{" in ch: ch = Dialogic.VAR.parse_variables(ch)
				var pill := UI.panel(UI.hbox(v, 6), ""); pill.add_theme_stylebox_override("panel", nsb)
				UI.lbl(pill, ch, 14, info.get("character_color", UITheme.TEXT) as Color, false).add_theme_font_override("font", _ui_font)
			UI.lbl(v, str(info.get("text", "")), 16, UITheme.TEXT).add_theme_font_override("font", _ui_font)
	modal.visible = true

func _on_close() -> void:
	if modal == null or not modal.visible: return
	modal.visible = false; Dialogic.paused = false
