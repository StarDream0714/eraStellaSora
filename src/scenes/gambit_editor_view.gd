extends Control
const GambitDragButtonScript := preload("res://src/scenes/components/gambit_drag_button.gd")

var c: GameController
var selected: int = 0
var banner: String = ""
var conflict_hint: String = ""
var confirm_reset: bool = false
var reset_notice: String = ""

func setup(ctrl: GameController) -> void:
	c = ctrl
	selected = 0
	banner = ""
	conflict_hint = ""
	confirm_reset = false
	reset_notice = ""
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _skill_desc(sid: int) -> String:
	var pid: String = c.current_partner_id()
	for sk in c.data.skills_for_partner(pid):
		if int(sk.id) == sid:
			return str(sk.desc).replace("%", "％")
	return ""

func _skill_cd(sid: int) -> int:
	var pid: String = c.current_partner_id()
	for sk in c.data.skills_for_partner(pid):
		if int(sk.id) == sid:
			return int(sk.get("cd", 0))
	return 0

func _build() -> void:
	var bg := get_node_or_null("StellaBackdrop")
	for x in get_children():
		if x == bg:
			continue
		remove_child(x)
		x.queue_free()
	if bg == null:
		StellaBackdrop.attach(self, "tower")

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var r: GambitRule = c.run.gambit_rules[selected]
	var pid: String = c.current_partner_id()
	var partner: Dictionary = c.data.partner_by_id(pid)

	# ── Bright celestial header ────────────────────────────────
	var head_card := PanelContainer.new()
	head_card.theme_type_variation = "CardPanel"
	v.add_child(head_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	head_card.add_child(hv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	hv.add_child(head)
	head.add_child(UIIcons.make_section_header("战术规则", "cog", UITheme.GOLD, 26))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spacer)
	head.add_child(UIIcons.make_pill("规则 %d / 8" % [selected + 1], "format-list-bulleted", UITheme.AZURE_SOFT, UITheme.CYAN))
	head.add_child(UIIcons.make_pill("响应" if GambitEvaluator.is_response(r.cond1) else "主动", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	head.add_child(UIIcons.make_pill("启用" if r.enabled else "停用", "check-circle" if r.enabled else "close", UITheme.GREEN_SOFT if r.enabled else UITheme.RED_SOFT, UITheme.GREEN if r.enabled else UITheme.RED))
	var back := Button.new()
	back.text = "← 返回"
	back.custom_minimum_size = Vector2(104, 38)
	back.theme_type_variation = "SecondaryButton"
	back.set_meta("sfx_key", "cancel")
	back.pressed.connect(func() -> void:
		if c.run.phase != "BATTLE_PREP":
			c.continue_floor()
		else:
			c.open_prep())
	head.add_child(back)
	var subtitle := Label.new()
	subtitle.text = str(partner.get("gambit_subtitle", "按编号从上到下判定；第一条命中的规则生效。"))
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", UITheme.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(subtitle)

	if banner != "":
		v.add_child(_notice_box(banner, "alert-circle", UITheme.RED_SOFT, UITheme.RED))

	# ── Main columns ───────────────────────────────────────────
	var main := HBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(main)

	var left := PanelContainer.new()
	left.theme_type_variation = "CardPanel"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	main.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	left.add_child(lv)
	var lhead := HBoxContainer.new()
	lhead.add_theme_constant_override("separation", 8)
	lv.add_child(lhead)
	lhead.add_child(UIIcons.make_section_header("规则顺序", "format-list-bulleted", UITheme.GOLD, 17))
	var lspacer := Control.new()
	lspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhead.add_child(lspacer)
	lhead.add_child(UIIcons.make_pill("点击选择 · 拖拽调整顺序", "swap-vertical", UITheme.AZURE_SOFT, UITheme.CYAN))

	var rule_scroll := ScrollContainer.new()
	rule_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rule_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(rule_scroll)
	var rule_list := VBoxContainer.new()
	rule_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_list.add_theme_constant_override("separation", 2)
	rule_scroll.add_child(rule_list)

	for i in range(8):
		var idx: int = int(i)
		var rule: GambitRule = c.run.gambit_rules[idx]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		rule_list.add_child(row)
		var b = GambitDragButtonScript.new()
		b.text = "⋮⋮  " + GambitFormatter.rule_line(c.data, c.run, idx, rule)
		b.rule_index = idx
		b.on_reorder = Callable(self, "move_rule")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 44)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.theme_type_variation = "PrimaryButton" if idx == selected else "SecondaryButton"
		if not rule.enabled:
			var dis_col := Color("#7F93AD") if idx == selected else UITheme.DISABLED
			b.add_theme_color_override("font_color", dis_col)
			b.add_theme_color_override("font_hover_color", dis_col)
			b.add_theme_color_override("font_pressed_color", dis_col)
			b.add_theme_color_override("font_focus_color", dis_col)
		elif GambitEvaluator.is_response(rule.cond1):
			if idx == selected:
				b.add_theme_color_override("font_color", Color("#9A3412"))
				b.add_theme_color_override("font_hover_color", Color("#7C2D12"))
				b.add_theme_color_override("font_pressed_color", Color("#7C2D12"))
				b.add_theme_color_override("font_focus_color", Color("#7C2D12"))
			else:
				b.add_theme_color_override("font_color", Color("#C2410C"))
				b.add_theme_color_override("font_hover_color", Color("#9A3412"))
				b.add_theme_color_override("font_pressed_color", Color("#7C2D12"))
				b.add_theme_color_override("font_focus_color", Color("#9A3412"))
		else:
			if idx == selected:
				b.add_theme_color_override("font_color", Color("#6E3B00"))
				b.add_theme_color_override("font_hover_color", Color("#4E2900"))
				b.add_theme_color_override("font_pressed_color", Color("#4E2900"))
				b.add_theme_color_override("font_focus_color", Color("#6E3B00"))
			else:
				b.add_theme_color_override("font_color", UITheme.TEXT)
				b.add_theme_color_override("font_hover_color", UITheme.CYAN)
				b.add_theme_color_override("font_pressed_color", Color("#1450B0"))
				b.add_theme_color_override("font_focus_color", UITheme.CYAN)
		b.pressed.connect(func() -> void: select_rule(idx))
		row.add_child(b)
		var cf := GambitEvaluator.check_conflict(rule.cond1, rule.arg1, rule.cond2, rule.arg2)
		if cf != "":
			var cr := UIIcons.make_pill("!", "alert-circle", UITheme.RED_SOFT, UITheme.RED)
			cr.tooltip_text = cf
			cr.mouse_filter = Control.MOUSE_FILTER_PASS
			cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(cr)

	if reset_notice != "":
		lv.add_child(_notice_box(reset_notice, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))

	if confirm_reset:
		var confirm_panel := PanelContainer.new()
		confirm_panel.name = "ResetConfirmPanel"
		var confirm_sb := StyleBoxFlat.new()
		confirm_sb.bg_color = UITheme.RED_SOFT
		confirm_sb.border_color = Color(UITheme.RED.r, UITheme.RED.g, UITheme.RED.b, 0.45)
		confirm_sb.set_border_width_all(2)
		confirm_sb.set_corner_radius_all(10)
		confirm_sb.content_margin_left = 12
		confirm_sb.content_margin_right = 12
		confirm_sb.content_margin_top = 8
		confirm_sb.content_margin_bottom = 8
		confirm_panel.add_theme_stylebox_override("panel", confirm_sb)
		lv.add_child(confirm_panel)
		var confirm_v := VBoxContainer.new()
		confirm_v.add_theme_constant_override("separation", 8)
		confirm_panel.add_child(confirm_v)
		var confirm_msg := Label.new()
		confirm_msg.text = "确认将全部 8 条战术规则恢复为初始默认配置？（已装配的秘纹也会一并卸下）"
		confirm_msg.add_theme_font_size_override("font_size", 13)
		confirm_msg.add_theme_color_override("font_color", UITheme.RED)
		confirm_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		confirm_v.add_child(confirm_msg)
		var confirm_btns := HBoxContainer.new()
		confirm_btns.alignment = BoxContainer.ALIGNMENT_END
		confirm_btns.add_theme_constant_override("separation", 8)
		confirm_v.add_child(confirm_btns)
		var do_reset := Button.new()
		do_reset.text = "确认恢复"
		do_reset.theme_type_variation = "DangerButton"
		do_reset.custom_minimum_size = Vector2(112, 34)
		do_reset.pressed.connect(func() -> void: confirm_reset_default())
		confirm_btns.add_child(do_reset)
		var do_cancel := Button.new()
		do_cancel.text = "取消"
		do_cancel.theme_type_variation = "SecondaryButton"
		do_cancel.custom_minimum_size = Vector2(84, 34)
		do_cancel.pressed.connect(func() -> void: cancel_reset_default())
		confirm_btns.add_child(do_cancel)

	var footer := HBoxContainer.new()
	footer.name = "RuleFooterActions"
	footer.add_theme_constant_override("separation", 10)
	lv.add_child(footer)
	var chip_btn := Button.new()
	chip_btn.text = "秘纹装配"
	chip_btn.theme_type_variation = "VioletButton"
	chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_btn.custom_minimum_size = Vector2(0, 42)
	chip_btn.pressed.connect(func() -> void: c.show_chip_mount(selected))
	footer.add_child(chip_btn)
	var preset_btn := Button.new()
	preset_btn.text = "战术预设"
	preset_btn.theme_type_variation = "SecondaryButton"
	preset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preset_btn.custom_minimum_size = Vector2(0, 42)
	preset_btn.pressed.connect(func() -> void: c.show_presets())
	footer.add_child(preset_btn)
	var reset_btn := Button.new()
	reset_btn.text = "恢复默认"
	reset_btn.theme_type_variation = "DangerButton"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.custom_minimum_size = Vector2(0, 42)
	reset_btn.pressed.connect(func() -> void: request_reset_default())
	footer.add_child(reset_btn)

	var right := PanelContainer.new()
	right.theme_type_variation = "CardPanel"
	right.custom_minimum_size = Vector2(392, 0)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	main.add_child(right)
	var right_scroll := ScrollContainer.new()
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(right_scroll)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 6)
	right_scroll.add_child(rv)
	rv.add_child(UIIcons.make_section_header("当前规则", "tune", UITheme.GOLD, 18))

	# Selected rule skill card: official icon + label + description.
	var info_panel := PanelContainer.new()
	info_panel.theme_type_variation = "SubPanel"
	info_panel.clip_contents = true
	rv.add_child(info_panel)
	var info_body := VBoxContainer.new()
	info_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_body.add_theme_constant_override("separation", 8)
	info_panel.add_child(info_body)
	var ih := HBoxContainer.new()
	ih.add_theme_constant_override("separation", 10)
	info_body.add_child(ih)
	ih.add_child(UIIcons.make_skill_badge(r.skill_id, 48, pid))
	var iv := VBoxContainer.new()
	iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iv.add_theme_constant_override("separation", 4)
	ih.add_child(iv)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	iv.add_child(name_row)
	var skill_name := Label.new()
	skill_name.text = GambitFormatter.skill_label(c.data, r.skill_id, pid)
	skill_name.add_theme_font_size_override("font_size", 18)
	skill_name.add_theme_color_override("font_color", UITheme.GOLD)
	skill_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_row.add_child(skill_name)
	var cd := _skill_cd(r.skill_id)
	name_row.add_child(UIIcons.make_pill("无冷却" if cd <= 0 else "CD %d" % cd, "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	var rule_line := Label.new()
	rule_line.text = GambitFormatter.rule_line(c.data, c.run, selected, r)
	rule_line.add_theme_font_size_override("font_size", 14)
	rule_line.add_theme_color_override("font_color", UITheme.TEXT)
	rule_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(rule_line)
	var desc := Label.new()
	desc.text = _skill_desc(r.skill_id)
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", UITheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(desc)

	var core_potentials := _owned_core_potentials_for_skill(r.skill_id)
	if not core_potentials.is_empty():
		info_body.add_child(_make_core_potential_box(core_potentials))

	if conflict_hint != "":
		rv.add_child(_notice_box(conflict_hint, "alert-circle", UITheme.RED_SOFT, UITheme.RED))

	var action_head := HBoxContainer.new()
	action_head.add_theme_constant_override("separation", 8)
	rv.add_child(action_head)
	action_head.add_child(UIIcons.make_section_header("规则操作", "auto-fix", UITheme.GOLD, 16))
	var aspacer := Control.new()
	aspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_head.add_child(aspacer)
	action_head.add_child(UIIcons.make_pill("自动冲突检测", "shield-star", UITheme.GREEN_SOFT, UITheme.GREEN))

	var actions: Array = [
		["启用/停用", "check-circle", func() -> void: toggle_enabled(), "SecondaryButton"],
		["设定第一条件", "filter-variant", func() -> void: c.show_condition_picker(selected, false), "SecondaryButton"],
		["启用/停用第二条件", "tune", func() -> void: toggle_second(), "SecondaryButton"],
		["设定第二条件", "format-list-bulleted", func() -> void: c.show_condition_picker(selected, true), "SecondaryButton"],
		["选择行动技能", "auto-fix", func() -> void: c.show_skill_picker(selected), "AccentButton"],
	]
	for a in actions:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		rv.add_child(row)
		var variation := str(a[3])
		var icon_color: Color = UITheme.CYAN if variation == "AccentButton" else (Color("#6C5CE7") if variation == "VioletButton" else UITheme.GOLD)
		row.add_child(UIIcons.make_icon(str(a[1]), 16, icon_color))
		if str(a[0]) == "设定第一条件":
			var first_btn := Button.new()
			first_btn.text = "设定第一条件"
			first_btn.custom_minimum_size = Vector2(0, 36)
			first_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			first_btn.theme_type_variation = variation
			first_btn.tooltip_text = "设定第一判定条件（含常规条件与响应条件）"
			first_btn.pressed.connect(a[2])
			row.add_child(first_btn)
			row.add_child(_make_quick_response_btn())
		else:
			var b := Button.new()
			b.text = str(a[0])
			b.custom_minimum_size = Vector2(0, 36)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.theme_type_variation = variation
			b.pressed.connect(a[2])
			row.add_child(b)

	UIMotion.enter_page(self)

func _owned_core_potentials_for_skill(sid: int) -> Array[Dictionary]:
	var owned: Array[Dictionary] = []
	var partner_id: String = c.current_partner_id()
	for p in c.data.potentials_for_partner(partner_id):
		if str(p.get("category", "")) != "core":
			continue
		if int(p.get("mutex_group", -1)) != sid:
			continue
		var pid := int(p.get("id", -1))
		var lv := int(c.run.potentials.get(str(pid), c.run.potentials.get(pid, 0)))
		if lv > 0:
			owned.append(p)
	return owned

func _make_core_potential_box(potentials: Array[Dictionary]) -> PanelContainer:
	var box := PanelContainer.new()
	box.name = "CorePotentialBox"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF8E6")
	sb.border_color = Color("#E5B857")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	for pot in potentials:
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 5)
		v.add_child(title_row)
		title_row.add_child(UIIcons.make_icon("star-four-points", 15, UITheme.GOLD))
		var tl := Label.new()
		tl.text = "核心潜能 · %s" % str(pot.get("name", ""))
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", UITheme.GOLD)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_row.add_child(tl)
		var dl := Label.new()
		dl.text = str(pot.get("desc", "")).replace("%", "％")
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", UITheme.TEXT)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(dl)
	return box

func _notice_box(text: String, icon_name: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.30)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(UIIcons.make_icon(icon_name, 17, fg))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", fg)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p

func _amber_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _make_quick_response_btn() -> Button:
	var b := Button.new()
	b.name = "QuickResponseCondBtn"
	b.text = "⚡ 响应条件"
	b.custom_minimum_size = Vector2(126, 36)
	b.tooltip_text = "一键打开【[7] 响应条件】，将当前规则设为插队反制响应规则。"
	b.add_theme_stylebox_override("normal", _amber_style(Color("#FFF0E5"), Color("#EA580C")))
	b.add_theme_stylebox_override("hover", _amber_style(Color("#FFE0CA"), Color("#EA580C")))
	b.add_theme_stylebox_override("pressed", _amber_style(Color("#FFE0CA"), Color("#EA580C")))
	b.add_theme_stylebox_override("focus", _amber_style(Color("#FFF0E5"), Color("#EA580C")))
	b.add_theme_color_override("font_color", Color("#9A3412"))
	b.add_theme_color_override("font_hover_color", Color("#9A3412"))
	b.add_theme_color_override("font_pressed_color", Color("#9A3412"))
	b.add_theme_color_override("font_focus_color", Color("#9A3412"))
	b.pressed.connect(func() -> void: c.show_condition_picker(selected, false, 7))
	return b

func _make_icon_frame(tex: Texture2D, outer_size: int, inner_size: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "SubPanel"
	frame.custom_minimum_size = Vector2(outer_size, outer_size)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	var center := CenterContainer.new()
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(inner_size, inner_size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

func request_reset_default() -> void:
	confirm_reset = true
	reset_notice = ""
	_build()

func cancel_reset_default() -> void:
	confirm_reset = false
	_build()

func confirm_reset_default() -> void:
	c.run._init_rules()
	selected = 0
	confirm_reset = false
	banner = ""
	conflict_hint = ""
	reset_notice = "已将战术规则恢复为初始默认配置。"
	UISfx.play("click")
	_build()

func select_rule(i: int) -> void:
	selected = clampi(i, 0, 7)
	banner = ""
	conflict_hint = ""
	confirm_reset = false
	reset_notice = ""
	_build()

func move_up(i: int) -> void:
	if i <= 0:
		return
	swap_rules(i, i - 1)
	selected = i - 1
	_build()

func move_down(i: int) -> void:
	if i >= 7:
		return
	swap_rules(i, i + 1)
	selected = i + 1
	_build()

func move_rule(from_idx: int, to_idx: int) -> void:
	if from_idx < 0 or from_idx >= 8 or to_idx < 0 or to_idx >= 8 or from_idx == to_idx:
		return
	if from_idx >= c.run.gambit_rules.size() or to_idx >= c.run.gambit_rules.size():
		return
	var item = c.run.gambit_rules[from_idx]
	c.run.gambit_rules.remove_at(from_idx)
	c.run.gambit_rules.insert(to_idx, item)
	selected = to_idx
	banner = ""
	conflict_hint = ""
	confirm_reset = false
	reset_notice = ""
	UISfx.play("click")
	_build()

func swap_rules(a: int, b: int) -> void:
	var t: GambitRule = c.run.gambit_rules[a]
	c.run.gambit_rules[a] = c.run.gambit_rules[b]
	c.run.gambit_rules[b] = t

func toggle_enabled() -> void:
	c.run.gambit_rules[selected].enabled = not c.run.gambit_rules[selected].enabled
	_build()

func set_first(cid: int, arg: int) -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	var cf := GambitEvaluator.check_conflict(cid, arg, r.cond2, r.arg2)
	r.cond1 = cid
	r.arg1 = arg
	if r.cond2 > 0 and cf != "":
		r.cond2 = 0
		r.arg2 = 0
		banner = "※ 已自动关闭冲突的第二条件（原第二条件与新触发条件无法同时满足）。"
	_build()

func toggle_second() -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	if r.cond2 > 0:
		r.cond2 = 0
		r.arg2 = 0
	else:
		for cand in [4, 7, 46, 37]:
			if GambitEvaluator.check_conflict(r.cond1, r.arg1, cand, 0) == "":
				r.cond2 = cand
				break
	_build()

func set_second(cid: int, arg: int) -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	var cf := GambitEvaluator.check_conflict(r.cond1, r.arg1, cid, arg)
	if cf != "":
		conflict_hint = "条件冲突：%s" % cf
		_build()
		return
	r.cond2 = cid
	r.arg2 = arg
	conflict_hint = ""
	_build()

func set_skill(sid: int) -> void:
	c.run.gambit_rules[selected].skill_id = sid
	_build()

func _next_skill() -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	var arr: Array[int] = [0, 1, 2, 3]
	for x in c.run.equipped_extra_skills:
		if int(x) > 0:
			arr.append(int(x))
	var pos := arr.find(r.skill_id)
	r.skill_id = arr[(pos + 1) % arr.size()]
	_build()
