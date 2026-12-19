extends Control

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	var v := UI.page_shell(self, "campfire", 24, 12, 9)
	var info := c.tower.camp_preview()
	var hh := UI.hbox(UI.panel(v, "CardPanel"), 10)
	hh.add_child(UIIcons.make_section_header("营火休整", "fire", UITheme.GOLD, 28))
	hh.add_child(UIIcons.make_pill("%dF · 星塔营地" % c.run.current_floor, "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN)); UI.spacer(hh)
	hh.add_child(UIIcons.make_pill("%s HP %d/%d" % [c.current_partner_name(), c.run.hp, c.run.max_hp], "heart", UITheme.RED_SOFT, UITheme.RED))
	hh.add_child(UIIcons.make_pill("好感 %d" % c.run.favor, "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	_boss_intel(v, info)
	var echo := c.tower.event_system.camp_echo(c.run)
	if echo != "": UI.lbl(v, echo, 15, UITheme.TEXT, true, true, HORIZONTAL_ALIGNMENT_CENTER).name = "CampEcho"
	var row := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true); row.name = "CampfireChoices"
	var heal := int(info.heal)
	var heal_cv := _card(row, "heart", UITheme.GREEN, UITheme.GREEN_SOFT, "休息回复", "她往火里添了两段木柴，把背包推过来给你当枕头。", [
		["回复 %d HP" % heal, "heart", UITheme.GREEN_SOFT, UITheme.GREEN],
		["%d → %d / %d" % [c.run.hp, c.run.hp + heal, c.run.max_hp], "heart-pulse", UITheme.RED_SOFT, UITheme.RED],
	], "生命已满，今晚可以研习或夜谈。" if heal == 0 else "可恢复最大生命的 %d％，不会超过上限。" % int(c.data.economy().campfire.heal_pct_max_hp))
	UI.btn(heal_cv, "选择休息" if heal > 0 else "生命已满", func() -> void: c.campfire_action(1), "AccentButton", Vector2(0, 44), false, heal == 0).name = "CampRest"

	var draft_cv := _card(row, "auto-fix", UITheme.GOLD, UITheme.GOLD_SOFT, "潜能与秘纹研习", "把一路收集的笔记摊在火光下，今晚够你们研习一项。", [
		["核心剩余 %d 组" % info.groups, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD],
		["启用规则空位 %d" % info.free_slots, "auto-fix", UITheme.AZURE_SOFT, UITheme.CYAN],
	], "只抽未持有的核心组，不会替换已有核心。\n" + ("在「战术规则」装配秘纹。" if info.free_slots > 0 else "启用的规则已挂满，换下旧秘纹后可装配。"))
	UI.btn(draft_cv, "研习核心潜能" if info.groups else "核心组已满", func() -> void: _study("core"), "AccentButton", Vector2(0, 40), false, not info.groups).name = "CampCore"
	UI.btn(draft_cv, "研习常规秘纹" if info.chips else "常规秘纹已满", func() -> void: _study("chip"), "SecondaryButton", Vector2(0, 40), false, not info.chips).name = "CampChip"

	var talk: Dictionary = info.talk
	var bond := "羁绊 LV%d · 已满级" % talk.level
	if talk.level > c.run.bond_lv:
		bond = "升至羁绊 LV%d" % talk.level
		var level: Dictionary = c.data.milestones().bond.levels[int(talk.level) - 1]
		bond += "，" + "、".join(level.unlocks)
	elif talk.remaining > 0: bond = "夜谈后距离羁绊 LV%d 还差 %d 好感" % [int(talk.level) + 1, talk.remaining]
	var talk_cv := _card(row, "star-four-points", UITheme.CYAN, UITheme.AZURE_SOFT, "营火夜谈", "她把热饮分给你一半，问你还记不记得刚进塔时说过的话。", [
		["好感 %d → %d" % [c.run.favor, talk.favor], "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD],
		["下战终伤 +%d％" % info.bonus, "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN],
	], bond + "。")
	UI.btn(talk_cv, "开始夜谈", func() -> void: c.campfire_action(3), "AccentButton", Vector2(0, 44)).name = "CampTalk"
	for button in row.find_children("*", "Button", true, false):
		if button.disabled: button.add_theme_color_override("font_disabled_color", UITheme.TEXT)
	UIMotion.enter_page(self); UIMotion.stagger_children(row, 0.06)

func _study(kind: String) -> void:
	var what := "核心潜能" if kind == "core" else "常规秘纹"
	c.show_notice("研习%s？" % what, "确认后抽取%s候选，今晚不能再休息或夜谈。即使跳过奖励，也会前往下一层。" % what, c.campfire_action.bind(2, kind), "确认研习")

func _boss_intel(v: VBoxContainer, info: Dictionary) -> void:
	var eid := int(info.boss)
	var enemy := c.data.enemy_by_id(eid)
	var order: Dictionary = info.order
	var h := UI.hbox(UI.panel(v, "SubPanel"), 12)
	h.add_child(UIIcons.make_icon("crown", 22, UITheme.GOLD))
	UI.lbl(h, "%dF  %s" % [c.run.current_floor + 1, enemy.name], 18, UITheme.GOLD, false)
	UI.lbl(h, "按当前状态  我速 %d · 敌速 %d  %s" % [order.player_spd, order.enemy_spd, "我方先手" if order.player_first else "敌方先手"], 14, UITheme.TEXT, false)
	h.add_child(UIIcons.make_weakness_row(c.data.enemy_weaknesses(eid), c.data.partner_element(c.current_partner_id()), true))
	UI.spacer(h)
	var rules: Array = enemy.rules
	var lines: PackedStringArray = []
	for i in info.known:
		lines.append("第 %d 条　%s" % [i + 1, GambitFormatter.enemy_rule_text(c.data, eid, rules[i])])
		lines.append(GambitFormatter.enemy_action_summary(c.data, int(rules[i].action_id)))
	var label := "已解析 %d/%d  ·  查看情报" % [info.known.size(), rules.size()]
	UI.btn(h, label, func() -> void:
		c.show_notice(str(enemy.name), "特殊行动尚未解析。接战后，已见过的行动会记录在图鉴中。" if lines.is_empty() else "\n".join(lines))
	, "SecondaryButton", Vector2(202, 36)).name = "BossIntel"

func _card(row: HBoxContainer, icon: String, col: Color, soft: Color, title: String, intro: String, pills: Array, desc: String) -> VBoxContainer:
	var cv := UI.vbox(UI.panel(row, "CardPanel", true, true, Vector2(360, 0), true), 8, true, true)
	var ban := UI.panel(cv, "", false, false, Vector2(0, 86), true)
	ban.add_theme_stylebox_override("panel", UI.box(soft, Color(col, 0.24), 14, 10, 10, 1, 8, Color(0.12, 0.28, 0.52, 0.08), 3))
	var cc := CenterContainer.new(); ban.add_child(cc); cc.add_child(UIIcons.make_icon(icon, 56, col))
	UI.lbl(cv, title, 22, UITheme.GOLD); UI.lbl(cv, intro, 13, UITheme.TEXT)
	var pr := UI.hbox(cv, 6)
	for pl in pills: pr.add_child(UIIcons.make_pill(str(pl[0]), str(pl[1]), pl[2] as Color, pl[3] as Color))
	UI.lbl(cv, desc, 13, UITheme.MUTED).size_flags_vertical = Control.SIZE_EXPAND_FILL
	return cv
