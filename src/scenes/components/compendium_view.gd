class_name CompendiumView
extends Control

## Reusable full compendium for potentials / skills / chips.
## Used by StatusPopup (tabs 2-4) and GalleryView (tabs 1-3).

var c: GameController
var mode: String = "potentials"
var selected_partner: String = ""
var filter_key: String = "all"
var selected_id: int = -1
var items: Array = []

var list_scroll: ScrollContainer = null
var item_buttons: Dictionary = {}
var detail_box: ScrollContainer = null
var detail_vbox: VBoxContainer = null

func setup(ctrl: GameController, catalog_mode: String) -> void:
	c = ctrl
	mode = catalog_mode if catalog_mode in ["potentials", "skills", "chips"] else "potentials"
	if selected_partner == "":
		selected_partner = c.current_partner_id() if c != null else "laru"
	if selected_partner == "":
		selected_partner = "laru"
	filter_key = "all"
	selected_id = -1
	_load_items()
	if not items.is_empty():
		selected_id = int((items[0] as Dictionary).get("id", 0))
	_build()

func _load_items() -> void:
	match mode:
		"skills":
			items = c.data.skills_for_partner(selected_partner)
		"chips":
			items = c.data.load_table("chips")
		_:
			mode = "potentials"
			items = c.data.potentials_for_partner(selected_partner)

func _partner_name(partner_id: String) -> String:
	return c.data.partner_name(partner_id) if c != null else partner_id

func _switch_partner(partner_id: String) -> void:
	if partner_id == selected_partner:
		return
	selected_partner = partner_id
	_load_items()
	var visible := _filtered_items()
	if not visible.is_empty():
		selected_id = int((visible[0] as Dictionary).get("id", 0))
	elif not items.is_empty():
		selected_id = int((items[0] as Dictionary).get("id", 0))
	else:
		selected_id = -1
	_build()

func _make_partner_switch_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "PartnerSwitcher"
	bar.add_theme_constant_override("separation", 6)
	for raw_pid in ["laru", "caramel", "chitose", "natsuka", "xiaohe"]:
		var partner_id := str(raw_pid)
		var b := Button.new()
		b.text = _partner_name(partner_id)
		b.icon = UIIcons.partner_avatar_texture(partner_id)
		b.add_theme_constant_override("icon_max_width", 22)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "PrimaryButton" if partner_id == selected_partner else "SecondaryButton"
		b.tooltip_text = "查看 %s 的%s" % [_partner_name(partner_id), _section_title()]
		var captured_pid := partner_id
		b.pressed.connect(func() -> void: _switch_partner(captured_pid))
		bar.add_child(b)
	return bar

func item_count() -> int:
	return items.size()

func _section_title() -> String:
	match mode:
		"skills":
			return "技能图鉴"
		"chips":
			return "秘纹图鉴"
	return "潜能图鉴"

func _filter_defs() -> Array:
	match mode:
		"potentials":
			return [["全部", "all"], ["核心潜能", "core"], ["通用潜能", "general"], ["员工专属", "employee"]]
		"skills":
			return [["全部", "all"], ["默认技能", "default"], ["额外技能", "extra"]]
	return []

func _filtered_items() -> Array:
	var out: Array = []
	for entry in items:
		var row: Dictionary = entry
		if mode == "potentials":
			var cat := str(row.get("category", "general"))
			if filter_key != "all" and cat != filter_key:
				continue
		elif mode == "skills":
			var sid := int(row.get("id", 0))
			if filter_key == "default" and sid > 3:
				continue
			if filter_key == "extra" and sid <= 3:
				continue
		out.append(row)
	return out

func _owned_count() -> int:
	if c == null or c.run == null:
		return 0
	match mode:
		"potentials":
			var n := 0
			for entry in items:
				var row: Dictionary = entry
				if _run_pot_lv(int(row.get("id", 0))) > 0:
					n += 1
			return n
		"skills":
			var seen: Dictionary = {}
			for sid in range(4):
				seen[sid] = true
			for x in c.run.unlocked_extra_skills:
				if int(x) > 0:
					seen[int(x)] = true
			for x in c.run.equipped_extra_skills:
				if int(x) > 0:
					seen[int(x)] = true
			return seen.size()
		"chips":
			var m := 0
			for entry in items:
				var row: Dictionary = entry
				if _run_chip_count(int(row.get("id", 0))) > 0:
					m += 1
			return m
	return 0

