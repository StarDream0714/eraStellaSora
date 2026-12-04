extends Control

var c: GameController
var logbox: RichTextLabel
var player_bar: Control
var shield_bar: Control
var energy_bar: Control
var enemy_bar: Control
var tough_bar: Control
var player_card: PanelContainer
var enemy_card: PanelContainer
var player_status_row: HFlowContainer
var player_cd_row: HFlowContainer
var enemy_stats_row: HFlowContainer
var enemy_rules_box: VBoxContainer
var enemy_parsed_pill_host: HBoxContainer
var enemy_badges_row: HBoxContainer
var cmd_points_card: PanelContainer
var cmd_points_value: Label
var cmd_points_icon: Label
var cmd_buttons: Array[Button] = []
var action_buttons: Array[Button] = []
var _overlay_shown: bool = false

var _prev_player_hp: int = -1
var _prev_enemy_hp: int = -1
var _prev_staggered: bool = false
var _prev_log_count: int = 0

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for x in get_children():
		remove_child(x)
		x.queue_free()
	cmd_buttons.clear()
	action_buttons.clear()
	_overlay_shown = false
	_prev_player_hp = -1
	_prev_enemy_hp = -1
	_prev_staggered = false
	_prev_log_count = 0

	StellaBackdrop.attach(self, "battle")

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "BattleMargins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 14)
	margins.add_theme_constant_override("margin_right", 14)
	margins.add_theme_constant_override("margin_top", 6)
	margins.add_theme_constant_override("margin_bottom", 10)
	add_child(margins)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margins.add_child(root)

	# ── Main 2-column split: Left = Partner + BattleLog | Right = Full Enemy Intel Panel ──
	var split: HBoxContainer = HBoxContainer.new()
	split.name = "BattleSplit"
	split.add_theme_constant_override("separation", 12)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)

	# LEFT COLUMN (~52%): Partner Card on top + Battle Log underneath
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.name = "LeftColumn"
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.06
	left_col.add_theme_constant_override("separation", 8)
	split.add_child(left_col)

	player_card = PanelContainer.new()
	player_card.name = "PlayerCard"
	player_card.theme_type_variation = "CardPanel"
	player_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_card.clip_contents = true
	left_col.add_child(player_card)

	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	player_card.add_child(pv)

	var ph: HBoxContainer = HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	pv.add_child(ph)
	var pid: String = c.current_partner_id()
	var pname: String = c.current_partner_name()
	var partner: Dictionary = c.data.partner_by_id(pid)
	var archetypes: Array = partner.get("archetypes", []) as Array
	var archetype_name: String = ""
	if not archetypes.is_empty() and archetypes[0] is Dictionary:
		archetype_name = str((archetypes[0] as Dictionary).get("name", ""))
	var player_elem: String = c.data.partner_element(pid)
	ph.add_child(_make_portrait_frame(Vector2(102, 110), pid, pname, "搭档"))

	var pvv: VBoxContainer = VBoxContainer.new()
	pvv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pvv.add_theme_constant_override("separation", 3)
	ph.add_child(pvv)

	var pname_row: HBoxContainer = HBoxContainer.new()
	pname_row.add_theme_constant_override("separation", 6)
	pvv.add_child(pname_row)
	var pn: Label = Label.new()
	pn.text = pname
	pn.add_theme_color_override("font_color", UITheme.GOLD)
	pn.add_theme_font_size_override("font_size", 19)
	pname_row.add_child(pn)
	pname_row.add_child(UIIcons.make_element_pill(player_elem, false))
	if archetype_name != "":
		pname_row.add_child(UIIcons.make_pill(archetype_name, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.25), "搭档流派：%s" % archetype_name))

	player_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	pvv.add_child(player_bar)

	shield_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	shield_bar.name = "ShieldBar"
	pvv.add_child(shield_bar)

	energy_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	energy_bar.name = "EnergyBar"
	energy_bar.setup("能量", 0, 1, "EnergyBar")
	pvv.add_child(energy_bar)

	player_status_row = HFlowContainer.new()
	player_status_row.name = "PlayerStatusRow"
	player_status_row.add_theme_constant_override("h_separation", 5)
	player_status_row.add_theme_constant_override("v_separation", 4)
	pv.add_child(player_status_row)

	player_cd_row = HFlowContainer.new()
	player_cd_row.name = "PlayerCDRow"
	player_cd_row.add_theme_constant_override("h_separation", 5)
	player_cd_row.add_theme_constant_override("v_separation", 4)
	pv.add_child(player_cd_row)

	var logp: PanelContainer = PanelContainer.new()
	logp.name = "BattleLogPanel"
	logp.theme_type_variation = "CardPanel"
	logp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	logp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logp.clip_contents = true
	left_col.add_child(logp)

	var logv: VBoxContainer = VBoxContainer.new()
	logv.add_theme_constant_override("separation", 5)
	logp.add_child(logv)
	logv.add_child(UIIcons.make_section_header("战斗记录", "book-open-variant", UITheme.CYAN, 16))

	logbox = RichTextLabel.new()
	logbox.name = "BattleLog"
	logbox.bbcode_enabled = true
	logbox.scroll_following = true
	logbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	logbox.add_theme_font_size_override("font_size", 14)
	logbox.add_theme_color_override("default_color", UITheme.TEXT)
	logv.add_child(logbox)

	# RIGHT COLUMN (~48%): Full-height Enemy Card + Detailed Action Rules
	enemy_card = PanelContainer.new()
	enemy_card.name = "EnemyCard"
	enemy_card.theme_type_variation = "CardPanel"
	enemy_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	enemy_card.size_flags_stretch_ratio = 0.94
	enemy_card.clip_contents = true
	split.add_child(enemy_card)

	var ev: VBoxContainer = VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	enemy_card.add_child(ev)

	var eh: HBoxContainer = HBoxContainer.new()
	eh.add_theme_constant_override("separation", 10)
	ev.add_child(eh)
	eh.add_child(_make_monster_frame(Vector2(112, 112), c.enemy()))

	var evv: VBoxContainer = VBoxContainer.new()
	evv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evv.add_theme_constant_override("separation", 5)
	eh.add_child(evv)

	var en_row: HBoxContainer = HBoxContainer.new()
	en_row.add_theme_constant_override("separation", 6)
	evv.add_child(en_row)
	var en: Label = Label.new()
	en.name = "EnemyName"
	en.add_theme_color_override("font_color", UITheme.GOLD)
	en.add_theme_font_size_override("font_size", 20)
	en.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en.clip_text = true
	en.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	en_row.add_child(en)

	enemy_badges_row = HBoxContainer.new()
	enemy_badges_row.add_theme_constant_override("separation", 5)
	en_row.add_child(enemy_badges_row)

	evv.add_child(UIIcons.make_weakness_row(c.data.enemy_weaknesses(int(c.enemy().get("id", 0))), player_elem, true))

	enemy_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	evv.add_child(enemy_bar)

	tough_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	evv.add_child(tough_bar)

	enemy_stats_row = HFlowContainer.new()
	enemy_stats_row.name = "EnemyStatsRow"
	enemy_stats_row.add_theme_constant_override("h_separation", 5)
	enemy_stats_row.add_theme_constant_override("v_separation", 4)
	ev.add_child(enemy_stats_row)

	var sep: ColorRect = ColorRect.new()
	sep.color = Color("#D6E5F4")
	sep.custom_minimum_size = Vector2(0, 1)
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev.add_child(sep)

	var intel_head: HBoxContainer = HBoxContainer.new()
	intel_head.add_theme_constant_override("separation", 8)
	ev.add_child(intel_head)
	intel_head.add_child(UIIcons.make_section_header("敌方行动规则", "eye", UITheme.GOLD, 16))
	var intel_spacer: Control = Control.new()
	intel_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intel_head.add_child(intel_spacer)
	enemy_parsed_pill_host = HBoxContainer.new()
	intel_head.add_child(enemy_parsed_pill_host)

	var rules_scroll: ScrollContainer = ScrollContainer.new()
	rules_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rules_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(rules_scroll)

	enemy_rules_box = VBoxContainer.new()
	enemy_rules_box.name = "EnemyRulesBox"
	enemy_rules_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_rules_box.add_theme_constant_override("separation", 6)
	rules_scroll.add_child(enemy_rules_box)

	# ── Bottom Command Row: Prominent Command Points + 3 Icon Commands + Skip/Auto ──
	var cmd: HBoxContainer = HBoxContainer.new()
	cmd.name = "CommandRow"
	cmd.alignment = BoxContainer.ALIGNMENT_CENTER
	cmd.add_theme_constant_override("separation", 8)
	root.add_child(cmd)

	cmd_points_card = _build_cmd_points_card()
	cmd.add_child(cmd_points_card)

	var defs: Array = c.commands()
	var subs: Array[String] = ["+15 能 · 15％ 盾 · 减伤 50％", "完全闪避 · 成功 +50 能", "+30 能 · 下次攻击 +60％"]
	var cmd_icons: Array[String] = ["shield", "flash", "sword-cross"]
	var cmd_colors: Array[Color] = [UITheme.CYAN, UITheme.GREEN, UITheme.RED]
	for i in range(3):
		var b: Button = _build_command_button(str(defs[i].name), subs[i], str(defs[i].desc).replace("%", "％"), cmd_icons[i], cmd_colors[i], i + 1)
		cmd.add_child(b)
		cmd_buttons.append(b)

	var skip: Button = Button.new()
	skip.text = "跳过本回合"
	skip.custom_minimum_size = Vector2(124, 64)
	skip.theme_type_variation = "SecondaryButton"
	skip.pressed.connect(func() -> void: _cmd(0))
	cmd.add_child(skip)
	action_buttons.append(skip)

	var auto: Button = Button.new()
	auto.text = "跳过整场"
	auto.custom_minimum_size = Vector2(114, 64)
	auto.theme_type_variation = "AccentButton"
	auto.pressed.connect(func() -> void: _cmd(9))
	cmd.add_child(auto)
	action_buttons.append(auto)

	refresh()
	UIMotion.enter_page(self)

