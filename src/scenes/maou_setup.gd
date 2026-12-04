extends Control

var c: GameController
var selected_gender: String = ""
var name_input: LineEdit = null
var portrait_box: Control = null
var name_section: Control = null

var _male_button: Button = null
var _female_button: Button = null
var _portrait_hint: Label = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	selected_gender = ""
	_build()

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	StellaBackdrop.attach(self, "title")

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "Margins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 44)
	margins.add_theme_constant_override("margin_right", 44)
	margins.add_theme_constant_override("margin_top", 26)
	margins.add_theme_constant_override("margin_bottom", 24)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "SetupRow"
	row.add_theme_constant_override("separation", 28)
	margins.add_child(row)

	var card: PanelContainer = PanelContainer.new()
	card.name = "CardPanel"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(540, 0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(card)

	var card_scroll: ScrollContainer = ScrollContainer.new()
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(card_scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 13)
	card_scroll.add_child(content)

	content.add_child(UIIcons.make_section_header("魔王设定", "crown", UITheme.GOLD, 30))

	var prompt_row: HBoxContainer = HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 8)
	content.add_child(prompt_row)
	prompt_row.add_child(UIIcons.make_pill("启程之前", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	var prompt: Label = Label.new()
	prompt.text = "你是——"
	prompt.add_theme_color_override("font_color", UITheme.MUTED)
	prompt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prompt_row.add_child(prompt)

	var gender_row: HBoxContainer = HBoxContainer.new()
	gender_row.add_theme_constant_override("separation", 12)
	content.add_child(gender_row)

	_male_button = _make_gender_button("男性", "魔王（男）", "human-male", "male")
	gender_row.add_child(_male_button)

	_female_button = _make_gender_button("女性", "魔王（女）", "human-female", "female")
	gender_row.add_child(_female_button)

	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.name = "NameSection"
	name_box.add_theme_constant_override("separation", 9)
	name_box.visible = false
	content.add_child(name_box)
	name_section = name_box

	var name_prompt: Label = Label.new()
	name_prompt.text = "人们该怎么称呼你？"
	name_prompt.add_theme_color_override("font_color", UITheme.GOLD)
	name_box.add_child(name_prompt)

	name_input = LineEdit.new()
	name_input.name = "NameInput"
	name_input.placeholder_text = "留空默认为「魔王」"
	name_input.custom_minimum_size = Vector2(0, 44)
	name_input.add_theme_font_size_override("font_size", 17)
	name_input.text_submitted.connect(_on_name_submitted)
	name_box.add_child(name_input)

	var confirm: Button = Button.new()
	confirm.text = "确认名称，选择搭档"
	confirm.theme_type_variation = "AccentButton"
	confirm.custom_minimum_size = Vector2(0, 46)
	confirm.pressed.connect(_on_confirm_pressed)
	name_box.add_child(confirm)

	var default_name: Button = Button.new()
	default_name.text = "以默认名称「魔王」开始"
	default_name.theme_type_variation = "SecondaryButton"
	default_name.custom_minimum_size = Vector2(0, 44)
	default_name.pressed.connect(_on_default_name_pressed)
	name_box.add_child(default_name)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size = Vector2(0, 6)
	content.add_child(spacer)

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	content.add_child(bottom)

	var back: Button = Button.new()
	back.text = "返回标题"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(160, 40)
	back.pressed.connect(_on_back_pressed)
	bottom.add_child(back)

	# Right luminous portrait showcase.
	var right: PanelContainer = PanelContainer.new()
	right.name = "PortraitArea"
	right.theme_type_variation = "SubPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	right.add_theme_stylebox_override("panel", _showcase_style())
	row.add_child(right)

	var host: Control = Control.new()
	host.name = "PortraitHost"
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.clip_contents = true
	right.add_child(host)

	portrait_box = Control.new()
	portrait_box.name = "PortraitBox"
	portrait_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(portrait_box)

	var hint_center: CenterContainer = CenterContainer.new()
	hint_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hint_center)

	_portrait_hint = Label.new()
	_portrait_hint.name = "PortraitHint"
	_portrait_hint.text = "点击左侧性别以预览魔王立绘"
	_portrait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_hint.add_theme_color_override("font_color", UITheme.MUTED)
	_portrait_hint.add_theme_font_size_override("font_size", 17)
	_portrait_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_center.add_child(_portrait_hint)

	var badge_center: CenterContainer = CenterContainer.new()
	badge_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	badge_center.offset_top = -58
	badge_center.offset_bottom = -16
	badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(badge_center)
	badge_center.add_child(UIIcons.make_pill("星塔的魔王 · 启程", "sparkles", UITheme.AZURE_SOFT, UITheme.CYAN))

	_refresh_gender_ui()
	UIMotion.enter_page(self)

func _make_gender_button(title: String, subtitle: String, icon_name: String, gender: String) -> Button:
	var b: Button = Button.new()
	b.name = "GenderMale" if gender == "male" else "GenderFemale"
	b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(240, 92)
	b.pressed.connect(_on_gender_selected.bind(gender))

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(margin)

	var h: HBoxContainer = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	h.add_child(UIIcons.make_icon(icon_name, 34, UITheme.CYAN))

	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var t: Label = Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", UITheme.TEXT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s: Label = Label.new()
	s.text = subtitle
	s.add_theme_font_size_override("font_size", 13)
	s.add_theme_color_override("font_color", UITheme.MUTED)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	return b

func _showcase_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = UITheme.AZURE_SOFT
	s.border_color = UITheme.BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	s.shadow_size = 14
	s.shadow_color = Color(0.18, 0.48, 0.94, 0.16)
	s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _on_gender_selected(gender: String) -> void:
	selected_gender = gender
	_refresh_gender_ui()

func _on_name_submitted(_submitted_text: String) -> void:
	_submit_name()

func _on_confirm_pressed() -> void:
	_submit_name()

func _submit_name() -> void:
	if c == null or name_input == null or selected_gender == "":
		return
	c.confirm_maou_setup(selected_gender, name_input.text)

func _on_default_name_pressed() -> void:
	if c == null or selected_gender == "":
		return
	c.confirm_maou_setup(selected_gender, "魔王")

func _on_back_pressed() -> void:
	if c != null:
		c.show_title()

func _refresh_gender_ui() -> void:
	if _male_button != null:
		_male_button.theme_type_variation = "PrimaryButton" if selected_gender == "male" else "SecondaryButton"
	if _female_button != null:
		_female_button.theme_type_variation = "PrimaryButton" if selected_gender == "female" else "SecondaryButton"
	if name_section != null:
		name_section.visible = selected_gender != ""
	if _portrait_hint != null:
		_portrait_hint.visible = selected_gender == ""

	if portrait_box != null:
		_clear_children(portrait_box)
		if selected_gender == "male":
			PortraitLoader.apply_portrait(portrait_box, "mc_male", "魔王（男）", "")
		elif selected_gender == "female":
			PortraitLoader.apply_portrait(portrait_box, "mc_female", "魔王（女）", "")
		if selected_gender != "":
			UIMotion.pulse_node(portrait_box, Color(0.92, 0.97, 1.0, 1.0))

	if selected_gender != "" and name_input != null:
		name_input.grab_focus()

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
