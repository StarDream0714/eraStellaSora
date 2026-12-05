extends Control

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for x in get_children():
		x.queue_free()

	StellaBackdrop.attach(self, "tower")

	var m: MarginContainer = MarginContainer.new()
	m.name = "PrepMargins"
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	add_child(m)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	v.add_child(cols)

	var left: PanelContainer = PanelContainer.new()
	left.name = "PlayerPrepCard"
	left.theme_type_variation = "CardPanel"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	cols.add_child(left)

	var lv: VBoxContainer = VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left.add_child(lv)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	lv.add_child(header)

	var pid: String = c.current_partner_id()
	var pname: String = c.current_partner_name()
	var player_elem: String = c.data.partner_element(pid)
	header.add_child(_make_portrait_frame(Vector2(124, 116), pid, pname, "星塔搭档"))

	var hv: VBoxContainer = VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hv.add_theme_constant_override("separation", 5)
	header.add_child(hv)
	hv.add_child(UIIcons.make_section_header("我方战备 · %s" % pname, "shield", UITheme.CYAN, 20))

	var bar: Control = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	bar.setup("HP", c.run.hp, c.run.max_hp, "HpBar")
	hv.add_child(bar)

	var en_max: int = GambitFormatter.effective_en_max(c.run)
	var start_en: int = mini(en_max, c.run.temp_start_energy + (20 if c.run.bond_lv >= 2 else 0))
	var ebar: Control = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	ebar.setup("能量", start_en, en_max, "EnergyBar")
	hv.add_child(ebar)

	var player_pills: HBoxContainer = HBoxContainer.new()
	player_pills.add_theme_constant_override("separation", 8)
	hv.add_child(player_pills)
	player_pills.add_child(_make_stat_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [c.run.atk, c.run.def, c.run.spd], "sword-cross", UITheme.RED))
	player_pills.add_child(_make_stat_pill("暴击 %d％ ｜ 暴伤 %d％" % [c.run.crit, c.run.critdmg], "star-four-points", UITheme.GOLD))

	hv.add_child(_make_element_synergy_row(player_elem))

	var temp_row: HBoxContainer = HBoxContainer.new()
	temp_row.add_theme_constant_override("separation", 6)
	lv.add_child(temp_row)
	_add_temp(temp_row, "夜谈：下场终伤+%d％" % c.run.temp_dmg_bonus_pct, c.run.temp_dmg_bonus_pct > 0, UITheme.CYAN)
	_add_temp(temp_row, "处方：下场受伤-%d％" % c.run.temp_dmg_reduce_pct, c.run.temp_dmg_reduce_pct > 0, UITheme.CYAN)
	_add_temp(temp_row, "下场初始能量+%d" % c.run.temp_start_energy, c.run.temp_start_energy > 0, UITheme.GOLD)

	lv.add_child(UIIcons.make_section_header("战术规则（8 条）", "sword-cross", UITheme.GOLD, 18))
	var sc: ScrollContainer = ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sc)
	var rv: VBoxContainer = VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 4)
	sc.add_child(rv)
	for i in range(c.run.gambit_rules.size()):
		var rule = c.run.gambit_rules[i]
		var is_response: bool = GambitEvaluator.is_response(rule.cond1)
		var card: PanelContainer = PanelContainer.new()
		card.name = "PlayerRuleCard%d" % (i + 1)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		var idx_bg: Color
		var idx_fg: Color
		var body_color: Color
		if rule.enabled and is_response:
			sb.bg_color = Color("#FFFBF0")
			sb.border_color = Color("#ECD08A")
			idx_bg = UITheme.GOLD_SOFT
			idx_fg = UITheme.GOLD
			body_color = Color("#9A5B00")
		elif rule.enabled:
			sb.bg_color = Color("#F6FAFF")
			sb.border_color = Color("#CEE1F6")
			idx_bg = UITheme.AZURE_SOFT
			idx_fg = UITheme.CYAN
			body_color = UITheme.TEXT
		else:
			sb.bg_color = Color("#F4F7FB")
			sb.border_color = Color("#DFE7F1")
			idx_bg = Color("#E8EEF6")
			idx_fg = UITheme.DISABLED
			body_color = UITheme.DISABLED
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(9)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		card.add_theme_stylebox_override("panel", sb)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		row.add_child(_make_rule_index_pill("%d" % (i + 1), idx_bg, idx_fg))
		var rl: Label = Label.new()
		rl.text = GambitFormatter.rule_line(c.data, c.run, i, rule).replace("%", "％")
		rl.add_theme_font_size_override("font_size", 13)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.add_theme_color_override("font_color", body_color)
		row.add_child(rl)
		rv.add_child(card)

	var right: PanelContainer = PanelContainer.new()
	right.name = "EnemyPrepCard"
	right.theme_type_variation = "CardPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	cols.add_child(right)

	var rv2: VBoxContainer = VBoxContainer.new()
	rv2.add_theme_constant_override("separation", 6)
	right.add_child(rv2)

	var e: Dictionary = c.enemy()
	var ehead: HBoxContainer = HBoxContainer.new()
	ehead.add_theme_constant_override("separation", 10)
	rv2.add_child(ehead)

	ehead.add_child(_make_portrait_frame_monster(Vector2(124, 116), e))

	var eiv: VBoxContainer = VBoxContainer.new()
	eiv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eiv.add_theme_constant_override("separation", 5)
	ehead.add_child(eiv)

	var name_l: Label = Label.new()
	name_l.text = "%s ｜ %s" % [e.get("name", ""), _tier(e)]
	name_l.add_theme_color_override("font_color", UITheme.GOLD)
	name_l.add_theme_font_size_override("font_size", 20)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eiv.add_child(name_l)

	var ehb: Control = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	ehb.setup("敌方HP", int(e.get("hp", 1)), int(e.get("hp", 1)), "EnemyHpBar")
	eiv.add_child(ehb)

	var tbar: Control = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	tbar.setup("韧性", 100, 100, "ToughnessBar")
	eiv.add_child(tbar)

	var enemy_pills: HBoxContainer = HBoxContainer.new()
	enemy_pills.add_theme_constant_override("separation", 8)
	eiv.add_child(enemy_pills)
	enemy_pills.add_child(_make_stat_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [int(e.get("atk", 0)), int(e.get("def", 0)), int(e.get("spd", 0))], "sword-cross", UITheme.RED))
	eiv.add_child(UIIcons.make_weakness_row(c.data.enemy_weaknesses(int(e.get("id", 0))), player_elem, false))

	var intel_head: HBoxContainer = HBoxContainer.new()
	intel_head.add_theme_constant_override("separation", 8)
	rv2.add_child(intel_head)
	intel_head.add_child(UIIcons.make_section_header("敌方行动情报", "eye", UITheme.GOLD, 18))
	var intel_spacer: Control = Control.new()
	intel_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intel_head.add_child(intel_spacer)
	var seen0: Array = c.tower.meta.enemy_seen_rules.get(str(e.get("id", 0)), [])
	intel_head.add_child(UIIcons.make_pill("已解析 %d/%d" % [seen0.size(), (e.get("rules", []) as Array).size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))

	var esc: ScrollContainer = ScrollContainer.new()
	esc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv2.add_child(esc)
	var elv: VBoxContainer = VBoxContainer.new()
	elv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elv.add_theme_constant_override("separation", 5)
	esc.add_child(elv)
	var seen: Array = c.tower.meta.enemy_seen_rules.get(str(e.get("id", 0)), [])
	var enemy_id: int = int(e.get("id", 0))
	var idx: int = 0
	for r in e.get("rules", []):
		var revealed: bool = seen.has(idx)
		var rule_panel: PanelContainer = PanelContainer.new()
		rule_panel.name = "EnemyRuleCard%d" % (idx + 1)
		rule_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var rsb: StyleBoxFlat = StyleBoxFlat.new()
		if revealed:
			rsb.bg_color = Color("#F4FAFF")
			rsb.border_color = Color("#B9D8F6")
		else:
			rsb.bg_color = Color("#F4F7FC")
			rsb.border_color = Color("#D5E2F1")
		rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(9)
		rsb.content_margin_left = 10
		rsb.content_margin_right = 10
		rsb.content_margin_top = 6
		rsb.content_margin_bottom = 6
		rule_panel.add_theme_stylebox_override("panel", rsb)
		elv.add_child(rule_panel)
		var rvb: VBoxContainer = VBoxContainer.new()
		rvb.add_theme_constant_override("separation", 3)
		rule_panel.add_child(rvb)
		var title_row: HBoxContainer = HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 6)
		rvb.add_child(title_row)
		var rl: Label = Label.new()
		if revealed:
			title_row.add_child(UIIcons.make_icon("check-circle", 15, UITheme.GREEN))
			rl.text = "[%d] %s" % [idx + 1, GambitFormatter.enemy_rule_text(c.data, enemy_id, r).replace("%", "％")]
			rl.add_theme_color_override("font_color", UITheme.TEXT)
		else:
			title_row.add_child(UIIcons.make_icon("lock-outline", 15, UITheme.MUTED))
			rl.text = "[%d] [未解析] ？？？ → ？？？" % (idx + 1)
			rl.add_theme_color_override("font_color", UITheme.MUTED)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_font_size_override("font_size", 14)
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_row.add_child(rl)
		if revealed:
			var adesc: String = GambitFormatter.enemy_action_summary(c.data, int(r.get("action_id", -1))).replace("%", "％")
			if adesc != "":
				var dl: Label = Label.new()
				dl.text = "效果：%s" % adesc
				dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				dl.add_theme_font_size_override("font_size", 12)
				dl.add_theme_color_override("font_color", UITheme.MUTED)
				rvb.add_child(dl)
		idx += 1

	var def_id: int = int(e.get("default_action_id", 0))
	var dan: String = GambitFormatter.enemy_action_name(c.data, def_id).replace("%", "％")
	var ddesc: String = GambitFormatter.enemy_action_summary(c.data, def_id).replace("%", "％")
	var def_card: PanelContainer = PanelContainer.new()
	def_card.name = "EnemyDefaultRuleCard"
	def_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dsb: StyleBoxFlat = StyleBoxFlat.new()
	dsb.bg_color = Color("#F8F9FC")
	dsb.border_color = Color("#D7E0EC")
	dsb.set_border_width_all(1)
	dsb.set_corner_radius_all(9)
	dsb.content_margin_left = 10
	dsb.content_margin_right = 10
	dsb.content_margin_top = 6
	dsb.content_margin_bottom = 6
	def_card.add_theme_stylebox_override("panel", dsb)
	var dv: VBoxContainer = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	def_card.add_child(dv)
	var dh: HBoxContainer = HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	dv.add_child(dh)
	dh.add_child(UIIcons.make_icon("sword-cross", 15, UITheme.CYAN))
	var dl: Label = Label.new()
	dl.text = "[默认] → 【%s】" % dan
	dl.add_theme_color_override("font_color", UITheme.TEXT)
	dl.add_theme_font_size_override("font_size", 14)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dl)
	if ddesc != "":
		var dd: Label = Label.new()
		dd.text = "效果：%s" % ddesc
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.add_theme_font_size_override("font_size", 12)
		dd.add_theme_color_override("font_color", UITheme.MUTED)
		dv.add_child(dd)
	elv.add_child(def_card)

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	v.add_child(bottom)

	var start: Button = Button.new()
	start.text = "开始战斗"
	start.custom_minimum_size = Vector2(240, 44)
	start.theme_type_variation = "AccentButton"
	start.pressed.connect(func() -> void: c.start_battle())
	bottom.add_child(start)

	var ab: Button = Button.new()
	ab.text = "放弃本局"
	ab.custom_minimum_size = Vector2(160, 44)
	ab.theme_type_variation = "DangerButton"
	ab.pressed.connect(func() -> void: c.abandon_run())
	bottom.add_child(ab)

	UIMotion.enter_page(self)