func _build_cmd_points_card() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.name = "CmdPointsCard"
	p.custom_minimum_size = Vector2(190, 64)
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	p.add_child(v)
	var cap: Label = Label.new()
	cap.text = "魔王指令点"
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(cap)
	var val_row: HBoxContainer = HBoxContainer.new()
	val_row.alignment = BoxContainer.ALIGNMENT_CENTER
	val_row.add_theme_constant_override("separation", 4)
	v.add_child(val_row)
	cmd_points_icon = UIIcons.make_icon("star-four-points", 22, UITheme.GOLD)
	val_row.add_child(cmd_points_icon)
	cmd_points_value = Label.new()
	cmd_points_value.name = "CmdPointsValue"
	cmd_points_value.text = "1"
	cmd_points_value.add_theme_font_size_override("font_size", 26)
	cmd_points_value.add_theme_color_override("font_color", UITheme.GOLD)
	val_row.add_child(cmd_points_value)
	# 属性协同紧凑徽标（悬停查看完整协同效果）。
	var elem := c.data.partner_element(c.current_partner_id())
	var es := ElementSystem.spec(elem)
	var sfg: Color = es["fg"]
	var synergy := Label.new()
	synergy.text = "%s协同：%s" % [str(es["name"]), str(es["cmd_short"])]
	synergy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	synergy.add_theme_font_size_override("font_size", 11)
	synergy.add_theme_color_override("font_color", sfg)
	synergy.mouse_filter = Control.MOUSE_FILTER_STOP
	synergy.tooltip_text = "魔王指令属性协同（%s）：\n%s" % [str(es["name"]), str(es["cmd_desc"])]
	v.add_child(synergy)
	return p

func _build_command_button(title: String, sub: String, tip: String, icon_name: String, accent: Color, cmd_id: int) -> Button:
	var b: Button = Button.new()
	b.text = ""
	# 悬停展示：基础效果 + 当前搭档属性协同完整效果。
	var elem := c.data.partner_element(c.current_partner_id())
	var es := ElementSystem.spec(elem)
	b.tooltip_text = "基础效果：%s\n属性协同（%s）：%s" % [tip, str(es["name"]), str(es["cmd_desc"])]
	b.custom_minimum_size = Vector2(215, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.theme_type_variation = "PrimaryButton"
	b.set_meta("cmd", cmd_id)
	b.set_meta("sfx_key", "cmd")
	b.pressed.connect(func() -> void: _cmd(int(b.get_meta("cmd"))))

	var pad: MarginContainer = MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 10)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 6)
	b.add_child(pad)

	var h: HBoxContainer = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	pad.add_child(h)

	var badge: PanelContainer = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2(36, 36)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(accent.r, accent.g, accent.b, 0.14)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", sb)
	var cc: CenterContainer = CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(cc)
	cc.add_child(UIIcons.make_icon(icon_name, 20, accent))
	h.add_child(badge)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 1)
	h.add_child(tv)

	var tl: Label = Label.new()
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.text = title
	tl.add_theme_font_size_override("font_size", 15)
	tl.add_theme_color_override("font_color", Color("#7A4200"))
	tv.add_child(tl)

	var sl: Label = Label.new()
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sl.text = sub
	sl.add_theme_font_size_override("font_size", 12)
	sl.add_theme_color_override("font_color", UITheme.MUTED)
	sl.clip_text = true
	sl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(sl)

	return b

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

