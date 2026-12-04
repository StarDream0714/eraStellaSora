extends Control

const SKILL_ORDER: Array[int] = [0, 1, 2, 3]
const MODAL_FRAME_SCENE_PATH: String = "res://src/scenes/components/modal_frame.tscn"

var c: GameController
var selected_partner: String = "laru"
var details_content: VBoxContainer = null
var portrait_art: Control = null
var english_pill_host: HBoxContainer = null
var footer_info: HBoxContainer = null
var switch_buttons: Dictionary = {}
var cta_button: Button = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	var ids := _partner_ids()
	selected_partner = c.pending_partner_id if c != null and ids.has(c.pending_partner_id) else (ids[0] if not ids.is_empty() else "laru")
	_build_shell()
	_refresh_switch_styles()
	_refresh_portrait()
	_populate_details()
	if c != null:
		var p: Dictionary = c.data.partner_by_id(selected_partner)
		c.play_bgm(str(p.get("bgm", "partner_laru")))
	UIMotion.enter_page(self)

## 全屏 Shader 背景只在首次创建；切换搭档时仅刷新内容区域，杜绝闪屏。
func _ensure_backdrop() -> void:
	if get_node_or_null("StellaBackdrop") != null:
		return
	StellaBackdrop.attach(self, "title")

func _build_shell() -> void:
	_ensure_backdrop()
	var margins: MarginContainer = MarginContainer.new()
	margins.name = "PartnerMargins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 24)
	margins.add_theme_constant_override("margin_right", 24)
	margins.add_theme_constant_override("margin_top", 10)
	margins.add_theme_constant_override("margin_bottom", 10)
	add_child(margins)

	var v: VBoxContainer = VBoxContainer.new()
	v.name = "PartnerRoot"
	v.add_theme_constant_override("separation", 6)
	margins.add_child(v)

	v.add_child(_build_header())

	var strip: HBoxContainer = HBoxContainer.new()
	strip.name = "PartnerSwitchStrip"
	strip.add_theme_constant_override("separation", 8)
	v.add_child(strip)
	for raw in c.data.partners():
		var p: Dictionary = raw as Dictionary
		var pid := str(p.get("id", "laru"))
		var btn := _make_switch_card(p)
		strip.add_child(btn)
		switch_buttons[pid] = btn

	var middle: HBoxContainer = HBoxContainer.new()
	middle.name = "PartnerMain"
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 18)
	v.add_child(middle)
	middle.add_child(_build_portrait_card())
	middle.add_child(_build_details_card())

	v.add_child(_build_bottom_bar())

func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.name = "PartnerHeader"
	header.add_theme_constant_override("separation", 12)
	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	header.add_child(title_box)
	title_box.add_child(UIIcons.make_section_header("选择星塔搭档", "account-group", UITheme.GOLD, 26))
	return header

func _make_switch_card(p: Dictionary) -> Button:
	var pid := str(p.get("id", "laru"))
	var accent := _accent(p)
	var btn: Button = Button.new()
	btn.name = "PartnerSwitch_%s" % pid
	btn.text = ""
	btn.custom_minimum_size = Vector2(0, 64)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.clip_contents = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _switch_style(false, accent, false))
	btn.add_theme_stylebox_override("hover", _switch_style(false, accent, true))
	btn.add_theme_stylebox_override("pressed", _switch_style(false, accent, false))
	btn.add_theme_stylebox_override("focus", _switch_style(false, accent, true))

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)

	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	h.add_child(_make_avatar(pid, accent, 40))

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(info)
	var name_label := _make_label(str(p.get("name", "")), UITheme.TEXT, 16)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(name_label)
	var elem_pill := UIIcons.make_element_pill(ElementSystem.normalize(str(p.get("element", ""))), true)
	# 卡片本身是 Button：徽章用 PASS 既显示原生悬浮详情，又不吞掉点选事件。
	elem_pill.mouse_filter = Control.MOUSE_FILTER_PASS
	info.add_child(elem_pill)

	btn.pressed.connect(func() -> void: _select_partner(pid))
	return btn

func _make_avatar(pid: String, accent: Color, px: int) -> PanelContainer:
	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0).lerp(accent, 0.10)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	frame.add_theme_stylebox_override("panel", sb)
	var tr: TextureRect = TextureRect.new()
	tr.texture = UIIcons.partner_avatar_texture(pid)
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)
	return frame

