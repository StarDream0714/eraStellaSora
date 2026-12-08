extends Control

const CompendiumViewScript := preload("res://src/scenes/components/compendium_view.gd")

var c: GameController
var tab: int = 0
var frame: ModalFrame
var build_detail_card: PanelContainer = null
var build_detail_box: VBoxContainer = null
var build_left_scroll: ScrollContainer = null
var build_row_buttons: Dictionary = {}
var build_detail_kind: String = "skill"
var build_detail_id: int = 0

func setup(ctrl: GameController) -> void:
	c = ctrl
	frame = (load("res://src/scenes/components/modal_frame.tscn") as PackedScene).instantiate() as ModalFrame
	add_child(frame); frame.setup(c, "状态 / 图鉴", Vector2(1120, 630), false)
	frame.closed.connect(queue_free); _build()

func _pid() -> String: return c.current_partner_id() if c != null else "laru"

func _build() -> void:
	UI.clear(frame.body)
	var h := UI.hbox(frame.body, 6)
	var names := ["当前构筑", "敌人图鉴", "潜能图鉴", "技能图鉴", "秘纹图鉴"]
	for i in range(5):
		var ti := i
		UI.btn(h, names[i], func() -> void: tab = ti; _build(), "PrimaryButton" if ti == tab else "SecondaryButton", Vector2(138, 36))
	UI.spacer(h)
	h.add_child(UIIcons.make_pill("当前搭档 · %s" % c.current_partner_name(), "account", UITheme.GOLD_SOFT, UITheme.GOLD))
	if tab == 1:
		var holder := UI.panel(frame.body, "SubPanel", true, true, Vector2.ZERO, true)
		var bv := (load("res://src/scenes/components/bestiary_view.tscn") as PackedScene).instantiate() as Control
		bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_child(bv); bv.call("setup", c)
	elif tab >= 2:
		var holder := UI.panel(frame.body, "SubPanel", true, true, Vector2.ZERO, true)
		var cv := CompendiumViewScript.new() as Control; cv.name = "CompendiumView"
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_child(cv); cv.call("setup", c, ["potentials", "skills", "chips"][tab - 2])
	else: _build_build_tab()

