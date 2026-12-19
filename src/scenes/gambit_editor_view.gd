extends Control

const GambitDragButtonScript := preload("res://src/scenes/components/gambit_drag_button.gd")

var c: GameController
var selected: int = 0
var banner: String = ""
var conflict_hint: String = ""
var confirm_reset: bool = false
var reset_notice: String = ""

func setup(ctrl: GameController) -> void:
	c = ctrl; selected = 0; banner = ""; conflict_hint = ""; confirm_reset = false; reset_notice = ""; _build()

func _set_btn_colors(b: Button, n: Color, h: Color, p: Color, f: Color) -> void:
	b.add_theme_color_override("font_color", n); b.add_theme_color_override("font_hover_color", h)
	b.add_theme_color_override("font_pressed_color", p); b.add_theme_color_override("font_focus_color", f)

func _build() -> void:
	var v := UI.page_shell(self, "tower", 24, 14, 8)
	var r: GambitRule = c.run.gambit_rules[selected]
	var pid := c.current_partner_id(); var partner := c.data.partner_by_id(pid)

	var hv := UI.vbox(UI.panel(v, "CardPanel"), 4); var head := UI.hbox(hv, 8)
	head.add_child(UIIcons.make_section_header("战术规则", "cog", UITheme.GOLD, 26)); UI.spacer(head)
	head.add_child(UIIcons.make_pill("规则 %d / 8" % (selected + 1), "format-list-bulleted", UITheme.AZURE_SOFT, UITheme.CYAN))
	head.add_child(UIIcons.make_pill("响应" if GambitEvaluator.is_response(r.cond1) else "主动", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	head.add_child(UIIcons.make_pill("启用" if r.enabled else "停用", "check-circle" if r.enabled else "close", UITheme.GREEN_SOFT if r.enabled else UITheme.RED_SOFT, UITheme.GREEN if r.enabled else UITheme.RED))
	var back := UI.btn(head, "← 返回", func() -> void: c.return_from_side_view(), "SecondaryButton", Vector2(104, 38))
	back.name = "GambitBackBtn"; back.set_meta("sfx_key", "cancel")
	UI.lbl(hv, str(partner.get("gambit_subtitle", "按编号从上到下判定；第一条命中的规则生效。")), 13, UITheme.MUTED)
	UI.lbl(hv, "主动规则按序判定；响应规则在敌方触发时机独立判定，排在末尾同样生效。", 12, UITheme.MUTED)
	if banner != "": v.add_child(UI.notice(banner, "alert-circle", UITheme.RED_SOFT, UITheme.RED))

	var main := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true)
	var lv := UI.vbox(UI.panel(main, "CardPanel", true, true, Vector2.ZERO, true), 4)
	var lhead := UI.hbox(lv, 8)
	lhead.add_child(UIIcons.make_section_header("规则顺序", "format-list-bulleted", UITheme.GOLD, 17)); UI.spacer(lhead)
	lhead.add_child(UIIcons.make_pill("点击选择 · 拖拽调整顺序", "swap-vertical", UITheme.AZURE_SOFT, UITheme.CYAN))
	var rlist := UI.scroll_vbox(lv, 2)[1] as VBoxContainer
	for idx in range(8):
		var rule: GambitRule = c.run.gambit_rules[idx]; var row := UI.hbox(rlist, 2)
		var b: Button = GambitDragButtonScript.new()
		b.text = "⋮⋮  " + GambitFormatter.rule_line(c.data, c.run, idx, rule)
		b.rule_index = idx; b.on_reorder = Callable(self, "move_rule")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 44); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var sel := idx == selected
		b.theme_type_variation = "PrimaryButton" if sel else "SecondaryButton"
		if not rule.enabled:
			var dc := Color("#7F93AD") if sel else UITheme.DISABLED
			_set_btn_colors(b, dc, dc, dc, dc)
		elif GambitEvaluator.is_response(rule.cond1):
			if sel: _set_btn_colors(b, Color("#9A3412"), Color("#7C2D12"), Color("#7C2D12"), Color("#7C2D12"))
			else: _set_btn_colors(b, Color("#C2410C"), Color("#9A3412"), Color("#7C2D12"), Color("#9A3412"))
		elif sel: _set_btn_colors(b, Color("#6E3B00"), Color("#4E2900"), Color("#4E2900"), Color("#6E3B00"))
		else: _set_btn_colors(b, UITheme.TEXT, UITheme.CYAN, Color("#1450B0"), UITheme.CYAN)
		var ci := idx; b.pressed.connect(func() -> void: select_rule(ci)); row.add_child(b)
		var cf := GambitEvaluator.check_conflict(rule.cond1, rule.arg1, rule.cond2, rule.arg2)
		if cf != "":
			var cr := UIIcons.make_pill("!", "alert-circle", UITheme.RED_SOFT, UITheme.RED)
			cr.tooltip_text = cf; cr.mouse_filter = Control.MOUSE_FILTER_PASS; cr.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(cr)

	if reset_notice != "": lv.add_child(UI.notice(reset_notice, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	if confirm_reset:
		var cp := UI.panel(lv, ""); cp.name = "ResetConfirmPanel"
		cp.add_theme_stylebox_override("panel", UI.box(UITheme.RED_SOFT, Color(UITheme.RED, 0.45), 10, 12, 8, 2))
		var cv := UI.vbox(cp, 8)
		UI.lbl(cv, "确认将全部 8 条战术规则恢复为初始默认配置？（已装配的秘纹也会一并卸下）", 13, UITheme.RED)
		var cb := UI.hbox(cv, 8, BoxContainer.ALIGNMENT_END)
		UI.btn(cb, "确认恢复", confirm_reset_default, "DangerButton", Vector2(112, 34))
		UI.btn(cb, "取消", cancel_reset_default, "SecondaryButton", Vector2(84, 34))

	var footer := UI.hbox(lv, 10); footer.name = "RuleFooterActions"
	UI.btn(footer, "秘纹装配", func() -> void: c.show_chip_mount(selected), "VioletButton", Vector2(0, 42), true)
	UI.btn(footer, "战术预设", func() -> void: c.show_presets(), "SecondaryButton", Vector2(0, 42), true)
	UI.btn(footer, "恢复默认", request_reset_default, "DangerButton", Vector2(0, 42), true)

	var right := UI.panel(main, "CardPanel", false, true, Vector2(392, 0), true)
	var rv := UI.vbox(right, 6)
	var rv_top := UI.scroll_vbox(rv, 6)[1] as VBoxContainer
	rv_top.add_child(UIIcons.make_section_header("当前规则", "tune", UITheme.GOLD, 18))
	var ibody := UI.vbox(UI.panel(rv_top, "SubPanel", false, false, Vector2.ZERO, true), 8, true)
	var ih := UI.hbox(ibody, 10); ih.add_child(UIIcons.make_skill_badge(r.skill_id, 48, pid))
	var iv := UI.vbox(ih, 4, true); var nr := UI.hbox(iv, 6)
	UI.lbl(nr, GambitFormatter.skill_label(c.data, r.skill_id, pid), 18, UITheme.GOLD, true, true)
	var sk := c.data.skill_for_partner(pid, r.skill_id); var cd := int(sk.get("cd", 0))
	nr.add_child(UIIcons.make_pill("无冷却" if cd <= 0 else "CD %d" % cd, "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.lbl(iv, GambitFormatter.rule_line(c.data, c.run, selected, r), 14, UITheme.TEXT)
	UI.lbl(iv, str(sk.get("desc", "")).replace("%", "％"), 13, UITheme.MUTED)
	var cpots := _owned_core_potentials(pid, r.skill_id)
	if not cpots.is_empty():
		var cbox := UI.panel(ibody, "", true); cbox.name = "CorePotentialBox"
		cbox.add_theme_stylebox_override("panel", UI.box(Color("#FFF8E6"), Color("#E5B857"), 9, 10, 6))
		var cv2 := UI.vbox(cbox, 4)
		for pot in cpots:
			var tr := UI.hbox(cv2, 5); tr.add_child(UIIcons.make_icon("star-four-points", 15, UITheme.GOLD))
			UI.lbl(tr, "核心潜能 · %s" % str(pot.get("name", "")), 13, UITheme.GOLD, true, true)
			UI.lbl(cv2, str(pot.get("desc", "")).replace("%", "％"), 12, UITheme.TEXT)
	_add_last_battle_stats(ibody)
	if conflict_hint != "": rv_top.add_child(UI.notice(conflict_hint, "alert-circle", UITheme.RED_SOFT, UITheme.RED))
	var ah := UI.hbox(rv, 8); ah.add_child(UIIcons.make_section_header("规则操作", "auto-fix", UITheme.GOLD, 16)); UI.spacer(ah)
	ah.add_child(UIIcons.make_pill("自动冲突检测", "shield-star", UITheme.GREEN_SOFT, UITheme.GREEN))
	_action_row(rv, "启用/停用", "check-circle", toggle_enabled)
	var fr := _action_row(rv, "设定第一条件", "filter-variant", func() -> void: c.show_condition_picker(selected, false))
	(fr.get_child(1) as Button).tooltip_text = "设定第一判定条件（含常规条件与响应条件）"
	var qb := UI.btn(fr, "⚡ 响应条件", func() -> void: c.show_condition_picker(selected, false, 7), "", Vector2(126, 36))
	qb.name = "QuickResponseCondBtn"; qb.tooltip_text = "一键打开【[7] 响应条件】，将当前规则设为插队反制响应规则。"
	var sn := UI.box(Color("#FFF0E5"), Color("#EA580C"), 10, 12, 6, 2)
	var sh := UI.box(Color("#FFE0CA"), Color("#EA580C"), 10, 12, 6, 2)
	qb.add_theme_stylebox_override("normal", sn); qb.add_theme_stylebox_override("focus", sn)
	qb.add_theme_stylebox_override("hover", sh); qb.add_theme_stylebox_override("pressed", sh)
	_set_btn_colors(qb, Color("#9A3412"), Color("#9A3412"), Color("#9A3412"), Color("#9A3412"))
	if r.cond2 > 0:
		var r2 := _action_row(rv, "修改第二条件", "tune", func() -> void: c.show_condition_picker(selected, true))
		var rm := UI.btn(r2, "移除", toggle_second, "SecondaryButton", Vector2(72, 36))
		rm.name = "RemoveCond2Btn"
	else:
		_action_row(rv, "+ 添加第二条件", "tune", func() -> void: c.show_condition_picker(selected, true), "SecondaryButton", "AddCond2Btn")
	_action_row(rv, "选择行动技能", "auto-fix", func() -> void: c.show_skill_picker(selected), "AccentButton")
	UIMotion.enter_page(self)

func _action_row(parent: Node, text: String, icon_name: String, cb: Callable, variation: String = "SecondaryButton", node_name: String = "") -> HBoxContainer:
	var row := UI.hbox(parent, 7)
	row.add_child(UIIcons.make_icon(icon_name, 16, UITheme.CYAN if variation == "AccentButton" else UITheme.GOLD))
	var b := UI.btn(row, text, cb, variation, Vector2(0, 36), true)
	if node_name != "": b.name = node_name
	return row

func _add_last_battle_stats(parent: Node) -> void:
	var last := c.tower.last_battle_stats
	if last.is_empty(): return
	var keys: Array = last.get("rule_keys", [])
	var current := c.run.gambit_rules.map(func(r: GambitRule) -> Array: return r.signature())
	var key: Array = current[selected]
	if keys.count(key) != 1 or current.count(key) != 1:
		UI.lbl(parent, "配置已变更，暂无可比较记录", 12, UITheme.MUTED)
		return
	var st: Dictionary = last.get("rule_stats", {}).get(str(keys.find(key)), {})
	var used := int(st.get("used", 0)); var cd_skip := int(st.get("cd_skip", 0)); var en_skip := int(st.get("en_skip", 0))
	if used + cd_skip + en_skip <= 0: return
	var parts: Array[String] = []
	if used > 0: parts.append("发动 %d 次" % used)
	if cd_skip > 0: parts.append("冷却跳过 %d 次" % cd_skip)
	if en_skip > 0: parts.append("缺能跳过 %d 次" % en_skip)
	var p := UI.panel(parent, "", true); p.name = "RuleLastBattleStats"
	p.add_theme_stylebox_override("panel", UI.box(UITheme.GOLD_SOFT, Color(UITheme.GOLD, 0.28), 999, 10, 4))
	UI.lbl(p, "上场统计：" + " · ".join(parts), 12, UITheme.GOLD)

func _owned_core_potentials(pid: String, sid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in c.data.potentials_for_partner(pid):
		var p := raw as Dictionary
		if str(p.get("category", "")) == "core" and int(p.get("mutex_group", -1)) == sid:
			var id := int(p.get("id", -1))
			if int(c.run.potentials.get(str(id), c.run.potentials.get(id, 0))) > 0: out.append(p)
	return out

func request_reset_default() -> void: confirm_reset = true; reset_notice = ""; _build()
func cancel_reset_default() -> void: confirm_reset = false; _build()
func confirm_reset_default() -> void:
	c.run._init_rules(); selected = 0; confirm_reset = false; banner = ""; conflict_hint = ""
	reset_notice = "已将战术规则恢复为初始默认配置。"; UISfx.play("click"); _build()

func select_rule(i: int) -> void:
	selected = clampi(i, 0, 7); banner = ""; conflict_hint = ""; confirm_reset = false; reset_notice = ""; _build()
func move_up(i: int) -> void:
	if i > 0: swap_rules(i, i - 1); selected = i - 1; _build()
func move_down(i: int) -> void:
	if i < 7: swap_rules(i, i + 1); selected = i + 1; _build()
func move_rule(from_idx: int, to_idx: int) -> void:
	if from_idx < 0 or from_idx >= 8 or to_idx < 0 or to_idx >= 8 or from_idx == to_idx: return
	if from_idx >= c.run.gambit_rules.size() or to_idx >= c.run.gambit_rules.size(): return
	var item: GambitRule = c.run.gambit_rules[from_idx]
	c.run.gambit_rules.remove_at(from_idx); c.run.gambit_rules.insert(to_idx, item)
	selected = to_idx; banner = ""; conflict_hint = ""; confirm_reset = false; reset_notice = ""; UISfx.play("click"); _build()
func swap_rules(a: int, b: int) -> void:
	var t: GambitRule = c.run.gambit_rules[a]; c.run.gambit_rules[a] = c.run.gambit_rules[b]; c.run.gambit_rules[b] = t
func toggle_enabled() -> void: c.run.gambit_rules[selected].enabled = not c.run.gambit_rules[selected].enabled; _build()

func set_first(cid: int, arg: int) -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	var cf := GambitEvaluator.check_conflict(cid, arg, r.cond2, r.arg2)
	r.cond1 = cid; r.arg1 = arg
	if r.cond2 > 0 and cf != "":
		r.cond2 = 0; r.arg2 = 0; banner = "※ 已自动关闭冲突的第二条件（原第二条件与新触发条件无法同时满足）。"
	_build()

func toggle_second() -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	if r.cond2 > 0: r.cond2 = 0; r.arg2 = 0
	else:
		for cand in [4, 7, 46, 37]:
			if GambitEvaluator.check_conflict(r.cond1, r.arg1, cand, 0) == "": r.cond2 = cand; break
	_build()

func set_second(cid: int, arg: int) -> void:
	var r: GambitRule = c.run.gambit_rules[selected]
	var cf := GambitEvaluator.check_conflict(r.cond1, r.arg1, cid, arg)
	if cf != "": conflict_hint = "条件冲突：%s" % cf; _build(); return
	r.cond2 = cid; r.arg2 = arg; conflict_hint = ""; _build()

func set_skill(sid: int) -> void: c.run.gambit_rules[selected].skill_id = sid; _build()

func _next_skill() -> void:
	var r: GambitRule = c.run.gambit_rules[selected]; var arr: Array[int] = [0, 1, 2, 3]
	for x in c.run.equipped_extra_skills:
		if int(x) > 0: arr.append(int(x))
	r.skill_id = arr[(arr.find(r.skill_id) + 1) % arr.size()]; _build()
