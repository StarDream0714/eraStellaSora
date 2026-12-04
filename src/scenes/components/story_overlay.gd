extends Control

var c: GameController
var steps: Array[Dictionary] = []
var cursor: int = 0
var banner: String = ""
var on_done: Callable
var title_text: String = ""
var completed: bool = false
var body_label: RichTextLabel
var speaker_label: Label
var progress_label: Label
var next_button: Button

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _master_name() -> String:
	var m: String = "魔王"
	if c != null:
		if c.run != null and str(c.run.master_name) != "":
			m = str(c.run.master_name)
		elif str(c.pending_master_name) != "":
			m = str(c.pending_master_name)
	return m

func _localize_master(text: String) -> String:
	var m: String = _master_name()
	if m != "" and m != "魔王":
		return text.replace("魔王", m)
	return text

func play_lines(title: String, lines: Array[String], banner_text: String = "") -> void:
	var partner_name: String = c.current_partner_name() if c != null else "菈露"
	var ctx := {"master_name": _master_name(), "partner_name": partner_name}
	steps.clear()
	for l in lines:
		var text: String = c.story.format_text(l, ctx) if c != null and c.story != null else str(l)
		text = _localize_master(text)
		steps.append({"type": "LINE", "speaker": "", "text": text, "raw": l})
	cursor = 0
	banner = banner_text
	title_text = title
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Soft luminous Stella Sora daylight veil over a faint celestial sky.
	StellaBackdrop.attach(self, "title")
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.20, 0.36, 0.46)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 40)
	m.add_theme_constant_override("margin_right", 40)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	add_child(m)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	if banner != "":
		var brow := HBoxContainer.new()
		brow.add_theme_constant_override("separation", 6)
		v.add_child(brow)
		var gold_border := Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.32)
		brow.add_child(UIIcons.make_pill(banner, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, gold_border))
		var bspacer := Control.new()
		bspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		brow.add_child(bspacer)

	var card := PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(0, 292)
	v.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	cv.add_child(top)
	top.add_child(UIIcons.make_section_header("星塔旅人 · 星光物语", "star-four-points", UITheme.GOLD, 15))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	var title_l := Label.new()
	title_l.text = _display_title()
	title_l.add_theme_font_size_override("font_size", 13)
	title_l.add_theme_color_override("font_color", UITheme.MUTED)
	title_l.size_flags_horizontal = Control.SIZE_SHRINK_END
	top.add_child(title_l)
	progress_label = Label.new()
	progress_label.text = ""
	progress_label.add_theme_font_size_override("font_size", 12)
	progress_label.add_theme_color_override("font_color", UITheme.CYAN)
	top.add_child(progress_label)

	var speaker_pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.AZURE_SOFT
	sb.border_color = Color(UITheme.GOLD.r, UITheme.GOLD.g, UITheme.GOLD.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	speaker_pill.add_theme_stylebox_override("panel", sb)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	speaker_pill.add_child(sh)
	sh.add_child(UIIcons.make_icon("account", 15, UITheme.GOLD))
	speaker_label = Label.new()
	speaker_label.text = "旁白"
	speaker_label.add_theme_font_size_override("font_size", 14)
	speaker_label.add_theme_color_override("font_color", UITheme.GOLD)
	sh.add_child(speaker_label)
	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 6)
	cv.add_child(speaker_row)
	speaker_row.add_child(speaker_pill)
	var speaker_spacer := Control.new()
	speaker_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_row.add_child(speaker_spacer)

	body_label = RichTextLabel.new()
	body_label.name = "Body"
	body_label.bbcode_enabled = true
	body_label.add_theme_color_override("default_color", UITheme.TEXT)
	body_label.add_theme_font_size_override("normal_font_size", 18)
	body_label.add_theme_font_size_override("bold_font_size", 18)
	body_label.add_theme_font_size_override("italics_font_size", 18)
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.custom_minimum_size = Vector2(0, 140)
	body_label.scroll_following = true
	body_label.fit_content = false
	body_label.mouse_filter = Control.MOUSE_FILTER_STOP
	body_label.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			advance())
	cv.add_child(body_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	cv.add_child(row)
	next_button = Button.new()
	next_button.text = "下一句"
	next_button.custom_minimum_size = Vector2(140, 40)
	next_button.theme_type_variation = "AccentButton"
	next_button.pressed.connect(func() -> void: advance())
	row.add_child(next_button)
	var skip := Button.new()
	skip.text = "跳过"
	skip.custom_minimum_size = Vector2(120, 40)
	skip.theme_type_variation = "SecondaryButton"
	skip.set_meta("sfx_key", "cancel")
	skip.pressed.connect(func() -> void: skip_all())
	row.add_child(skip)

	_refresh()
	UIMotion.pop_modal(card)
	UISfx.play("open")

func _display_title() -> String:
	if title_text == "" or title_text.contains("SCENE") or title_text.contains("GENERIC"):
		return "星塔物语"
	return title_text

func _refresh() -> void:
	if body_label == null:
		return
	if cursor >= 0 and cursor < steps.size():
		var step: Dictionary = steps[cursor]
		body_label.text = str(step.get("text", ""))
		var speaker := str(step.get("speaker", ""))
		if speaker == "":
			speaker = _fallback_speaker()
		if speaker_label != null:
			speaker_label.text = speaker
		if progress_label != null:
			progress_label.text = "%d / %d" % [cursor + 1, steps.size()]
		if next_button != null:
			next_button.text = "下一句"
	else:
		body_label.text = ""
		if progress_label != null:
			progress_label.text = ""

func _fallback_speaker() -> String:
	if title_text == "" or title_text.contains("SCENE") or title_text.contains("GENERIC"):
		return "旁白"
	return title_text

func advance() -> void:
	cursor += 1
	if cursor >= steps.size():
		_finish()
		return
	_refresh()

func skip_all() -> void:
	_finish()

func _finish() -> void:
	visible = false
	completed = true
	if on_done.is_valid():
		on_done.call()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		advance()
		get_viewport().set_input_as_handled()
