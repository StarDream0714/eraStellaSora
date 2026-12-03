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

	var bg: ColorRect = ColorRect.new()
	bg.name = "Background"
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "Margins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 48)
	margins.add_theme_constant_override("margin_right", 48)
	margins.add_theme_constant_override("margin_top", 32)
	margins.add_theme_constant_override("margin_bottom", 28)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "SetupRow"
	row.add_theme_constant_override("separation", 32)
	margins.add_child(row)

	var card: PanelContainer = PanelContainer.new()
	card.name = "CardPanel"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(540, 0)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(card)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	card.add_child(content)

	var title: Label = Label.new()
	title.text = "魔王设定"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	content.add_child(title)

	var prompt: Label = Label.new()
	prompt.text = "你是——"
	prompt.add_theme_color_override("font_color", UITheme.MUTED)
	content.add_child(prompt)

	var gender_row: HBoxContainer = HBoxContainer.new()
	gender_row.add_theme_constant_override("separation", 12)
	content.add_child(gender_row)

	_male_button = Button.new()
	_male_button.text = "男性"
	_male_button.custom_minimum_size = Vector2(220, 48)
	_male_button.theme_type_variation = "SecondaryButton"
	_male_button.pressed.connect(_on_gender_selected.bind("male"))
	gender_row.add_child(_male_button)

	_female_button = Button.new()
	_female_button.text = "女性"
	_female_button.custom_minimum_size = Vector2(220, 48)
	_female_button.theme_type_variation = "SecondaryButton"
	_female_button.pressed.connect(_on_gender_selected.bind("female"))
	gender_row.add_child(_female_button)

	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.name = "NameSection"
	name_box.add_theme_constant_override("separation", 10)
	name_box.visible = false
	content.add_child(name_box)
	name_section = name_box

	var name_prompt: Label = Label.new()
	name_prompt.text = "人们该怎么称呼你？"
	name_prompt.add_theme_color_override("font_color", UITheme.GOLD)
	name_box.add_child(name_prompt)

	name_input = LineEdit.new()
	name_input.name = "NameInput"
	name_input.placeholder_text = "输入名字（留空则默认为「魔王」）"
	name_input.custom_minimum_size = Vector2(0, 42)
	name_input.text_submitted.connect(_on_name_submitted)
	name_box.add_child(name_input)

	var confirm: Button = Button.new()
	confirm.text = "确认名称，选择搭档"
	confirm.theme_type_variation = "PrimaryButton"
	confirm.custom_minimum_size = Vector2(0, 46)
	confirm.pressed.connect(_on_confirm_pressed)
	name_box.add_child(confirm)

	var default_name: Button = Button.new()
	default_name.text = "以默认名称「魔王」开始"
	default_name.theme_type_variation = "SecondaryButton"
	default_name.custom_minimum_size = Vector2(0, 44)
	default_name.pressed.connect(_on_default_name_pressed)
	name_box.add_child(default_name)

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	content.add_child(bottom)

	var back: Button = Button.new()
	back.text = "返回标题"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(160, 40)
	back.pressed.connect(_on_back_pressed)
	bottom.add_child(back)

	var right: Control = Control.new()
	right.name = "PortraitArea"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	row.add_child(right)

	portrait_box = Control.new()
	portrait_box.name = "PortraitBox"
	portrait_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(portrait_box)

	var hint_center: CenterContainer = CenterContainer.new()
	hint_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(hint_center)

	_portrait_hint = Label.new()
	_portrait_hint.name = "PortraitHint"
	_portrait_hint.text = "点击左侧性别以预览魔王立绘"
	_portrait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_hint.add_theme_color_override("font_color", UITheme.MUTED)
	_portrait_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_center.add_child(_portrait_hint)

	_refresh_gender_ui()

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

	if selected_gender != "" and name_input != null:
		name_input.grab_focus()

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
