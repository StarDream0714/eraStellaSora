extends Control

var c: GameController
var selected_gender: String = ""
var name_input: LineEdit = null
var portrait_box: Control = null
var name_section: Control = null
var _male_btn: Button = null
var _female_btn: Button = null
var _portrait_hint: Label = null

func setup(ctrl: GameController) -> void:
	c = ctrl; selected_gender = ""; _build()

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "title")
	var m := MarginContainer.new(); m.name = "Margins"; m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 44); m.add_theme_constant_override("margin_right", 44)
	m.add_theme_constant_override("margin_top", 26); m.add_theme_constant_override("margin_bottom", 24); add_child(m)
	var row := UI.hbox(m, 28); row.name = "SetupRow"
	var card := UI.panel(row, "CardPanel", false, true, Vector2(540, 0)); card.name = "CardPanel"
	var content := UI.scroll_vbox(card, 13)[1] as VBoxContainer
	content.add_child(UIIcons.make_section_header("魔王设定", "crown", UITheme.GOLD, 30))
	var pr := UI.hbox(content, 8)
	pr.add_child(UIIcons.make_pill("启程之前", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	UI.lbl(pr, "你是——", 0, UITheme.MUTED, false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gr := UI.hbox(content, 12)
	_male_btn = _gender_btn(gr, "男性", "魔王（男）", "human-male", "male")
	_female_btn = _gender_btn(gr, "女性", "魔王（女）", "human-female", "female")
	name_section = UI.vbox(content, 9); name_section.name = "NameSection"; name_section.visible = false
	UI.lbl(name_section, "人们该怎么称呼你？", 0, UITheme.GOLD, false)
	name_input = LineEdit.new(); name_input.name = "NameInput"; name_input.placeholder_text = "留空默认为「魔王」"
	name_input.custom_minimum_size = Vector2(0, 44); name_input.add_theme_font_size_override("font_size", 17)
	name_input.text_submitted.connect(func(_t: String) -> void: _submit()); name_section.add_child(name_input)
	UI.btn(name_section, "确认名称，选择搭档", _submit, "AccentButton", Vector2(0, 46))
	UI.btn(name_section, "以默认名称「魔王」开始", func() -> void:
		if c != null and selected_gender != "": c.confirm_maou_setup(selected_gender, "魔王")
	, "SecondaryButton", Vector2(0, 44))
	UI.spacer(content, false).custom_minimum_size = Vector2(0, 6)
	UI.btn(UI.hbox(content, 12), "返回标题", func() -> void:
		if c != null: c.show_title()
	, "SecondaryButton", Vector2(160, 40))

	var right := UI.panel(row, "SubPanel", true, true, Vector2.ZERO, true); right.name = "PortraitArea"
	right.add_theme_stylebox_override("panel", UI.box(UITheme.AZURE_SOFT, UITheme.BORDER, 18, 8, 8, 1, 14, Color(0.18, 0.48, 0.94, 0.16), 5))
	var host := Control.new(); host.name = "PortraitHost"; host.size_flags_horizontal = Control.SIZE_EXPAND_FILL; host.size_flags_vertical = Control.SIZE_EXPAND_FILL; host.clip_contents = true; right.add_child(host)
	portrait_box = Control.new(); portrait_box.name = "PortraitBox"; portrait_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(portrait_box)
	var hc := CenterContainer.new(); hc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hc.mouse_filter = Control.MOUSE_FILTER_IGNORE; host.add_child(hc)
	_portrait_hint = UI.lbl(hc, "点击左侧性别以预览魔王立绘", 17, UITheme.MUTED, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	_portrait_hint.name = "PortraitHint"; _portrait_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _portrait_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh(); UIMotion.enter_page(self)

func _gender_btn(parent: Node, title: String, sub: String, icon: String, gender: String) -> Button:
	var b := UI.btn(parent, "", func() -> void: selected_gender = gender; _refresh(), "SecondaryButton", Vector2(240, 92))
	b.name = "GenderMale" if gender == "male" else "GenderFemale"
	var m := MarginContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 14); m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 8); m.add_theme_constant_override("margin_bottom", 8); b.add_child(m)
	var h := UI.hbox(m, 12, BoxContainer.ALIGNMENT_CENTER); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UIIcons.make_icon(icon, 34, UITheme.CYAN))
	var v := UI.vbox(h, 2); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(v, title, 20, UITheme.TEXT, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(v, sub, 13, UITheme.MUTED, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _submit() -> void:
	if c != null and name_input != null and selected_gender != "": c.confirm_maou_setup(selected_gender, name_input.text)

func _refresh() -> void:
	if _male_btn != null: _male_btn.theme_type_variation = "PrimaryButton" if selected_gender == "male" else "SecondaryButton"
	if _female_btn != null: _female_btn.theme_type_variation = "PrimaryButton" if selected_gender == "female" else "SecondaryButton"
	if name_section != null: name_section.visible = selected_gender != ""
	if _portrait_hint != null: _portrait_hint.visible = selected_gender == ""
	if portrait_box != null:
		UI.clear(portrait_box)
		if selected_gender == "male": PortraitLoader.apply_portrait(portrait_box, "mc_male", "魔王（男）", "")
		elif selected_gender == "female": PortraitLoader.apply_portrait(portrait_box, "mc_female", "魔王（女）", "")
		if selected_gender != "": UIMotion.pulse_node(portrait_box, Color(0.92, 0.97, 1.0, 1.0))
	if selected_gender != "" and name_input != null: name_input.grab_focus()
