extends Control

var bar: ProgressBar
var label: Label
var title_label: Label
var value_label: Label
var _title: String = ""
var _inline: bool = false
var _compact: bool = false
var _layout_inline: bool = false
var _layout_compact: bool = false
var _built: bool = false
var _show_max: bool = true

func _ready() -> void:
	_ensure_layout(_inline, _compact)

func _clear_layout() -> void:
	for x in get_children():
		remove_child(x)
		x.queue_free()
	bar = null
	label = null
	title_label = null
	value_label = null
	_built = false

func _ensure_layout(inline: bool, compact: bool) -> void:
	if _built and _layout_inline == inline and _layout_compact == compact:
		return
	_clear_layout()
	_layout_inline = inline
	_layout_compact = compact
	_built = true
	if inline:
		# Compact overlay mode: crisp text on bar (TowerHUD top bar).
		custom_minimum_size = Vector2(166, 24)
		bar = ProgressBar.new()
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar.show_percentage = false
		add_child(bar)
		label = Label.new()
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color("#FFFFFF"))
		label.add_theme_color_override("font_outline_color", Color("#143326"))
		label.add_theme_constant_override("outline_size", 3)
		add_child(label)
	else:
		# Separated mode: title/value on top, sleek rounded bar underneath.
		# Compact variant keeps the same hierarchy but trims vertical rhythm.
		custom_minimum_size = Vector2(0, 26) if compact else Vector2(0, 36)
		var root := VBoxContainer.new()
		root.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_theme_constant_override("separation", 2 if compact else 3)
		add_child(root)
		var top := HBoxContainer.new()
		top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_theme_constant_override("separation", 6)
		root.add_child(top)
		title_label = Label.new()
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", 12 if compact else 13)
		title_label.add_theme_color_override("font_color", UITheme.MUTED)
		top.add_child(title_label)
		value_label = Label.new()
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value_label.add_theme_font_size_override("font_size", 12 if compact else 13)
		value_label.add_theme_color_override("font_color", UITheme.TEXT)
		top.add_child(value_label)
		bar = ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10) if compact else Vector2(0, 14)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		root.add_child(bar)
		label = value_label

func setup(title: String, value: int, maximum: int, variation: String = "HpBar", inline_overlay: bool = false, animate: bool = false, show_max: bool = true, compact: bool = false) -> void:
	_title = title
	_inline = inline_overlay
	_compact = compact
	_show_max = show_max
	_ensure_layout(_inline, _compact)
	if title_label != null:
		title_label.text = title
	bar.theme_type_variation = variation
	bar.max_value = maxi(1, maximum)
	var target_v := float(clampi(value, 0, maxi(0, maximum)))
	if animate:
		UIMotion.animate_bar(bar, target_v)
	else:
		bar.value = target_v
	_refresh_label(value, maximum)

func set_values(value: int, maximum: int) -> void:
	_ensure_layout(_inline, _compact)
	bar.max_value = maxi(1, maximum)
	bar.value = clampi(value, 0, maxi(0, maximum))
	_refresh_label(value, maximum)

func _refresh_label(value: int, maximum: int) -> void:
	if label == null:
		return
	if _inline:
		label.text = "%s %d/%d" % [_title, value, maximum] if _show_max else "%s %d" % [_title, value]
	else:
		label.text = "%d/%d" % [value, maximum] if _show_max else "%d" % value
