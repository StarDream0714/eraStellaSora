extends Control

const CompendiumViewScript := preload("res://src/scenes/components/compendium_view.gd")

var c: GameController
var tab: int = 0
var selected_enemy: int = 1
var enemy_filter: int = 0
var list_scroll: ScrollContainer = null
var enemy_buttons: Dictionary = {}
var detail_box: VBoxContainer = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func open_ending(eid: String) -> void:
	var ending_key: String = str({"wind_at_summit": "ending_01_normal", "place_to_return": "ending_02_true", "star_track": "ending_03_special"}.get(eid, ""))
	if ending_key != "":
		DialogicStoryBridge.play_partner_timeline("laru", ending_key, c._dialogic_ctx())

func _on_try_dialogic_prototype() -> void:
	if c == null:
		return
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"bond_lv1",
		{
			"master_name": str(c.pending_master_name),
			"bond_banner": "【羁绊 LV1 解锁】默契补拍（能量不足时强行响应，每场 1 次）；习得额外技能「声东击西」",
		}
	)

func _state_cn(s: String) -> String:
	match s:
		"UNMET":
			return "未遭遇"
		"MET":
			return "已遭遇"
		"COMPLETE":
			return "已完全记录（完）"
	return s

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func select_enemy(eid: int) -> void:
	# Keep the exact scroll position while re-rendering the detail pane.
	var keep_scroll: int = list_scroll.scroll_vertical if list_scroll != null else 0
	selected_enemy = eid
	for key in enemy_buttons.keys():
		var b := enemy_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if int(key) == selected_enemy else "SecondaryButton"
	_render_detail()
	if list_scroll != null:
		list_scroll.scroll_vertical = keep_scroll

