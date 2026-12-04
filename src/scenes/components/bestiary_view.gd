extends Control

var c: GameController
var entries: Array = []
var selected: int = 0
var act_filter: int = 0
var list_scroll: ScrollContainer = null
var enemy_buttons: Dictionary = {}
var detail_box: VBoxContainer = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	entries = c.tower.white_room.get_bestiary_list(c.tower.meta)
	if selected == 0 and not entries.is_empty():
		selected = int(entries[0].enemy_id)
	_build()

func _state_text(e: Dictionary) -> String:
	match str(e.state):
		"UNMET":
			return "未遭遇"
		"MET":
			return "已遭遇"
		"COMPLETE":
			return "已完全记录（完）"
	return str(e.state)

func _player_element() -> String:
	if c == null or c.run == null:
		return ""
	return c.data.partner_element(c.current_partner_id())

func set_filter(a: int) -> void:
	act_filter = a
	_build()

func select_enemy(eid: int) -> void:
	# Preserve scroll position exactly while switching enemies.
	var keep_scroll: int = list_scroll.scroll_vertical if list_scroll != null else 0
	selected = eid
	for key in enemy_buttons.keys():
		var b := enemy_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if int(key) == selected else "SecondaryButton"
	_render_detail()
	if list_scroll != null:
		list_scroll.scroll_vertical = keep_scroll

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(960, 440)
	enemy_buttons.clear()
	detail_box = null
	list_scroll = null

	var outer := VBoxContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 8)
	add_child(outer)

	var filter_bar := HBoxContainer.new()
	filter_bar.add_theme_constant_override("separation", 8)
	outer.add_child(filter_bar)
	filter_bar.add_child(UIIcons.make_section_header("敌人图鉴", "book-open-variant", UITheme.GOLD, 18))
	var filter_spacer := Control.new()
	filter_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_bar.add_child(filter_spacer)
	var filter_names: Array[String] = ["全部", "第1幕", "第2幕", "第3幕"]
	for a in range(4):
		var act_idx: int = int(a)
		var fb := Button.new()
		fb.text = filter_names[a]
		fb.custom_minimum_size = Vector2(110, 34)
		fb.theme_type_variation = "PrimaryButton" if act_idx == act_filter else "SecondaryButton"
		fb.pressed.connect(func() -> void: set_filter(act_idx))
		filter_bar.add_child(fb)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.theme_type_variation = "CardPanel"
	left_panel.custom_minimum_size = Vector2(340, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.clip_contents = true
	split.add_child(left_panel)
	var left_box := VBoxContainer.new()
	left_box.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_box)
	var left_head := HBoxContainer.new()
	left_head.add_theme_constant_override("separation", 6)
	left_box.add_child(left_head)
	left_head.add_child(UIIcons.make_section_header("遭遇记录", "format-list-bulleted", UITheme.GOLD, 16))
	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_head.add_child(left_spacer)
	left_head.add_child(UIIcons.make_pill("点击查看", "eye", UITheme.AZURE_SOFT, UITheme.CYAN))

	list_scroll = ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_box.add_child(list_scroll)

	var list_box := VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 4)
	list_scroll.add_child(list_box)

	var shown := 0
	for entry in entries:
		var e: Dictionary = entry
		if act_filter > 0 and int(e.act) != act_filter:
			continue
		var b := Button.new()
		var btn_text := str(e.name)
		if bool(e.completed):
			btn_text += "（完）"
		b.text = btn_text
		b.custom_minimum_size = Vector2(290, 38)
		b.disabled = false
		var eid: int = int(e.enemy_id)
		b.theme_type_variation = "PrimaryButton" if eid == selected else "SecondaryButton"
		if str(e.state) == "UNMET":
			b.add_theme_color_override("font_color", UITheme.DISABLED)
		elif bool(e.completed):
			b.add_theme_color_override("font_color", UITheme.GOLD)
		else:
			b.add_theme_color_override("font_color", UITheme.TEXT)
		b.pressed.connect(func() -> void: select_enemy(eid))
		list_box.add_child(b)
		enemy_buttons[eid] = b
		shown += 1
	if shown == 0:
		var none_label := Label.new()
		none_label.text = "本幕暂无敌人记录"
		none_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_label.add_theme_color_override("font_color", UITheme.MUTED)
		list_box.add_child(none_label)

	var right_panel := PanelContainer.new()
	right_panel.theme_type_variation = "CardPanel"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.clip_contents = true
	split.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(right_scroll)

	detail_box = VBoxContainer.new()
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_box.add_theme_constant_override("separation", 6)
	right_scroll.add_child(detail_box)
	_render_detail()