func _make_rule_index_pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(24, 24)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.25)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", fg)
	p.add_child(l)
	return p

func _make_portrait_frame(size: Vector2, char_key: String, display_name: String, subtitle: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.custom_minimum_size = size
	p.clip_contents = true
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	p.add_child(margin)
	var art: Control = Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	margin.add_child(art)
	PortraitLoader.apply_portrait(art, char_key, display_name, subtitle)
	return p

func _make_portrait_frame_monster(size: Vector2, enemy: Dictionary) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.custom_minimum_size = size
	p.clip_contents = true
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	p.add_child(margin)
	var art: Control = Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	margin.add_child(art)
	PortraitLoader.apply_monster(art, enemy)
	return p

func _make_stat_pill(text: String, icon_name: String, color: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.custom_minimum_size = Vector2(0, 34)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UITheme.SUB
	sb.border_color = UITheme.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	p.add_child(h)
	h.add_child(UIIcons.make_icon(icon_name, 15, color))
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UITheme.TEXT)
	h.add_child(l)
	return p

func _make_element_synergy_row(player_elem: String) -> PanelContainer:
	var es := ElementSystem.spec(player_elem)
	var bg: Color = es["bg"]
	var fg: Color = es["fg"]
	var border: Color = es["border"]
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.tooltip_text = ElementSystem.build_element_tooltip(player_elem)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	card.add_child(h)
	h.add_child(UIIcons.make_element_pill(player_elem, false))
	var l := Label.new()
	l.text = "破韧效果 · %s ｜ 协同 · %s" % [str(es["break_short"]), str(es["cmd_short"])]
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", fg)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return card

func _add_temp(parent: Container, text: String, is_visible: bool, color: Color) -> void:
	if not is_visible:
		return
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(color.r, color.g, color.b, 0.10)
	sb.border_color = Color(color.r, color.g, color.b, 0.24)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l: Label = Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 12)
	p.add_child(l)
	parent.add_child(p)

func _tier(e: Dictionary) -> String:
	var r: int = int(e.get("tier", e.get("rank", 1)))
	return GambitFormatter.enemy_tier_label(r)
