extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",28); m.add_theme_constant_override("margin_right",28)
	m.add_theme_constant_override("margin_top",16); m.add_theme_constant_override("margin_bottom",14); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",14); m.add_child(v)
	var t:=Label.new(); t.text="营火休整 ｜ %dF" % c.run.current_floor; t.add_theme_font_size_override("font_size",28); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",16); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(row)
	_add_card(row,"烤火休整","回复 50％ 最大HP\n%d → %d" % [c.run.hp,mini(c.run.max_hp,c.run.hp+c.run.max_hp*50/100)],func(): c.campfire_action(1))
	var mid:=_card_panel(row,"战备调校","核心潜能或常规秘纹 3 选 1")
	var b1:=Button.new(); b1.text="核心潜能"; b1.custom_minimum_size=Vector2(150,38); b1.pressed.connect(func(): c.campfire_action(2,"core")); mid.add_child(b1)
	var b2:=Button.new(); b2.text="常规秘纹"; b2.custom_minimum_size=Vector2(150,38); b2.pressed.connect(func(): c.campfire_action(2,"chip")); mid.add_child(b2)
	_add_card(row,"营火夜谈","好感 +15\n下场战斗终伤 +15％",func(): c.campfire_action(3))
func _card_panel(row:HBoxContainer,title:String,desc:String)->VBoxContainer:
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL; card.clip_contents=true; row.add_child(card)
	var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",8); card.add_child(cv)
	var t:=Label.new(); t.text=title; t.add_theme_font_size_override("font_size",22); t.add_theme_color_override("font_color",UITheme.GOLD); cv.add_child(t)
	var d:=Label.new(); d.text=desc; d.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; d.size_flags_vertical=Control.SIZE_EXPAND_FILL; cv.add_child(d)
	return cv
func _add_card(row:HBoxContainer,title:String,desc:String,cb:Callable)->void:
	var cv:=_card_panel(row,title,desc)
	var b:=Button.new(); b.text="选择"; b.custom_minimum_size=Vector2(150,40); b.theme_type_variation="PrimaryButton"; b.pressed.connect(cb); cv.add_child(b)
