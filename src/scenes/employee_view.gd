extends Control
const EMPLOYEE_NAMES: Array[String] = ["贝缇丽","波西亚","珀尔娜","维嘉尔"]
var c: GameController

func setup(ctrl: GameController) -> void:
	c=ctrl; _build()

func _build() -> void:
	for x in get_children(): x.queue_free()
	StellaBackdrop.attach(self, "tower")
	var margins := MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 16)
	margins.add_theme_constant_override("margin_right", 16)
	margins.add_theme_constant_override("margin_top", 12)
	margins.add_theme_constant_override("margin_bottom", 12)
	add_child(margins)
	var center:=CenterContainer.new(); center.size_flags_horizontal=Control.SIZE_EXPAND_FILL; center.size_flags_vertical=Control.SIZE_EXPAND_FILL; margins.add_child(center)
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(1040,0); card.clip_contents=true; center.add_child(card)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",18); card.add_child(h)
	var eid:=c.run.selected_employee_id
	var left:=VBoxContainer.new(); left.add_theme_constant_override("separation",8); h.add_child(left)
	left.add_child(UIIcons.make_section_header("同行员工", "account-heart", UITheme.GOLD, 18))
	left.add_child(_make_portrait_pedestal(eid))
	var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation",8); h.add_child(v)
	var step:=mini(c.run.employee_step,3); var prog:="重逢" if c.run.employee_step>=3 and c.run.employee_ult_id!=0 else "第 %d/3 章" % maxi(1,step)
	var head:=HBoxContainer.new(); head.add_theme_constant_override("separation",8); v.add_child(head)
	var t:=Label.new(); t.text="%s ｜ %s" % [EMPLOYEE_NAMES[eid-1],prog]; t.add_theme_font_size_override("font_size",26); t.add_theme_color_override("font_color",UITheme.GOLD)
	t.autowrap_mode=TextServer.AUTOWRAP_OFF; t.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS; t.clip_text=true
	t.size_flags_horizontal=Control.SIZE_EXPAND_FILL; t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; head.add_child(t)
	head.add_child(UIIcons.make_pill("星塔同行", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	var replay:=Button.new(); replay.text="重看本章演出"; replay.custom_minimum_size=Vector2(0,36); replay.theme_type_variation="SecondaryButton"
	replay.set_meta("sfx_key","open")
	replay.pressed.connect(func(): DialogicStoryBridge.play_employee_timeline(eid, clampi(step,1,3), c._dialogic_ctx()))
	head.add_child(replay)
	v.add_child(UIIcons.make_section_header("同行对话", "book-open-variant", UITheme.CYAN, 18))
	var story_panel:=PanelContainer.new(); story_panel.theme_type_variation="SubPanel"; story_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(story_panel)
	var story:=Label.new(); story.text=_story(eid,step); story.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; story.size_flags_horizontal=Control.SIZE_EXPAND_FILL; story.size_flags_vertical=Control.SIZE_EXPAND_FILL; story.add_theme_font_size_override("font_size",15); story.add_theme_color_override("font_color",UITheme.TEXT); story_panel.add_child(story)
	v.add_child(UIIcons.make_section_header("你的回应", "auto-fix", UITheme.GOLD, 18))
	var opts:=_options(eid)
	for idx in range(opts.size()):
		var opt:Dictionary=opts[idx]
		var b:=Button.new(); b.text=str(opt.text); b.custom_minimum_size=Vector2(0,46); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.theme_type_variation="AccentButton" if idx==0 else "SecondaryButton"
		var oid:=int(opt.id); b.pressed.connect(func(): c.employee_action(oid)); v.add_child(b)
	UIMotion.enter_page(self)

func _make_portrait_pedestal(eid: int) -> PanelContainer:
	var frame:=PanelContainer.new(); frame.theme_type_variation="SubPanel"; frame.custom_minimum_size=Vector2(290,385); frame.clip_contents=true
	var margin:=MarginContainer.new(); margin.add_theme_constant_override("margin_left",4); margin.add_theme_constant_override("margin_right",4); margin.add_theme_constant_override("margin_top",4); margin.add_theme_constant_override("margin_bottom",4); frame.add_child(margin)
	var art:=Control.new(); art.size_flags_horizontal=Control.SIZE_EXPAND_FILL; art.size_flags_vertical=Control.SIZE_EXPAND_FILL; art.clip_contents=true; margin.add_child(art)
	PortraitLoader.apply_portrait(art,"emp%d"%eid,EMPLOYEE_NAMES[eid-1],"同行员工")
	return frame

func _data(eid:int)->Dictionary:
	var arr:Array=c.data.load_table("milestones").get("employee_events",[])
	for e in arr:
		if int(e.employee_id)==eid-1: return e
	return {}
func _story(eid:int,step:int)->String:
	var e:=_data(eid); var steps:Array=e.get("steps",[]); if steps.is_empty(): return ""
	var idx:=clampi(step-1,0,steps.size()-1)
	var title:=str(steps[idx].get("title",""))
	var lines:Array=steps[idx].get("lines",[])
	var guide:=str(lines[0]) if not lines.is_empty() else ""
	if title=="" and guide=="": return ""
	if title=="": return guide
	return "%s\n%s" % [title,guide]
func _options(eid:int)->Array:
	return _data(eid).get("options",[])
