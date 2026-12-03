extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var center:=CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(center)
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(960,0); card.clip_contents=true; center.add_child(card)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",16); card.add_child(h)
	var art:=Control.new(); art.custom_minimum_size=Vector2(220,360); art.clip_contents=true; h.add_child(art)
	var eid:=c.run.selected_employee_id; var names=["贝缇丽","波西亚","珀尔娜","维嘉尔"]
	PortraitLoader.apply_portrait(art,"emp%d"%eid,names[eid-1],"同行员工")
	var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation",8); h.add_child(v)
	var step:=mini(c.run.employee_step,3); var prog:="重逢" if c.run.employee_step>=3 and c.run.employee_ult_id!=0 else "第 %d/3 章" % maxi(1,step)
	var t:=Label.new(); t.text="%s ｜ %s" % [names[eid-1],prog]; t.add_theme_font_size_override("font_size",26); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var story:=Label.new(); story.text=_story(eid,step); story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; story.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(story)
	for opt in _options(eid):
		var b:=Button.new(); b.text=str(opt.text); b.custom_minimum_size=Vector2(620,46); b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var oid:=int(opt.id); b.pressed.connect(func(): c.employee_action(oid)); v.add_child(b)
func _data(eid:int)->Dictionary:
	var arr:Array=c.data.load_table("milestones").get("employee_events",[])
	for e in arr:
		if int(e.employee_id)==eid-1: return e
	return {}
func _story(eid:int,step:int)->String:
	var e:=_data(eid); var steps:Array=e.get("steps",[]); if steps.is_empty(): return ""
	var idx:=clampi(step-1,0,steps.size()-1); return "\n".join(steps[idx].get("lines",[]))
func _options(eid:int)->Array:
	return _data(eid).get("options",[])
