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
		"UNMET": return "未遭遇"
		"MET": return "已遭遇"
		"COMPLETE": return "已完全记录（完）"
	return str(e.state)

func set_filter(a: int) -> void:
	act_filter = a
	_build()

func select_enemy(eid: int) -> void:
	selected = eid
	for key in enemy_buttons.keys():
		var b := enemy_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if int(key) == selected else "SecondaryButton"
	_render_detail()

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
	var filter_names: Array[String] = ["全部", "第1幕", "第2幕", "第3幕"]
	for a in range(4):
		var fb := Button.new()
		fb.text = filter_names[a]
		fb.custom_minimum_size = Vector2(110, 34)
		fb.theme_type_variation = "PrimaryButton" if a == act_filter else "SecondaryButton"
		var act_idx: int = int(a)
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

	list_scroll = ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_child(list_scroll)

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

	var title := Label.new()
	title.text = "%s ｜ %s ｜ 已解析 %d/%d" % [str(cur.name), _state_text(cur), int(cur.seen_count), int(cur.total_rules)]
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.add_theme_font_size_override("font_size", 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(title)

	var stats := Label.new()
	stats.text = "HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [int(cur.hp), int(cur.atk), int(cur.def), int(cur.spd), int(cur.act)]
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(stats)

	var default_name := "默认行动"
	for row in (c.data.load_table("actions") as Array):
		var action_row: Dictionary = row
		if int(action_row.id) == int(cur.default_action_id):
			default_name = str(action_row.name)
			break
	var default_label := Label.new()
	default_label.text = "[默认] → %s" % default_name
	default_label.add_theme_color_override("font_color", UITheme.MUTED)
	default_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	default_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hinfo.add_child(default_label)

	for row in (cur.get("rules", []) as Array):
		var rule: Dictionary = row
		var rule_label := Label.new()
		if bool(rule.revealed):
			rule_label.text = "[%d] %s" % [int(rule.slot) + 1, str(rule.text)]
			rule_label.add_theme_color_override("font_color", UITheme.TEXT)
		else:
			rule_label.text = "[未解析] ？？？ → ？？？"
			rule_label.add_theme_color_override("font_color", UITheme.MUTED)
		rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_child(rule_label)

	if bool(cur.completed):
		var memory_label := Label.new()
		memory_label.text = "记忆加成：终伤+%d％ / 受伤-%d％" % [int(cur.seen_count) * 5, int(cur.seen_count) * 5]
		memory_label.add_theme_color_override("font_color", UITheme.CYAN)
		memory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		memory_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_box.add_child(memory_label)
