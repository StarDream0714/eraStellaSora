extends Control
var c: GameController

const ACT_BOSSES := {
	1: [105, 106, 107],
	2: [115, 116, 117],
	3: [130, 131, 132],
}

func setup(ctrl: GameController) -> void:
	c=ctrl; _build()

func _build() -> void:
	for x in get_children(): x.queue_free()
	StellaBackdrop.attach(self, "white_room")
	var meta:=c.tower.meta
	var full:=meta.get_fully_seen_enemy_count(c.data.enemies())
	var total:=c.data.enemies().size()
	var carry_coins:=0 if c.run.mem_sealed else full*40
	var player_elem:=c.data.partner_element(c.current_partner_id())

	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",24); m.add_theme_constant_override("margin_right",24)
	m.add_theme_constant_override("margin_top",10); m.add_theme_constant_override("margin_bottom",10); add_child(m)
	var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation",6); m.add_child(v)

	var head:=PanelContainer.new(); head.theme_type_variation="CardPanel"; v.add_child(head)
	var hh:=HBoxContainer.new(); hh.add_theme_constant_override("separation",9); head.add_child(hh)
	hh.add_child(UIIcons.make_section_header("白色房间", "home", UITheme.GOLD, 28))
	var head_spacer:=Control.new(); head_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hh.add_child(head_spacer)
	hh.add_child(UIIcons.make_pill("第 %d 次尝试" % meta.attempt_count, "restart", UITheme.AZURE_SOFT, UITheme.CYAN))
	hh.add_child(UIIcons.make_pill("完全记录 %d/%d" % [full,total], "book-open-variant", UITheme.GREEN_SOFT, UITheme.GREEN))
	hh.add_child(UIIcons.make_element_pill(player_elem, true))
	hh.add_child(_make_coin_pill("出发辉光币 +%d" % carry_coins, UITheme.GOLD_SOFT, UITheme.GOLD))
	var subtitle:=Label.new(); subtitle.text="纯白的星光为下一次启程留下记录。回顾本轮旅途，整理记忆馈赠，再向星塔深处出发。"; subtitle.add_theme_font_size_override("font_size",14); subtitle.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(subtitle)

	# ── Top: recap + memory gift ───────────────────────────────
	var cols:=HBoxContainer.new(); cols.name="WhiteRoomColumns"; cols.add_theme_constant_override("separation",12); cols.size_flags_horizontal=Control.SIZE_EXPAND_FILL; cols.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(cols)
	var left:=PanelContainer.new(); left.theme_type_variation="CardPanel"; left.size_flags_horizontal=Control.SIZE_EXPAND_FILL; left.size_flags_vertical=Control.SIZE_EXPAND_FILL; left.size_flags_stretch_ratio=0.95; left.clip_contents=true; cols.add_child(left)
	var lv:=VBoxContainer.new(); lv.add_theme_constant_override("separation",8); left.add_child(lv)
	lv.add_child(UIIcons.make_section_header("本轮回归复盘", "compass", UITheme.GOLD, 18))
	var enemy_name:="无"
	for e in c.data.enemies():
		if int(e.id)==c.tower.current_enemy_id: enemy_name=str(e.name); break
	var recap_panel:=PanelContainer.new(); recap_panel.theme_type_variation="SubPanel"; lv.add_child(recap_panel)
	var recap:=Label.new(); recap.text="到达 %dF ｜ 最后对手：%s ｜ 结局 %d/3\n%s" % [c.run.current_floor,enemy_name,meta.endings_unlocked.size(),c.tower.white_room._recap(c.run)]; recap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; recap.add_theme_font_size_override("font_size",14); recap.add_theme_color_override("font_color",UITheme.TEXT); recap.size_flags_horizontal=Control.SIZE_EXPAND_FILL; recap_panel.add_child(recap)
	var recap_hint:=Label.new(); recap_hint.text="首领记录已按三幕整理：悬停任意首领条目可查看完整名称、属性弱点与解析规则数。"; recap_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; recap_hint.add_theme_font_size_override("font_size",12); recap_hint.add_theme_color_override("font_color",UITheme.MUTED); recap_hint.size_flags_horizontal=Control.SIZE_EXPAND_FILL; lv.add_child(recap_hint)

	var right:=PanelContainer.new(); right.theme_type_variation="CardPanel"; right.custom_minimum_size=Vector2(520,0); right.size_flags_horizontal=Control.SIZE_EXPAND_FILL; right.size_flags_vertical=Control.SIZE_EXPAND_FILL; right.size_flags_stretch_ratio=1.25; right.clip_contents=true; cols.add_child(right)
	var rv:=VBoxContainer.new(); rv.add_theme_constant_override("separation",6); right.add_child(rv)
	var rhead:=HBoxContainer.new(); rhead.add_theme_constant_override("separation",8); rv.add_child(rhead)
	rhead.add_child(UIIcons.make_section_header("记忆馈赠", "star-four-points", UITheme.GOLD, 18))
	var rspacer:=Control.new(); rspacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; rhead.add_child(rspacer)
	rhead.add_child(UIIcons.make_pill("记忆馈赠：已封存" if c.run.mem_sealed else "记忆馈赠：携带中", "lock" if c.run.mem_sealed else "lock-open", UITheme.RED_SOFT if c.run.mem_sealed else UITheme.GREEN_SOFT, UITheme.RED if c.run.mem_sealed else UITheme.GREEN))
	var seal_panel:=PanelContainer.new(); seal_panel.theme_type_variation="SubPanel"; rv.add_child(seal_panel)
	var seal:=Label.new(); seal.text=("已封存记忆馈赠：本局不生效战斗加减伤（终伤 +5％/条・受伤 -5％/条），也不领取初始赠币；满好感不触发「既视感的彼端」，零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。" if c.run.mem_sealed else "携带记忆馈赠：对抗已解析敌人每条规则终伤 +5％・受伤 -5％（不设上限），出发获赠辉光币 +%d；第 2 次及以上尝试满好感可触发「既视感的彼端」，满好感通关将进入结局 2「一起回去的地方」。" % (full*40)); seal.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; seal.add_theme_font_size_override("font_size",12); seal.add_theme_color_override("font_color",UITheme.CYAN); seal.size_flags_horizontal=Control.SIZE_EXPAND_FILL; seal_panel.add_child(seal)
	var coin_panel:=PanelContainer.new(); coin_panel.theme_type_variation="SubPanel"; rv.add_child(coin_panel)
	var coin_row:=HBoxContainer.new(); coin_row.add_theme_constant_override("separation",8); coin_panel.add_child(coin_row)
	coin_row.add_child(_make_tex_rect(UIIcons.coin_texture(),Vector2(22,22)))
	var coin_value:=Label.new(); coin_value.text=("出发辉光币 0（记忆馈赠已封存）" if c.run.mem_sealed else "出发辉光币 +%d ｜ 完全记录 %d/%d × 40" % [carry_coins, full, total]); coin_value.add_theme_font_size_override("font_size",13); coin_value.add_theme_color_override("font_color",UITheme.TEXT); coin_value.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; coin_value.size_flags_horizontal=Control.SIZE_EXPAND_FILL; coin_value.size_flags_vertical=Control.SIZE_SHRINK_CENTER; coin_row.add_child(coin_value)
	var tb:=Button.new(); tb.text="切换为【封存记忆馈赠】" if not c.run.mem_sealed else "切换为【携带记忆馈赠】"; tb.custom_minimum_size=Vector2(248,36); tb.theme_type_variation="SecondaryButton"; tb.pressed.connect(func(): c.white_toggle()); rv.add_child(tb)

	# ── Full-width boss records: 3 acts × 3 compact entries ──
	var boss_card:=PanelContainer.new(); boss_card.theme_type_variation="CardPanel"; boss_card.clip_contents=true; v.add_child(boss_card)
	var bv:=VBoxContainer.new(); bv.add_theme_constant_override("separation",6); boss_card.add_child(bv)
	var boss_head:=HBoxContainer.new(); boss_head.add_theme_constant_override("separation",8); bv.add_child(boss_head)
	boss_head.add_child(UIIcons.make_section_header("首领记录", "crown", UITheme.GOLD, 18))
	boss_head.add_child(UIIcons.make_pill("三幕共 9 名首领", "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN))
	var boss_spacer:=Control.new(); boss_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; boss_head.add_child(boss_spacer)
	boss_head.add_child(UIIcons.make_pill("悬停条目查看完整名・弱点・解析规则", "information", UITheme.GOLD_SOFT, UITheme.GOLD))
	var boss_columns:=HBoxContainer.new(); boss_columns.name="BossActColumns"; boss_columns.add_theme_constant_override("separation",8); boss_columns.size_flags_horizontal=Control.SIZE_EXPAND_FILL; bv.add_child(boss_columns)
	for act in [1,2,3]:
		boss_columns.add_child(_make_boss_act_column(int(act), ACT_BOSSES[int(act)], player_elem))

	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",10); v.add_child(bottom)
	var dep:=Button.new(); dep.text="再次启程"; dep.custom_minimum_size=Vector2(260,40); dep.theme_type_variation="AccentButton"; dep.pressed.connect(func(): c.white_depart()); bottom.add_child(dep)
	var gal:=Button.new(); gal.text="记忆回廊"; gal.custom_minimum_size=Vector2(140,40); gal.theme_type_variation="SecondaryButton"; gal.pressed.connect(func(): c.show_gallery()); bottom.add_child(gal)
	var tut:=Button.new(); tut.text="游戏教程"; tut.custom_minimum_size=Vector2(140,40); tut.theme_type_variation="SecondaryButton"; tut.pressed.connect(func(): c.show_tutorial()); bottom.add_child(tut)
	var title:=Button.new(); title.text="保存并返回标题"; title.custom_minimum_size=Vector2(180,40); title.theme_type_variation="SecondaryButton"; title.pressed.connect(func(): c.save_game(1); c.show_title()); bottom.add_child(title)
	UIMotion.enter_page(self)
	UIMotion.stagger_children(cols, 0.06)
	UIMotion.stagger_children(boss_columns, 0.04)

func _make_boss_act_column(act: int, ids: Array, player_elem: String) -> PanelContainer:
	var col:=PanelContainer.new()
	col.theme_type_variation="SubPanel"
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.clip_contents=true
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",5)
	col.add_child(v)
	var head:=HBoxContainer.new()
	head.add_theme_constant_override("separation",6)
	v.add_child(head)
	head.add_child(UIIcons.make_section_header("第 %d 幕" % act, "castle", UITheme.GOLD, 14))
	var sp:=Control.new()
	sp.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UIIcons.make_pill("%d 名首领" % ids.size(), "crown", UITheme.GOLD_SOFT, UITheme.GOLD))
	for raw_id in ids:
		v.add_child(_make_boss_entry(int(raw_id), player_elem))
	return col

func _make_boss_entry(eid: int, player_elem: String) -> PanelContainer:
	var entry:Dictionary=c.tower.white_room.get_enemy_entry(eid,c.tower.meta)
	var boss_name:=str(entry.get("name","首领 %d" % eid))
	var weaknesses:Array=entry.get("weaknesses",[])
	var seen:=int(entry.get("seen_count",0))
	var total_rules:=int(entry.get("total_rules",0))
	var state:=str(entry.get("state","UNMET"))
	var status:="未遭遇"
	var fg:=UITheme.MUTED
	var bg:=UITheme.SUB
	if state=="COMPLETE":
		status="已解析 · 完"
		fg=UITheme.GREEN
		bg=UITheme.GREEN_SOFT
	elif state=="MET":
		status="已解析 %d/%d" % [seen,total_rules]
		fg=UITheme.CYAN
		bg=UITheme.AZURE_SOFT
	var p:=PanelContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.clip_contents=true
	p.mouse_filter=Control.MOUSE_FILTER_STOP
	var sb:=StyleBoxFlat.new()
	sb.bg_color=bg
	sb.border_color=Color(fg.r,fg.g,fg.b,0.24)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left=7
	sb.content_margin_right=7
	sb.content_margin_top=4
	sb.content_margin_bottom=4
	p.add_theme_stylebox_override("panel",sb)
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",6)
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	h.add_child(UIIcons.make_icon("crown",15,fg))
	var info:=VBoxContainer.new()
	info.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation",2)
	info.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.add_child(info)
	var top_row:=HBoxContainer.new()
	top_row.add_theme_constant_override("separation",6)
	top_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info.add_child(top_row)
	var name_label:=Label.new()
	name_label.text=boss_name
	name_label.add_theme_font_size_override("font_size",13)
	name_label.add_theme_color_override("font_color",UITheme.GOLD)
	name_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top_row.add_child(name_label)
	var status_label:=Label.new()
	status_label.text=status
	status_label.add_theme_font_size_override("font_size",11)
	status_label.add_theme_color_override("font_color",fg)
	status_label.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	status_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	top_row.add_child(status_label)
	var weakness_row:=UIIcons.make_weakness_row(weaknesses, player_elem, true)
	weakness_row.add_theme_constant_override("separation",3)
	weakness_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info.add_child(weakness_row)
	var tip:="【%s】\n%s\n状态：%s ｜ 解析规则：%d/%d 条" % [boss_name, ElementSystem.build_weakness_tooltip(weaknesses, player_elem), status, seen, total_rules]
	_apply_tooltip_recursive(p, tip)
	p.tooltip_text=tip
	return p

func _apply_tooltip_recursive(node: Node, tip: String) -> void:
	if node is Control:
		var ctl:=node as Control
		ctl.tooltip_text=tip
		if ctl.mouse_filter==Control.MOUSE_FILTER_IGNORE:
			ctl.mouse_filter=Control.MOUSE_FILTER_STOP
	for child in node.get_children():
		_apply_tooltip_recursive(child, tip)

func _make_tex_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr:=TextureRect.new(); tr.texture=tex; tr.custom_minimum_size=sz; tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.mouse_filter=Control.MOUSE_FILTER_IGNORE; tr.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	return tr

func _make_coin_pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p:=PanelContainer.new(); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sb:=StyleBoxFlat.new(); sb.bg_color=bg; sb.border_color=Color(fg.r,fg.g,fg.b,0.28); sb.set_border_width_all(1); sb.set_corner_radius_all(999); sb.content_margin_left=10; sb.content_margin_right=10; sb.content_margin_top=4; sb.content_margin_bottom=4
	p.add_theme_stylebox_override("panel",sb)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",5); h.mouse_filter=Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	h.add_child(_make_tex_rect(UIIcons.coin_texture(),Vector2(18,18)))
	var l:=Label.new(); l.text=text; l.add_theme_font_size_override("font_size",13); l.add_theme_color_override("font_color",fg); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(l)
	return p