extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	StellaBackdrop.attach(self, "white_room")
	var meta:=c.tower.meta
	var full:=meta.get_fully_seen_enemy_count(c.data.enemies())
	var total:=c.data.enemies().size()
	var carry_coins:=0 if c.run.mem_sealed else full*40
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",24); m.add_theme_constant_override("margin_right",24)
	m.add_theme_constant_override("margin_top",14); m.add_theme_constant_override("margin_bottom",14); add_child(m)
	var scroll:=ScrollContainer.new(); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; m.add_child(scroll)
	var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation",10); scroll.add_child(v)

	var head:=PanelContainer.new(); head.theme_type_variation="CardPanel"; v.add_child(head)
	var hh:=HBoxContainer.new(); hh.add_theme_constant_override("separation",9); head.add_child(hh)
	hh.add_child(UIIcons.make_section_header("白色房间", "home", UITheme.GOLD, 28))
	var head_spacer:=Control.new(); head_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hh.add_child(head_spacer)
	hh.add_child(UIIcons.make_pill("第 %d 次尝试" % meta.attempt_count, "restart", UITheme.AZURE_SOFT, UITheme.CYAN))
	hh.add_child(UIIcons.make_pill("完全记录 %d/%d" % [full,total], "book-open-variant", UITheme.GREEN_SOFT, UITheme.GREEN))
	hh.add_child(_make_coin_pill("出发辉光币 +%d" % carry_coins, UITheme.GOLD_SOFT, UITheme.GOLD))
	var subtitle:=Label.new(); subtitle.text="纯白的星光为下一次启程留下记录。回顾本轮旅途，整理记忆馈赠，再向星塔深处出发。"; subtitle.add_theme_font_size_override("font_size",14); subtitle.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(subtitle)

	var cols:=HBoxContainer.new(); cols.name="WhiteRoomColumns"; cols.add_theme_constant_override("separation",12); cols.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(cols)
	var left:=PanelContainer.new(); left.theme_type_variation="CardPanel"; left.size_flags_horizontal=Control.SIZE_EXPAND_FILL; left.clip_contents=true; cols.add_child(left)
	var lv:=VBoxContainer.new(); lv.add_theme_constant_override("separation",8); left.add_child(lv)
	lv.add_child(UIIcons.make_section_header("本轮回归复盘", "compass", UITheme.GOLD, 18))
	var enemy_name:="无"
	for e in c.data.enemies():
		if int(e.id)==c.tower.current_enemy_id: enemy_name=str(e.name); break
	var recap_panel:=PanelContainer.new(); recap_panel.theme_type_variation="SubPanel"; lv.add_child(recap_panel)
	var recap:=Label.new(); recap.text="到达 %dF ｜ 最后对手：%s ｜ 结局 %d/3\n%s" % [c.run.current_floor,enemy_name,meta.endings_unlocked.size(),c.tower.white_room._recap(c.run)]; recap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; recap.add_theme_font_size_override("font_size",14); recap.add_theme_color_override("font_color",UITheme.TEXT); recap.size_flags_horizontal=Control.SIZE_EXPAND_FILL; recap_panel.add_child(recap)
	lv.add_child(UIIcons.make_section_header("首领记录", "crown", UITheme.GOLD, 18))
	var boss_row:=HBoxContainer.new(); boss_row.add_theme_constant_override("separation",8); lv.add_child(boss_row)
	boss_row.add_child(_make_boss_card("猛进之灵",105))
	boss_row.add_child(_make_boss_card("流风美人",115))
	boss_row.add_child(_make_boss_card("翠煌之刃",130))

	var right:=PanelContainer.new(); right.theme_type_variation="CardPanel"; right.size_flags_horizontal=Control.SIZE_EXPAND_FILL; right.clip_contents=true; cols.add_child(right)
	var rv:=VBoxContainer.new(); rv.add_theme_constant_override("separation",8); right.add_child(rv)
	rv.add_child(UIIcons.make_section_header("记忆馈赠", "star-four-points", UITheme.GOLD, 18))
	var seal_row:=HBoxContainer.new(); seal_row.add_theme_constant_override("separation",8); rv.add_child(seal_row)
	seal_row.add_child(UIIcons.make_pill("已封存" if c.run.mem_sealed else "记忆携带中", "lock" if c.run.mem_sealed else "lock-open", UITheme.RED_SOFT if c.run.mem_sealed else UITheme.GREEN_SOFT, UITheme.RED if c.run.mem_sealed else UITheme.GREEN))
	seal_row.add_child(UIIcons.make_pill("终伤 +5％/条・受伤 -5％/条", "shield-star", UITheme.AZURE_SOFT, UITheme.CYAN))
	var seal_panel:=PanelContainer.new(); seal_panel.theme_type_variation="SubPanel"; rv.add_child(seal_panel)
	var seal:=Label.new(); seal.text=("已封存：本局不生效战斗记忆加成，也不领取出发额外辉光币。" if c.run.mem_sealed else "携带生效：终伤 +5％/条・受伤 -5％/条（不设上限）。\n出发获赠辉光币 +%d。" % (full*40)); seal.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; seal.add_theme_font_size_override("font_size",14); seal.add_theme_color_override("font_color",UITheme.CYAN); seal.size_flags_horizontal=Control.SIZE_EXPAND_FILL; seal_panel.add_child(seal)
	var coin_panel:=PanelContainer.new(); coin_panel.theme_type_variation="SubPanel"; rv.add_child(coin_panel)
	var coin_row:=HBoxContainer.new(); coin_row.add_theme_constant_override("separation",10); coin_panel.add_child(coin_row)
	coin_row.add_child(_make_tex_rect(UIIcons.coin_texture(),Vector2(28,28)))
	var coin_text:=VBoxContainer.new(); coin_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL; coin_text.add_theme_constant_override("separation",1); coin_row.add_child(coin_text)
	var coin_title:=Label.new(); coin_title.text="出发辉光币"; coin_title.add_theme_font_size_override("font_size",14); coin_title.add_theme_color_override("font_color",UITheme.GOLD); coin_text.add_child(coin_title)
	var coin_value:=Label.new(); coin_value.text=("记忆已封存：下轮出发初始辉光币为 0" if c.run.mem_sealed else "下轮出发将携带 %d 辉光币（完全记录 %d/%d × 40）" % [carry_coins, full, total]); coin_value.add_theme_font_size_override("font_size",13); coin_value.add_theme_color_override("font_color",UITheme.TEXT); coin_text.add_child(coin_value)
	var tb:=Button.new(); tb.text="切换为【封存记忆】" if not c.run.mem_sealed else "切换为【携带记忆】"; tb.custom_minimum_size=Vector2(220,42); tb.theme_type_variation="SecondaryButton"; tb.pressed.connect(func(): c.white_toggle()); rv.add_child(tb)

	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",10); v.add_child(bottom)
	var dep:=Button.new(); dep.text="再次启程"; dep.custom_minimum_size=Vector2(260,46); dep.theme_type_variation="AccentButton"; dep.pressed.connect(func(): c.white_depart()); bottom.add_child(dep)
	var gal:=Button.new(); gal.text="记忆回廊"; gal.custom_minimum_size=Vector2(140,46); gal.theme_type_variation="SecondaryButton"; gal.pressed.connect(func(): c.show_gallery()); bottom.add_child(gal)
	var tut:=Button.new(); tut.text="游戏教程"; tut.custom_minimum_size=Vector2(140,46); tut.theme_type_variation="SecondaryButton"; tut.pressed.connect(func(): c.show_tutorial()); bottom.add_child(tut)
	var title:=Button.new(); title.text="保存并返回标题"; title.custom_minimum_size=Vector2(180,46); title.theme_type_variation="SecondaryButton"; title.pressed.connect(func(): c.save_game(1); c.show_title()); bottom.add_child(title)
	UIMotion.enter_page(self)
	UIMotion.stagger_children(cols, 0.06)