func _make_monster_frame(size: Vector2, enemy: Dictionary) -> PanelContainer:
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

func _clear_box(box: Node) -> void:
	if box == null:
		return
	for x in box.get_children():
		box.remove_child(x)
		x.queue_free()

func _cmd(id: int) -> void:
	c.submit_command(id)

func refresh() -> void:
	if c.battle == null or c.battle.state == null:
		return
	var s: BattleState = c.battle.state
	var initial: bool = _prev_player_hp < 0
	var animate: bool = not initial
	var battle_over: bool = s.phase != "AWAITING_COMMAND" or c.run.phase != "IN_BATTLE"

	# Update prominent Command Points card
	if cmd_points_card != null and cmd_points_value != null:
		var has_cp: bool = s.command_points > 0 and not battle_over
		cmd_points_value.text = str(s.command_points)
		cmd_points_value.add_theme_color_override("font_color", UITheme.GOLD if has_cp else UITheme.DISABLED)
		if cmd_points_icon != null:
			cmd_points_icon.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if has_cp else UITheme.DISABLED)
		var cp_sb: StyleBoxFlat = StyleBoxFlat.new()
		cp_sb.bg_color = UITheme.GOLD_SOFT if has_cp else Color("#F1F5FA")
		cp_sb.border_color = UITheme.GOLD_BRIGHT if has_cp else Color("#CFDCEB")
		cp_sb.set_border_width_all(2)
		cp_sb.set_corner_radius_all(12)
		cp_sb.content_margin_left = 10
		cp_sb.content_margin_right = 10
		cp_sb.content_margin_top = 4
		cp_sb.content_margin_bottom = 4
		cmd_points_card.add_theme_stylebox_override("panel", cp_sb)

	for b in cmd_buttons:
		if not is_instance_valid(b):
			continue
		b.disabled = s.command_points <= 0 or battle_over
		b.modulate.a = 0.55 if b.disabled else 1.0
		if b.disabled and b.has_focus():
			b.release_focus()
	for b in action_buttons:
		if not is_instance_valid(b):
			continue
		b.disabled = battle_over
		if b.disabled and b.has_focus():
			b.release_focus()

	if player_bar:
		player_bar.setup("HP", s.player_hp, s.player_max_hp, "HpBar", false, animate, true, true)
	if shield_bar:
		shield_bar.setup("护盾", s.player_shield, maxi(s.player_max_hp, maxi(1, s.player_shield)), "ShieldBar", false, animate, false, true)
	if energy_bar:
		energy_bar.setup("能量", s.player_energy, s.player_en_max, "EnergyBar", false, animate, true, true)

	_refresh_player_status(s)
	_refresh_player_cds(s)
	_refresh_enemy_panel(s, animate)

	var new_events: Array = []
	if _prev_log_count >= 0 and _prev_log_count <= s.battle_log.size():
		for i in range(_prev_log_count, s.battle_log.size()):
			new_events.append(s.battle_log[i])
	else:
		new_events = s.battle_log.duplicate()

	if not initial:
		if _prev_enemy_hp >= 0 and s.enemy_hp < _prev_enemy_hp:
			UISfx.play("hit")
			UIMotion.shake_hit(enemy_card, 10.0)
		if _prev_player_hp >= 0 and s.player_hp < _prev_player_hp:
			UISfx.play("enemy_hit")
			UIMotion.shake_hit(player_card, 10.0)
		if s.staggered and not _prev_staggered:
			UISfx.play("stagger")
			UIMotion.shake_hit(enemy_card, 14.0, Color(1.0, 0.88, 0.65, 1.0))

	var has_dodged: bool = false
	var has_command: bool = false
	for ev in new_events:
		var et: String = str(ev.type)
		if et == "ENEMY_DODGED":
			has_dodged = true
		elif et == "COMMAND_USED":
			has_command = true
	if has_dodged:
		UISfx.play("dodge")
		UIMotion.pulse_node(player_card, Color(0.85, 1.0, 0.90, 1.0))
	if has_command:
		UISfx.play("cmd")

	_prev_player_hp = s.player_hp
	_prev_enemy_hp = s.enemy_hp
	_prev_staggered = s.staggered
	_prev_log_count = s.battle_log.size()

	logbox.clear()
	for ev in s.battle_log:
		var txt: String = ev.format()
		var t: String = str(ev.type)
		var col: String = "#1A2B46"
		var bold: bool = false
		var support_event: bool = t in ["ELEMENT_MATCH", "ELEMENT_BREAK", "ELEMENT_SYNERGY", "FIELD_DAMAGE", "POTENTIAL_EFFECT", "CHIP_EFFECT", "BUFF_EFFECT"]
		if t.contains("TURN"):
			col = "#68809E"
		elif support_event or t.contains("COMMAND") or t.contains("RESPONSE") or t.contains("DODGE") or txt.contains("攻击指令生效") or txt.contains("闪避指令生效") or txt.contains("护盾完全吸收"):
			col = "#1E6CE0"
			bold = t in ["ELEMENT_MATCH", "ELEMENT_BREAK", "FIELD_DAMAGE"] or txt.contains("攻击指令生效") or txt.contains("闪避指令生效")
		elif t.contains("DAMAGE") or t.contains("DEFEAT") or t == "BURN_TICK":
			col = "#C92A3E"
			bold = t.contains("DEFEAT") or t == "BURN_TICK"
		var shown: String = "[b]%s[/b]" % txt if bold else txt
		logbox.append_text("[color=%s]%s[/color]\n" % [col, shown])

