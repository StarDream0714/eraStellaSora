@tool
extends "res://addons/dialogic/Resources/dialogic_layout_layer.gd"

## 星塔历史回看图层：明亮磨砂白卡，逐条展示角色名药丸 + 对白/旁白正文。

var modal: Control = null
var list: VBoxContainer = null
var _ui_font: Font = null


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_ui_font = UITheme.font()
	_build()
	Dialogic.History.open_requested.connect(_on_open)
	Dialogic.History.close_requested.connect(_on_close)


func _build() -> void:
	modal = Control.new()
	modal.name = "HistoryModal"
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.visible = false
	add_child(modal)

	var mask := ColorRect.new()
	mask.color = Color(0.09, 0.18, 0.34, 0.4)
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.add_child(mask)
	mask.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			mask.accept_event()
			_on_close())

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(900, 560)
	card.add_theme_stylebox_override("panel", _card_style())
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	v.add_child(header)

	var title := Label.new()
	title.text = "历史对话回看"
	title.add_theme_font_override("font", _ui_font)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close := Button.new()
	close.text = "× 关闭"
	close.custom_minimum_size = Vector2(92, 38)
	close.add_theme_font_override("font", _ui_font)
	close.add_theme_font_size_override("font_size", 15)
	close.add_theme_color_override("font_color", UITheme.TEXT)
	close.add_theme_stylebox_override("normal", _btn_box(Color(1, 1, 1, 0.9), Color(0.22, 0.56, 0.96, 0.3)))
	close.add_theme_stylebox_override("hover", _btn_box(Color(0.93, 0.97, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.6)))
	close.add_theme_stylebox_override("pressed", _btn_box(Color(0.85, 0.93, 1.0, 0.95), Color(0.22, 0.56, 0.96, 0.8)))
	close.pressed.connect(_on_close)
	header.add_child(close)

	var sep := ColorRect.new()
	sep.color = Color(0.84, 0.9, 0.96, 0.8)
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)


func _on_open() -> void:
	Dialogic.paused = true
	_populate()
	modal.visible = true


func _close() -> void:
	if modal == null or not modal.visible:
		return
	modal.visible = false
	Dialogic.paused = false


func _on_close() -> void:
	_close()


func _populate() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()

	var entries = Dialogic.History.get_simple_history()
	for info in entries:
		var entry_type: String = str(info.get("event_type", ""))
		if entry_type == "Text":
			list.add_child(_text_entry(info))
		elif entry_type == "Choice":
			list.add_child(_choice_entry(info))


func _text_entry(info: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _entry_style())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)

	var character: String = str(info.get("character", ""))
	if character != "":
		if "{" in character:
			character = Dialogic.VAR.parse_variables(character)
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		v.add_child(name_row)
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", _name_style())
		name_row.add_child(pill)
		var nl := Label.new()
		nl.text = character
		nl.add_theme_font_override("font", _ui_font)
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", info.get("character_color", UITheme.TEXT))
		pill.add_child(nl)

	var t := Label.new()
	t.text = str(info.get("text", ""))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_override("font", _ui_font)
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", UITheme.TEXT)
	v.add_child(t)
	return p


func _choice_entry(info: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _entry_style())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Label.new()
	t.text = "→ " + str(info.get("text", ""))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_override("font", _ui_font)
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", UITheme.CYAN)
	p.add_child(t)
	return p


func _card_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.97)
	s.border_color = Color(0.22, 0.56, 0.96, 0.3)
	s.set_border_width_all(2)
	s.set_corner_radius_all(20)
	s.shadow_size = 16
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.14)
	s.shadow_offset = Vector2(0, 6)
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 18
	s.content_margin_bottom = 18
	return s


func _entry_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.97, 0.985, 1.0, 0.7)
	s.border_color = Color(0.78, 0.88, 0.98, 0.6)
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _name_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.9, 0.96, 1.0, 0.9)
	s.border_color = Color(0.22, 0.56, 0.96, 0.35)
	s.set_border_width_all(1)
	s.set_corner_radius_all(999)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s


func _btn_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(9)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s
