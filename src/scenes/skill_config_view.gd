extends Control

const RESPONSE_COND_ID := 23

var c: GameController
var error_text: String = ""
var success_text: String = ""

func setup(ctrl: GameController) -> void: c = ctrl; _build()
func _pid() -> String: return c.current_partner_id() if c != null else "laru"

func _unlocked(id: int) -> bool:
	return id >= 13 and not c.data.skill_by_id(id).is_empty() and (c.run.unlocked_extra_skills.has(id) or c.run.equipped_extra_skills.has(id))

func _build() -> void:
	var v := UI.page_shell(self, "tower", 28, 14, 10); var pid := _pid()
	var hv := UI.vbox(UI.panel(v, "CardPanel"), 4); var head := UI.hbox(hv, 8)
	head.add_child(UIIcons.make_section_header("技能配置", "auto-fix", UITheme.GOLD, 26)); UI.spacer(head)
	var eq_cnt := 0; var un_cnt := 0
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) > 0: eq_cnt += 1
	for sk in c.data.skills_for_partner(pid):
		if _unlocked(int((sk as Dictionary).id)): un_cnt += 1
	head.add_child(UIIcons.make_pill("额外技能栏 %d / 4" % eq_cnt, "auto-fix", UITheme.AZURE_SOFT, UITheme.CYAN))
	head.add_child(UIIcons.make_pill("已习得 %d 项" % un_cnt, "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	var back := UI.btn(head, "← 返回", func() -> void: c.return_from_side_view(), "SecondaryButton", Vector2(104, 38))
	back.name = "SkillConfigBackBtn"; back.set_meta("sfx_key", "cancel")
	UI.lbl(hv, "将已习得的额外技能装配到 4 个栏位中；同一技能不能重复装配。战斗中会与基础四技能一同进入战术规则选择。", 13, UITheme.MUTED)
	if error_text != "": v.add_child(UI.notice(error_text))
	if success_text != "": v.add_child(UI.notice(success_text, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))

	v.add_child(UIIcons.make_section_header("装配栏位", "cards-outline", UITheme.GOLD, 18))
	var slots := GridContainer.new(); slots.columns = 4; slots.add_theme_constant_override("h_separation", 10); v.add_child(slots)
	for i in range(4):
		var si := i; var sid := int(c.run.equipped_extra_skills[si])
		var cv := UI.vbox(UI.panel(slots, "CardPanelSelected" if sid > 0 else "SubPanel", true, false, Vector2.ZERO, true), 6)
		var top := UI.hbox(cv, 6)
		top.add_child(UIIcons.make_pill("栏位 %d" % (si + 1), "cards-outline", UITheme.AZURE_SOFT if sid == 0 else UITheme.GOLD_SOFT, UITheme.CYAN if sid == 0 else UITheme.GOLD))
		UI.spacer(top)
		if sid > 0: UI.btn(top, "卸下", func() -> void: unequip(si), "SecondaryButton", Vector2(64, 30))
		var body := UI.hbox(cv, 8)
		if sid > 0:
			var sk := c.data.skill_for_partner(pid, sid); var cd := int(sk.get("cd", 0))
			body.add_child(UIIcons.make_skill_badge(sid, 48, pid))
			var inf := UI.vbox(body, 2, true)
			UI.lbl(inf, str(sk.get("name", GambitFormatter.skill_name(c.data, sid, pid))), 16, UITheme.GOLD)
			inf.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		else:
			var ef := UI.panel(body, "SubPanel", false, false, Vector2(48, 48)); ef.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var ec := CenterContainer.new(); ef.add_child(ec); ec.add_child(UIIcons.make_icon("auto-fix", 26, UITheme.DISABLED))
			var ei := UI.vbox(body, 2, true); UI.lbl(ei, "空栏位", 16, UITheme.MUTED, false); UI.lbl(ei, "从下方技能池选择装配", 12, UITheme.DISABLED)

	var ph := UI.hbox(v, 8)
	ph.add_child(UIIcons.make_section_header("额外技能池（含未习得）", "star-four-points", UITheme.GOLD, 18)); UI.spacer(ph)
	ph.add_child(UIIcons.make_pill("已习得技能可装配 · 未习得仅作预览", "information", UITheme.AZURE_SOFT, UITheme.CYAN))
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sc)
	var grid: GridContainer = null; var shown := 0
	var has_disabled_rule := c.run.gambit_rules.any(func(r: GambitRule) -> bool: return not r.enabled)
	if eq_cnt == 4: UI.lbl(ph, "技能栏已满，请先卸下技能", 13, UITheme.MUTED)
	elif not has_disabled_rule: UI.lbl(ph, "8 条规则均已启用，需先停用一条才能快捷设置响应", 13, UITheme.MUTED)
	for raw in c.data.skills_for_partner(pid):
		var sk := raw as Dictionary; var id := int(sk.id)
		if id < 13 or c.data.skill_by_id(id).is_empty(): continue
		if grid == null:
			grid = GridContainer.new(); grid.columns = 3; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 8); sc.add_child(grid)
		shown += 1
		var cv := UI.vbox(UI.panel(grid, "SubPanel", true, false, Vector2.ZERO, true), 5)
		var top := UI.hbox(cv, 8); top.add_child(UIIcons.make_skill_badge(id, 48, pid))
		var inf := UI.vbox(top, 2, true); UI.lbl(inf, str(sk.name), 16, UITheme.GOLD)
		var cd := int(sk.get("cd", 0)); inf.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		var un := _unlocked(id); var eq := c.run.equipped_extra_skills.has(id)
		inf.add_child(UIIcons.make_pill("已装配" if eq else ("已习得" if un else "未习得"), "check-circle" if eq else ("lock-open" if un else "lock"), UITheme.GREEN_SOFT if eq else (UITheme.AZURE_SOFT if un else UITheme.SUB), UITheme.GREEN if eq else (UITheme.CYAN if un else UITheme.MUTED)))
		UI.lbl(cv, str(sk.desc).replace("%", "％"), 13, UITheme.TEXT, true, true)
		if un and not eq and has_disabled_rule and eq_cnt < 4:
			var br := UI.hbox(cv, 6)
			UI.btn(br, "装配", func() -> void: equip(id), "AccentButton", Vector2(0, 36), true)
			var rb := UI.btn(br, "装配并设响应", func() -> void: equip_and_set_response(id), "SecondaryButton", Vector2(0, 36), true)
			rb.name = "EquipRespBtn_%d" % id
		else:
			UI.btn(cv, "已装配" if eq else ("装配" if un else "未习得"), func() -> void: equip(id), "SecondaryButton" if eq or not un else "AccentButton", Vector2(100, 36), true, eq or not un)
	if shown == 0:
		var ev := UI.vbox(UI.panel(sc, "SubPanel", true, false, Vector2(0, 132), true), 10)
		ev.add_child(UIIcons.make_icon("star-four-points", 30, UITheme.DISABLED))
		UI.lbl(ev, "尚未习得额外技能。可在星塔商店购买技能三选一，或通过星塔奇遇与羁绊解锁获得。", 14, UITheme.MUTED, true, true, HORIZONTAL_ALIGNMENT_CENTER).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIMotion.enter_page(self)

