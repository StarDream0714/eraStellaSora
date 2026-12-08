extends PanelContainer

var c: GameController
var rule_index: int = 0
var error_text: String = ""

func setup(ctrl: GameController, ri: int) -> void:
	c = ctrl; rule_index = ri; error_text = ""; _build()

func _owned(id: int) -> int: return int(c.run.chips.get(str(id), c.run.chips.get(id, 0)))
func _used(id: int) -> int:
	var n := 0
	for r: GambitRule in c.run.gambit_rules:
		if r.chip_id == id: n += 1
	return n

func _rule_text(i: int) -> String:
	var r: GambitRule = c.run.gambit_rules[i]; var ct := "未装配"
	if r.chip_id > 0:
		var ch := c.data.chip_by_id(r.chip_id)
		ct = "%s ｜ %s" % [str(ch.name), str(ch.short_desc)] if not ch.is_empty() else "秘纹%d" % r.chip_id
	return "%d. %s ｜ %s" % [i + 1, GambitFormatter.skill_label(c.data, r.skill_id, c.current_partner_id()), ct]

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL; clip_contents = true
	var root := UI.hbox(self, 12, BoxContainer.ALIGNMENT_BEGIN, true, true)
	var lv := UI.vbox(UI.panel(root, "SubPanel", true, true, Vector2.ZERO, true), 8)
	var head := UI.hbox(lv, 8)
	head.add_child(UIIcons.make_section_header("8 条规则秘纹总览", "format-list-bulleted", UITheme.GOLD, 17)); UI.spacer(head)
	UI.btn(head, "全部卸下", unmount_all, "DangerButton", Vector2(110, 36))
	var list := UI.scroll_vbox(lv, 4)[1] as VBoxContainer
	for idx in range(8):
		var ri := idx; var r: GambitRule = c.run.gambit_rules[ri]; var row := UI.hbox(list, 4)
		var b := UI.btn(row, _rule_text(ri), func() -> void: rule_index = ri; error_text = ""; _build(), "PrimaryButton" if ri == rule_index else "SecondaryButton", Vector2(0, 42), true)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.clip_text = true
		UI.btn(row, "卸下", func() -> void: c.run.gambit_rules[ri].chip_id = 0; error_text = ""; _build(), "SecondaryButton", Vector2(64, 42), false, r.chip_id == 0)

	var rv := UI.vbox(UI.panel(root, "SubPanel", false, true, Vector2(410, 0), true), 8)
	UI.lbl(rv, "当前选中：规则 %d" % (rule_index + 1), 17, UITheme.GOLD, true, true)
	UI.lbl(rv, "行动技能：%s" % GambitFormatter.skill_label(c.data, c.run.gambit_rules[rule_index].skill_id, c.current_partner_id()), 13, UITheme.MUTED)
	if error_text != "": UI.lbl(rv, error_text, 0, UITheme.RED, true, true)
	var cbox := UI.scroll_vbox(rv, 6)[1] as VBoxContainer; var own_cnt := 0
	for raw in c.data.chips():
		var ch := raw as Dictionary; var id := int(ch.id); var own := _owned(id)
		if own <= 0: continue
		own_cnt += 1; var used := _used(id)
		var h := UI.hbox(UI.panel(cbox, "SubPanel", true, false, Vector2.ZERO, true), 9)
		var fr := UI.panel(h, "SubPanel", false, false, Vector2(64, 48), true); fr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var cc := CenterContainer.new(); fr.add_child(cc); UI.tex(cc, UIIcons.chip_texture(id), Vector2(56, 40))
		var inf := UI.vbox(h, 4, true)
		UI.lbl(inf, str(ch.name), 15, UITheme.GOLD, true, true)
		inf.add_child(UIIcons.make_pill("已装配 %d / 持有 %d" % [used, own], "puzzle", UITheme.GREEN_SOFT if used < own else UITheme.RED_SOFT, UITheme.GREEN if used < own else UITheme.RED))
		UI.lbl(inf, str(ch.full_desc).replace("%", "％"), 12, UITheme.MUTED, true, true)
		var cid := id
		UI.btn(h, "已满" if used >= own else "装配", func() -> void: mount(cid), "SecondaryButton" if used >= own else "AccentButton", Vector2(84, 38), false, used >= own).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if own_cnt == 0: UI.lbl(cbox, "当前未持有任何秘纹。可在星塔商店购买秘纹三选一。", 0, UITheme.MUTED, true, true)

func mount(id: int) -> bool:
	if _used(id) >= _owned(id): error_text = "该秘纹已全部装配"; _build(); return false
	c.run.gambit_rules[rule_index].chip_id = id; error_text = ""; _build(); return true

func unmount() -> void: c.run.gambit_rules[rule_index].chip_id = 0; error_text = ""; _build()
func unmount_all() -> void:
	for r: GambitRule in c.run.gambit_rules: r.chip_id = 0
	error_text = ""; _build()