func _render_detail() -> void:
	if detail_box == null:
		return
	_clear_children(detail_box)
	var cur: Dictionary = {}
	for entry in entries:
		var e: Dictionary = entry
		if int(e.enemy_id) == selected:
			cur = e
			break
	if cur.is_empty():
		var empty_label := Label.new()
		empty_label.text = "暂无敌人记录"
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", UITheme.MUTED)
		detail_box.add_child(empty_label)
		return

	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	detail_box.add_child(top)
	var hhead := HBoxContainer.new()
	hhead.add_theme_constant_override("separation", 12)
	top.add_child(hhead)
	hhead.add_child(_make_portrait_frame(cur, Vector2(136, 136)))

	var hinfo := VBoxContainer.new()
	hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_theme_constant_override("separation", 5)
	hhead.add_child(hinfo)

	var title := Label.new()
	title.text = str(cur.name)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.add_theme_font_size_override("font_size", 22)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(title)

	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 6)
	hinfo.add_child(pill_row)
	pill_row.add_child(_state_pill(str(cur.state)))
	pill_row.add_child(UIIcons.make_pill("已解析 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	var tier_int := int(cur.tier)
	var tier_bg := UITheme.RED_SOFT if tier_int >= 3 else (UITheme.GOLD_SOFT if tier_int == 2 else UITheme.AZURE_SOFT)
	var tier_fg := UITheme.RED if tier_int >= 3 else (UITheme.GOLD if tier_int == 2 else UITheme.CYAN)
	pill_row.add_child(UIIcons.make_pill(GambitFormatter.enemy_tier_label(tier_int), "crown" if tier_int >= 2 else "shield", tier_bg, tier_fg))

	var stats := Label.new()
	stats.text = "HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [int(cur.hp), int(cur.atk), int(cur.def), int(cur.spd), int(cur.act)]
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_theme_font_size_override("font_size", 14)
	stats.add_theme_color_override("font_color", UITheme.TEXT)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(stats)

	var weakness_row := UIIcons.make_weakness_row(cur.get("weaknesses", []), _player_element(), false)
	weakness_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(weakness_row)

	var def_id := int(cur.default_action_id)
	var default_name := GambitFormatter.enemy_action_name(c.data, def_id)
	var default_desc := GambitFormatter.enemy_action_summary(c.data, def_id)
	var default_label := Label.new()
	default_label.text = "[默认] → 【%s】%s" % [default_name, ("（%s）" % default_desc) if default_desc != "" else ""]
	default_label.add_theme_color_override("font_color", UITheme.MUTED)
	default_label.add_theme_font_size_override("font_size", 13)
	default_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	default_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(default_label)

	var rule_head := HBoxContainer.new()
	rule_head.add_theme_constant_override("separation", 8)
	detail_box.add_child(rule_head)
	rule_head.add_child(UIIcons.make_section_header("行动规则", "format-list-bulleted", UITheme.GOLD, 16))
	var rule_spacer := Control.new()
	rule_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_head.add_child(rule_spacer)
	rule_head.add_child(UIIcons.make_pill("已记录 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "eye", UITheme.AZURE_SOFT, UITheme.CYAN))

	for row in (cur.get("rules", []) as Array):
		var rule: Dictionary = row
		var rule_row := PanelContainer.new()
		rule_row.theme_type_variation = "SubPanel"
		detail_box.add_child(rule_row)
		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 3)
		rule_row.add_child(rv)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 7)
		rv.add_child(rh)
		var revealed := bool(rule.revealed)
		rh.add_child(UIIcons.make_icon("check-circle" if revealed else "lock", 16, UITheme.GREEN if revealed else UITheme.MUTED))
		var rule_label := Label.new()
		if revealed:
			rule_label.text = "[%d] %s" % [int(rule.slot) + 1, str(rule.text)]
			rule_label.add_theme_color_override("font_color", UITheme.TEXT)
		else:
			rule_label.text = "[%d] [未解析] ？？？ → ？？？" % [int(rule.slot) + 1]
			rule_label.add_theme_color_override("font_color", UITheme.MUTED)
		rule_label.add_theme_font_size_override("font_size", 14)
		rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(rule_label)
		var rdesc := str(rule.get("desc", ""))
		if revealed and rdesc != "":
			var dl := Label.new()
			dl.text = "效果：%s" % rdesc
			dl.add_theme_font_size_override("font_size", 12)
			dl.add_theme_color_override("font_color", UITheme.MUTED)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rv.add_child(dl)

	if bool(cur.completed):
		var memory_label := Label.new()
		memory_label.text = "记忆馈赠（携带时生效）：终伤 +%d％ / 受伤 -%d％" % [int(cur.seen_count) * 5, int(cur.seen_count) * 5]
		memory_label.add_theme_color_override("font_color", UITheme.CYAN)
		memory_label.add_theme_font_size_override("font_size", 13)
		memory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		memory_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_child(memory_label)

func _state_pill(state: String) -> PanelContainer:
	match state:
		"COMPLETE":
			return UIIcons.make_pill("已完全记录（完）", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN)
		"MET":
			return UIIcons.make_pill("已遭遇", "eye", UITheme.AZURE_SOFT, UITheme.CYAN)
	return UIIcons.make_pill("未遭遇", "help-circle-outline", UITheme.SUB, UITheme.MUTED)

func _make_portrait_frame(enemy: Dictionary, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.custom_minimum_size = size
	p.clip_contents = true
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	p.add_child(margin)
	var art := Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	margin.add_child(art)
	PortraitLoader.apply_monster(art, enemy)
	return p