func equip_and_set_response(id: int) -> bool:
	success_text = ""
	if not _unlocked(id): error_text = "技能尚未习得，无法装配"; _build(); return false
	var slot := c.run.equipped_extra_skills.find(id)
	if slot < 0: slot = c.run.equipped_extra_skills.find(0)
	if slot < 0: error_text = "四个栏位已满"; _build(); return false
	var ri := -1
	for i in range(c.run.gambit_rules.size()):
		var candidate := c.run.gambit_rules[i]
		if candidate.is_empty_slot(): ri = i; break
		if not candidate.enabled and ri < 0: ri = i
	if ri < 0: error_text = "没有可用的停用规则槽，请先在战术规则中停用一条规则"; _build(); return false
	var r := c.run.gambit_rules[ri]
	if not r.is_empty_slot():
		var old := GambitFormatter.rule_line(c.data, c.run, ri, r)
		if r.chip_id > 0: old += "（将卸下秘纹「%s」）" % c.data.chip_by_id(r.chip_id).get("name", str(r.chip_id))
		var resp := c.data.response_by_cond(RESPONSE_COND_ID)
		var msg := "%s\n替换为「%s → %s」，基础消耗 %d 能量。" % [old, resp.name, GambitFormatter.skill_name(c.data, id, _pid()), resp.energy_cost]
		c.show_notice("覆盖停用规则 %d？" % (ri + 1), msg, _commit_response.bind(id, slot, ri), "装配并覆盖")
		return false
	_commit_response(id, slot, ri)
	return true

func _commit_response(id: int, slot: int, ri: int) -> void:
	c.run.equipped_extra_skills[slot] = id
	var r := c.run.gambit_rules[ri]
	r.enabled = true; r.cond1 = RESPONSE_COND_ID; r.arg1 = 0; r.cond2 = 0; r.arg2 = 0; r.skill_id = id; r.chip_id = 0
	var pid := _pid(); var nm := str(c.data.skill_for_partner(pid, id).get("name", GambitFormatter.skill_name(c.data, id, pid)))
	error_text = ""; success_text = "已装配【%s】并在规则 %d 创建响应规则！" % [nm, ri + 1]
	_build()

func equip(id: int) -> bool:
	success_text = ""
	if not _unlocked(id): error_text = "技能尚未习得，无法装配"; _build(); return false
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) == id: error_text = "技能已位于栏位 %d" % (i + 1); _build(); return false
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) == 0: c.run.equipped_extra_skills[i] = id; _build(); return true
	error_text = "四个栏位已满"; _build(); return false

func unequip(slot: int) -> void: success_text = ""; c.run.equipped_extra_skills[slot] = 0; _build()