func _refresh_player_status(s: BattleState) -> void:
	if player_status_row == null:
		return
	_clear_box(player_status_row)
	var any_status: bool = false

	# Compact core stats with hover details.
	var eff_atk: int = s.player_atk
	var eff_def: int = s.player_def
	var eff_spd: int = s.player_spd
	if c.battle != null and c.battle.modifiers != null:
		eff_atk = c.battle.modifiers.player_atk(s.player_atk, s)
		eff_def = c.battle.modifiers.player_def(s.player_def, s)
		eff_spd = c.battle.modifiers.player_spd(s.player_spd, s)
	player_status_row.add_child(UIIcons.make_pill("攻 %d" % eff_atk, "sword-cross", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.28), "攻击力 %d（基础 %d）\n暴击 %d％ / 暴伤 %d％" % [eff_atk, c.run.atk, s.player_crit, s.player_critdmg]))
	player_status_row.add_child(UIIcons.make_pill("防 %d" % eff_def, "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.28), "防御力 %d（基础 %d）\n与减伤状态共同决定最终承伤。" % [eff_def, c.run.def]))
	player_status_row.add_child(UIIcons.make_pill("速 %d" % eff_spd, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.28), "速度 %d（基础 %d）\n影响行动顺序与先手判定。" % [eff_spd, c.run.spd]))

	# Player BUFFs
	if s.guard_active:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("防御指令", "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】魔王防御指令生效中：本回合受到的伤害降低 50％。"))
	if s.dodge_ready:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("闪避指令" if s.dodge_source == "command" else "闪避", "flash", UITheme.GREEN_SOFT, UITheme.GREEN, Color(0.08, 0.58, 0.35, 0.30), "【增益】完全闪避敌方下一次完整攻击；成功闪避回复 %d 点能量。" % s.dodge_energy_reward))
	if s.attack_cmd_ready:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("攻击指令", "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】下一次我方攻击技能最终伤害 +60％（消耗后解除）。"))
	var pid: String = s.partner_id if s.partner_id != "" else c.current_partner_id()
	if s.field_turns > 0:
		any_status = true
		var field_label: String = "领域 %d回合" % s.field_turns
		var field_tip: String = "【增益】领域展开中（剩余 %d 回合）。" % s.field_turns
		match pid:
			"laru":
				field_label = "雷域 %d回合" % s.field_turns
				field_tip = "【增益】雷域展开中（剩余 %d 回合）：每回合末对敌方造成攻击力 150％ 的追加伤害。" % s.field_turns
			"caramel":
				field_label = "恶魔音响 %d回合" % s.field_turns
				field_tip = "【增益】恶魔音响架设中（剩余 %d 回合）：期间攻击触发 55％ 音波追击并叠加律动节拍。" % s.field_turns
			"chitose":
				field_label = "镜影分身 %d回合" % s.field_turns
				field_tip = "【增益】镜影分身展开中（剩余 %d 回合）：每次攻击追加 75％ 攻击力的镜影斩击。" % s.field_turns
			"natsuka":
				field_label = "花海领域 %d回合" % s.field_turns
				field_tip = "【增益】花海领域展开中（剩余 %d 回合）：每回合末对敌方造成持续花海伤害。" % s.field_turns
			"xiaohe":
				field_label = "企鹅玩偶 %d回合" % s.field_turns
				field_tip = "【增益】延时企鹅玩偶部署中（剩余 %d 回合）：倒计时归零、再次施放主技或释放绝招时引爆，造成高额伤害、削韧并施加易伤。" % s.field_turns
		player_status_row.add_child(UIIcons.make_pill(field_label, "lightning-bolt", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), field_tip))

	if s.flash_stacks > 0 and pid != "xiaohe":
		any_status = true
		var stack_label: String = "印记 ×%d" % s.flash_stacks
		var stack_tip: String = "【增益】印记堆叠中（%d 层）。" % s.flash_stacks
		match pid:
			"laru":
				stack_label = "闪点 ×%d" % s.flash_stacks
				stack_tip = "【增益】闪点（%d/5 层）：每层提供暴击率 +5％、暴伤 +15％；释放绝招时清空并每层附加 +90％ 倍率。" % s.flash_stacks
			"caramel":
				stack_label = "律动节拍 ×%d" % s.flash_stacks
				stack_tip = "【增益】律动节拍（%d 层）：每层使我方攻击力 +4％，并在绝招爆发时按层数追加爆发伤害。" % s.flash_stacks
			"chitose":
				stack_label = "水刃势 ×%d" % s.flash_stacks
				stack_tip = "【增益】水刃势（%d 层）：叠满后【泷闪】进化为【强化泷闪】，倍率提升并无视防御削韧。" % s.flash_stacks
			"natsuka":
				stack_label = "风吟 ×%d" % s.flash_stacks
				stack_tip = "【增益】风吟（%d 层）：顺风蓄势，为风怒与青岚龙卷提供额外倍率。" % s.flash_stacks
		player_status_row.add_child(UIIcons.make_pill(stack_label, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), stack_tip))

	if pid == "xiaohe":
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("心花弩匣 %d/6" % s.flash_stacks, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】心花弩匣当前弹药 %d/6：普攻消耗弹药并强化箭矢，耗尽后需要重新装填。" % s.flash_stacks))
		if s.empowered_basic_hits > 0:
			player_status_row.add_child(UIIcons.make_pill("强化弩箭 ×%d" % s.empowered_basic_hits, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】强化弩箭剩余 %d 次：下一次普通攻击附带额外倍率与削韧。" % s.empowered_basic_hits))
		if s.player_atk_buff_turns > 0:
			player_status_row.add_child(UIIcons.make_pill("零食增攻 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), Color(0.88, 0.42, 0.18, 0.32), "【增益】零食投喂：我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns]))

	if pid == "caramel" and s.next_ult_bonus_pct > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("聚光绝招 +%d％" % s.next_ult_bonus_pct, "star-four-points", Color("#F5EBFF"), Color("#7C3AED"), Color(0.49, 0.23, 0.93, 0.30), "【增益】聚光舞台：下一次绝招最终伤害 +%d％。" % s.next_ult_bonus_pct))

	if pid == "chitose" and s.player_atk_buff_turns > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("织浪增攻 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#E0F2FE"), Color("#0284C7"), Color(0.01, 0.52, 0.78, 0.30), "【增益】织浪成衣：我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns]))

	if pid == "natsuka":
		if s.tornado_turns > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("青岚龙卷 %d回合" % s.tornado_turns, "lightning-bolt", Color("#E6F7F7"), Color("#0E7490"), Color(0.05, 0.45, 0.56, 0.30), "【增益】青岚龙卷持续中（剩余 %d 回合）：每回合末对敌方造成风属性持续伤害。" % s.tornado_turns))
		if s.wind_fury_turns > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("风怒 %d回合" % s.wind_fury_turns, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】风怒（剩余 %d 回合）：最终伤害 +30％、速度 +4，每回合初额外回复 15 能量。" % s.wind_fury_turns))
	if s.player_reflect_turns > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("反伤 %d回合" % s.player_reflect_turns, "auto-fix", Color("#F0EBFF"), Color("#6C5CE7"), Color(0.42, 0.36, 0.91, 0.30), "【增益】铁壁反击（剩余 %d 回合）：受击时反弹受击前伤害的 %d％。" % [s.player_reflect_turns, maxi(40, s.player_reflect_pct)]))
	if s.force_crit_next or s.next_attack_pen > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("必暴破甲", "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】声东击西生效中：下一次攻击无视 %d％ 防御且必定暴击。" % maxi(60, s.next_attack_pen)))
	if s.bond_guard_active_this_turn:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("羁绊守护", "account-heart", UITheme.GREEN_SOFT, UITheme.GREEN, Color(0.08, 0.58, 0.35, 0.30), "【增益】羁绊守护生效中：本回合受到致命伤害时保留 1 点 HP。"))
	if c.battle != null and c.battle.modifiers != null:
		var mods: BattleModifiers = c.battle.modifiers
		if mods.temp_dmg_bonus > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("夜谈增伤 +%d％" % mods.temp_dmg_bonus, "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】营火夜谈效果：本场战斗所有攻击最终伤害 +%d％。" % mods.temp_dmg_bonus))
		if mods.temp_dmg_reduce > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("处方减伤 -%d％" % mods.temp_dmg_reduce, "heart-pulse", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】营火处方效果：本场战斗受到的最终伤害 -%d％。" % mods.temp_dmg_reduce))
		if mods.memory_bonus() > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("记忆馈赠 +%d％" % mods.memory_bonus(), "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】白色房间记忆馈赠（已解析 %d 条规则）：终伤 +%d％、受伤 -%d％。" % [mods.memory_seen, mods.memory_bonus(), mods.memory_reduce()]))
		if s.skill_damage_bonus > 0:
			any_status = true
			var bonus_label: String = ("引雷增伤 +%d％" if pid == "laru" else "下击增伤 +%d％") % s.skill_damage_bonus
			var bonus_tip: String = "【增益】引雷点刺：下一次主动或[响应]攻击最终伤害 +%d％。" % s.skill_damage_bonus
			if pid != "laru":
				bonus_tip = "【增益】下一次主动攻击最终伤害 +%d％。" % s.skill_damage_bonus
			player_status_row.add_child(UIIcons.make_pill(bonus_label, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), bonus_tip))
		if mods.seize_ready:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("抓住时机", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】成功响应触发：下一次攻击必定暴击且暴伤 +%d％。" % (mods.lv(17) * 20)))
		if mods.next_response_amp > 0:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("超导引流", "flash", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】本回合下一次[响应]耗能 -20，最终效果 +25％。"))
		if mods.has(23) and s.player_hp * 100 < s.player_max_hp * 50:
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("背水一战", "heart-pulse", Color("#FFF0E6"), Color("#C45100"), Color(0.85, 0.38, 0.05, 0.30), "【增益】HP 低于 50％ 生效：攻击、防御、速度提升 +%d％。" % (mods.lv(23) * 20)))
		if mods.has(26):
			any_status = true
			player_status_row.add_child(UIIcons.make_pill("猩红契约", "heart-pulse", Color("#FFF0F3"), UITheme.RED, Color(0.84, 0.21, 0.27, 0.30), "【增益】珀尔娜的猩红契约：全攻击终伤 +35％，每回合初扣 5％ 当前HP并回 15 能量。"))

	# 批次 B：六属性破韧共鸣 / 魔王指令协同 通用增益徽章。
	if s.player_def_buff_turns > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("岩垒增防 +%d％(%d回合)" % [s.player_def_buff_pct, s.player_def_buff_turns], "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】岩垒回响：我方防御力 +%d％（剩余 %d 回合）。" % [s.player_def_buff_pct, s.player_def_buff_turns]))
	if s.player_spd_buff_turns > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("迅风 速+%d(%d回合)" % [s.player_spd_buff_val, s.player_spd_buff_turns], "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】疾风迅捷：我方速度 +%d（剩余 %d 回合）。" % [s.player_spd_buff_val, s.player_spd_buff_turns]))
	if s.player_atk_buff_turns > 0 and pid != "xiaohe" and pid != "chitose":
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("攻击增益 +%d％(%d回合)" % [s.player_atk_buff_pct, s.player_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), Color(0.88, 0.42, 0.18, 0.32), "【增益】我方攻击力 +%d％（剩余 %d 回合）。" % [s.player_atk_buff_pct, s.player_atk_buff_turns]))
	if s.element_dmg_buff_turns > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("属性增伤 +%d％(%d回合)" % [s.element_dmg_buff_pct, s.element_dmg_buff_turns], "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】属性增伤：我方最终伤害 +%d％（剩余 %d 回合）。" % [s.element_dmg_buff_pct, s.element_dmg_buff_turns]))
	if s.next_attack_crit_bonus > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("下击暴击 +%d％" % s.next_attack_crit_bonus, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】下一次攻击暴击率 +%d％（魔王指令协同 · 耀光）。" % s.next_attack_crit_bonus))
	if s.next_attack_bonus_dmg_pct > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("下击终伤 +%d％" % s.next_attack_bonus_dmg_pct, "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】下一次攻击最终伤害 +%d％（魔王指令协同）。" % s.next_attack_bonus_dmg_pct))
	if s.next_attack_extra_toughness > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("下击削韧 +%d" % s.next_attack_extra_toughness, "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】下一次攻击额外削韧 +%d（魔王指令协同 · 岩垒）。" % s.next_attack_extra_toughness))

	# Player DEBUFFs
	if s.self_taken_up_turn > 0:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("易伤 +%d％" % s.self_taken_up_turn, "alert-circle", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "【减益】过载反噬：本回合自身受到的伤害提高 %d％。" % s.self_taken_up_turn))
	if s.heal_half:
		any_status = true
		player_status_row.add_child(UIIcons.make_pill("治疗减半", "alert-circle", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "【减益】背水一战代价：战斗中受到的所有生命回复效果减半。"))

	if not any_status:
		player_status_row.add_child(UIIcons.make_pill("无状态", "star-four-points", UITheme.SUB, UITheme.MUTED, Color(0.18, 0.48, 0.94, 0.18), "当前无生效中的增益或减益效果。"))

