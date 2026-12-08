extends PanelContainer

var c: GameController
var rule_index: int = 0
var on_pick: Callable
var skill_list: VBoxContainer

func setup(ctrl: GameController, ri: int, cb: Callable = Callable()) -> void:
	c = ctrl; rule_index = ri; on_pick = cb; _build()

func available_skill_ids() -> Array[int]:
	var ids: Array[int] = [0, 1, 2, 3]
	if c != null and c.run != null:
		for x in c.run.equipped_extra_skills:
			var sid := int(x)
			if sid > 0 and not ids.has(sid): ids.append(sid)
	return ids

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL; clip_contents = true
	var root := UI.vbox(self, 8, true, true); var pid := c.current_partner_id() if c != null else "laru"
	var cur := int(c.run.gambit_rules[rule_index].skill_id) if rule_index >= 0 and rule_index < c.run.gambit_rules.size() else 0
	var hdr := UI.hbox(root, 8, BoxContainer.ALIGNMENT_BEGIN, true)
	hdr.add_child(UIIcons.make_section_header("为规则 %d 选择行动技能" % (rule_index + 1), "auto-fix", UITheme.GOLD, 18)); UI.spacer(hdr)
	hdr.add_child(UIIcons.make_pill("当前：%s" % GambitFormatter.skill_label(c.data, cur, pid), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	UI.lbl(root, "点击技能即可装配到当前规则；标志（普）（主）（辅）（绝）（额外）代表技能类型。", 13, UITheme.MUTED)
	skill_list = UI.scroll_vbox(root, 8)[1] as VBoxContainer; skill_list.name = "SkillList"
	for sid in available_skill_ids():
		var id := sid; var sk := c.data.skill_for_partner(pid, id); var cd := int(sk.get("cd", 0))
		var is_cur := id == cur
		var h := UI.hbox(UI.panel(skill_list, "CardPanelSelected" if is_cur else "SubPanel", true, false, Vector2.ZERO, true), 10)
		h.add_child(UIIcons.make_skill_badge(id, 48, pid))
		var inf := UI.vbox(h, 3, true); var nr := UI.hbox(inf, 6)
		UI.lbl(nr, GambitFormatter.skill_label(c.data, id, pid), 16, UITheme.GOLD, true, true)
		nr.add_child(UIIcons.make_pill("无冷却" if cd <= 0 else "冷却 %d 回合" % cd, "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		if is_cur: nr.add_child(UIIcons.make_pill("当前已选", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
		var desc := str(sk.get("desc", "")).replace("%", "％")
		if desc != "": UI.lbl(inf, desc, 13, UITheme.MUTED, true, true)
		var b := UI.btn(h, "已装配" if is_cur else "选择", func() -> void: pick_skill(id), "PrimaryButton" if is_cur else "AccentButton", Vector2(92, 40))
		b.name = "SkillButton%d" % id; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func pick_skill(sid: int) -> void:
	if on_pick.is_valid(): on_pick.call(sid)