func _run_pot_lv(pid: int) -> int:
	if c == null or c.run == null:
		return 0
	return int(c.run.potentials.get(str(pid), c.run.potentials.get(pid, 0)))

func _run_chip_count(cid: int) -> int:
	if c == null or c.run == null:
		return 0
	return int(c.run.chips.get(str(cid), c.run.chips.get(cid, 0)))

func _is_equipped_extra(sid: int) -> bool:
	if c == null or c.run == null:
		return false
	for x in c.run.equipped_extra_skills:
		if int(x) == sid:
			return true
	return false

func _is_unlocked_extra(sid: int) -> bool:
	if c == null or c.run == null:
		return false
	for x in c.run.unlocked_extra_skills:
		if int(x) == sid:
			return true
	return false

func _pot_category_text(cat: String) -> String:
	match cat:
		"core":
			return "核心"
		"employee":
			return "员工"
	return "通用"

func _pot_category_full(cat: String) -> String:
	match cat:
		"core":
			return "核心潜能"
		"employee":
			return "员工专属"
	return "通用潜能"

func _pot_acquisition_hint(cat: String) -> String:
	match cat:
		"core":
			return "核心潜能：三选一核心奖励，同分支互斥"
		"employee":
			return "员工专属：同行员工剧情完成后解锁"
	return "通用潜能：最高叠加至 LV 3"

func _branch_label(group: int) -> String:
	match group:
		0:
			return "普攻分支"
		1:
			return "主技分支"
		2:
			return "辅技分支"
		3:
			return "绝招分支"
	return ""

func _skill_kind_text(kind: String) -> String:
	match kind:
		"basic":
			return "基础普攻"
		"main":
			return "主技能"
		"sub":
			return "辅助技能"
		"ultimate":
			return "绝招"
		"extra":
			return "额外技能"
	return "技能"

func _skill_run_status(sid: int) -> String:
	if c == null or c.run == null:
		return ""
	if sid <= 3:
		return "基础默认技能"
	if _is_equipped_extra(sid):
		return "已装配"
	if _is_unlocked_extra(sid):
		return "已习得（未装配）"
	return "未习得"

func _item_summary(row: Dictionary) -> String:
	var item_id := int(row.get("id", 0))
	match mode:
		"potentials":
			var cat := str(row.get("category", "general"))
			var txt := "%s\n分类：%s ｜ 上限 LV %d\n%s" % [
				str(row.get("name", "")),
				_pot_category_full(cat),
				int(row.get("max_lv", row.get("max_level", 1))),
				str(row.get("desc", "")).replace("%", "％"),
			]
			var lv := _run_pot_lv(item_id)
			if c != null and c.run != null and lv > 0:
				txt += "\n本局持有 LV %d" % lv
			return txt
		"skills":
			var sk_desc := str(row.get("desc", "")).replace("%", "％")
			return "%s\n%s\n%s" % [GambitFormatter.skill_label(c.data, item_id, selected_partner), _skill_kind_text(str(row.get("kind", ""))), sk_desc]
		"chips":
			return "%s\n规则简称：%s\n%s" % [
				str(row.get("name", "")),
				str(row.get("short_desc", "")).replace("%", "％"),
				str(row.get("full_desc", "")).replace("%", "％"),
			]
	return ""

func _make_chip_thumb(cid: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(44, 30)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFFFFF")
	sb.border_color = UITheme.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 1
	sb.content_margin_right = 1
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.texture = UIIcons.chip_texture(cid)
	tr.custom_minimum_size = Vector2(42, 28)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)
	return frame

