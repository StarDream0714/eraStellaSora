extends Control
var c: GameController
var error_text: String = ""
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",32); m.add_theme_constant_override("margin_right",32)
	m.add_theme_constant_override("margin_top",16); m.add_theme_constant_override("margin_bottom",14); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); m.add_child(v)
	var head:=HBoxContainer.new(); v.add_child(head)
	var t:=Label.new(); t.text="技能配置"; t.add_theme_font_size_override("font_size",28); t.add_theme_color_override("font_color",UITheme.GOLD); head.add_child(t)
	var back:=Button.new(); back.text="返回"; back.custom_minimum_size=Vector2(100,36); back.pressed.connect(func(): c.continue_floor()); head.add_child(back)
	var slots:=GridContainer.new(); slots.columns=4; slots.add_theme_constant_override("h_separation",10); v.add_child(slots)
	for i in range(4):
		var sid:=int(c.run.equipped_extra_skills[i]); var card:=PanelContainer.new(); card.theme_type_variation="SubPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; slots.add_child(card)
		var cv:=VBoxContainer.new(); card.add_child(cv)
		var l:=Label.new(); l.text="栏位 %d" % (i+1); l.add_theme_color_override("font_color",UITheme.GOLD); cv.add_child(l)
		var n:=Label.new(); n.text=GambitFormatter.skill_name(c.data,sid) if sid>0 else "空"; n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(n)
	var pooltitle:=Label.new(); pooltitle.text="已习得额外技能池"; pooltitle.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(pooltitle)
	var sc:=ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(sc)
	var grid:=GridContainer.new(); grid.columns=3; grid.add_theme_constant_override("h_separation",10); grid.add_theme_constant_override("v_separation",8); sc.add_child(grid)
	for sk in c.data.skills():
		var id:=int(sk.id); if not _unlocked(id): continue
		var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.clip_contents=true; grid.add_child(card)
		var cv:=VBoxContainer.new(); card.add_child(cv)
		var n:=Label.new(); n.text="%s ｜ CD%d" % [sk.name,sk.cd]; n.add_theme_color_override("font_color",UITheme.GOLD); cv.add_child(n)
		var d:=Label.new(); d.text=str(sk.desc); d.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(d)
		var b:=Button.new(); b.text="装配"; b.custom_minimum_size=Vector2(100,34); b.pressed.connect(func(): equip(id)); cv.add_child(b)
	if error_text!="": var er:=Label.new(); er.text=error_text; er.add_theme_color_override("font_color",UITheme.RED); v.add_child(er)
func _unlocked(id:int)->bool:
	return c.run.unlocked_extra_skills.has(id) if id>=13 and id<=20 else false
func equip(id:int) -> bool:
	for i in range(4):
		if int(c.run.equipped_extra_skills[i])==id: error_text="技能已位于栏位 %d" % (i+1); _build(); return false
	for i in range(4):
		if int(c.run.equipped_extra_skills[i])==0: c.run.equipped_extra_skills[i]=id; _build(); return true
	error_text="四个栏位已满"; _build(); return false
func unequip(slot:int) -> void: c.run.equipped_extra_skills[slot]=0; _build()