func _refresh_player_cds(s: BattleState) -> void:
	if player_cd_row == null:
		return
	_clear_box(player_cd_row)
	var lead: Label = Label.new()
	lead.text = "技能CD"
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lead.add_theme_font_size_override("font_size", 12)
	lead.add_theme_color_override("font_color", UITheme.MUTED)
	player_cd_row.add_child(lead)

	var pid: String = s.partner_id if s.partner_id != "" else c.current_partner_id()
	var partner_skills: Array = c.data.skills_for_partner(pid)
	var ids: Array[int] = [1, 2, 3]
	var extras: Array = []
	if not s.extra_skill_ids.is_empty():
		extras = s.extra_skill_ids
	elif c.run != null:
		extras = c.run.equipped_extra_skills
	for v in extras:
		var xid: int = int(v)
		if xid > 0 and not ids.has(xid):
			ids.append(xid)

	for sid in ids:
		var sk: Dictionary = {}
		for row in partner_skills:
			if row is Dictionary and int((row as Dictionary).get("id", -1)) == sid:
				sk = row as Dictionary
				break
		var cd_rem: int = int(s.player_cd.get(sid, s.player_cd.get(str(sid), 0)))
		var base_cd: int = int(sk.get("cd", 0))
		var sname: String = str(sk.get("name", GambitFormatter.skill_name(c.data, sid, pid)))
		var slabel: String = GambitFormatter.skill_label(c.data, sid, pid)
		var sdesc: String = str(sk.get("desc", "")).replace("%", "％")
		var tip: String = ""
		if cd_rem <= 0:
			tip = "%s｜冷却已就绪（基础CD %d）\n%s" % [slabel, base_cd, sdesc]
			if sid == 3 and s.player_energy < s.player_en_max:
				tip += "\n注：绝招需能量满（%d/%d）方可释放。" % [s.player_energy, s.player_en_max]
			player_cd_row.add_child(UIIcons.make_pill("%s · 已就绪" % sname, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, Color(0.08, 0.58, 0.35, 0.30), tip))
		else:
			tip = "%s｜冷却中：剩余 %d 回合（基础CD %d）\n%s" % [slabel, cd_rem, base_cd, sdesc]
			player_cd_row.add_child(UIIcons.make_pill("%s · CD %d" % [sname, cd_rem], "timer-outline", Color("#FFF0E6"), Color("#C45100"), Color(0.85, 0.38, 0.05, 0.35), tip))

