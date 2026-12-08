extends Control

var c: GameController
var entries: Array = []
var selected: int = 0
var act_filter: int = 0
var list_scroll: ScrollContainer = null
var enemy_buttons: Dictionary = {}
var detail_box: VBoxContainer = null
var partner_override: String = ""

func setup(ctrl: GameController, partner_id: String = "") -> void:
	c = ctrl; partner_override = partner_id
	entries = c.tower.white_room.get_bestiary_list(c.tower.meta) if c.tower != null else WhiteRoomSystem.new(c.data).get_bestiary_list(c.meta if c.meta != null else MetaProfile.new())
	if selected == 0 and not entries.is_empty(): selected = int((entries[0] as Dictionary).enemy_id)
	_build()

func _player_element() -> String:
	if partner_override != "": return c.data.partner_element(partner_override)
	return c.data.partner_element(c.current_partner_id()) if c != null and c.run != null else ""

func set_filter(a: int) -> void: act_filter = a; _build()

func select_enemy(eid: int) -> void:
	var keep := list_scroll.scroll_vertical if list_scroll != null else 0
	selected = eid
	for k in enemy_buttons.keys():
		var b := enemy_buttons[k] as Button
		if b != null: b.theme_type_variation = "PrimaryButton" if int(k) == selected else "SecondaryButton"
	_render_detail()
	if list_scroll != null: list_scroll.scroll_vertical = keep

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(960, 440); enemy_buttons.clear(); detail_box = null; list_scroll = null
	var outer := UI.vbox(self, 8, true, true); outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fbar := UI.hbox(outer, 8)
	fbar.add_child(UIIcons.make_section_header("敌人图鉴", "book-open-variant", UITheme.GOLD, 18)); UI.spacer(fbar)
	var fnames := ["全部", "第1幕", "第2幕", "第3幕"]
	for a in range(4):
		var ai := a
		UI.btn(fbar, fnames[a], func() -> void: set_filter(ai), "PrimaryButton" if ai == act_filter else "SecondaryButton", Vector2(110, 34))
	var split := UI.hbox(outer, 12, BoxContainer.ALIGNMENT_BEGIN, true, true)
	var lp := UI.panel(split, "CardPanel", false, true, Vector2(340, 0), true)
	var lv := UI.vbox(lp, 6); var lh := UI.hbox(lv, 6)
	lh.add_child(UIIcons.make_section_header("遭遇记录", "format-list-bulleted", UITheme.GOLD, 16)); UI.spacer(lh)
	lh.add_child(UIIcons.make_pill("点击查看", "eye", UITheme.AZURE_SOFT, UITheme.CYAN))
	var ls := UI.scroll_vbox(lv, 4); list_scroll = ls[0] as ScrollContainer; var lbox := ls[1] as VBoxContainer
	var shown := 0
	for entry in entries:
		var e := entry as Dictionary
		if act_filter > 0 and int(e.act) != act_filter: continue
		var eid := int(e.enemy_id)
		var b := UI.btn(lbox, str(e.name) + ("（完）" if bool(e.completed) else ""), func() -> void: select_enemy(eid), "PrimaryButton" if eid == selected else "SecondaryButton", Vector2(290, 38))
		b.add_theme_color_override("font_color", UITheme.DISABLED if str(e.state) == "UNMET" else (UITheme.GOLD if bool(e.completed) else UITheme.TEXT))
		enemy_buttons[eid] = b; shown += 1
	if shown == 0: UI.lbl(lbox, "本幕暂无敌人记录", 0, UITheme.MUTED)
	var rp := UI.panel(split, "CardPanel", true, true, Vector2.ZERO, true)
	detail_box = UI.scroll_vbox(rp, 6)[1] as VBoxContainer; _render_detail()

func _render_detail() -> void:
	if detail_box == null: return
	UI.clear(detail_box); var cur: Dictionary = {}
	for entry in entries:
		if int((entry as Dictionary).enemy_id) == selected: cur = entry as Dictionary; break
	if cur.is_empty(): UI.lbl(detail_box, "暂无敌人记录", 0, UITheme.MUTED); return
	var top := UI.panel(detail_box, "SubPanel"); var hh := UI.hbox(top, 12)
	hh.add_child(UI.portrait_frame(Vector2(136, 136), cur, "", "", true))
	var hi := UI.vbox(hh, 5, true)
	UI.lbl(hi, str(cur.name), 22, UITheme.GOLD, true, true)
	var pr := UI.hbox(hi, 6)
	var st := str(cur.state)
	pr.add_child(UIIcons.make_pill("已完全记录（完）", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN) if st == "COMPLETE" else (UIIcons.make_pill("已遭遇", "eye", UITheme.AZURE_SOFT, UITheme.CYAN) if st == "MET" else UIIcons.make_pill("未遭遇", "help-circle-outline", UITheme.SUB, UITheme.MUTED)))
	pr.add_child(UIIcons.make_pill("已解析 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "book-open-variant", UITheme.AZURE_SOFT, UITheme.CYAN))
	var tier := int(cur.tier)
	pr.add_child(UIIcons.make_pill(GambitFormatter.enemy_tier_label(tier), "crown" if tier >= 2 else "shield", UITheme.RED_SOFT if tier >= 3 else (UITheme.GOLD_SOFT if tier == 2 else UITheme.AZURE_SOFT), UITheme.RED if tier >= 3 else (UITheme.GOLD if tier == 2 else UITheme.CYAN)))
	UI.lbl(hi, "HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [int(cur.hp), int(cur.atk), int(cur.def), int(cur.spd), int(cur.act)], 14, UITheme.TEXT, true, true)
	var wr := UIIcons.make_weakness_row(cur.get("weaknesses", []) as Array, _player_element(), false); wr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hi.add_child(wr)
	var did := int(cur.default_action_id); var dd := GambitFormatter.enemy_action_summary(c.data, did)
	UI.lbl(hi, "[默认] → 【%s】%s" % [GambitFormatter.enemy_action_name(c.data, did), ("（%s）" % dd) if dd != "" else ""], 13, UITheme.MUTED, true, true)
	var rh := UI.hbox(detail_box, 8)
	rh.add_child(UIIcons.make_section_header("行动规则", "format-list-bulleted", UITheme.GOLD, 16)); UI.spacer(rh)
	rh.add_child(UIIcons.make_pill("已记录 %d / %d" % [int(cur.seen_count), int(cur.total_rules)], "eye", UITheme.AZURE_SOFT, UITheme.CYAN))
	for row in (cur.get("rules", []) as Array):
		var rule := row as Dictionary; var rev := bool(rule.revealed)
		var rv := UI.vbox(UI.panel(detail_box, "SubPanel"), 3); var rr := UI.hbox(rv, 7)
		rr.add_child(UIIcons.make_icon("check-circle" if rev else "lock", 16, UITheme.GREEN if rev else UITheme.MUTED))
		UI.lbl(rr, "[%d] %s" % [int(rule.slot) + 1, str(rule.text)] if rev else "[%d] [未解析] ？？？ → ？？？" % (int(rule.slot) + 1), 14, UITheme.TEXT if rev else UITheme.MUTED, true, true)
		var rdesc := str(rule.get("desc", ""))
		if rev and rdesc != "": UI.lbl(rv, "效果：%s" % rdesc, 12, UITheme.MUTED)
	if bool(cur.completed):
		UI.lbl(detail_box, "记忆馈赠（携带时生效）：终伤 +%d％ / 受伤 -%d％" % [int(cur.seen_count) * 5, int(cur.seen_count) * 5], 13, UITheme.CYAN, true, true)
