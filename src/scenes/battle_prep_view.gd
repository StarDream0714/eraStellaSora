extends Control

const StatBarScene := preload("res://src/scenes/components/stat_bar.tscn")

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl; _build()

func _build() -> void:
	var v := UI.page_shell(self, "tower", 18, 10, 8, "PrepMargins")
	var cols := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true)
	var left := UI.panel(cols, "CardPanel", true, true, Vector2.ZERO, true); left.name = "PlayerPrepCard"
	var lv := UI.vbox(left, 6); var hdr := UI.hbox(lv, 10)
	var pid := c.current_partner_id(); var pname := c.current_partner_name(); var pelem := c.data.partner_element(pid)
	hdr.add_child(UI.portrait_frame(Vector2(124, 116), pid, pname, "星塔搭档"))
	var hv := UI.vbox(hdr, 5, true)
	hv.add_child(UIIcons.make_section_header("我方战备 · %s" % pname, "shield", UITheme.CYAN, 20))
	var bar := StatBarScene.instantiate(); bar.setup("HP", c.run.hp, c.run.max_hp, "HpBar"); hv.add_child(bar)
	var en_max := GambitFormatter.effective_en_max(c.run)
	var ebar := StatBarScene.instantiate(); ebar.setup("能量", mini(en_max, c.run.temp_start_energy + (20 if c.run.bond_lv >= 2 else 0)), en_max, "EnergyBar"); hv.add_child(ebar)
	var pp := UI.hbox(hv, 8)
	pp.add_child(_stat_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [c.run.atk, c.run.def, c.run.spd], "sword-cross", UITheme.RED))
	pp.add_child(_stat_pill("暴击 %d％ ｜ 暴伤 %d％" % [c.run.crit, c.run.critdmg], "star-four-points", UITheme.GOLD))
	var es := ElementSystem.spec(pelem)
	var ec := UI.panel(hv, "", true); ec.mouse_filter = Control.MOUSE_FILTER_STOP; ec.tooltip_text = ElementSystem.build_element_tooltip(pelem)
	ec.add_theme_stylebox_override("panel", UI.box(es["bg"] as Color, es["border"] as Color, 10, 8, 4))
	var eh := UI.hbox(ec, 8); eh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eh.add_child(UIIcons.make_element_pill(pelem, false))
	UI.lbl(eh, "破韧效果 · %s ｜ 协同 · %s" % [str(es["break_short"]), str(es["cmd_short"])], 12, es["fg"] as Color, true, true).mouse_filter = Control.MOUSE_FILTER_IGNORE

	var trow := UI.hbox(lv, 6)
	for td in [["夜谈：下场终伤+%d％" % c.run.temp_dmg_bonus_pct, c.run.temp_dmg_bonus_pct > 0, UITheme.CYAN], ["处方：下场受伤-%d％" % c.run.temp_dmg_reduce_pct, c.run.temp_dmg_reduce_pct > 0, UITheme.CYAN], ["下场初始能量+%d" % c.run.temp_start_energy, c.run.temp_start_energy > 0, UITheme.GOLD]]:
		if not bool(td[1]): continue
		var col := td[2] as Color; var tp := UI.panel(trow, ""); tp.add_theme_stylebox_override("panel", UI.box(Color(col, 0.10), Color(col, 0.24), 999, 9, 3))
		UI.lbl(tp, str(td[0]), 12, col, false)

	var tactics := UI.hbox(lv, 10)
	tactics.add_child(UIIcons.make_section_header("战术规则（8 条）", "sword-cross", UITheme.GOLD, 18))
	UI.lbl(tactics, "开战前可在顶部「战术规则」设置响应和秘纹", 13, UITheme.MUTED, true, true)
	var rv := UI.scroll_vbox(lv, 4)[1] as VBoxContainer
	for i in range(c.run.gambit_rules.size()):
		var rule: GambitRule = c.run.gambit_rules[i]; var resp := GambitEvaluator.is_response(rule.cond1)
		var bg := Color("#FFFBF0") if rule.enabled and resp else (Color("#F6FAFF") if rule.enabled else Color("#F4F7FB"))
		var bd := Color("#ECD08A") if rule.enabled and resp else (Color("#CEE1F6") if rule.enabled else Color("#DFE7F1"))
		var ibg := UITheme.GOLD_SOFT if rule.enabled and resp else (UITheme.AZURE_SOFT if rule.enabled else Color("#E8EEF6"))
		var ifg := UITheme.GOLD if rule.enabled and resp else (UITheme.CYAN if rule.enabled else UITheme.DISABLED)
		var bc := Color("#9A5B00") if rule.enabled and resp else (UITheme.TEXT if rule.enabled else UITheme.DISABLED)
		var card := UI.panel(rv, "", true); card.name = "PlayerRuleCard%d" % (i + 1)
		card.add_theme_stylebox_override("panel", UI.box(bg, bd, 9, 10, 5))
		var rh := UI.hbox(card, 8)
		var ip := UI.panel(rh, "", false, false, Vector2(24, 24)); ip.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ip.add_theme_stylebox_override("panel", UI.box(ibg, Color(ifg, 0.25), 999, 5, 1))
		UI.lbl(ip, "%d" % (i + 1), 12, ifg, false, false, HORIZONTAL_ALIGNMENT_CENTER).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UI.lbl(rh, GambitFormatter.rule_line(c.data, c.run, i, rule).replace("%", "％"), 13, bc, true, true)

	var right := UI.panel(cols, "CardPanel", true, true, Vector2.ZERO, true); right.name = "EnemyPrepCard"
	var rv2 := UI.vbox(right, 6); var e := c.enemy(); var ehead := UI.hbox(rv2, 10)
	ehead.add_child(UI.portrait_frame(Vector2(124, 116), e, "", "", true))
	var eiv := UI.vbox(ehead, 5, true)
	UI.lbl(eiv, "%s ｜ %s" % [str(e.get("name", "")), GambitFormatter.enemy_tier_label(int(e.get("tier", e.get("rank", 1))))], 20, UITheme.GOLD)
	var ehb := StatBarScene.instantiate(); ehb.setup("敌方HP", int(e.get("hp", 1)), int(e.get("hp", 1)), "EnemyHpBar"); eiv.add_child(ehb)
	var tbar := StatBarScene.instantiate(); tbar.setup("韧性", 100, 100, "ToughnessBar"); eiv.add_child(tbar)
	var ep := UI.hbox(eiv, 8); ep.add_child(_stat_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [int(e.get("atk", 0)), int(e.get("def", 0)), int(e.get("spd", 0))], "sword-cross", UITheme.RED))
	eiv.add_child(UIIcons.make_weakness_row(c.data.enemy_weaknesses(int(e.get("id", 0))), pelem, false))
	var to := BattleEngine.compute_turn_order(c.run.spd, int(e.get("spd", 0)))
	var marks := "①②③"; var pn := 0; var en := 0; var parts: PackedStringArray = []
	for side in to.get("order", []):
		if side == "player": parts.append(c.current_partner_name() + marks[pn]); pn += 1
		else: parts.append("敌" + marks[en]); en += 1
	var p_first := bool(to.get("player_first", true)); var fa := int(to.get("fast_actions", 1))
	var suffix := "我先手" if p_first else "敌先手"
	if fa >= 2: suffix = "我方 %d 动" % fa if p_first else "敌方 %d 动" % fa
	var tp := UIIcons.make_pill("首回合顺序：" + " → ".join(parts) + "（%s）" % suffix, "flash", UITheme.AZURE_SOFT, UITheme.CYAN, Color(UITheme.CYAN, 0.25), "速度较快者先手（同速我方先手）；按速比每回合最多行动 3 次。我方速度 %d，敌方速度 %d。" % [c.run.spd, int(e.get("spd", 0))])
	tp.name = "PrepTurnOrderPill"; eiv.add_child(tp)

	var eid := int(e.get("id", 0)); var seen: Array = c.tower.meta.enemy_seen_rules.get(str(eid), []) as Array
	var erules: Array = e.get("rules", []) as Array
	var ih := UI.hbox(rv2, 8); ih.add_child(UIIcons.make_section_header("敌方行动情报", "eye", UITheme.GOLD, 18)); UI.spacer(ih)
	ih.add_child(UIIcons.make_pill("已解析 %d/%d" % [seen.size(), erules.size()], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	var elv := UI.scroll_vbox(rv2, 5)[1] as VBoxContainer
	for idx in range(erules.size()):
		var r := erules[idx] as Dictionary; var rev := seen.has(idx)
		var rp := UI.panel(elv, "", true); rp.name = "EnemyRuleCard%d" % (idx + 1)
		rp.add_theme_stylebox_override("panel", UI.box(Color("#F4FAFF") if rev else Color("#F4F7FC"), Color("#B9D8F6") if rev else Color("#D5E2F1"), 9, 10, 6))
		var rvb := UI.vbox(rp, 3); var th := UI.hbox(rvb, 6)
		th.add_child(UIIcons.make_icon("check-circle" if rev else "lock-outline", 15, UITheme.GREEN if rev else UITheme.MUTED))
		UI.lbl(th, "[%d] %s" % [idx + 1, GambitFormatter.enemy_rule_text(c.data, eid, r).replace("%", "％")] if rev else "[%d] [未解析] ？？？ → ？？？" % (idx + 1), 14, UITheme.TEXT if rev else UITheme.MUTED, true, true)
		if rev:
			var ad := GambitFormatter.enemy_action_summary(c.data, int(r.get("action_id", -1))).replace("%", "％")
			if ad != "": UI.lbl(rvb, "效果：%s" % ad, 12, UITheme.MUTED)
	var def_id := int(e.get("default_action_id", 0))
	var dc := UI.panel(elv, "", true); dc.name = "EnemyDefaultRuleCard"; dc.add_theme_stylebox_override("panel", UI.box(Color("#F8F9FC"), Color("#D7E0EC"), 9, 10, 6))
	var dv := UI.vbox(dc, 2); var dh := UI.hbox(dv, 6)
	dh.add_child(UIIcons.make_icon("sword-cross", 15, UITheme.CYAN))
	UI.lbl(dh, "[默认] → 【%s】" % GambitFormatter.enemy_action_name(c.data, def_id).replace("%", "％"), 14, UITheme.TEXT, true, true)
	var dd := GambitFormatter.enemy_action_summary(c.data, def_id).replace("%", "％")
	if dd != "": UI.lbl(dv, "效果：%s" % dd, 12, UITheme.MUTED)

	var bot := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(bot, "开始战斗", func() -> void: c.start_battle(), "AccentButton", Vector2(240, 44))
	UI.btn(bot, "放弃本局", func() -> void: c.request_abandon_run(), "DangerButton", Vector2(160, 44))
	UIMotion.enter_page(self)

func _stat_pill(text: String, icon: String, color: Color) -> PanelContainer:
	var p := UI.panel(null, "SubPanel", true, false, Vector2(0, 34))
	p.add_theme_stylebox_override("panel", UI.box(UITheme.SUB, UITheme.BORDER, 9, 9, 4))
	var h := UI.hbox(p, 5); h.add_child(UIIcons.make_icon(icon, 15, color)); UI.lbl(h, text, 13, UITheme.TEXT, false)
	return p