func _refresh_enemy_panel(s: BattleState, animate: bool) -> void:
	var enemy_data: Dictionary = c.enemy()
	var pid: String = s.partner_id if s.partner_id != "" else c.current_partner_id()
	if enemy_bar:
		enemy_bar.setup("敌方HP", s.enemy_hp, s.enemy_max_hp, "EnemyHpBar", false, animate, true, true)
	if tough_bar:
		tough_bar.setup("韧性", s.toughness, 100, "StaggeredBar" if s.staggered else "ToughnessBar", false, animate, true, true)

	var enemy_name: Label = find_child("EnemyName", true, false) as Label
	if enemy_name:
		enemy_name.text = s.enemy_name

	_clear_box(enemy_badges_row)
	var tier_int: int = int(enemy_data.get("tier", enemy_data.get("rank", 1)))
	var tier_lbl: String = GambitFormatter.enemy_tier_label(tier_int)
	var tier_bg: Color = UITheme.RED_SOFT if tier_int >= 3 else (UITheme.GOLD_SOFT if tier_int == 2 else UITheme.AZURE_SOFT)
	var tier_fg: Color = UITheme.RED if tier_int >= 3 else (UITheme.GOLD if tier_int == 2 else UITheme.CYAN)
	enemy_badges_row.add_child(UIIcons.make_pill(tier_lbl, "crown" if tier_int >= 2 else "shield", tier_bg, tier_fg))
	if s.staggered:
		enemy_badges_row.add_child(UIIcons.make_pill("失衡！受伤+50％", "flash", UITheme.RED_SOFT, UITheme.RED))
	else:
		enemy_badges_row.add_child(UIIcons.make_pill("稳定", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))

	_clear_box(enemy_stats_row)
	enemy_stats_row.add_child(UIIcons.make_pill("攻 %d" % s.enemy_atk, "sword-cross", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.28), "敌方攻击力 %d（基础 %d）\n攻击增益与蓄力会进一步提升实际伤害。" % [s.enemy_atk, int(enemy_data.get("atk", s.enemy_atk))]))
	enemy_stats_row.add_child(UIIcons.make_pill("防 %d" % s.enemy_def, "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.28), "敌方防御力 %d（基础 %d）\n减伤状态会进一步降低其受到的伤害。" % [s.enemy_def, int(enemy_data.get("def", s.enemy_def))]))
	enemy_stats_row.add_child(UIIcons.make_pill("速 %d" % s.enemy_spd, "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.28), "敌方速度 %d（基础 %d）\n影响行动顺序与先手判定。" % [s.enemy_spd, int(enemy_data.get("spd", s.enemy_spd))]))
	var any_enemy_status: bool = false
	if s.staggered:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("失衡", "flash", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "【减益】韧性已击破：敌方陷入失衡，跳过本回合行动且受到的所有伤害 +50％。"))
	if s.enemy_vuln_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("易伤 +%d％(%d回合)" % [s.enemy_vuln_pct, s.enemy_vuln_turns], "alert-circle", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "【减益】易伤：受到全部伤害提升 %d％（剩余 %d 回合）。" % [s.enemy_vuln_pct, s.enemy_vuln_turns]))
	if s.enemy_soak_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("水浸 %d回合" % s.enemy_soak_turns, "water", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【减益】水浸（剩余 %d 回合）：受到伤害 +15％、受到削韧 +40％。" % s.enemy_soak_turns))
	if s.enemy_next_attack_reduce > 0:
		any_enemy_status = true
		var weaken_tip: String = "【减益】%s：敌方下一次攻击最终伤害降低 %d％。" % [("风向观测减伤" if pid == "natsuka" else ("雷幕护壁减伤" if pid == "laru" else "敌攻压制")), s.enemy_next_attack_reduce]
		enemy_stats_row.add_child(UIIcons.make_pill("虚弱 -%d％" % s.enemy_next_attack_reduce, "arrow-down-bold", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), weaken_tip))
	if s.enemy_atk_buff_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("增攻 +%d％(%d回合)" % [s.enemy_atk_buff_pct, s.enemy_atk_buff_turns], "sword-cross", Color("#FFF0E8"), Color("#C25A12"), Color(0.88, 0.42, 0.18, 0.32), "【增益】敌方攻击力提升 +%d％（剩余 %d 回合）。可被净空驱散或净蚀突刺驱散。" % [s.enemy_atk_buff_pct, s.enemy_atk_buff_turns]))
	if s.enemy_reduce_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("减伤 %d％(%d回合)" % [s.enemy_reduce_pct, s.enemy_reduce_turns], "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【增益】敌方受到的伤害降低 %d％（剩余 %d 回合）。可被驱散。" % [s.enemy_reduce_pct, s.enemy_reduce_turns]))
	if s.enemy_reflect_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("反伤 %d％(%d回合)" % [s.enemy_reflect_pct, s.enemy_reflect_turns], "auto-fix", Color("#F0EBFF"), Color("#6C5CE7"), Color(0.42, 0.36, 0.91, 0.30), "【增益】敌方反弹受到伤害的 %d％（剩余 %d 回合）。可被驱散。" % [s.enemy_reflect_pct, s.enemy_reflect_turns]))
	if s.enemy_charge_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("蓄力(%d回合)" % s.enemy_charge_turns, "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "【增益】敌方处于蓄力状态（剩余 %d 回合），下次攻击威力提高。" % s.enemy_charge_turns))
	if c.battle != null and c.battle.modifiers != null and c.battle.modifiers.employee_ult_id == 4:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("全知降攻 -15％", "eye", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "【减益】维嘉尔【全知镜域】生效：敌方攻击力降低 15％。"))
	if s.enemy_burn_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("灼烧 %d回合" % s.enemy_burn_turns, "fire", Color("#FFF0E6"), Color("#C45100"), Color(0.85, 0.38, 0.05, 0.32), "【减益】灼烧（剩余 %d 回合）：每回合末造成 %d 点火焰伤害。" % [s.enemy_burn_turns, s.enemy_burn_dmg]))
	if s.enemy_def_reduce_turns > 0:
		any_enemy_status = true
		enemy_stats_row.add_child(UIIcons.make_pill("破防 -%d％(%d回合)" % [s.enemy_def_reduce_pct, s.enemy_def_reduce_turns], "arrow-down-bold", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "【减益】破防：敌方防御力降低 %d％（剩余 %d 回合）。" % [s.enemy_def_reduce_pct, s.enemy_def_reduce_turns]))
	if not any_enemy_status:
		enemy_stats_row.add_child(UIIcons.make_pill("无状态", "star-four-points", UITheme.SUB, UITheme.MUTED, Color(0.18, 0.48, 0.94, 0.18), "敌方当前无生效中的增益或减益效果。"))

	var rules_arr: Array = enemy_data.get("rules", [])
	var seen_meta: Array = c.tower.meta.enemy_seen_rules.get(str(s.enemy_id), [])
	var parsed_count: int = 0
	for i in range(rules_arr.size()):
		if seen_meta.has(i) or s.newly_seen_enemy_rules.has(str(i)):
			parsed_count += 1

	_clear_box(enemy_parsed_pill_host)
	enemy_parsed_pill_host.add_child(UIIcons.make_pill("已解析 %d / %d" % [parsed_count, rules_arr.size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))

	_clear_box(enemy_rules_box)
	for i in range(rules_arr.size()):
		var r: Dictionary = rules_arr[i]
		var revealed: bool = seen_meta.has(i) or s.newly_seen_enemy_rules.has(str(i))
		var row: PanelContainer = PanelContainer.new()
		row.theme_type_variation = "SubPanel"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_rules_box.add_child(row)
		var rv: VBoxContainer = VBoxContainer.new()
		rv.add_theme_constant_override("separation", 3)
		row.add_child(rv)
		var top_h: HBoxContainer = HBoxContainer.new()
		top_h.add_theme_constant_override("separation", 6)
		rv.add_child(top_h)
		top_h.add_child(UIIcons.make_icon("check-circle" if revealed else "lock", 16, UITheme.GREEN if revealed else UITheme.MUTED))
		var rl: Label = Label.new()
		rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_font_size_override("font_size", 14)
		if revealed:
			rl.text = "[%d] %s" % [i + 1, GambitFormatter.enemy_rule_text(c.data, s.enemy_id, r)]
			rl.add_theme_color_override("font_color", UITheme.TEXT)
		else:
			rl.text = "[%d] [未解析] ？？？ → ？？？" % [i + 1]
			rl.add_theme_color_override("font_color", UITheme.MUTED)
		top_h.add_child(rl)
		if revealed:
			var base_cd: int = int(r.get("cd", 0))
			var cd_rem: int = int(s.enemy_rule_cd[i]) if i < s.enemy_rule_cd.size() else 0
			if cd_rem <= 0:
				top_h.add_child(UIIcons.make_pill("已就绪", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, Color(0.08, 0.58, 0.35, 0.30), "敌方该规则技能冷却已就绪（基础CD %d），满足条件时将优先触发。" % base_cd))
			else:
				top_h.add_child(UIIcons.make_pill("CD %d" % cd_rem, "timer-outline", UITheme.RED_SOFT, UITheme.RED, Color(0.84, 0.21, 0.27, 0.32), "冷却中：还需 %d 回合后该规则技能才可再次触发（基础CD %d）。" % [cd_rem, base_cd]))
			var desc: String = GambitFormatter.enemy_action_summary(c.data, int(r.get("action_id", -1)))
			if desc != "":
				var dl: Label = Label.new()
				dl.text = "效果：%s" % desc
				dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				dl.add_theme_font_size_override("font_size", 12)
				dl.add_theme_color_override("font_color", UITheme.MUTED)
				rv.add_child(dl)

	# Default action card
	var def_id: int = int(enemy_data.get("default_action_id", 0))
	var def_name: String = GambitFormatter.enemy_action_name(c.data, def_id)
	var def_desc: String = GambitFormatter.enemy_action_summary(c.data, def_id)
	var def_card: PanelContainer = PanelContainer.new()
	def_card.theme_type_variation = "SubPanel"
	def_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_rules_box.add_child(def_card)
	var dv: VBoxContainer = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 2)
	def_card.add_child(dv)
	var dh: HBoxContainer = HBoxContainer.new()
	dh.add_theme_constant_override("separation", 6)
	dv.add_child(dh)
	dh.add_child(UIIcons.make_icon("sword-cross", 15, UITheme.MUTED))
	var dfl: Label = Label.new()
	dfl.text = "[默认行动] → 【%s】" % def_name
	dfl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dfl.add_theme_font_size_override("font_size", 13)
	dfl.add_theme_color_override("font_color", UITheme.MUTED)
	dh.add_child(dfl)
	dh.add_child(UIIcons.make_pill("已就绪", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN, Color(0.08, 0.58, 0.35, 0.25), "无冷却默认行动：当上方所有条件规则均未触发时执行。"))
	if def_desc != "":
		var ddl: Label = Label.new()
		ddl.text = "效果：%s" % def_desc
		ddl.add_theme_font_size_override("font_size", 12)
		ddl.add_theme_color_override("font_color", UITheme.MUTED)
		dv.add_child(ddl)

