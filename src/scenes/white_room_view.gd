extends Control

const ACT_BOSSES := {1: [105, 106, 107], 2: [115, 116, 117], 3: [130, 131, 132]}

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	var v := UI.page_shell(self, "white_room", 24, 10, 6)
	var meta := c.tower.meta; var full := meta.get_fully_seen_enemy_count(c.data.enemies())
	var total := c.data.enemies().size(); var carry := 0 if c.run.mem_sealed else full * 40
	var pelem := c.data.partner_element(c.current_partner_id())

	var hh := UI.hbox(UI.panel(v, "CardPanel"), 9)
	hh.add_child(UIIcons.make_section_header("白色房间", "home", UITheme.GOLD, 28)); UI.spacer(hh)
	hh.add_child(UIIcons.make_pill("第 %d 次尝试" % meta.attempt_count, "restart", UITheme.AZURE_SOFT, UITheme.CYAN))
	hh.add_child(UIIcons.make_pill("完全记录 %d/%d" % [full, total], "book-open-variant", UITheme.GREEN_SOFT, UITheme.GREEN))
	hh.add_child(UIIcons.make_element_pill(pelem, true))
	hh.add_child(UI.coin_pill("出发辉光币 +%d" % carry, UITheme.GOLD_SOFT, UITheme.GOLD, 18))
	UI.lbl(v, "纯白的星光为下一次启程留下记录。回顾本轮旅途，整理记忆馈赠，再向星塔深处出发。", 14, UITheme.MUTED, false)

	var cols := UI.hbox(v, 12, BoxContainer.ALIGNMENT_BEGIN, true, true); cols.name = "WhiteRoomColumns"
	var lp := UI.panel(cols, "CardPanel", true, true, Vector2.ZERO, true); lp.size_flags_stretch_ratio = 0.95
	var lv := UI.vbox(lp, 8)
	lv.add_child(UIIcons.make_section_header("本轮回归复盘", "compass", UITheme.GOLD, 18))
	var ed := c.data.enemy_by_id(c.tower.current_enemy_id)
	var ename := str(ed.get("name", "无")) if not ed.is_empty() else "无"
	UI.lbl(UI.panel(lv, "SubPanel"), "到达 %dF ｜ 最后对手：%s ｜ 结局 %d/3\n%s" % [c.run.current_floor, ename, meta.endings_unlocked.size(), c.tower.white_room._recap(c.run)], 14, UITheme.TEXT, true, true)
	UI.lbl(lv, "首领记录已按三幕整理：悬停任意首领条目可查看完整名称、属性弱点与解析规则数。", 12, UITheme.MUTED, true, true)

	var rp := UI.panel(cols, "CardPanel", true, true, Vector2(520, 0), true); rp.size_flags_stretch_ratio = 1.25
	var rv := UI.vbox(rp, 6); var rh := UI.hbox(rv, 8)
	rh.add_child(UIIcons.make_section_header("记忆馈赠", "star-four-points", UITheme.GOLD, 18)); UI.spacer(rh)
	var sealed := c.run.mem_sealed
	rh.add_child(UIIcons.make_pill("记忆馈赠：已封存" if sealed else "记忆馈赠：携带中", "lock" if sealed else "lock-open", UITheme.RED_SOFT if sealed else UITheme.GREEN_SOFT, UITheme.RED if sealed else UITheme.GREEN))
	UI.lbl(UI.panel(rv, "SubPanel"), "已封存记忆馈赠：本局不生效战斗加减伤（终伤 +5％/条・受伤 -5％/条），也不领取初始赠币；满好感不触发「既视感的彼端」，零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。" if sealed else "携带记忆馈赠：对抗已解析敌人每条规则终伤 +5％・受伤 -5％（不设上限），出发获赠辉光币 +%d；第 2 次及以上尝试满好感可触发「既视感的彼端」，满好感通关将进入结局 2「一起回去的地方」。" % (full * 40), 12, UITheme.CYAN, true, true)
	var cr := UI.hbox(UI.panel(rv, "SubPanel"), 8)
	UI.tex(cr, UIIcons.coin_texture(), Vector2(22, 22)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI.lbl(cr, "出发辉光币 0（记忆馈赠已封存）" if sealed else "出发辉光币 +%d ｜ 完全记录 %d/%d × 40" % [carry, full, total], 13, UITheme.TEXT, true, true).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UI.btn(rv, "切换为【封存记忆馈赠】" if not sealed else "切换为【携带记忆馈赠】", func() -> void: c.white_toggle(), "SecondaryButton", Vector2(248, 36))

	var bv := UI.vbox(UI.panel(v, "CardPanel", false, false, Vector2.ZERO, true), 6)
	var bh := UI.hbox(bv, 8)
	bh.add_child(UIIcons.make_section_header("首领记录", "crown", UITheme.GOLD, 18))
	bh.add_child(UIIcons.make_pill("三幕共 9 名首领", "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN)); UI.spacer(bh)
	bh.add_child(UIIcons.make_pill("悬停条目查看完整名・弱点・解析规则", "information", UITheme.GOLD_SOFT, UITheme.GOLD))
	var bcols := UI.hbox(bv, 8, BoxContainer.ALIGNMENT_BEGIN, true); bcols.name = "BossActColumns"
	for act in [1, 2, 3]:
		var cv := UI.vbox(UI.panel(bcols, "SubPanel", true, false, Vector2.ZERO, true), 5)
		var ch := UI.hbox(cv, 6); ch.add_child(UIIcons.make_section_header("第 %d 幕" % act, "castle", UITheme.GOLD, 14)); UI.spacer(ch)
		var ids: Array = ACT_BOSSES[act] as Array
		ch.add_child(UIIcons.make_pill("%d 名首领" % ids.size(), "crown", UITheme.GOLD_SOFT, UITheme.GOLD))
		for raw_id in ids: cv.add_child(_boss_entry(int(raw_id), pelem))

	var bot := UI.hbox(v, 10, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(bot, "再次启程", func() -> void: c.white_depart(), "AccentButton", Vector2(260, 40))
	UI.btn(bot, "记忆回廊", func() -> void: c.show_gallery(), "SecondaryButton", Vector2(140, 40))
	UI.btn(bot, "游戏教程", func() -> void: c.show_tutorial(), "SecondaryButton", Vector2(140, 40))
	var caption := "保存到自动档并返回标题" if c.current_slot == 0 else "保存(槽%d)并返回标题" % c.current_slot
	UI.btn(bot, caption, func() -> void:
		if c.current_slot > 0 and c.save_manager.load_run(c.current_slot) != null:
			c.show_notice("覆盖手动存档？", "将用白色房间的进度覆盖槽位 %d。取消可保留原存档。" % c.current_slot, c.save_white_room, "确认覆盖")
		else: c.save_white_room()
	, "SecondaryButton", Vector2(224, 40))
	UIMotion.enter_page(self); UIMotion.stagger_children(cols, 0.06); UIMotion.stagger_children(bcols, 0.04)

func _boss_entry(eid: int, pelem: String) -> PanelContainer:
	var e := c.tower.white_room.get_enemy_entry(eid, c.tower.meta)
	var bname := str(e.get("name", "首领 %d" % eid)); var weaks: Array = e.get("weaknesses", []) as Array
	var seen := int(e.get("seen_count", 0)); var tot := int(e.get("total_rules", 0)); var st := str(e.get("state", "UNMET"))
	var status := "已解析 · 完" if st == "COMPLETE" else ("已解析 %d/%d" % [seen, tot] if st == "MET" else "未遭遇")
	var fg := UITheme.GREEN if st == "COMPLETE" else (UITheme.CYAN if st == "MET" else UITheme.MUTED)
	var bg := UITheme.GREEN_SOFT if st == "COMPLETE" else (UITheme.AZURE_SOFT if st == "MET" else UITheme.SUB)
	var p := UI.panel(null, "", true, false, Vector2.ZERO, true); p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_theme_stylebox_override("panel", UI.box(bg, Color(fg, 0.24), 9, 7, 4))
	var h := UI.hbox(p, 6); h.add_child(UIIcons.make_icon("crown", 15, fg))
	var info := UI.vbox(h, 2, true); var tr := UI.hbox(info, 6)
	UI.lbl(tr, bname, 13, UITheme.GOLD, true, true)
	UI.lbl(tr, status, 11, fg, false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var wr := UIIcons.make_weakness_row(weaks, pelem, true); wr.add_theme_constant_override("separation", 3); info.add_child(wr)
	var tip := "【%s】\n%s\n状态：%s ｜ 解析规则：%d/%d 条" % [bname, ElementSystem.build_weakness_tooltip(weaks, pelem), status, seen, tot]
	_apply_tip(p, tip); return p

func _apply_tip(n: Node, tip: String) -> void:
	if n is Control:
		var ctl := n as Control; ctl.tooltip_text = tip
		if ctl.mouse_filter == Control.MOUSE_FILTER_IGNORE: ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	for ch in n.get_children(): _apply_tip(ch, tip)
