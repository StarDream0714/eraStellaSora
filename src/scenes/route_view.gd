extends Control

const FACILITY_META := {
	"shop": ["星塔商店", "store", UITheme.GOLD, UITheme.GOLD_SOFT, "进入商店", "星塔设施"],
	"event": ["随机事件", "auto-fix", UITheme.CYAN, UITheme.AZURE_SOFT, "探索事件", "命运分支"],
	"employee": ["员工事件", "account-group", UITheme.GREEN, UITheme.GREEN_SOFT, "拜访员工", "羁绊同行"],
}

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	var v := UI.page_shell(self, "tower", 24, 16, 12, "RouteMargins")
	var hr := UI.hbox(v, 10)
	UI.lbl(hr, "%dF 路线选择" % c.run.current_floor, 30, UITheme.GOLD, false); UI.spacer(hr)
	hr.add_child(UIIcons.make_pill("选择下一段星塔旅程", "compass", UITheme.AZURE_SOFT, UITheme.CYAN))
	var row := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true); row.name = "RouteCards"
	for r in c.tower.route_options: row.add_child(_make_card(r as Dictionary))
	UIMotion.enter_page(self); UIMotion.stagger_children(row, 0.06)

func _make_card(r: Dictionary) -> PanelContainer:
	var card := UI.panel(null, "CardPanel", true, true, Vector2(340, 0), true)
	var column := UI.vbox(card, 8, true, true)
	var cv := UI.scroll_vbox(column, 10)[1] as VBoxContainer
	var k := str(r.get("kind", ""))
	if k == "battle":
		var e := c.tower._enemy(int(r.get("enemy_id", 0))); var rank := int(e.get("rank", 1))
		var top := UI.hbox(cv, 8)
		top.add_child(UIIcons.make_pill("精英强敌", "crown", Color("#FFF0E8"), Color("#C25A12"), Color(0.88, 0.42, 0.18, 0.34)) if rank >= 2 else UIIcons.make_pill("普通战斗", "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
		UI.spacer(top); top.add_child(UIIcons.make_icon("skull" if rank >= 2 else "sword-cross", 20, UITheme.GOLD if rank >= 2 else UITheme.CYAN))
		var pv := UI.panel(cv, "", true, false, Vector2(0, 180), true)
		pv.add_theme_stylebox_override("panel", UI.box(Color("#EAF5FF"), UITheme.BORDER, 14, 6, 6, 1, 10, Color(0.12, 0.28, 0.52, 0.09), 4))
		var art := Control.new(); art.size_flags_horizontal = Control.SIZE_EXPAND_FILL; art.size_flags_vertical = Control.SIZE_EXPAND_FILL; art.clip_contents = true
		pv.add_child(art); PortraitLoader.apply_monster(art, e)
		UI.lbl(cv, str(e.get("name", "星塔怪物")), 23, UITheme.GOLD)
		var sr := UI.flow(cv, 6, 5)
		sr.add_child(UIIcons.make_pill("HP %d" % int(e.get("hp", 1)), "heart", UITheme.RED_SOFT, UITheme.RED))
		sr.add_child(UIIcons.make_pill("攻 %d" % int(e.get("atk", 0)), "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD))
		sr.add_child(UIIcons.make_pill("防 %d" % int(e.get("def", 0)), "shield", UITheme.AZURE_SOFT, UITheme.CYAN))
		var e_spd := int(e.get("spd", 0)); var to := c.tower.prep_preview(int(r.enemy_id))
		var p_first := bool(to.get("player_first", true)); var fa := int(to.get("fast_actions", 1))
		var stxt := "速 %d · " % e_spd
		if fa >= 2: stxt += ("我%d动" if p_first else "敌%d动") % fa
		else: stxt += "我先手" if p_first else "敌先手"
		var sfg := UITheme.GREEN if p_first else Color("#C25A12")
		var sp := UIIcons.make_pill(stxt, "flash", UITheme.GREEN_SOFT if p_first else Color("#FFF0E8"), sfg, Color(sfg, 0.28))
		sp.name = "RouteSpeedPill"; sr.add_child(sp)
		var wr := UIIcons.make_weakness_row(c.data.enemy_weaknesses(int(r.get("enemy_id", 0))), c.data.partner_element(c.current_partner_id()), true)
		wr.name = "RouteWeaknessRow"; cv.add_child(wr)
		var desc := "获得辉光币与潜能战利品，稳步积累构筑。"
		if rank >= 2: desc = "高风险精英：建议备好指令或响应规则，胜利额外掉落常规秘纹并获更高辉光币。" if c.run.act == 1 else "强敌来袭，额外掉落常规秘纹并获得更高辉光币。"
		UI.lbl(cv, desc, 14, UITheme.MUTED)
		UI.btn(column, "前往迎战", func() -> void: _choose(r), "PrimaryButton" if rank >= 2 else "AccentButton", Vector2(0, 46))
	else:
		var fm: Array = FACILITY_META.get(k, ["节点", "compass", UITheme.CYAN, UITheme.AZURE_SOFT, "选择此路线", "羁绊同行", "", "星塔的道路在此分岔。"]) as Array
		var col := fm[2] as Color; var soft := fm[3] as Color
		var top := UI.hbox(cv, 8)
		top.add_child(UIIcons.make_pill(str(fm[5]), "star-four-points", soft, col)); UI.spacer(top)
		top.add_child(UIIcons.make_icon(str(fm[1]), 20, col))
		var ban := UI.panel(cv, "", true, false, Vector2(0, 180))
		ban.add_theme_stylebox_override("panel", UI.box(soft, Color(col, 0.22), 14, 6, 6, 1, 10, Color(0.12, 0.28, 0.52, 0.09), 4))
		var cc := CenterContainer.new(); ban.add_child(cc); cc.add_child(UIIcons.make_icon(str(fm[1]), 56, col))
		UI.lbl(cv, str(fm[0]), 24, col)
		_facility_info(cv, r)
		UI.btn(column, str(fm[4]), func() -> void: _choose(r), "AccentButton", Vector2(0, 46))
	return card

func _facility_info(cv: VBoxContainer, r: Dictionary) -> void:
	match str(r.kind):
		"employee":
			var id := c.run.selected_employee_id
			var op := c.tower.employee_opportunity()
			UI.lbl(cv, "%s · 第 %d/%d 章  ｜  %s" % [EmployeeSystem.emp_name(id), op.chapter, op.total, "下次 %dF" % op.next if op.next else "最后一次机会"], 16, UITheme.TEXT)
			UI.lbl(cv, EmployeeSystem.ult_tip(id), 14, UITheme.MUTED)
			UI.lbl(cv, "跳过本层，本局将无法完成第三章。" if op.can_finish else "本局已无法集齐三章，仍可推进剧情。", 14, UITheme.RED if op.can_finish else UITheme.MUTED)
		"shop":
			var offer := c.tower.shop.storefront(c.run)
			UI.lbl(cv, "持有 %d 币  ｜  %s  ｜  最低 %d 币" % [c.run.coins, c.shop_discount_text(), offer.minimum], 15, UITheme.TEXT)
			if offer.affordable.is_empty(): UI.lbl(cv, "余额不足，当前买不起任何商品。", 14, UITheme.RED)
			else: UI.lbl(cv, "可购　" + "、".join(offer.affordable), 14, UITheme.MUTED)
		"event":
			UI.lbl(cv, "和搭档探一探这层的陌生房间。", 16, UITheme.TEXT)
			UI.lbl(cv, "此处不购物，4F 仍可选择商店。" if c.run.current_floor == 2 else "每个房间都有不同的收获，选择前可查看代价。", 14, UITheme.MUTED)

func _choose(r: Dictionary) -> void:
	c.tower.choose_route(c.tower.route_options.find(r))
	match str(r.kind):
		"battle": c.open_prep()
		"shop": c.show_shop()
		"event":
			if c.run.phase == "EVENT_ACTIVE": c.show_event()
			else: c.show_notice("暂时无法进入", "本层没有可用奇遇。请另选一条路线。")
		"employee": c.show_employee()
		_: c.finish_to_route()
