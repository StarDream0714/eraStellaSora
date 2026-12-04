extends Control
var c: GameController
var selected: int = -1
var options: Array[int] = []
var cards: Array[PanelContainer] = []
var hint: Label = null
var hint_text: String = ""

func setup(ctrl: GameController) -> void:
	c=ctrl
	selected=-1
	options.clear()
	hint_text=""
	_build()

func _build(reuse_options: bool = false) -> void:
	for x in get_children(): x.queue_free()
	cards.clear()
	hint=null
	StellaBackdrop.attach(self, "tower")
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",24); m.add_theme_constant_override("margin_right",24)
	m.add_theme_constant_override("margin_top",14); m.add_theme_constant_override("margin_bottom",12); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); m.add_child(v)
	var head:=HBoxContainer.new(); head.add_theme_constant_override("separation",10); v.add_child(head)
	head.add_child(UIIcons.make_section_header("战利品三选一", "star-four-points", UITheme.GOLD, 28))
	var head_spacer:=Control.new(); head_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; head.add_child(head_spacer)
	head.add_child(UIIcons.make_pill(_badge_text(), _kind_icon(), _kind_soft_color(), _kind_color()))
	var subtitle:=Label.new()
	subtitle.text="从三份星光馈赠中选择一份；稀有秘纹与潜能会直接强化本轮构筑。"
	subtitle.add_theme_font_size_override("font_size",14)
	subtitle.add_theme_color_override("font_color",UITheme.MUTED)
	v.add_child(subtitle)
	if not reuse_options:
		options=c.loot_options()
	if selected < 0 and not options.is_empty():
		selected=options[0]
	var row:=HBoxContainer.new(); row.name="DraftCards"; row.add_theme_constant_override("separation",14); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(row)
	for id in options:
		var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(360,0); card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		card.clip_contents=true; card.mouse_filter=Control.MOUSE_FILTER_STOP
		var cv:=VBoxContainer.new(); cv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; cv.size_flags_vertical=Control.SIZE_EXPAND_FILL; cv.add_theme_constant_override("separation",6); card.add_child(cv)
		_build_art(cv, id)
		var badge_row:=HBoxContainer.new(); badge_row.alignment=BoxContainer.ALIGNMENT_CENTER; cv.add_child(badge_row)
		badge_row.add_child(UIIcons.make_pill(_badge_text(), _kind_icon(), _kind_soft_color(), _kind_color(), Color(_kind_color().r,_kind_color().g,_kind_color().b,0.28)))
		var name_l:=Label.new(); name_l.text=_title(id); name_l.add_theme_font_size_override("font_size",20); name_l.add_theme_color_override("font_color",UITheme.GOLD); name_l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(name_l)
		var lv:=Label.new(); lv.text=_level(id); lv.add_theme_font_size_override("font_size",13); lv.add_theme_color_override("font_color",UITheme.MUTED); cv.add_child(lv)
		var desc:=Label.new(); desc.text=_desc(id); desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; desc.add_theme_font_size_override("font_size",13); desc.add_theme_color_override("font_color",UITheme.TEXT); cv.add_child(desc)
		_set_ignore(cv)
		var cid:=id
		var hit:=Button.new(); hit.name="CardClick%d" % id; hit.flat=true; hit.text=""; hit.focus_mode=Control.FOCUS_NONE; hit.set_anchors_preset(Control.PRESET_FULL_RECT); hit.mouse_filter=Control.MOUSE_FILTER_STOP; hit.pressed.connect(func(): selected=cid; _refresh()); card.add_child(hit)
		row.add_child(card); cards.append(card)
	var hint_l:=Label.new(); hint_l.text=hint_text; hint_l.visible=hint_text!=""; hint_l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint_l.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(hint_l); hint=hint_l
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",12); v.add_child(bottom)
	var conf:=Button.new(); conf.text="确认选择"; conf.custom_minimum_size=Vector2(180,44); conf.theme_type_variation="AccentButton"; conf.pressed.connect(func(): if selected >= 0: c.confirm_loot(selected)); bottom.add_child(conf)
	var ref:=Button.new(); ref.text="刷新选项（120 辉光币）"; ref.icon=UIIcons.coin_texture(); ref.add_theme_constant_override("icon_max_width", 18); ref.custom_minimum_size=Vector2(220,44); ref.theme_type_variation="SecondaryButton"; ref.disabled=c.run.coins<120; ref.set_meta("sfx_key","coin"); ref.pressed.connect(_on_refresh_pressed); bottom.add_child(ref)
	var sk:=Button.new(); sk.text="跳过"; sk.custom_minimum_size=Vector2(120,44); sk.theme_type_variation="SecondaryButton"; sk.pressed.connect(func(): c.confirm_loot(-1)); bottom.add_child(sk)
	_refresh()
	UIMotion.enter_page(self)
	UIMotion.stagger_children(row, 0.06)

func _build_art(cv: VBoxContainer, id: int) -> void:
	match _raw_kind():
		"chip":
			var art_row:=HBoxContainer.new(); art_row.alignment=BoxContainer.ALIGNMENT_CENTER; cv.add_child(art_row)
			art_row.add_child(_make_art_frame(UIIcons.chip_texture(id), Vector2(300,175)))
		"core", "general":
			var icon_row:=HBoxContainer.new(); icon_row.alignment=BoxContainer.ALIGNMENT_CENTER; cv.add_child(icon_row)
			icon_row.add_child(UIIcons.make_potential_badge(_raw_kind()=="core", 96, "", _pid(), id))
		"extra":
			var icon_row:=HBoxContainer.new(); icon_row.alignment=BoxContainer.ALIGNMENT_CENTER; cv.add_child(icon_row)
			icon_row.add_child(UIIcons.make_skill_badge(id, 84))
		_:
			var icon_row:=HBoxContainer.new(); icon_row.alignment=BoxContainer.ALIGNMENT_CENTER; cv.add_child(icon_row)
			icon_row.add_child(UIIcons.make_potential_badge(false, 96, "", _pid(), id))

