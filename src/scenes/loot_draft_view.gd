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
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",32); m.add_theme_constant_override("margin_right",32)
	m.add_theme_constant_override("margin_top",20); m.add_theme_constant_override("margin_bottom",18); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",12); m.add_child(v)
	var t:=Label.new(); t.text="战利品三选一"; t.add_theme_font_size_override("font_size",28); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	if not reuse_options:
		options=c.loot_options()
	if selected < 0 and not options.is_empty():
		selected=options[0]
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",16); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(row)
	for id in options:
		var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL
		card.clip_contents=true; card.mouse_filter=Control.MOUSE_FILTER_STOP
		var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",8); card.add_child(cv)
		var badge:=Label.new(); badge.text="[%s]" % _kind(); badge.add_theme_color_override("font_color",UITheme.CYAN); cv.add_child(badge)
		var name_l:=Label.new(); name_l.text=_title(id); name_l.add_theme_font_size_override("font_size",20); name_l.add_theme_color_override("font_color",UITheme.GOLD); name_l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(name_l)
		var lv:=Label.new(); lv.text=_level(id); lv.add_theme_color_override("font_color",UITheme.MUTED); cv.add_child(lv)
		var desc:=RichTextLabel.new(); desc.bbcode_enabled=true; desc.fit_content=false; desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; desc.text=_desc(id); desc.mouse_filter=Control.MOUSE_FILTER_IGNORE; cv.add_child(desc)
		_set_ignore(cv)
		var cid:=id
		var hit:=Button.new(); hit.name="CardClick%d" % id; hit.flat=true; hit.text=""; hit.focus_mode=Control.FOCUS_NONE; hit.set_anchors_preset(Control.PRESET_FULL_RECT); hit.mouse_filter=Control.MOUSE_FILTER_STOP; hit.pressed.connect(func(): selected=cid; _refresh()); card.add_child(hit)
		row.add_child(card); cards.append(card)
	var hint_l:=Label.new(); hint_l.text=hint_text; hint_l.visible=hint_text!=""; hint_l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; hint_l.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(hint_l); hint=hint_l
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",12); v.add_child(bottom)
	var conf:=Button.new(); conf.text="确认选择"; conf.custom_minimum_size=Vector2(180,44); conf.theme_type_variation="PrimaryButton"; conf.pressed.connect(func(): if selected >= 0: c.confirm_loot(selected)); bottom.add_child(conf)
	var ref:=Button.new(); ref.text="刷新候选（120 辉光币）"; ref.custom_minimum_size=Vector2(220,44); ref.disabled=c.run.coins<120; ref.pressed.connect(_on_refresh_pressed); bottom.add_child(ref)
	var sk:=Button.new(); sk.text="放弃本次"; sk.custom_minimum_size=Vector2(120,44); sk.pressed.connect(func(): c.confirm_loot(-1)); bottom.add_child(sk)
	_refresh()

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

func _set_ignore(n:Node)->void:
	if n is Control: (n as Control).mouse_filter=Control.MOUSE_FILTER_IGNORE
	for child in n.get_children(): _set_ignore(child)

func _kind()->String:
	return {"core":"核心潜能","general":"通用潜能","chip":"秘纹","extra":"额外技能"}.get(_raw_kind(),"战利品")

func _title(id:int)->String:
	match _raw_kind():
		"core", "general":
			for p in c.data.potentials():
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
			for p in c.data.potentials():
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
