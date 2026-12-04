class_name GambitDragButton
extends Button

## A full-width tactical-rule row that can be picked up and dropped onto
## another row to reorder the gambit list.

var rule_index: int = 0
var on_reorder: Callable
var _drop_hover: bool = false

func _ready() -> void:
	mouse_exited.connect(_clear_drop_hover)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := PanelContainer.new()
	preview.theme_type_variation = "CardPanelSelected"
	preview.custom_minimum_size = Vector2(mini(540, int(size.x)), 44)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.modulate = Color(1.0, 1.0, 1.0, 0.97)
	var label := Label.new()
	label.text = "⋮⋮  " + text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", UITheme.GOLD)
	preview.add_child(label)
	set_drag_preview(preview)
	return {"type": "gambit_rule", "index": rule_index}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	var valid := data is Dictionary \
		and str(data.get("type", "")) == "gambit_rule" \
		and int(data.get("index", -1)) != rule_index
	if valid:
		_apply_drop_hover()
	else:
		_clear_drop_hover()
	return valid

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	_clear_drop_hover()
	if data is Dictionary and on_reorder.is_valid():
		on_reorder.call(int(data.get("index", -1)), rule_index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_clear_drop_hover()

func _apply_drop_hover() -> void:
	if _drop_hover:
		return
	_drop_hover = true
	modulate = Color(1.06, 1.02, 1.10, 1.0)
	add_theme_color_override("font_color", UITheme.CYAN)
	add_theme_stylebox_override("normal", _hover_style())

func _clear_drop_hover() -> void:
	if not _drop_hover:
		return
	_drop_hover = false
	modulate = Color.WHITE
	remove_theme_color_override("font_color")
	remove_theme_stylebox_override("normal")

func _hover_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#EAF2FF")
	s.border_color = UITheme.CYAN
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s