func _enemy_status(s: BattleState) -> String:
	var a: Array[String] = []
	if s.enemy_atk_buff_turns > 0:
		a.append("增攻%d回合" % s.enemy_atk_buff_turns)
	if s.enemy_reduce_turns > 0:
		a.append("减伤%d回合" % s.enemy_reduce_turns)
	if s.enemy_reflect_turns > 0:
		a.append("反伤%d回合" % s.enemy_reflect_turns)
	return " / ".join(a) if a.size() > 0 else "无"

func _status_list(s: BattleState) -> Array[String]:
	var a: Array[String] = []
	var pid: String = s.partner_id if s.partner_id != "" else c.current_partner_id()
	var mech: Dictionary = c.data.partner_by_id(pid).get("mechanic", {}) as Dictionary
	if s.guard_active:
		a.append("防御指令(减伤50％)")
	if s.dodge_ready:
		a.append("闪避指令" if s.dodge_source == "command" else "闪避")
	if s.attack_cmd_ready:
		a.append("攻击指令(+60％)")
	if s.field_turns > 0:
		a.append(str(mech.get("field_name", "领域")))
	if s.flash_stacks > 0:
		a.append("%s%d" % [str(mech.get("stack_name", "印记")), s.flash_stacks])
	if s.player_reflect_turns > 0:
		a.append("反伤")
	return a

