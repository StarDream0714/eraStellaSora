extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	StellaBackdrop.attach(self, "event")
	var sc:=ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_FULL_RECT); sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; add_child(sc)
	var center:=CenterContainer.new(); center.custom_minimum_size=Vector2(0,600); center.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(center)
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(920,0); card.clip_contents=true; center.add_child(card)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",12); card.add_child(v)
	var e:Dictionary=c.data.load_table("events")[c.tower.current_event_id]
	var badge_row:=HBoxContainer.new(); badge_row.add_theme_constant_override("separation",8); v.add_child(badge_row)
	badge_row.add_child(UIIcons.make_pill("星塔奇遇", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	badge_row.add_child(UIIcons.make_pill("随机事件", "compass", UITheme.AZURE_SOFT, UITheme.CYAN))
	var t:=Label.new(); t.text=str(e.name); t.add_theme_font_size_override("font_size",26); t.add_theme_color_override("font_color",UITheme.GOLD); t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(t)
	var story_panel:=PanelContainer.new(); story_panel.theme_type_variation="SubPanel"; v.add_child(story_panel)
	var sub:=Label.new(); sub.text=str(e.get("desc","")); sub.add_theme_font_size_override("font_size",15); sub.add_theme_color_override("font_color",UITheme.TEXT); sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; sub.size_flags_horizontal=Control.SIZE_EXPAND_FILL; story_panel.add_child(sub)
	v.add_child(UIIcons.make_section_header("命运抉择", "cards", UITheme.CYAN, 18))
	var choices:=VBoxContainer.new(); choices.name="EventChoices"; choices.add_theme_constant_override("separation",10); v.add_child(choices)
	var opts:Array=e.get("options",[])
	for i in range(opts.size()):
		var opt_index:=i+1
		var cost:=_cost(int(e.id),opt_index)
		var insufficient:=cost>0 and c.run.coins<cost
		var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",8); choices.add_child(row)
		row.add_child(_make_index_badge(opt_index, insufficient))
		var b:=Button.new(); b.text=str(opts[i]); b.custom_minimum_size=Vector2(0,52); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; b.theme_type_variation="AccentButton"; b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.disabled=insufficient
		if cost>0:
			b.icon=UIIcons.coin_texture(); b.add_theme_constant_override("icon_max_width", 18); b.text="%s（需 %d 辉光币）" % [str(opts[i]),cost]
			if insufficient: b.text+="〔辉光币不足〕"
		b.pressed.connect(func(): c.event_action(opt_index)); row.add_child(b)
	UIMotion.enter_page(self)
	UIMotion.stagger_children(choices, 0.06)

func _make_index_badge(index: int, insufficient: bool) -> PanelContainer:
	var p:=PanelContainer.new(); p.custom_minimum_size=Vector2(38,38); p.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var bg:=UITheme.RED_SOFT if insufficient else UITheme.AZURE_SOFT
	var fg:=UITheme.RED if insufficient else UITheme.CYAN
	var sb:=StyleBoxFlat.new(); sb.bg_color=bg; sb.border_color=Color(fg.r,fg.g,fg.b,0.30); sb.set_border_width_all(1); sb.set_corner_radius_all(999); sb.content_margin_left=6; sb.content_margin_right=6; sb.content_margin_top=6; sb.content_margin_bottom=6
	p.add_theme_stylebox_override("panel",sb)
	var center:=CenterContainer.new(); p.add_child(center)
	var l:=Label.new(); l.text=str(index); l.add_theme_font_size_override("font_size",15); l.add_theme_color_override("font_color",fg); l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; center.add_child(l)
	return p

func _cost(eid:int,opt:int)->int:
	return int({0:{1:100},2:{2:250},3:{1:200},5:{1:150},8:{1:260,2:200},11:{1:120}}.get(eid,{}).get(opt,0))
