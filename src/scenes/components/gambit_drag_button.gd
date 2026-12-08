class_name GambitDragButton
extends Button

var rule_index: int = 0
var on_reorder: Callable
var _drop_hover: bool = false

func _ready() -> void: mouse_exited.connect(_clear_drop_hover)

func _get_drag_data(_pos: Vector2) -> Variant:
	var pv := UI.panel(null, "CardPanelSelected", false, false, Vector2(mini(540, int(size.x)), 44))
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE; pv.modulate = Color(1.0, 1.0, 1.0, 0.97)
	UI.ellipsis_lbl(pv, "⋮⋮  " + text, 15, UITheme.GOLD).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	set_drag_preview(pv)
	return {"type": "gambit_rule", "index": rule_index}

func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	var ok := data is Dictionary and str(data.get("type", "")) == "gambit_rule" and int(data.get("index", -1)) != rule_index
	if ok:
		if not _drop_hover:
			_drop_hover = true; modulate = Color(1.06, 1.02, 1.10, 1.0)
			add_theme_color_override("font_color", UITheme.CYAN)
			add_theme_stylebox_override("normal", UI.box(Color("#EAF2FF"), UITheme.CYAN, 10, 14, 10, 2))
	else: _clear_drop_hover()
	return ok

func _drop_data(_pos: Vector2, data: Variant) -> void:
	_clear_drop_hover()
	if data is Dictionary and on_reorder.is_valid(): on_reorder.call(int(data.get("index", -1)), rule_index)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END: _clear_drop_hover()

func _clear_drop_hover() -> void:
	if not _drop_hover: return
	_drop_hover = false; modulate = Color.WHITE
	remove_theme_color_override("font_color"); remove_theme_stylebox_override("normal")
