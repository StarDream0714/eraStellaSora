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
	c = ctrl; _size = modal_size; _scrollable = scrollable
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP
	var mask := ColorRect.new(); mask.color = Color(0.09, 0.18, 0.34, 0.44)
	mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mask.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(mask)
	mask.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: close()
	)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(cc)
	card = UI.panel(cc, "CardPanel", false, false, _size, true)
	var v := UI.vbox(card, 10); var hdr := UI.hbox(v, 8)
	hdr.add_child(UIIcons.make_icon("star-four-points", 22, UITheme.GOLD_BRIGHT))
	title_label = UI.lbl(hdr, title, 22, UITheme.GOLD, false, true)
	close_button = UI.btn(hdr, "× 关闭", close, "SecondaryButton", Vector2(92, 38)); close_button.set_meta("sfx_key", "cancel")
	UI.sep(v); UIMotion.pop_modal(card); UISfx.play("open")
	body = (UI.scroll_vbox(v, 6)[1] as VBoxContainer) if _scrollable else UI.vbox(v, 6, true, true)
	footer = UI.hbox(v, 10, BoxContainer.ALIGNMENT_CENTER)

func add_footer_button(text: String, cb: Callable) -> Button:
	return UI.btn(footer, text, cb, "", Vector2(140, 40))

func close() -> void: closed.emit(); queue_free()

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"): close(); get_viewport().set_input_as_handled()