func _make_art_frame(tex: Texture2D, sz: Vector2) -> PanelContainer:
	var frame:=PanelContainer.new()
	frame.theme_type_variation="SubPanel"
	frame.custom_minimum_size=sz
	frame.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	frame.clip_contents=true
	var tr:=TextureRect.new()
	tr.texture=tex
	tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)
	return frame

func _make_icon_frame(tex: Texture2D, visual_size: int) -> PanelContainer:
	var frame:=PanelContainer.new()
	frame.custom_minimum_size=Vector2(visual_size+40,visual_size+40)
	frame.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	frame.clip_contents=true
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sb:=StyleBoxFlat.new()
	sb.bg_color=Color("#F3FAFF")
	sb.border_color=Color(0.18,0.48,0.94,0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.shadow_size=8
	sb.shadow_color=Color(0.18,0.48,0.94,0.10)
	sb.shadow_offset=Vector2(0,3)
	sb.content_margin_left=12; sb.content_margin_right=12; sb.content_margin_top=12; sb.content_margin_bottom=12
	frame.add_theme_stylebox_override("panel",sb)
	var center:=CenterContainer.new(); center.mouse_filter=Control.MOUSE_FILTER_IGNORE; frame.add_child(center)
	var tr:=TextureRect.new()
	tr.texture=tex
	tr.custom_minimum_size=Vector2(visual_size,visual_size)
	tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter=Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

func _kind_icon() -> String:
	return {"core":"star-four-points","general":"star","chip":"auto-fix","extra":"lightning-bolt"}.get(_raw_kind(),"star-four-points")

func _kind_color() -> Color:
	return {"core":UITheme.GOLD,"general":UITheme.CYAN,"chip":UITheme.GOLD,"extra":UITheme.CYAN}.get(_raw_kind(),UITheme.GOLD)

func _kind_soft_color() -> Color:
	return {"core":UITheme.GOLD_SOFT,"general":UITheme.AZURE_SOFT,"chip":UITheme.GOLD_SOFT,"extra":UITheme.AZURE_SOFT}.get(_raw_kind(),UITheme.GOLD_SOFT)

func _badge_text() -> String:
	if _raw_kind()=="chip": return "5★ 秘纹"
	return _kind()

func _on_refresh_pressed() -> void:
	var res: Dictionary = c.draft.refresh_draft(c.run, options, _raw_kind())
	if bool(res.get("ok", false)):
		options.clear()
		var items: Array = []
		var raw_items: Variant = res.get("items", [])
		if raw_items is Array: items = raw_items
		for x in items: options.append(int(x))
		selected = options[0] if not options.is_empty() else -1
		hint_text = ""
		if c.shell != null and is_instance_valid(c.shell):
			var hud_node: Node = c.shell.get("hud") as Node
			if hud_node != null and is_instance_valid(hud_node) and hud_node.has_method("refresh"): hud_node.call("refresh")
		_build(true)
	else:
		hint_text = _refresh_error_text(str(res.get("error", "")))
		if hint != null and is_instance_valid(hint):
			hint.text = hint_text
			hint.visible = true

func _refresh_error_text(error: String) -> String:
	match error:
		"not_enough_coins": return "辉光币不足"
		"no_alternative_group": return "暂无其他可切换候选，未扣除辉光币"
		"empty_pool": return "当前池无可刷新选项"
	return "刷新失败"

func _raw_kind() -> String:
	return c.loot_kind()

func _pid() -> String:
	return c.current_partner_id() if c != null else "laru"

func _set_ignore(n:Node)->void:
	if n is Control: (n as Control).mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in n.get_children(): _set_ignore(child)

func _kind()->String:
	return {"core":"核心潜能","general":"通用潜能","chip":"秘纹","extra":"额外技能"}.get(_raw_kind(),"战利品")

func _title(id:int)->String:
	match _raw_kind():
		"core", "general":
			for p in c.data.potentials_for_partner(_pid()):
				if int(p.id)==id: return str(p.name)
		"chip":
			for ch in c.data.load_table("chips"):
				if int(ch.id)==id: return str(ch.name)
		"extra":
			for sk in c.data.skills():
				if int(sk.id)==id: return str(sk.name)
	return "选项 %d" % id

func _desc(id:int)->String:
	match _raw_kind():
		"core", "general":
			for p in c.data.potentials_for_partner(_pid()):
				if int(p.id)==id: return str(p.desc)
		"chip":
			for ch in c.data.load_table("chips"):
				if int(ch.id)==id: return str(ch.full_desc)
		"extra":
			for sk in c.data.skills():
				if int(sk.id)==id: return str(sk.desc)
	return ""

func _level(id:int)->String:
	var k := _raw_kind()
	if k=="general": return "LV %d/3" % int(c.run.potentials.get(str(id),0))
	if k=="core": return "LV 0/1"
	if k=="chip": return "持有 %d/3" % int(c.run.chips.get(str(id),0))
	for sk in c.data.skills():
		if int(sk.id)==id: return "CD %d ｜ %s" % [int(sk.cd),"已习得" if c.run.unlocked_extra_skills.has(id) else "未习得"]
	return "未习得"

func _refresh()->void:
	var i:=0
	for card in cards:
		if i >= options.size(): break
		if is_instance_valid(card): card.theme_type_variation="CardPanelSelected" if options[i]==selected else "CardPanel"
		i+=1