func _build_build_tab() -> void:
	var r := c.run; var pid := _pid()
	build_row_buttons.clear(); build_left_scroll = null; build_detail_card = null; build_detail_box = null
	var split := UI.hbox(null, 12, BoxContainer.ALIGNMENT_BEGIN, true, true); split.name = "BuildSplit"
	var ls := UI.scroll_vbox(split, 8); build_left_scroll = ls[0] as ScrollContainer; build_left_scroll.name = "BuildLeftScroll"
	build_left_scroll.size_flags_stretch_ratio = 1.45; var pv := ls[1] as VBoxContainer
	var tr := UI.hbox(pv, 8)
	tr.add_child(UIIcons.make_section_header("当前构筑", "cards-outline", UITheme.GOLD, 20)); UI.spacer(tr)
	tr.add_child(UIIcons.make_pill("第 %d 层" % r.current_floor, "castle", UITheme.AZURE_SOFT, UITheme.CYAN))
	tr.add_child(UIIcons.make_pill("辉光币 %d" % r.coins, "circle", UITheme.GOLD_SOFT, UITheme.GOLD))
	var stats := UI.flow(pv, 6, 6)
	stats.add_child(UIIcons.make_pill("HP %d / %d" % [r.hp, r.max_hp], "heart", UITheme.GREEN_SOFT, UITheme.GREEN))
	stats.add_child(UIIcons.make_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [r.atk, r.def, r.spd], "sword", UITheme.RED_SOFT, UITheme.RED))
	stats.add_child(UIIcons.make_pill("暴击 %d％ ｜ 暴伤 %d％" % [r.crit, r.critdmg], "star-four-points", UITheme.GOLD_SOFT, UITheme.YELLOW))
	stats.add_child(UIIcons.make_pill("能量上限 %d" % r.en_max, "lightning-bolt", UITheme.AZURE_SOFT, UITheme.CYAN))
	stats.add_child(UIIcons.make_pill("好感 %d LV%d" % [r.favor, r.bond_lv], "heart", UITheme.RED_SOFT, UITheme.RED))
	var carrying := WhiteRoomSystem.is_carrying_memory_gift(r, c.meta)
	var visited := c.meta != null and c.meta.rift_visited
	var mi := "lock-open" if visited and carrying else "lock"
	var mbg := UITheme.GREEN_SOFT if visited and carrying else (UITheme.RED_SOFT if visited else UITheme.SUB)
	var mfg := UITheme.GREEN if visited and carrying else (UITheme.RED if visited else UITheme.MUTED)
	var mtxt := "记忆馈赠：携带" if visited and carrying else ("记忆馈赠：已封存" if visited else "记忆馈赠：未携带")
	var mtip := "记忆馈赠已携带：对抗已解析敌人每条规则终伤 +5％、受伤 -5％（不设上限），出发获赠辉光币；可触发「既视感的彼端」，通关不会进入结局 3。" if visited and carrying else (
		"记忆馈赠已封存：本局不生效规则加减伤与出发赠币；不触发「既视感的彼端」；零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。" if visited else
		"尚未进入白色房间，未携带【记忆馈赠】；零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。")
	stats.add_child(UIIcons.make_pill(mtxt, mi, mbg, mfg, Color(mfg, 0.25), mtip))
	if r.employee_ult_id > 0:
		stats.add_child(UIIcons.make_pill("绝技：%s" % EmployeeSystem.ult_name(r.employee_ult_id), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.90, 0.72, 0.20, 0.35), EmployeeSystem.ult_tip(r.employee_ult_id)))
	var elem := c.data.partner_element(pid); var es := ElementSystem.spec(elem)
	var ep := UI.panel(pv, "SubPanel"); var er := UI.hbox(ep, 8); er.mouse_filter = Control.MOUSE_FILTER_IGNORE
	er.add_child(UIIcons.make_element_pill(elem, false))
	var ed := UI.lbl(er, "破韧效果 · %s ｜ 魔王指令协同 · %s" % [str(es["break_short"]), str(es["cmd_short"])], 13, UITheme.TEXT, true, true)
	ed.tooltip_text = ElementSystem.build_element_tooltip(elem); ed.mouse_filter = Control.MOUSE_FILTER_STOP; ed.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	pv.add_child(UIIcons.make_section_header("潜能", "star-four-points", UITheme.GOLD, 18))
	var pb := UI.vbox(UI.panel(pv, "SubPanel"), 4)
	var pot_ids: Array[int] = []
	for k in r.potentials.keys():
		if int(r.potentials[k]) > 0: pot_ids.append(int(k))
	pot_ids.sort()
	if pot_ids.is_empty(): UI.lbl(pb, "暂未获得潜能。", 0, UITheme.MUTED, true, true)
	for id in pot_ids:
		var lv := int(r.potentials.get(str(id), r.potentials.get(id, 0)))
		var pd := c.data.potential_for_partner(pid, id); var cat := str(pd.get("category", "general"))
		var tip := "%s\n分类：%s ｜ 本局 LV %d / 上限 LV %d\n%s" % [str(pd.get("name", "潜能%d" % id)), CompendiumView.pot_cat_full(cat), lv, int(pd.get("max_lv", pd.get("max_level", 1))), str(pd.get("desc", "")).replace("%", "％")]
		pb.add_child(_row_btn("potential", id, tip, UIIcons.make_potential_badge(cat == "core", 34, cat, pid, id), str(pd.get("name", "潜能%d" % id)), UIIcons.make_pill("LV %d" % lv, "star", UITheme.GOLD_SOFT, UITheme.GOLD)))

	pv.add_child(UIIcons.make_section_header("默认技能（4 项）", "flash", UITheme.GOLD, 18))
	var db := UI.vbox(UI.panel(pv, "SubPanel"), 4)
	for sid in range(4):
		var sd := c.data.skill_for_partner(pid, sid); var cd := int(sd.get("cd", 0))
		db.add_child(_row_btn("skill", sid, _skill_tip(pid, sid, sd), UIIcons.make_skill_badge(sid, 34, pid), GambitFormatter.skill_label(c.data, sid, pid), UIIcons.make_pill("CD %d" % cd if cd > 0 else "无CD", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN)))

	pv.add_child(UIIcons.make_section_header("额外技能", "auto-fix", UITheme.GOLD, 18))
	var sb := UI.vbox(UI.panel(pv, "SubPanel"), 4)
	for i in range(4):
		var sid := int(r.equipped_extra_skills[i]) if i < r.equipped_extra_skills.size() else 0
		if sid <= 0:
			var eb := UI.btn(sb, "", Callable(), "SecondaryButton", Vector2(0, 46), true, true)
			eb.add_theme_color_override("font_disabled_color", UITheme.DISABLED)
			var eh := _row_pad(eb); eh.add_child(UIIcons.make_icon("auto-fix", 18, UITheme.DISABLED)); UI.ellipsis_lbl(eh, "栏位 %d ｜ 空位" % (i + 1), 14, UITheme.MUTED)
		else:
			var sd := c.data.skill_for_partner(pid, sid)
			sb.add_child(_row_btn("skill", sid, _skill_tip(pid, sid, sd), UIIcons.make_skill_badge(sid, 34, pid), "栏位 %d ｜ %s" % [i + 1, GambitFormatter.skill_label(c.data, sid, pid)], UIIcons.make_pill("已装配", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN)))
	var unq: Array[int] = []
	for x in r.unlocked_extra_skills:
		var sid2 := int(x)
		if sid2 > 0 and not r.equipped_extra_skills.has(sid2) and not unq.has(sid2): unq.append(sid2)
	if not unq.is_empty():
		UI.lbl(sb, "已习得未装配", 13, UITheme.MUTED, false)
		for sid3 in unq:
			var sd := c.data.skill_for_partner(pid, sid3)
			sb.add_child(_row_btn("skill", sid3, _skill_tip(pid, sid3, sd), UIIcons.make_skill_badge(sid3, 34, pid), GambitFormatter.skill_label(c.data, sid3, pid), UIIcons.make_pill("已习得（未装配）", "lock-open", UITheme.AZURE_SOFT, UITheme.CYAN)))

	pv.add_child(UIIcons.make_section_header("秘纹", "puzzle", UITheme.GOLD, 18))
	var cb := UI.vbox(UI.panel(pv, "SubPanel"), 4)
	var cids: Array[int] = []
	for k in r.chips.keys():
		if int(r.chips[k]) > 0: cids.append(int(k))
	cids.sort()
	if cids.is_empty(): UI.lbl(cb, "暂未持有秘纹。", 0, UITheme.MUTED, true, true)
	for cid in cids:
		var cnt := int(r.chips.get(str(cid), r.chips.get(cid, 0))); var cd := c.data.chip_by_id(cid)
		var ctip := "%s\n规则简称：%s ｜ 本局持有 ×%d\n%s" % [str(cd.get("name", "秘纹%d" % cid)), str(cd.get("short_desc", "")).replace("%", "％"), cnt, str(cd.get("full_desc", "")).replace("%", "％")]
		cb.add_child(_row_btn("chip", cid, ctip, UI.chip_thumb(cid), str(cd.get("name", "秘纹%d" % cid)), UIIcons.make_pill("×%d" % cnt, "puzzle", UITheme.GREEN_SOFT, UITheme.GREEN)))

	build_detail_card = UI.panel(split, "CardPanel", true, true, Vector2.ZERO, true); build_detail_card.name = "BuildDetailCard"; build_detail_card.size_flags_stretch_ratio = 0.95
	build_detail_box = UI.scroll_vbox(build_detail_card, 6)[1] as VBoxContainer
	build_detail_kind = "potential" if not pot_ids.is_empty() else "skill"
	build_detail_id = pot_ids[0] if not pot_ids.is_empty() else 0
	_select_build_detail(build_detail_kind, build_detail_id)
	frame.body.add_child(split)

