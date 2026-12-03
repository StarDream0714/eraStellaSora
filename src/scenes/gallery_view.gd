extends Control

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
	var fn: String = str({"star_track": "GENERIC_SCENE_15", "place_to_return": "GENERIC_SCENE_14", "wind_at_summit": "GENERIC_SCENE_13"}.get(eid, ""))
	if fn != "":
		c.show_story_overlay_function(fn)

func _state_cn(s: String) -> String:
	match s:
		"UNMET": return "未遭遇"
		"MET": return "已遭遇"
		"COMPLETE": return "已完全记录（完）"
	return s

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func select_enemy(eid: int) -> void:
	selected_enemy = eid
	for key in enemy_buttons.keys():
		var b := enemy_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if int(key) == selected_enemy else "SecondaryButton"
	_render_detail()

func _build() -> void:
	_clear_children(self)
	list_scroll = null
	enemy_buttons.clear()
	detail_box = null
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 16)
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var header := HBoxContainer.new()
	v.add_child(header)
	var back := Button.new()
	back.text = "返回白色房间"
	back.custom_minimum_size = Vector2(160, 38)
	back.pressed.connect(func() -> void: c.show_white_room())
	header.add_child(back)
	var t := Label.new()
	t.text = "  记忆回廊"
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", UITheme.GOLD)
	header.add_child(t)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	for i in range(4):
		var b := Button.new()
		b.text = ["敌人图鉴", "羁绊回想", "员工档案", "结局收录"][i]
		b.custom_minimum_size = Vector2(150, 38)
		b.theme_type_variation = "PrimaryButton" if i == tab else "SecondaryButton"
		var tab_idx: int = int(i)
		b.pressed.connect(func() -> void: tab = tab_idx; _build())
		tabs.add_child(b)
	if tab == 0:
		var filters := HBoxContainer.new()
		filters.add_theme_constant_override("separation", 8)
		v.add_child(filters)
		for fi in range(4):
			var fb := Button.new()
			fb.text = ["全部", "第1幕", "第2幕", "第3幕"][fi]
			fb.custom_minimum_size = Vector2(120, 34)
			fb.theme_type_variation = "PrimaryButton" if fi == enemy_filter else "SecondaryButton"
			var fidx: int = int(fi)
			fb.pressed.connect(func() -> void: enemy_filter = fidx; _build())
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
		list_scroll = ScrollContainer.new()
		list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		leftp.add_child(list_scroll)
		var lv := VBoxContainer.new()
		lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lv.add_theme_constant_override("separation", 4)
		list_scroll.add_child(lv)
		for e in c.tower.white_room.get_bestiary_list(c.tower.meta):
			if enemy_filter > 0 and int(e.act) != enemy_filter:
				continue
			var b := Button.new()
			b.text = "%s%s" % [e.name, "（完）" if e.completed else ""]
			b.custom_minimum_size = Vector2(300, 38)
			var eid := int(e.enemy_id)
			b.theme_type_variation = "PrimaryButton" if eid == selected_enemy else "SecondaryButton"
			b.add_theme_color_override("font_color", UITheme.DISABLED if e.state == "UNMET" else (UITheme.GOLD if e.completed else UITheme.TEXT))
			b.pressed.connect(func() -> void: select_enemy(eid))
			lv.add_child(b)
			enemy_buttons[eid] = b
		var rightp := PanelContainer.new()
		rightp.theme_type_variation = "CardPanel"
		rightp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rightp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rightp.clip_contents = true
		row.add_child(rightp)
		detail_box = VBoxContainer.new()
		detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_theme_constant_override("separation", 6)
		rightp.add_child(detail_box)
		_render_detail()
		return
	var card := PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	v.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)
	if tab == 1:
		for lv in range(1, 6):
			var b := Button.new()
			b.text = "羁绊 LV%d 章节" % lv
			b.custom_minimum_size = Vector2(300, 40)
			b.disabled = c.tower.meta.bond_lv_max_seen < lv
			b.pressed.connect(func() -> void: c.show_story_overlay_function("KOJO_K1_SCENE_2"))
			cv.add_child(b)
		var tr := Button.new()
		tr.text = "★ 既视感的彼端"
		tr.custom_minimum_size = Vector2(300, 40)
		tr.disabled = not c.tower.meta.truth_event_seen
		cv.add_child(tr)
	elif tab == 2:
		for eid in range(1, 5):
			for ch in range(1, 4):
				var key := "emp%d_ch%d" % [eid, ch]
				var b := Button.new()
				b.text = "员工%d 第%d章" % [eid, ch]
				b.custom_minimum_size = Vector2(300, 38)
				b.disabled = not bool(c.tower.meta.employee_chapters_seen.get(key, false))
				cv.add_child(b)
	else:
		for e in [["star_track", "未曾坠落的星轨"], ["place_to_return", "一起回去的地方"], ["wind_at_summit", "塔顶的风"]]:
			var unlocked := c.tower.meta.endings_unlocked.has(e[0])
			var b := Button.new()
			b.text = e[1] if unlocked else "？？？"
			b.custom_minimum_size = Vector2(300, 40)
			b.disabled = not unlocked
			b.pressed.connect(func() -> void: open_ending(e[0]))
			cv.add_child(b)

func _render_detail() -> void:
	if detail_box == null:
		return
	_clear_children(detail_box)
	var cur: Dictionary = c.tower.white_room.get_enemy_entry(selected_enemy, c.tower.meta)
	var hhead := HBoxContainer.new()
	hhead.add_theme_constant_override("separation", 12)
	detail_box.add_child(hhead)
	var mart := Control.new()
	mart.custom_minimum_size = Vector2(128, 128)
	mart.clip_contents = true
	hhead.add_child(mart)
	PortraitLoader.apply_monster(mart, cur)
	var hinfo := VBoxContainer.new()
	hinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_theme_constant_override("separation", 4)
	hhead.add_child(hinfo)
	var et := Label.new()
	et.text = "%s ｜ %s ｜ 已解析 %d/%d" % [cur.name, _state_cn(cur.state), cur.seen_count, cur.total_rules]
	et.add_theme_color_override("font_color", UITheme.GOLD)
	et.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinfo.add_child(et)
	var es := Label.new()
	es.text = "HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [cur.hp, cur.atk, cur.def, cur.spd, cur.act]
	es.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinfo.add_child(es)
	var dan := "默认行动"
	for a in c.data.load_table("actions"):
		if int(a.id) == int(cur.default_action_id):
			dan = str(a.name)
			break
	var dl := Label.new()
	dl.text = "[默认] → %s" % dan
	dl.add_theme_color_override("font_color", UITheme.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hinfo.add_child(dl)
	for rr in cur.rules:
		var l := Label.new()
		l.text = "[%d] %s" % [int(rr.slot) + 1, str(rr.text)] if bool(rr.revealed) else "[未解析] ？？？ → ？？？"
		l.add_theme_color_override("font_color", UITheme.TEXT if bool(rr.revealed) else UITheme.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_child(l)