func _status(s: BattleState) -> String:
	var a := _status_list(s)
	return " / ".join(a) if a.size() > 0 else "无"

func _overlay() -> void:
	show_result_overlay()

func show_result_overlay() -> void:
	if _overlay_shown:
		return
	_overlay_shown = true

	var win: bool = c.run.phase == "LOOT_DRAFT" or c.run.phase == "RUN_VICTORY"
	UISfx.play("victory" if win else "defeat")

	var shade: ColorRect = ColorRect.new()
	shade.name = "ResultShade"
	shade.color = Color(0.09, 0.18, 0.34, 0.48)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var o: PanelContainer = PanelContainer.new()
	o.name = "ResultCard"
	o.theme_type_variation = "CardPanel"
	o.custom_minimum_size = Vector2(600, 0)
	center.add_child(o)
	UIMotion.pop_modal(o)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	o.add_child(v)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 8)
	v.add_child(title_row)
	title_row.add_child(UIIcons.make_icon("trophy" if win else "skull", 34, UITheme.GOLD if win else UITheme.RED))
	var t: Label = Label.new()
	t.text = "战斗胜利！" if win else "战斗失败"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", UITheme.GOLD if win else UITheme.RED)
	title_row.add_child(t)

	if win:
		_build_victory_summary(v)
		var b: Button = Button.new()
		b.text = "查看结局" if c.run.phase == "RUN_VICTORY" else "领取战利品 / 继续前进"
		b.custom_minimum_size = Vector2(280, 46)
		b.theme_type_variation = "AccentButton"
		if c.run.phase == "RUN_VICTORY":
			b.pressed.connect(func() -> void: c.finish_run())
		else:
			b.pressed.connect(func() -> void: c.show_loot())
		v.add_child(b)
	else:
		var st: Dictionary = c.tower.last_battle_stats
		var rows: Array = [["交锋回合", st.get("turns", 0)], ["敌方剩余HP", c.battle.state.enemy_hp], ["能量溢出", st.get("en_ovf", 0)], ["未命中主动规则", st.get("no_rule", 0)], ["响应受阻", st.get("resp_noen", 0) + st.get("resp_cd", 0)], ["最高承伤", st.get("max_dmg", 0)]]
		for row in rows:
			var l: Label = Label.new()
			l.text = "%s：%s" % [row[0], row[1]]
			l.add_theme_color_override("font_color", UITheme.TEXT)
			v.add_child(l)
		var retry: Button = Button.new()
		retry.text = "调整战术重试"
		retry.custom_minimum_size = Vector2(260, 46)
		retry.theme_type_variation = "AccentButton"
		retry.pressed.connect(func() -> void: c.retry_battle())
		v.add_child(retry)
		var ab: Button = Button.new()
		ab.text = "放弃撤离"
		ab.custom_minimum_size = Vector2(160, 40)
		ab.theme_type_variation = "DangerButton"
		ab.pressed.connect(func() -> void: c.abandon_run())
		v.add_child(ab)

func _build_victory_summary(v: VBoxContainer) -> void:
	var summary: Dictionary = c.tower.last_victory_summary
	var enemy_name: String = str(summary.get("enemy_name", ""))
	var sub: Label = Label.new()
	sub.text = "击败【%s】｜ 共 %d 回合" % [enemy_name, int(summary.get("turns", 0))]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UITheme.CYAN)
	v.add_child(sub)
	var bonus_coins: int = int(summary.get("bonus_coins", 0))
	var coin_text: String = "获得辉光币：+%d" % int(summary.get("coins_gained", 0))
	if bonus_coins > 0:
		coin_text += "（含额外 +%d）" % bonus_coins
	v.add_child(_summary_line(coin_text, UITheme.GOLD))
	var favor_gained: int = int(summary.get("favor_gained", 0))
	if favor_gained > 0:
		v.add_child(_summary_line("获得羁绊好感：+%d" % favor_gained, UITheme.GOLD))
	var heal_amount: int = int(summary.get("heal_amount", 0))
	if heal_amount > 0:
		v.add_child(_summary_line("战后回复：+%d HP" % heal_amount, UITheme.GREEN))
	v.add_child(_summary_line("情报解析：已解析【%s】全部行动规则" % enemy_name, UITheme.TEXT))
	v.add_child(_summary_line("当前状态：HP %d/%d ｜ 辉光币 %d" % [int(summary.get("hp", c.run.hp)), int(summary.get("max_hp", c.run.max_hp)), int(summary.get("coins", c.run.coins))], UITheme.TEXT))
	var loot_text: String = "已登顶星塔！点击查看结局"
	if c.run.phase != "RUN_VICTORY":
		var name_map: Dictionary = {"core": "核心潜能", "general": "通用潜能", "chip": "秘纹", "extra": "额外技能"}
		var names: Array[String] = []
		var rewards: Array = summary.get("pending_rewards", [])
		for r in rewards:
			var key: String = str(r)
			names.append(str(name_map.get(key, key)))
		loot_text = "待领取战利品：%s" % ("、".join(names) if not names.is_empty() else "无")
	v.add_child(_summary_line(loot_text, UITheme.MUTED))

func _summary_line(text: String, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	return l
