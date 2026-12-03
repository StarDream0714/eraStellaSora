extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",28); m.add_theme_constant_override("margin_right",28)
	m.add_theme_constant_override("margin_top",18); m.add_theme_constant_override("margin_bottom",16); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",14); m.add_child(v)
	var t:=Label.new(); t.text="%dF 路线选择" % c.run.current_floor; t.add_theme_font_size_override("font_size",30); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",16); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(row)
	for r in c.tower.route_options:
		var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL; card.clip_contents=true; row.add_child(card)
		var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",8); card.add_child(cv)
		var badge:=Label.new(); badge.text="[%s]" % _kind(r); badge.add_theme_color_override("font_color",UITheme.CYAN); cv.add_child(badge)
		var title:=Label.new(); title.text=_title(r); title.add_theme_font_size_override("font_size",22); title.add_theme_color_override("font_color",UITheme.GOLD); title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(title)
		var desc:=Label.new(); desc.text=_desc(r); desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; desc.size_flags_vertical=Control.SIZE_EXPAND_FILL; cv.add_child(desc)
		var b:=Button.new(); b.text="选择此路线"; b.custom_minimum_size=Vector2(150,42); b.theme_type_variation="SecondaryButton"
		b.pressed.connect(func(): _choose(r)); cv.add_child(b)
func _kind(r:Dictionary)->String:
	return {"battle":"战斗","shop":"星塔商店","event":"随机事件","employee":"员工事件"}.get(str(r.get("kind","")),"节点")
func _title(r:Dictionary)->String:
	if str(r.kind)=="battle":
		var rank:=int(c.tower._enemy(int(r.enemy_id)).get("rank",1)); return "%s战斗" % ("精英" if rank==2 else ("首领" if rank==3 else "普通"))
	return _kind(r)
func _desc(r:Dictionary)->String:
	match str(r.kind):
		"battle":
			var rank:=int(c.tower._enemy(int(r.enemy_id)).get("rank",1))
			if rank==2: return "强敌来袭，额外掉落常规秘纹并获得更高辉光币。"
			return "获得辉光币与潜能战利品，稳步积累构筑。"
		"shop": return "购买潜能、秘纹、额外技能与精魄，可重置限购。"
		"event": return "12 种随机事件之一，收益与代价并存。"
		"employee": return "推进同行员工剧情，第 3 步解锁终极增益。"
	return ""
func _choose(r:Dictionary)->void:
	if str(r.kind)=="battle": c.tower.choose_route(c.tower.route_options.find(r)); c.tower.current_enemy_id=int(r.enemy_id); c.tower._enter_prep(); c.open_prep()
	else:
		c.tower.choose_route(c.tower.route_options.find(r))
		match str(r.kind):
			"shop": c.show_shop()
			"event": c.show_event()
			"employee": c.show_employee()
			_: c.finish_to_route()