func _build() -> void:
	var bg := get_node_or_null("StellaBackdrop")
	for x in get_children():
		if x == bg:
			continue
		remove_child(x)
		x.queue_free()
	if bg == null:
		StellaBackdrop.attach(self, "white_room")
	list_scroll = null
	enemy_buttons.clear()
	detail_box = null

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	# ── Bright celestial header ────────────────────────────────
	var head_card := PanelContainer.new()
	head_card.theme_type_variation = "CardPanel"
	v.add_child(head_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	head_card.add_child(hv)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	hv.add_child(header)
	var back := Button.new()
	back.text = "← 返回白色房间"
	back.custom_minimum_size = Vector2(150, 38)
	back.theme_type_variation = "SecondaryButton"
	back.set_meta("sfx_key", "cancel")
	back.pressed.connect(func() -> void: c.show_white_room())
	header.add_child(back)
	header.add_child(UIIcons.make_section_header("图鉴与回忆", "book-open-variant", UITheme.GOLD, 26))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(head_spacer)
	var full := c.tower.meta.get_fully_seen_enemy_count(c.data.enemies())
	var total := c.data.enemies().size()
	header.add_child(UIIcons.make_pill("完全记录 %d / %d" % [full, total], "book-open-variant", UITheme.GREEN_SOFT, UITheme.GREEN))
	header.add_child(UIIcons.make_pill("结局 %d / 3" % c.tower.meta.endings_unlocked.size(), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	var subtitle := Label.new()
	subtitle.text = "白色房间收藏着每一次旅途留下的星光：敌人、潜能、技能、秘纹全图鉴，以及羁绊回想、员工档案与结局收录。"
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", UITheme.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(subtitle)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	v.add_child(tabs)
	var tab_names: Array[String] = ["敌人图鉴", "潜能图鉴", "技能图鉴", "秘纹图鉴", "羁绊回想", "员工档案", "结局收录"]
	for i in range(7):
		var tab_idx: int = int(i)
		var b := Button.new()
		b.text = tab_names[i]
		b.custom_minimum_size = Vector2(120, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "PrimaryButton" if tab_idx == tab else "SecondaryButton"
		b.pressed.connect(func() -> void:
			tab = tab_idx
			_build())
		tabs.add_child(b)

	if tab == 0:
		var filters := HBoxContainer.new()
		filters.add_theme_constant_override("separation", 8)
		v.add_child(filters)
		var filter_names: Array[String] = ["全部", "第1幕", "第2幕", "第3幕"]
		for fi in range(4):
			var fidx: int = int(fi)
			var fb := Button.new()
			fb.text = filter_names[fi]
			fb.custom_minimum_size = Vector2(120, 34)
			fb.theme_type_variation = "PrimaryButton" if fidx == enemy_filter else "SecondaryButton"
			fb.pressed.connect(func() -> void:
				enemy_filter = fidx
				_build())
			filters.add_child(fb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(row)

		var leftp := PanelContainer.new()
		leftp.theme_type_variation = "CardPanel"
		leftp.custom_minimum_size = Vector2(360, 0)
		leftp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		leftp.clip_contents = true
		row.add_child(leftp)
		var leftv := VBoxContainer.new()
		leftv.add_theme_constant_override("separation", 6)
		leftp.add_child(leftv)
		var left_head := HBoxContainer.new()
		left_head.add_theme_constant_override("separation", 8)
		leftv.add_child(left_head)
		left_head.add_child(UIIcons.make_section_header("遭遇记录", "format-list-bulleted", UITheme.GOLD, 17))
		var left_spacer := Control.new()
		left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_head.add_child(left_spacer)
		left_head.add_child(UIIcons.make_pill("点击查看", "eye", UITheme.AZURE_SOFT, UITheme.CYAN))
		list_scroll = ScrollContainer.new()
		list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		leftv.add_child(list_scroll)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 4)
		list_scroll.add_child(lv)
		for entry in c.tower.white_room.get_bestiary_list(c.tower.meta):
			var e: Dictionary = entry
			if enemy_filter > 0 and int(e.act) != enemy_filter:
				continue
			var eid := int(e.enemy_id)
			var b := Button.new()
			b.text = "%s%s" % [str(e.name), "（完）" if bool(e.completed) else ""]
			b.custom_minimum_size = Vector2(300, 38)
			b.theme_type_variation = "PrimaryButton" if eid == selected_enemy else "SecondaryButton"
			b.add_theme_color_override("font_color", UITheme.DISABLED if str(e.state) == "UNMET" else (UITheme.GOLD if bool(e.completed) else UITheme.TEXT))
			b.pressed.connect(func() -> void: select_enemy(eid))
			lv.add_child(b)
			enemy_buttons[eid] = b

		var rightp := PanelContainer.new()
		rightp.theme_type_variation = "CardPanel"
		rightp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rightp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rightp.clip_contents = true
		row.add_child(rightp)
		var right_scroll := ScrollContainer.new()
		right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rightp.add_child(right_scroll)
		detail_box = VBoxContainer.new()
		detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_theme_constant_override("separation", 6)
		right_scroll.add_child(detail_box)
		_render_detail()
		UIMotion.enter_page(self)
		UIMotion.stagger_children(lv, 0.03)
		return

	if tab >= 1 and tab <= 3:
		var comp_card := PanelContainer.new()
		comp_card.theme_type_variation = "CardPanel"
		comp_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		comp_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		comp_card.clip_contents = true
		v.add_child(comp_card)
		var comp_mode := "potentials"
		if tab == 2:
			comp_mode = "skills"
		elif tab == 3:
			comp_mode = "chips"
		var comp: Node = CompendiumViewScript.new()
		if comp != null:
			comp.name = "CompendiumView"
			var comp_ctrl := comp as Control
			if comp_ctrl != null:
				comp_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				comp_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
			comp_card.add_child(comp)
			comp.call("setup", c, comp_mode)
		UIMotion.enter_page(self)
		return

	var card := PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	v.add_child(card)
	var card_v := VBoxContainer.new()
	card_v.add_theme_constant_override("separation", 8)
	card.add_child(card_v)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cv := VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 8)
	scroll.add_child(cv)

	if tab == 4:
		var bond_header := HBoxContainer.new()
		bond_header.add_theme_constant_override("separation", 10)
		card_v.add_child(bond_header)
		bond_header.add_child(UIIcons.make_section_header("羁绊回想", "heart", UITheme.GOLD, 18))
		var bond_spacer := Control.new()
		bond_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bond_header.add_child(bond_spacer)
		var proto_btn := Button.new()
		proto_btn.text = "★ 试看 Dialogic 演出（LV1）"
		proto_btn.custom_minimum_size = Vector2(260, 36)
		proto_btn.theme_type_variation = "PrimaryButton"
		proto_btn.pressed.connect(_on_try_dialogic_prototype)
		bond_header.add_child(proto_btn)
		card_v.add_child(scroll)
		for lv in range(1, 6):
			var lv_idx: int = int(lv)
			var unlocked := c.tower.meta.bond_lv_max_seen >= lv_idx
			cv.add_child(_make_collection_row("羁绊 LV%d 章节" % lv_idx, "heart", "已解锁" if unlocked else "尚未解锁", unlocked, func() -> void: DialogicStoryBridge.play_partner_timeline("laru", "bond_lv%d" % lv_idx, c._dialogic_ctx())))
		var truth_unlocked: bool = c.tower.meta.truth_event_seen
		var truth_cb := Callable()
		if truth_unlocked:
			truth_cb = func() -> void: DialogicStoryBridge.play_partner_timeline("laru", "truth_deja_vu", c._dialogic_ctx())
		cv.add_child(_make_collection_row("★ 既视感的彼端", "star-four-points", "已解锁" if truth_unlocked else "尚未解锁", truth_unlocked, truth_cb))
	elif tab == 5:
		card_v.add_child(UIIcons.make_section_header("员工档案", "account-group", UITheme.GOLD, 18))
		card_v.add_child(scroll)
		var emp_names: Array[String] = ["贝缇丽", "波西亚", "珀尔娜", "维嘉尔"]
		var emp_events: Array = c.data.load_table("milestones").get("employee_events", [])
		for eid in range(1, 5):
			var emp_dict: Dictionary = emp_events[eid - 1] if (eid - 1) < emp_events.size() else {}
			var emp_name: String = str(emp_dict.get("name", emp_names[eid - 1]))
			var steps_arr: Array = emp_dict.get("steps", [])
			for ch in range(1, 4):
				var key := "emp%d_ch%d" % [eid, ch]
				var seen := bool(c.tower.meta.employee_chapters_seen.get(key, false))
				var step_dict: Dictionary = steps_arr[ch - 1] if (ch - 1) < steps_arr.size() else {}
				var step_title: String = str(step_dict.get("title", ""))
				var row_title: String = "%s · 第%d章%s" % [emp_name, ch, (" · %s" % step_title) if (seen and step_title != "") else ""]
				var cb := Callable()
				if seen:
					var ceid := eid
					var cch := ch
					cb = func() -> void: DialogicStoryBridge.play_employee_timeline(ceid, cch, c._dialogic_ctx())
				cv.add_child(_make_collection_row(row_title, "account", "已解锁" if seen else "尚未解锁", seen, cb, "emp%d" % eid))
	else:
		card_v.add_child(UIIcons.make_section_header("结局收录", "star-four-points", UITheme.GOLD, 18))
		card_v.add_child(scroll)
		for e in [["star_track", "未曾坠落的星轨"], ["place_to_return", "一起回去的地方"], ["wind_at_summit", "塔顶的风"]]:
			var eid := str(e[0])
			var unlocked := c.tower.meta.endings_unlocked.has(eid)
			cv.add_child(_make_collection_row(str(e[1]) if unlocked else "？？？", "star-four-points", "已收录" if unlocked else "尚未解锁", unlocked, func() -> void: open_ending(eid)))

	UIMotion.enter_page(self)

func _make_collection_row(label_text: String, icon_name: String, status: String, unlocked: bool, cb: Callable, portrait_key: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	if portrait_key != "":
		var thumb := Control.new()
		thumb.custom_minimum_size = Vector2(36, 36)
		thumb.clip_contents = true
		thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		PortraitLoader.apply_portrait(thumb, portrait_key, "", "")
		if not unlocked:
			thumb.modulate = Color(0.7, 0.75, 0.85, 0.55)
		h.add_child(thumb)
	else:
		h.add_child(UIIcons.make_icon(icon_name, 20, UITheme.GOLD if unlocked else UITheme.DISABLED))
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UITheme.TEXT if unlocked else UITheme.DISABLED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(UIIcons.make_pill(status, "lock-open" if unlocked else "lock", UITheme.GREEN_SOFT if unlocked else UITheme.SUB, UITheme.GREEN if unlocked else UITheme.MUTED))
	var b := Button.new()
	b.text = "查看"
	b.custom_minimum_size = Vector2(88, 34)
	b.theme_type_variation = "SecondaryButton"
	b.disabled = not unlocked or not cb.is_valid()
	if cb.is_valid():
		b.pressed.connect(cb)
	h.add_child(b)
	return p

func _render_detail() -> void:
	if detail_box == null:
		return
	_clear_children(detail_box)
	var cur: Dictionary = c.tower.white_room.get_enemy_entry(selected_enemy, c.tower.meta)
	if cur.is_empty():
		var empty_label := Label.new()
		empty_label.text = "暂无敌人记录"
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_color_override("font_color", UITheme.MUTED)
		detail_box.add_child(empty_label)
		return

	var detail_head := HBoxContainer.new()
	detail_head.add_theme_constant_override("separation", 8)
	detail_box.add_child(detail_head)
	detail_head.add_child(UIIcons.make_section_header("敌人档案", "book-open-variant", UITheme.GOLD, 18))
	var detail_spacer := Control.new()
	detail_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_head.add_child(detail_spacer)
	detail_head.add_child(UIIcons.make_pill("第 %d 幕" % int(cur.act), "map-marker", UITheme.AZURE_SOFT, UITheme.CYAN))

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

	var et := Label.new()
	et.text = str(cur.name)
	et.add_theme_color_override("font_color", UITheme.GOLD)
	et.add_theme_font_size_override("font_size", 22)
	et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinfo.add_child(et)
	var pill_row := HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 6)
	hinfo.add_child(pill_row)
	pill_row.add_child(_state_pill(str(cur.state)))
	pill_row.add_child(UIIcons.make_pill("已解析 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	var tier_int := int(cur.tier)
	var tier_bg := UITheme.RED_SOFT if tier_int >= 3 else (UITheme.GOLD_SOFT if tier_int == 2 else UITheme.AZURE_SOFT)
	var tier_fg := UITheme.RED if tier_int >= 3 else (UITheme.GOLD if tier_int == 2 else UITheme.CYAN)
	pill_row.add_child(UIIcons.make_pill(GambitFormatter.enemy_tier_label(tier_int), "crown" if tier_int >= 2 else "shield", tier_bg, tier_fg))
	var es := Label.new()
	es.text = "HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [int(cur.hp), int(cur.atk), int(cur.def), int(cur.spd), int(cur.act)]
	es.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	es.add_theme_font_size_override("font_size", 14)
	es.add_theme_color_override("font_color", UITheme.TEXT)
	hinfo.add_child(es)
	var def_id := int(cur.default_action_id)
	var dan := GambitFormatter.enemy_action_name(c.data, def_id)
	var ddesc := GambitFormatter.enemy_action_summary(c.data, def_id)
	var dl := Label.new()
	dl.text = "[默认] → 【%s】%s" % [dan, ("（%s）" % ddesc) if ddesc != "" else ""]
	dl.add_theme_color_override("font_color", UITheme.MUTED)
	dl.add_theme_font_size_override("font_size", 13)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinfo.add_child(dl)

	var rule_head := HBoxContainer.new()
	rule_head.add_theme_constant_override("separation", 8)
	detail_box.add_child(rule_head)
	rule_head.add_child(UIIcons.make_section_header("行动规则", "format-list-bulleted", UITheme.GOLD, 16))
	var rule_spacer := Control.new()
	rule_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule_head.add_child(rule_spacer)
	rule_head.add_child(UIIcons.make_pill("已记录 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "eye", UITheme.AZURE_SOFT, UITheme.CYAN))

	for rr in cur.rules:
		var row := PanelContainer.new()
		row.theme_type_variation = "SubPanel"
		detail_box.add_child(row)
		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 3)
		row.add_child(rv)
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 7)
		rv.add_child(rh)
		var revealed := bool(rr.revealed)
		rh.add_child(UIIcons.make_icon("check-circle" if revealed else "lock", 16, UITheme.GREEN if revealed else UITheme.MUTED))
		var l := Label.new()
		if revealed:
			l.text = "[%d] %s" % [int(rr.slot) + 1, str(rr.text)]
			l.add_theme_color_override("font_color", UITheme.TEXT)
		else:
			l.text = "[%d] [未解析] ？？？ → ？？？" % [int(rr.slot) + 1]
			l.add_theme_color_override("font_color", UITheme.MUTED)
		l.add_theme_font_size_override("font_size", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(l)
		var rdesc := str(rr.get("desc", ""))
		if revealed and rdesc != "":
			var dlabel := Label.new()
			dlabel.text = "效果：%s" % rdesc
			dlabel.add_theme_font_size_override("font_size", 12)
			dlabel.add_theme_color_override("font_color", UITheme.MUTED)
			dlabel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rv.add_child(dlabel)

	if bool(cur.completed):
		var memory_label := Label.new()
		memory_label.text = "记忆加成：终伤 +%d％ / 受伤 -%d％" % [int(cur.seen_count) * 5, int(cur.seen_count) * 5]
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