func _skill_tip(pid: String, sid: int, sd: Dictionary) -> String:
	return "%s\n%s ｜ 冷却 %d 回合\n%s" % [GambitFormatter.skill_label(c.data, sid, pid), CompendiumView.skill_kind_text(str(sd.get("kind", ""))), int(sd.get("cd", 0)), str(sd.get("desc", "")).replace("%", "％")]

func _row_pad(b: Button) -> HBoxContainer:
	var pad := MarginContainer.new(); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 8); pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 4); pad.add_theme_constant_override("margin_bottom", 4); b.add_child(pad)
	var h := UI.hbox(pad, 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; return h

func _row_btn(kind: String, id: int, tip: String, lead: Control, text: String, tail: Control) -> Button:
	var b := UI.btn(null, "", func() -> void: _select_build_detail(kind, id), "SecondaryButton", Vector2(0, 46), true)
	b.tooltip_text = tip; var h := _row_pad(b)
	h.add_child(lead); UI.ellipsis_lbl(h, text); h.add_child(tail)
	build_row_buttons["%s:%d" % [kind, id]] = b; return b

func _select_build_detail(kind: String, id: int) -> void:
	var keep := build_left_scroll.scroll_vertical if build_left_scroll != null else 0
	build_detail_kind = kind; build_detail_id = id
	var wanted := "%s:%d" % [kind, id]
	for k in build_row_buttons.keys():
		var b := build_row_buttons[k] as Button
		if b != null: b.theme_type_variation = "PrimaryButton" if str(k) == wanted else "SecondaryButton"
	if build_detail_box != null:
		UI.clear(build_detail_box); var pid := _pid()
		if kind == "potential":
			var d := c.data.potential_for_partner(pid, id)
			if d.is_empty(): UI.lbl(build_detail_box, "潜能数据缺失。", 0, UITheme.MUTED, true, true)
			else: CompendiumView.render_potential_detail(build_detail_box, c, pid, d, true)
		elif kind == "chip":
			var d := c.data.chip_by_id(id)
			if d.is_empty(): UI.lbl(build_detail_box, "秘纹数据缺失。", 0, UITheme.MUTED, true, true)
			else: CompendiumView.render_chip_detail(build_detail_box, c, d, true, true)
		else:
			var d := c.data.skill_for_partner(pid, id)
			if d.is_empty(): UI.lbl(build_detail_box, "技能数据缺失。", 0, UITheme.MUTED, true, true)
			else: CompendiumView.render_skill_detail(build_detail_box, c, pid, d, false)
	if build_left_scroll != null: build_left_scroll.scroll_vertical = keep
