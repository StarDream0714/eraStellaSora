extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",64); m.add_theme_constant_override("margin_right",64)
	m.add_theme_constant_override("margin_top",40); m.add_theme_constant_override("margin_bottom",40); add_child(m)
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",32); m.add_child(row)
	var art:=Control.new(); art.size_flags_horizontal=Control.SIZE_EXPAND_FILL; art.size_flags_vertical=Control.SIZE_EXPAND_FILL; art.clip_contents=true
	PortraitLoader.apply_portrait(art,"laru","菈露","星塔搭档"); row.add_child(art)
	var panel:=PanelContainer.new(); panel.theme_type_variation="CardPanel"; panel.custom_minimum_size=Vector2(420,0); panel.size_flags_vertical=Control.SIZE_SHRINK_CENTER; row.add_child(panel)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",14); panel.add_child(v)
	var title:=Label.new(); title.text="eraStellaSora"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",42); title.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(title)
	var ver:=Label.new(); ver.text="v0.9.2"; ver.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; ver.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(ver)
	var center:=CenterContainer.new(); v.add_child(center)
	var buttons:=VBoxContainer.new(); buttons.add_theme_constant_override("separation",10); center.add_child(buttons)
	var start:=Button.new(); start.text="开始新游戏"; start.theme_type_variation="PrimaryButton"; start.custom_minimum_size=Vector2(320,48)
	start.pressed.connect(func(): c.show_employee_select()); buttons.add_child(start)
	var loadbtn:=Button.new(); loadbtn.text="读取存档"; loadbtn.custom_minimum_size=Vector2(320,48)
	loadbtn.pressed.connect(func(): _show_slots(buttons)); buttons.add_child(loadbtn)
	var tut:=Button.new(); tut.text="游戏教程"; tut.custom_minimum_size=Vector2(320,48); tut.pressed.connect(func(): c.show_tutorial()); buttons.add_child(tut)
	var quit:=Button.new(); quit.text="退出游戏"; quit.custom_minimum_size=Vector2(320,48); quit.theme_type_variation="DangerButton"; quit.pressed.connect(func(): get_tree().quit()); buttons.add_child(quit)
func _show_slots(parent: VBoxContainer) -> void:
	var old:=parent.get_node_or_null("Slots")
	if old != null: old.queue_free(); return
	var box:=VBoxContainer.new(); box.name="Slots"; parent.add_child(box)
	for i in range(1,4):
		var r:=c.save_manager.load_run(i)
		var sm:=c.save_manager.load_meta_slot(i)
		var white:=sm!=null and sm.rift_visited and (r.phase=="RUN_FAILED" or r.phase=="RUN_VICTORY") if r!=null else false
		var text := "空槽位" if r==null else ("白色房间｜第 %d 次尝试" % sm.attempt_count if white else "槽位 %d：%dF ｜ HP %d/%d ｜ %d 币" % [i,r.current_floor,r.hp,r.max_hp,r.coins])
		var b:=Button.new(); b.text=text; b.custom_minimum_size=Vector2(320,38); b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func(): if c.load_game(i): pass); box.add_child(b)
	var close_slots:=Button.new(); close_slots.text="关闭"; close_slots.custom_minimum_size=Vector2(120,36); close_slots.pressed.connect(func(): box.queue_free()); box.add_child(close_slots)
