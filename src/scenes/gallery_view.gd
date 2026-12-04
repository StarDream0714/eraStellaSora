extends Control

const PARTNER_IDS := ["laru", "caramel", "chitose", "natsuka", "xiaohe"]

const CompendiumViewScript := preload("res://src/scenes/components/compendium_view.gd")

var c: GameController
var tab: int = 0
var selected_enemy: int = 1
var enemy_filter: int = 0
var list_scroll: ScrollContainer = null
var enemy_buttons: Dictionary = {}
var detail_box: VBoxContainer = null
var selected_partner: String = "laru"

func setup(ctrl: GameController) -> void:
	c = ctrl
	selected_partner = c.current_partner_id() if c != null else "laru"
	if selected_partner == "":
		selected_partner = "laru"
	_build()

func open_ending(eid: String) -> void:
	var ending_key: String = str({"wind_at_summit": "ending_01_normal", "place_to_return": "ending_02_true", "star_track": "ending_03_special"}.get(eid, ""))
	if ending_key != "":
		DialogicStoryBridge.play_partner_timeline(selected_partner, ending_key, c._dialogic_ctx(selected_partner))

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
	var ending_count := c.meta.get_partner_endings(selected_partner).size() if c.meta != null else c.tower.meta.endings_unlocked.size()
	header.add_child(UIIcons.make_pill("结局 %d / 3" % ending_count, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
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
		card_v.add_child(_make_partner_switch_bar())
		var bond_header := HBoxContainer.new()
		bond_header.add_theme_constant_override("separation", 10)
		card_v.add_child(bond_header)
		bond_header.add_child(UIIcons.make_section_header("羁绊回想", "heart", UITheme.GOLD, 18))
		card_v.add_child(_make_hint_card("好感提升途径：营火夜谈、星塔商店购买精美礼物（250 币，好感 +12）、击败首领及部分随机事件。达标后自动触发对应羁绊剧情与加成，并按搭档分别收录。", "information", UITheme.GOLD_SOFT, UITheme.GOLD))
		card_v.add_child(scroll)
		var bond_meta := [
			{"cond": "当前搭档好感达到 20（羁绊 LV1）时自动触发。", "mech": "习得额外技能《声东击西》；解锁「默契补拍」（能量不足时强行响应，每场 1 次，LV4 前与羁绊守护共享次数）。"},
			{"cond": "当前搭档好感达到 40（羁绊 LV2）时自动触发。", "mech": "解锁「战前默契」（每场战斗开战时初始能量 +20）。"},
			{"cond": "当前搭档好感达到 60（羁绊 LV3）时自动触发。", "mech": "习得额外技能《分散注意》；解锁「羁绊守护」（受致命伤当回合锁 1 HP，每场 1 次，LV4 前与默契补拍共享次数）。"},
			{"cond": "当前搭档好感达到 80（羁绊 LV4）时自动触发。", "mech": "「默契补拍」与「羁绊守护」拆分，每场战斗各自独立触发 1 次。"},
			{"cond": "当前搭档好感达到 100（羁绊 LV5）时自动触发。", "mech": "获得专属秘纹《星光的印记》，基础魔王指令由 1 升至 2；同时是结局 2、结局 3 与「既视感的彼端」的好感前置。"},
		]
		for lv in range(1, 6):
			var lv_idx: int = int(lv)
			var unlocked := c.meta.get_partner_bond_max(selected_partner) >= lv_idx
			var info: Dictionary = bond_meta[lv_idx - 1]
			cv.add_child(_make_collection_row("羁绊 LV%d 章节" % lv_idx, "heart", "已解锁" if unlocked else "尚未解锁", unlocked, func() -> void: DialogicStoryBridge.play_partner_timeline(selected_partner, "bond_lv%d" % lv_idx, c._dialogic_ctx(selected_partner)), "", str(info.cond), str(info.mech)))
		var truth_unlocked: bool = c.meta.has_partner_truth_seen(selected_partner)
		var truth_cb := Callable()
		if truth_unlocked:
			truth_cb = func() -> void: DialogicStoryBridge.play_partner_timeline(selected_partner, "truth_deja_vu", c._dialogic_ctx(selected_partner))
		cv.add_child(_make_collection_row("★ 既视感的彼端", "star-four-points", "已解锁" if truth_unlocked else "尚未解锁", truth_unlocked, truth_cb, "", "第 2 次及以上尝试（已进入过白色房间）＋ 携带【记忆馈赠】出发 ＋ 当前搭档好感达到 100 触发 LV5 时紧接自动触发。", "每位搭档独立收录一次；若在白色房间选择【封存记忆馈赠】出发，则本局满好感不会触发本事件。"))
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
		card_v.add_child(_make_partner_switch_bar())
		card_v.add_child(UIIcons.make_section_header("结局收录", "star-four-points", UITheme.GOLD, 18))
		card_v.add_child(_make_hint_card("击败 20F 最终首领后按优先级结算：结局 3（特殊结局） ＞ 结局 2（真结局） ＞ 结局 1（普通结局）。【记忆馈赠】指白色房间提供的初始辉光币与已解析敌人规则加伤/减伤。", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
		card_v.add_child(scroll)
		var ending_rows := [
			{"id": "star_track", "name": "未曾坠落的星轨", "sub": "特殊结局（结局 3）", "cond": "未携带【记忆馈赠】（首次探索，或在白色房间选择【封存记忆馈赠】出发）＋ 好感达到 100 ＋ 本局零战败重试通关 20F（与尝试次数无关）。", "mech": "最高优先级结局。不依赖白色房间增减伤与出发赠币，以纯粹一命满好感攻略星塔达成；战斗中战败后使用「重试」将记为曾战败重试，无法进入本结局。"},
			{"id": "place_to_return", "name": "一起回去的地方", "sub": "真结局（结局 2）", "cond": "好感达到 100 通关 20F，且未满足结局 3 条件（例如携带了【记忆馈赠】，或本局曾战败重试）。", "mech": "次优先级结局。任意尝试次数均可触发，携带【记忆馈赠】或使用战败重试调整战术通关时，只要满好感即可达成。"},
			{"id": "wind_at_summit", "name": "塔顶的风", "sub": "普通结局（结局 1）", "cond": "好感低于 100 通关 20F（无论是否携带【记忆馈赠】、是否战败重试或第几次尝试）。", "mech": "基础通关结局。通关后同样记录敌人档案并进入白色房间，开启后续尝试与【记忆馈赠】机制。"},
		]
		for er in ending_rows:
			var eid := str(er.id)
			var unlocked := c.meta.get_partner_endings(selected_partner).has(eid)
			var row_title := ("%s · %s" % [str(er.name), str(er.sub)]) if unlocked else ("？？？ · %s" % str(er.sub))
			cv.add_child(_make_collection_row(row_title, "star-four-points", "已收录" if unlocked else "尚未解锁", unlocked, func() -> void: open_ending(eid), "", str(er.cond), str(er.mech)))

	UIMotion.enter_page(self)

func _partner_name(partner_id: String) -> String:
	return c.data.partner_name(partner_id) if c != null else partner_id

func _switch_partner(partner_id: String) -> void:
	if partner_id == selected_partner:
		return
	selected_partner = partner_id
	_build()

func _make_partner_switch_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "PartnerSwitcher"
	bar.add_theme_constant_override("separation", 6)
	var caption := Label.new()
	caption.text = "搭档"
	caption.add_theme_font_size_override("font_size", 13)
	caption.add_theme_color_override("font_color", UITheme.MUTED)
	bar.add_child(caption)
	for raw_pid in PARTNER_IDS:
		var partner_id := str(raw_pid)
		var b := Button.new()
		b.text = _partner_name(partner_id)
		b.icon = UIIcons.partner_avatar_texture(partner_id)
		b.add_theme_constant_override("icon_max_width", 22)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "PrimaryButton" if partner_id == selected_partner else "SecondaryButton"
		b.tooltip_text = "查看 %s 的羁绊与结局" % _partner_name(partner_id)
		var captured_pid := partner_id
		b.pressed.connect(func() -> void: _switch_partner(captured_pid))
		bar.add_child(b)
	return bar

func _make_hint_card(text: String, icon_name: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.35)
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
	h.add_child(UIIcons.make_icon(icon_name, 15, fg))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", fg)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p

func _make_collection_row(label_text: String, icon_name: String, status: String, unlocked: bool, cb: Callable, portrait_key: String = "", condition_text: String = "", mechanism_text: String = "") -> PanelContainer:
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
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 3)
	h.add_child(mid)
	var l := Label.new()
	l.text = label_text
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", UITheme.TEXT if unlocked else UITheme.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(l)
	if condition_text != "":
		var cond := Label.new()
		cond.text = "触发条件：" + condition_text
		cond.add_theme_font_size_override("font_size", 12)
		cond.add_theme_color_override("font_color", UITheme.CYAN)
		cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_child(cond)
	if mechanism_text != "":
		var mech := Label.new()
		mech.text = "机制说明：" + mechanism_text
		mech.add_theme_font_size_override("font_size", 12)
		mech.add_theme_color_override("font_color", UITheme.MUTED)
		mech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_child(mech)
	var status_pill := UIIcons.make_pill(status, "lock-open" if unlocked else "lock", UITheme.GREEN_SOFT if unlocked else UITheme.SUB, UITheme.GREEN if unlocked else UITheme.MUTED)
	status_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(status_pill)
	var b := Button.new()
	b.text = "查看"
	b.custom_minimum_size = Vector2(88, 34)
	b.theme_type_variation = "SecondaryButton"
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	hinfo.add_child(UIIcons.make_weakness_row(cur.get("weaknesses", []), c.data.partner_element(selected_partner), false))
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
