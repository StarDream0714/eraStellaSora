class_name ModalFrame
extends Control

signal closed

var c: GameController
var body: VBoxContainer
var footer: HBoxContainer
var card: PanelContainer
var title_label: Label
var close_button: Button
var _size: Vector2 = Vector2(760, 520)
var _scrollable: bool = true

func setup(ctrl: GameController, title: String, modal_size: Vector2 = Vector2(760, 520), scrollable: bool = true) -> void:
	c = ctrl
	_size = modal_size
	_scrollable = scrollable
	_build(title)

func _build(title: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var mask := ColorRect.new()
	mask.color = Color(0.09, 0.18, 0.34, 0.44)
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(mask)
	mask.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			close())
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	card = PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = _size
	card.clip_contents = true
	center.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	v.add_child(header)
	header.add_child(UIIcons.make_icon("star-four-points", 22, UITheme.GOLD_BRIGHT))
	title_label = Label.new()
	title_label.text = title
	title_label.add_theme_font_size_override("font_size", 22)
	title_label.add_theme_color_override("font_color", UITheme.GOLD)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	close_button = Button.new()
	close_button.text = "× 关闭"
	close_button.custom_minimum_size = Vector2(92, 38)
	close_button.theme_type_variation = "SecondaryButton"
	close_button.set_meta("sfx_key", "cancel")
	close_button.pressed.connect(close)
	header.add_child(close_button)
	var sep := ColorRect.new()
	sep.color = Color("#D6E5F4")
	sep.custom_minimum_size = Vector2(0, 1)
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(sep)
	UIMotion.pop_modal(card)
	UISfx.play("open")
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	if _scrollable:
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(scroll)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(body)
	else:
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(body)
	footer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 10)
	v.add_child(footer)

func add_footer_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(140, 40)
	b.pressed.connect(cb)
	footer.add_child(b)
	return b

func close() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