func _make_element_quick_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "ElementQuickBar"
	bar.add_theme_constant_override("separation", 4)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var caption := Label.new()
	caption.text = "六属性速查（悬停看详情）"
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", UITheme.MUTED)
	caption.mouse_filter = Control.MOUSE_FILTER_STOP
	caption.tooltip_text = ElementSystem.build_all_elements_summary()
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(caption)
	for raw_elem in ElementSystem.ELEMENTS:
		bar.add_child(UIIcons.make_element_pill(str(raw_elem), true))
	return bar

func _make_item_button(row: Dictionary) -> Button:
	var item_id := int(row.get("id", 0))
	var b := Button.new()
	b.name = "CompendiumItem%d" % item_id
	b.text = ""
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.theme_type_variation = "PrimaryButton" if item_id == selected_id else "SecondaryButton"
	b.tooltip_text = _item_summary(row)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	b.add_child(pad)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	pad.add_child(h)

	if mode == "potentials":
		var cat := str(row.get("category", "general"))
		h.add_child(UIIcons.make_potential_badge(cat == "core", 30, cat, selected_partner, item_id))
		h.add_child(_make_ellipsis_label(str(row.get("name", "")), 14, UITheme.TEXT))
		var lv := _run_pot_lv(item_id)
		if c != null and c.run != null and lv > 0:
			h.add_child(UIIcons.make_pill("LV %d" % lv, "star", UITheme.GREEN_SOFT, UITheme.GREEN))
		else:
			h.add_child(UIIcons.make_pill(_pot_category_text(cat), "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	elif mode == "skills":
		var kind := str(row.get("kind", ""))
		var cd := int(row.get("cd", 0))
		h.add_child(UIIcons.make_skill_badge(item_id, 32, selected_partner))
		h.add_child(_make_ellipsis_label(GambitFormatter.skill_label(c.data, item_id, selected_partner), 14, UITheme.TEXT))
		h.add_child(UIIcons.make_pill("CD %d" % cd if cd > 0 else "无CD", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		if _skill_run_status(item_id) == "已装配":
			h.add_child(UIIcons.make_pill("已装配", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	else:
		h.add_child(_make_chip_thumb(item_id))
		h.add_child(_make_ellipsis_label(str(row.get("name", "")), 14, UITheme.TEXT))
		if bool(row.get("is_bond_exclusive", false)):
			h.add_child(UIIcons.make_pill("羁绊", "heart", UITheme.GOLD_SOFT, UITheme.GOLD))
		else:
			var count := _run_chip_count(item_id)
			if c != null and c.run != null and count > 0:
				h.add_child(UIIcons.make_pill("×%d" % count, "puzzle", UITheme.GREEN_SOFT, UITheme.GREEN))

	var captured_id := item_id
	b.pressed.connect(func() -> void: select_item(captured_id))
	item_buttons[item_id] = b
	return b

func _make_ellipsis_label(text_value: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text_value
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(920, 420)
	list_scroll = null
	item_buttons.clear()
	detail_box = null
	detail_vbox = null

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 8)
	add_child(outer)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	outer.add_child(top_bar)
	top_bar.add_child(UIIcons.make_section_header(_section_title(), "book-open-variant", UITheme.GOLD, 20))
	top_bar.add_child(UIIcons.make_pill("共 %d 项" % items.size(), "format-list-bulleted", UITheme.AZURE_SOFT, UITheme.CYAN))
	if c != null and c.run != null:
		top_bar.add_child(UIIcons.make_pill("本局持有 %d 项" % _owned_count(), "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(top_spacer)
	for def in _filter_defs():
		var pair: Array = def
		var fk := str(pair[1])
		var fb := Button.new()
		fb.text = str(pair[0])
		fb.custom_minimum_size = Vector2(96, 32)
		fb.theme_type_variation = "PrimaryButton" if fk == filter_key else "SecondaryButton"
		fb.pressed.connect(func() -> void: set_filter(fk))
		top_bar.add_child(fb)

	outer.add_child(_make_element_quick_bar())

	if mode in ["potentials", "skills"]:
		outer.add_child(_make_partner_switch_bar())

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.theme_type_variation = "CardPanel"
	left_panel.custom_minimum_size = Vector2(370, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.clip_contents = true
	split.add_child(left_panel)

	list_scroll = ScrollContainer.new()
	list_scroll.name = "list_scroll"
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(list_scroll)
	var list_vbox := VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 4)
	list_scroll.add_child(list_vbox)

	var shown := 0
	for entry in _filtered_items():
		var row: Dictionary = entry
		list_vbox.add_child(_make_item_button(row))
		shown += 1
	if shown == 0:
		var none_label := Label.new()
		none_label.text = "该筛选下暂无条目"
		none_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_label.add_theme_color_override("font_color", UITheme.MUTED)
		list_vbox.add_child(none_label)

	var right_panel := PanelContainer.new()
	right_panel.theme_type_variation = "CardPanel"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.clip_contents = true
	split.add_child(right_panel)

	detail_box = ScrollContainer.new()
	detail_box.name = "detail_box"
	detail_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(detail_box)
	detail_vbox = VBoxContainer.new()
	detail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vbox.add_theme_constant_override("separation", 6)
	detail_box.add_child(detail_vbox)

	_render_detail()

func set_filter(fk: String) -> void:
	filter_key = fk
	var visible := _filtered_items()
	var still_visible := false
	for entry in visible:
		var row: Dictionary = entry
		if int(row.get("id", 0)) == selected_id:
			still_visible = true
			break
	if not still_visible and not visible.is_empty():
		selected_id = int((visible[0] as Dictionary).get("id", 0))
	_build()

func select_item(id: int) -> void:
	# Critical: never rebuild the list here, so the left scroll position stays exact.
	var keep_scroll: int = list_scroll.scroll_vertical if list_scroll != null else 0
	selected_id = id
	for key in item_buttons.keys():
		var b := item_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if int(key) == selected_id else "SecondaryButton"
	_render_detail()
	if list_scroll != null:
		list_scroll.scroll_vertical = keep_scroll

func _find_item(id: int) -> Dictionary:
	for entry in items:
		var row: Dictionary = entry
		if int(row.get("id", 0)) == id:
			return row
	return {}

func _render_detail() -> void:
	if detail_vbox == null:
		return
	_clear_children(detail_vbox)
	var row := _find_item(selected_id)
	if row.is_empty():
		if items.is_empty():
			var empty_label := Label.new()
			empty_label.text = "暂无图鉴条目"
			empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_label.add_theme_color_override("font_color", UITheme.MUTED)
			detail_vbox.add_child(empty_label)
			return
		row = items[0] as Dictionary
		selected_id = int(row.get("id", 0))
	match mode:
		"skills":
			_render_skill_detail(row)
		"chips":
			_render_chip_detail(row)
		_:
			_render_potential_detail(row)

func _make_title(text_value: String) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_color_override("font_color", UITheme.GOLD)
	l.add_theme_font_size_override("font_size", 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _make_pill_flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return flow

func _make_effect_panel(heading: String, body_text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "SubPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UIIcons.make_section_header(heading, "text-box-outline", UITheme.GOLD, 16))
	var body := Label.new()
	body.text = body_text.replace("%", "％")
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", UITheme.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	return panel

func _render_potential_detail(row: Dictionary) -> void:
	var pid := int(row.get("id", 0))
	var cat := str(row.get("category", "general"))
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	detail_vbox.add_child(top)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	top.add_child(h)
	h.add_child(UIIcons.make_potential_badge(cat == "core", 72, cat, selected_partner, pid))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	h.add_child(info)
	info.add_child(_make_title(str(row.get("name", "潜能%d" % pid))))
	var pills := _make_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill(_pot_category_full(cat), "star-four-points", UITheme.GOLD_SOFT if cat == "core" else UITheme.AZURE_SOFT, UITheme.GOLD if cat == "core" else UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("上限 LV %d" % int(row.get("max_lv", row.get("max_level", 1))), "star", UITheme.AZURE_SOFT, UITheme.CYAN))
	if cat == "core":
		var branch := _branch_label(int(row.get("mutex_group", -1)))
		if branch != "":
			pills.add_child(UIIcons.make_pill(branch, "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
	var lv := _run_pot_lv(pid)
	if c != null and c.run != null and lv > 0:
		pills.add_child(UIIcons.make_pill("本局持有 LV %d" % lv, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))

	detail_vbox.add_child(_make_effect_panel("效果说明", str(row.get("desc", ""))))
	var hint := Label.new()
	hint.text = _pot_acquisition_hint(cat)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vbox.add_child(hint)

func _render_skill_detail(row: Dictionary) -> void:
	var sid := int(row.get("id", 0))
	var kind := str(row.get("kind", ""))
	var cd := int(row.get("cd", 0))
	var mult := int(row.get("multiplier", 0))
	var hits := int(row.get("hits", 0))
	var energy_gain := int(row.get("energy_gain", 0))
	var pierce := int(row.get("ignore_def_pct", 0))
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	detail_vbox.add_child(top)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	top.add_child(h)
	h.add_child(UIIcons.make_skill_badge(sid, 70, selected_partner))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	h.add_child(info)
	info.add_child(_make_title(GambitFormatter.skill_label(c.data, sid, selected_partner)))
	var pills := _make_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill(_skill_kind_text(kind), "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	if mult > 0:
		pills.add_child(UIIcons.make_pill("总倍率 %d％" % mult, "chart-line", UITheme.GOLD_SOFT, UITheme.GOLD))
	if hits > 0:
		pills.add_child(UIIcons.make_pill("%d 段" % hits, "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN))
	if energy_gain > 0:
		pills.add_child(UIIcons.make_pill("回能 +%d" % energy_gain, "lightning-bolt", UITheme.GREEN_SOFT, UITheme.GREEN))
	if pierce > 0:
		pills.add_child(UIIcons.make_pill("无视防御 %d％" % pierce, "shield-off", UITheme.RED_SOFT, UITheme.RED))
	var status := _skill_run_status(sid)
	if status != "":
		var green := status == "已装配" or status == "基础默认技能"
		pills.add_child(UIIcons.make_pill(status, "check-circle" if green else "lock", UITheme.GREEN_SOFT if green else UITheme.SUB, UITheme.GREEN if green else UITheme.MUTED))

	detail_vbox.add_child(_make_effect_panel("技能详情", str(row.get("desc", ""))))

func _render_chip_detail(row: Dictionary) -> void:
	var cid := int(row.get("id", 0))
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	detail_vbox.add_child(top)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	top.add_child(h)

	var art_frame := PanelContainer.new()
	art_frame.theme_type_variation = "SubPanel"
	art_frame.custom_minimum_size = Vector2(240, 150)
	art_frame.clip_contents = true
	h.add_child(art_frame)
	var art := TextureRect.new()
	art.texture = UIIcons.chip_texture(cid)
	art.custom_minimum_size = Vector2(240, 150)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(art)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	h.add_child(info)
	info.add_child(_make_title(str(row.get("name", "秘纹%d" % cid))))
	var pills := _make_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill("持有上限 %d" % int(row.get("max_own", 1)), "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	if bool(row.get("is_bond_exclusive", false)):
		pills.add_child(UIIcons.make_pill("羁绊专属秘纹", "heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	else:
		pills.add_child(UIIcons.make_pill("常规秘纹", "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	var count := _run_chip_count(cid)
	if c != null and c.run != null and count > 0:
		pills.add_child(UIIcons.make_pill("本局持有 ×%d" % count, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	var short_label := Label.new()
	short_label.text = "规则简称：%s" % str(row.get("short_desc", "")).replace("%", "％")
	short_label.add_theme_font_size_override("font_size", 14)
	short_label.add_theme_color_override("font_color", UITheme.MUTED)
	short_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	short_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(short_label)

	detail_vbox.add_child(_make_effect_panel("秘纹效果", str(row.get("full_desc", ""))))