func _make_boss_card(boss_name: String, eid: int) -> PanelContainer:
	var entry:Dictionary=c.tower.white_room.get_enemy_entry(eid,c.tower.meta)
	var state:=str(entry.get("state","UNMET"))
	var status:="尚未遭遇"
	var fg:=UITheme.MUTED
	var bg:=UITheme.SUB
	if state=="COMPLETE":
		status="已完全解析"
		fg=UITheme.GREEN
		bg=UITheme.GREEN_SOFT
	elif state=="MET":
		status="已记录 %d/%d 条规则" % [int(entry.get("seen_count",0)),int(entry.get("total_rules",0))]
		fg=UITheme.CYAN
		bg=UITheme.AZURE_SOFT
	var p:=PanelContainer.new(); p.size_flags_horizontal=Control.SIZE_EXPAND_FILL; p.clip_contents=true
	var sb:=StyleBoxFlat.new(); sb.bg_color=bg; sb.border_color=Color(fg.r,fg.g,fg.b,0.24); sb.set_border_width_all(1); sb.set_corner_radius_all(10); sb.content_margin_left=8; sb.content_margin_right=8; sb.content_margin_top=6; sb.content_margin_bottom=6
	p.add_theme_stylebox_override("panel",sb)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",6); p.add_child(h)
	h.add_child(UIIcons.make_icon("crown",20,fg))
	var cv:=VBoxContainer.new(); cv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; cv.add_theme_constant_override("separation",1); h.add_child(cv)
	var nl:=Label.new(); nl.text=boss_name; nl.add_theme_font_size_override("font_size",15); nl.add_theme_color_override("font_color",UITheme.GOLD); cv.add_child(nl)
	var sl:=Label.new(); sl.text=status; sl.add_theme_font_size_override("font_size",11); sl.add_theme_color_override("font_color",fg); sl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(sl)
	return p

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
