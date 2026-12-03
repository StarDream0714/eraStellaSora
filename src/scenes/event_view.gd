extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var sc:=ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(sc)
	var center:=CenterContainer.new(); center.custom_minimum_size=Vector2(1280,720); sc.add_child(center)
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(960,0); card.clip_contents=true; center.add_child(card)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); card.add_child(v)
	var e:Dictionary=c.data.load_table("events")[c.tower.current_event_id]
	var t:=Label.new(); t.text=str(e.name); t.add_theme_font_size_override("font_size",28); t.add_theme_color_override("font_color",UITheme.GOLD); t.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(t)
	var sub:=Label.new(); sub.text=str(e.get("desc","")); sub.add_theme_color_override("font_color",UITheme.MUTED); sub.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; v.add_child(sub)
	var opts:Array=e.get("options",[])
	for i in range(opts.size()):
		var cost:=_cost(int(e.id),i+1); var b:=Button.new(); b.text="[%d] %s%s" % [i+1,opts[i],"  〔辉光币不足〕" if cost>0 and c.run.coins<cost else ""]
		b.custom_minimum_size=Vector2(760,48); b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.disabled=cost>0 and c.run.coins<cost
		b.pressed.connect(func(): c.event_action(i+1)); v.add_child(b)
func _cost(eid:int,opt:int)->int:
	return int({0:{1:100},2:{2:250},3:{1:200},5:{1:150},8:{1:260,2:200},11:{1:120}}.get(eid,{}).get(opt,0))