func _build_portrait_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "PortraitPedestal"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(340, 0)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	english_pill_host = HBoxContainer.new()
	english_pill_host.name = "EnglishTagHost"
	english_pill_host.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(english_pill_host)

	var pedestal: PanelContainer = PanelContainer.new()
	pedestal.name = "RadiantPedestal"
	pedestal.theme_type_variation = "SubPanel"
	pedestal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pedestal.clip_contents = true
	pedestal.add_theme_stylebox_override("panel", _pedestal_style())
	v.add_child(pedestal)

	portrait_art = Control.new()
	portrait_art.name = "PartnerPortrait"
	portrait_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_art.clip_contents = true
	portrait_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pedestal.add_child(portrait_art)

	footer_info = HBoxContainer.new()
	footer_info.name = "PortraitFooter"
	footer_info.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_info.add_theme_constant_override("separation", 6)
	v.add_child(footer_info)
	return card

func _build_details_card() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "DetailsPanel"
	card.theme_type_variation = "CardPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	details_content = VBoxContainer.new()
	details_content.name = "DetailsContent"
	details_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_content.add_theme_constant_override("separation", 4)
	card.add_child(details_content)
	return card

func _build_bottom_bar() -> Control:
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.name = "PartnerBottomBar"
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)

	var back: Button = Button.new()
	back.text = "返回白色房间" if c != null and c.departing else "返回魔王设定"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(180, 40)
	back.pressed.connect(_on_back_pressed)
	bottom.add_child(back)

	var potentials: Button = Button.new()
	potentials.text = "查看潜能"
	potentials.theme_type_variation = "SecondaryButton"
	potentials.custom_minimum_size = Vector2(140, 40)
	potentials.pressed.connect(_on_view_potentials_pressed)
	bottom.add_child(potentials)

	cta_button = Button.new()
	cta_button.theme_type_variation = "AccentButton"
	cta_button.custom_minimum_size = Vector2(300, 40)
	cta_button.pressed.connect(_on_confirm_pressed)
	bottom.add_child(cta_button)
	_update_cta()
	return bottom

func _select_partner(pid: String) -> void:
	if c == null:
		return
	var valid := false
	for raw in c.data.partners():
		if str((raw as Dictionary).get("id", "")) == pid:
			valid = true
			break
	if not valid:
		return
	selected_partner = pid
	var p: Dictionary = c.data.partner_by_id(pid)
	c.play_bgm(str(p.get("bgm", "partner_laru")))
	_refresh_switch_styles()
	_refresh_portrait()
	_populate_details()

func _refresh_switch_styles() -> void:
	if c == null:
		return
	for raw in c.data.partners():
		var p: Dictionary = raw as Dictionary
		var pid := str(p.get("id", ""))
		var accent := _accent(p)
		var btn := switch_buttons.get(pid) as Button
		if btn == null:
			continue
		var chosen := pid == selected_partner
		btn.add_theme_stylebox_override("normal", _switch_style(chosen, accent, false))
		btn.add_theme_stylebox_override("hover", _switch_style(chosen, accent, true))
		btn.add_theme_stylebox_override("pressed", _switch_style(chosen, accent, false))
		btn.add_theme_stylebox_override("focus", _switch_style(chosen, accent, true))

func _refresh_portrait() -> void:
	if c == null or portrait_art == null:
		return
	var p: Dictionary = c.data.partner_by_id(selected_partner)
	var accent := _accent(p)
	var pname := str(p.get("name", ""))
	PortraitLoader.apply_portrait(portrait_art, selected_partner, pname, "星塔搭档")

	if english_pill_host != null:
		_clear_children(english_pill_host)
		english_pill_host.add_child(UIIcons.make_pill(str(p.get("english_tag", "")), "star-four-points", _soft_tint(accent, 0.12), accent, Color(accent.r, accent.g, accent.b, 0.35)))

	if footer_info != null:
		_clear_children(footer_info)
		footer_info.add_child(UIIcons.make_element_pill(ElementSystem.normalize(str(p.get("element", ""))), true))

func _populate_details() -> void:
	if details_content == null or c == null:
		return
	_clear_children(details_content)
	var p: Dictionary = c.data.partner_by_id(selected_partner)
	var accent := _accent(p)
	var pname := str(p.get("name", ""))

	var header: HBoxContainer = HBoxContainer.new()
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 10)
	details_content.add_child(header)
	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 0)
	header.add_child(name_box)
	var name_label := _make_label(pname, accent, 26)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_child(name_label)
	var element := ElementSystem.normalize(str(p.get("element", "")))
	header.add_child(UIIcons.make_element_pill(element, true))
	header.add_child(UIIcons.make_pill("武器 · %s" % str(p.get("weapon", "")), "sword", UITheme.GOLD_SOFT, UITheme.GOLD))

	# 属性协同卡片：醒目但紧凑的属性徽章 + 破韧共鸣 / 魔王指令协同 两行说明（悬停整块看详情）。
	var elem_spec := ElementSystem.spec(element)
	var elem_bg: Color = elem_spec["bg"]
	var elem_border: Color = elem_spec["border"]
	var elem_fg: Color = elem_spec["fg"]
	var elem_card := PanelContainer.new()
	elem_card.name = "ElementSynergyCard"
	elem_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elem_card.mouse_filter = Control.MOUSE_FILTER_STOP
	elem_card.tooltip_text = ElementSystem.build_element_tooltip(element)
	elem_card.add_theme_stylebox_override("panel", _soft_panel_style(elem_bg, elem_border, 8))
	details_content.add_child(elem_card)
	var ecrow := HBoxContainer.new()
	ecrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecrow.add_theme_constant_override("separation", 10)
	elem_card.add_child(ecrow)
	ecrow.add_child(UIIcons.make_element_pill(element, false))
	var ecol := VBoxContainer.new()
	ecol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ecol.add_theme_constant_override("separation", 2)
	ecrow.add_child(ecol)
	var el1 := _make_label("破韧共鸣 · %s —— %s" % [str(elem_spec["break_name"]), str(elem_spec["break_short"])], elem_fg, 13)
	el1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecol.add_child(el1)
	var el2 := _make_label("魔王指令协同 —— %s" % str(elem_spec["cmd_short"]), elem_fg, 12)
	el2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecol.add_child(el2)

	var archetype_row: HBoxContainer = HBoxContainer.new()
	archetype_row.add_theme_constant_override("separation", 6)
	details_content.add_child(archetype_row)
	for raw in (p.get("archetypes", []) as Array):
		var a: Dictionary = raw as Dictionary
		archetype_row.add_child(UIIcons.make_pill(
			str(a.get("name", "")),
			str(a.get("icon", "star-four-points")),
			Color(str(a.get("bg", "#E5F1FF"))),
			Color(str(a.get("fg", "#1E6CE0"))),
			Color(str(a.get("border", "#1E6CE04D"))),
			str(a.get("tooltip", ""))
		))

	var intro_panel: PanelContainer = PanelContainer.new()
	intro_panel.add_theme_stylebox_override("panel", _soft_panel_style(_soft_tint(accent, 0.05), Color(accent.r, accent.g, accent.b, 0.18), 8))
	details_content.add_child(intro_panel)
	var intro_v: VBoxContainer = VBoxContainer.new()
	intro_v.add_theme_constant_override("separation", 2)
	intro_panel.add_child(intro_v)
	intro_v.add_child(_make_label(_fill_tokens(str(p.get("intro", "")), p), UITheme.TEXT, 13))
	intro_v.add_child(_make_label(_fill_tokens(str(p.get("quote", "")), p), accent, 13))

	var mechanic: Dictionary = p.get("mechanic", {}) as Dictionary
	if not mechanic.is_empty():
		var mpanel: PanelContainer = PanelContainer.new()
		mpanel.add_theme_stylebox_override("panel", _soft_panel_style(UITheme.SUB, UITheme.BORDER, 8))
		details_content.add_child(mpanel)
		var mv: VBoxContainer = VBoxContainer.new()
		mv.add_theme_constant_override("separation", 2)
		mpanel.add_child(mv)
		var mhead: HBoxContainer = HBoxContainer.new()
		mhead.add_theme_constant_override("separation", 6)
		mv.add_child(mhead)
		mhead.add_child(UIIcons.make_icon("auto-fix", 16, accent))
		var mtitle := _make_label("核心机制 · %s" % str(mechanic.get("field_name", "")), accent, 15)
		mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mhead.add_child(mtitle)
		mhead.add_child(UIIcons.make_pill("%s上限 %d" % [str(mechanic.get("stack_name", "层数")), int(mechanic.get("stack_max", 5))], "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
		mv.add_child(_make_label(_clean_text(str(mechanic.get("summary", ""))), UITheme.TEXT, 13))

	details_content.add_child(UIIcons.make_section_header("基础面板", "shield", UITheme.GOLD, 16))
	var stats: Dictionary = c.data.partner_stats(selected_partner)
	var max_hp := int(stats.get("max_hp", stats.get("hp", 1)))
	var stat_defs: Array[Dictionary] = [
		{"label": "HP", "value": "%d/%d" % [int(stats.get("hp", max_hp)), max_hp], "icon": "heart", "color": UITheme.GREEN},
		{"label": "攻击", "value": str(int(stats.get("atk", 0))), "icon": "sword-cross", "color": UITheme.RED},
		{"label": "防御", "value": str(int(stats.get("def", 0))), "icon": "shield", "color": UITheme.CYAN},
		{"label": "速度", "value": str(int(stats.get("spd", 0))), "icon": "flash", "color": UITheme.GOLD},
		{"label": "暴击", "value": "%d％" % int(stats.get("crit", 0)), "icon": "star-four-points", "color": UITheme.GOLD},
		{"label": "暴伤", "value": "%d％" % int(stats.get("critdmg", 0)), "icon": "auto-fix", "color": UITheme.RED},
		{"label": "能量", "value": str(int(stats.get("en_max", 0))), "icon": "creation", "color": UITheme.CYAN},
	]
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	details_content.add_child(grid)
	for def in stat_defs:
		grid.add_child(_make_stat_badge(str(def.get("label", "")), str(def.get("value", "")), str(def.get("icon", "")), Color(def.get("color", UITheme.CYAN))))

	details_content.add_child(UIIcons.make_section_header("默认技能（点击查看具体数值）", "flash", UITheme.GOLD, 16))
	var skill_row: HBoxContainer = HBoxContainer.new()
	skill_row.add_theme_constant_override("separation", 6)
	skill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_content.add_child(skill_row)
	for sid in SKILL_ORDER:
		var skill: Dictionary = _find_skill(sid)
		if skill.is_empty():
			continue
		skill_row.add_child(_make_skill_button(sid, skill))

	_update_cta()

func _make_stat_badge(label: String, value: String, icon_name: String, color: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 30)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UITheme.SUB
	sb.border_color = UITheme.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if icon_name != "":
		h.add_child(UIIcons.make_icon(icon_name, 14, color))
	h.add_child(_make_label(label, UITheme.MUTED, 12))
	var value_label := _make_label(value, color, 13)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(value_label)
	return p

func _make_skill_button(sid: int, skill: Dictionary) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0, 50)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = "SecondaryButton"
	btn.clip_contents = true
	btn.tooltip_text = _skill_summary(skill, sid)
	btn.pressed.connect(_on_skill_pressed.bind(sid))
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_bottom", 3)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	h.add_child(UIIcons.make_skill_badge(sid, 40, selected_partner))
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(info)
	var name_label := _make_label(str(skill.get("name", "技能")), UITheme.TEXT, 13)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(name_label)
	var tail := "消耗全部能量" if sid == 3 else "能量 +%d" % int(skill.get("energy_gain", 0))
	var sub_text := "%s · CD %d · %s" % [_skill_type_short(sid, str(skill.get("kind", ""))), int(skill.get("cd", 0)), tail]
	info.add_child(_make_label(sub_text, UITheme.MUTED, 11))
	return btn

func _on_back_pressed() -> void:
	if c == null:
		return
	if c.departing:
		c.show_white_room()
	else:
		c.show_maou_setup()

func _on_confirm_pressed() -> void:
	if c == null:
		return
	c.pending_partner_id = selected_partner
	c.show_employee_select()

func _on_skill_pressed(sid: int) -> void:
	var skill: Dictionary = _find_skill(sid)
	if skill.is_empty():
		return
	var type_full := _skill_type_full(sid, str(skill.get("kind", "")))
	var frame: ModalFrame = _open_modal("技能详情 · %s（%s）" % [str(skill.get("name", "技能")), type_full], Vector2(600, 380))
	if frame == null:
		return
	var body: VBoxContainer = frame.body
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	body.add_child(head)
	head.add_child(UIIcons.make_skill_badge(sid, 48, selected_partner))
	var head_info: VBoxContainer = VBoxContainer.new()
	head_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_info.add_theme_constant_override("separation", 2)
	head.add_child(head_info)
	head_info.add_child(_make_label(str(skill.get("name", "技能")), UITheme.GOLD, 20))
	head_info.add_child(_make_label("类型：%s" % type_full, UITheme.TEXT, 14))
	body.add_child(_make_label("倍率：%s" % _format_multiplier_list(skill.get("hit_multipliers", [])), UITheme.GOLD, 15))
	body.add_child(_make_label("冷却：%d 回合" % int(skill.get("cd", 0)), UITheme.TEXT, 15))
	if sid == 3:
		body.add_child(_make_label("释放条件：当前能量达到能量上限", UITheme.CYAN, 15))
	else:
		body.add_child(_make_label("能量获取：+%d" % int(skill.get("energy_gain", 0)), UITheme.CYAN, 15))
	body.add_child(_make_label("技能效果：", UITheme.GOLD, 15))
	body.add_child(_make_label(_clean_text(str(skill.get("desc", ""))), UITheme.TEXT, 14))

func _on_view_potentials_pressed() -> void:
	if c == null:
		return
	var p: Dictionary = c.data.partner_by_id(selected_partner)
	var pname := str(p.get("name", ""))
	var frame: ModalFrame = _open_modal("%s · 核心潜能一览" % pname, Vector2(920, 580))
	if frame == null:
		return
	var body: VBoxContainer = frame.body
	var core: Array[Dictionary] = []
	for raw in c.data.potentials_for_partner(selected_partner):
		var pot: Dictionary = raw as Dictionary
		if str(pot.get("category", "")) == "core":
			core.append(pot)

	var branch_titles: Array[String] = ["普攻分支", "主技分支", "辅技分支", "绝招分支"]
	var branch_icons: Array[String] = ["sword-cross", "flash", "auto-fix", "star-four-points"]
	for group_index in range(4):
		var group_pots: Array[Dictionary] = []
		for pot in core:
			if int(pot.get("mutex_group", -1)) == group_index:
				group_pots.append(pot)
		if group_pots.is_empty():
			continue
		var skill: Dictionary = _find_skill(group_index)
		var skill_name := str(skill.get("name", "技能%d" % group_index))
		var group_head: HBoxContainer = HBoxContainer.new()
		group_head.add_theme_constant_override("separation", 8)
		body.add_child(group_head)
		group_head.add_child(UIIcons.make_section_header("%s · %s" % [branch_titles[group_index], skill_name], branch_icons[group_index], UITheme.GOLD, 17))
		var spacer: Control = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group_head.add_child(spacer)
		group_head.add_child(UIIcons.make_pill("同分支三选一互斥", "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
		for pot in group_pots:
			body.add_child(_make_potential_row(pot))

func _make_potential_row(pot: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = "SubPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	card.add_child(h)
	var pot_id := int(pot.get("id", -1))
	h.add_child(UIIcons.make_potential_badge(true, 42, "core", selected_partner, pot_id))
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	h.add_child(info)
	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	info.add_child(title_row)
	var name_label := _make_label(str(pot.get("name", "")), UITheme.GOLD, 15)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_label)
	title_row.add_child(UIIcons.make_pill("核心潜能", "star", UITheme.GOLD_SOFT, UITheme.GOLD))
	info.add_child(_make_label(_clean_text(str(pot.get("desc", ""))), UITheme.TEXT, 13))
	return card

func _open_modal(title: String, modal_size: Vector2) -> ModalFrame:
	if c == null:
		return null
	if c.active_modal != null and is_instance_valid(c.active_modal):
		c.active_modal.close()
	var frame_scene: PackedScene = load(MODAL_FRAME_SCENE_PATH) as PackedScene
	if frame_scene == null:
		return null
	var frame: ModalFrame = frame_scene.instantiate() as ModalFrame
	c.page_root.add_child(frame)
	frame.setup(c, title, modal_size)
	c.active_modal = frame
	frame.closed.connect(_on_modal_closed.bind(frame))
	return frame

func _on_modal_closed(frame: ModalFrame) -> void:
	if c != null and c.active_modal == frame:
		c.active_modal = null

func _find_skill(id: int) -> Dictionary:
	if c == null:
		return {}
	for raw in c.data.skills_for_partner(selected_partner):
		var skill: Dictionary = raw as Dictionary
		if int(skill.get("id", -1)) == id:
			return skill
	return {}

func _skill_summary(skill: Dictionary, sid: int) -> String:
	var type_short := _skill_type_short(sid, str(skill.get("kind", "")))
	var multiplier := _format_multiplier_list(skill.get("hit_multipliers", []))
	var tail := "消耗全部能量" if sid == 3 else "能量 +%d" % int(skill.get("energy_gain", 0))
	return "%s（%s）　倍率 %s ｜ CD %d ｜ %s" % [
		str(skill.get("name", "技能")),
		type_short,
		multiplier,
		int(skill.get("cd", 0)),
		tail,
	]

func _skill_type_short(sid: int, kind: String) -> String:
	if sid == 3 or kind == "ultimate":
		return "绝"
	if sid == 1 or kind == "main":
		return "主"
	if sid == 2 or kind == "sub":
		return "辅"
	if sid == 0 or kind == "basic":
		return "普"
	return "技"

func _skill_type_full(sid: int, kind: String) -> String:
	if sid == 3 or kind == "ultimate":
		return "绝招"
	if sid == 1 or kind == "main":
		return "主技能"
	if sid == 2 or kind == "sub":
		return "辅技能"
	if sid == 0 or kind == "basic":
		return "普攻"
	return "技能"

func _format_multiplier_list(raw: Variant) -> String:
	var list: Array = []
	if raw is Array:
		list = raw as Array
	if list.is_empty():
		return "—"
	var values: Array[int] = []
	for item in list:
		values.append(int(item))
	if values.size() > 1:
		var all_same := true
		for value in values:
			if value != values[0]:
				all_same = false
				break
		if all_same:
			return "%d％×%d" % [values[0], values.size()]
	var parts: Array[String] = []
	for value in values:
		parts.append("%d％" % value)
	return "+".join(parts)

func _update_cta() -> void:
	if cta_button == null or c == null:
		return
	cta_button.text = "以 %s 为搭档继续" % c.data.partner_name(selected_partner)

func _partner_ids() -> Array[String]:
	var out: Array[String] = []
	if c == null or c.data == null:
		out.append("laru")
		return out
	for raw in c.data.partners():
		var pid := str((raw as Dictionary).get("id", ""))
		if pid != "" and not out.has(pid):
			out.append(pid)
	if out.is_empty():
		out.append("laru")
	return out

func _accent(p: Dictionary) -> Color:
	var raw := str(p.get("accent_color", ""))
	if raw == "":
		return UITheme.GOLD
	return Color(raw)

func _soft_tint(accent: Color, weight: float) -> Color:
	return Color(1.0, 1.0, 1.0).lerp(accent, weight)

func _fill_tokens(text: String, p: Dictionary) -> String:
	var master_name := c.pending_master_name if c != null else "魔王"
	var pname := str(p.get("name", ""))
	var out := text.replace("{master_name}", master_name).replace("{partner_name}", pname)
	return out.replace("%", "％")

func _clean_text(text: String) -> String:
	return text.replace("%", "％")

func _switch_style(chosen: bool, accent: Color, hover: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	if chosen:
		sb.bg_color = Color(1.0, 1.0, 1.0).lerp(accent, 0.16 if hover else 0.11)
		sb.border_color = accent
		sb.set_border_width_all(2)
		sb.shadow_size = 6
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.18)
		sb.shadow_offset = Vector2(0, 2)
	else:
		sb.bg_color = Color(0.95, 0.98, 1.0, 1.0) if hover else Color(1.0, 1.0, 1.0, 0.94)
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.55) if hover else UITheme.BORDER
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _soft_panel_style(bg: Color, border: Color, margin: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb

func _pedestal_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.93, 0.97, 1.0, 0.92)
	s.border_color = UITheme.BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	s.shadow_size = 16
	s.shadow_color = Color(0.18, 0.48, 0.94, 0.15)
	s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _make_label(text: String, color: Color, font_size: int, wrap: bool = true) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return label
