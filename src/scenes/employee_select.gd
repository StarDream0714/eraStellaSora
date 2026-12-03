extends Control
var c: GameController
var selected: int = 1
var grid: GridContainer = null
var cards: Array[PanelContainer] = []
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	cards.clear()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",40); m.add_theme_constant_override("margin_right",40)
	m.add_theme_constant_override("margin_top",20); m.add_theme_constant_override("margin_bottom",14); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); m.add_child(v)
	var t:=Label.new(); t.text="选择同行员工"; t.add_theme_font_size_override("font_size",30); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	grid=GridContainer.new(); grid.name="EmployeeGrid"; grid.columns=2; grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL; grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",16); grid.add_theme_constant_override("v_separation",16); v.add_child(grid)
	var names=["贝缇丽","波西亚","珀尔娜","维嘉尔"]
	for i in range(4):
		var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.custom_minimum_size=Vector2(0,190); card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL; card.clip_contents=true; card.mouse_filter=Control.MOUSE_FILTER_STOP
		var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",10); card.add_child(h)
		var art:=Control.new(); art.custom_minimum_size=Vector2(105,145); art.clip_contents=true; h.add_child(art)
		PortraitLoader.apply_portrait(art,"emp%d" % (i+1),names[i],"同行员工")
		var rv:=VBoxContainer.new(); rv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; rv.add_theme_constant_override("separation",4); h.add_child(rv)
		var nl:=Label.new(); nl.text=names[i]; nl.add_theme_font_size_override("font_size",22); nl.add_theme_color_override("font_color",UITheme.GOLD); rv.add_child(nl)
		var pname := _pot_name(24 + i)
		var pl:=Label.new(); pl.text=("专属潜能：%s" % pname) if pname.begins_with("【") else ("专属潜能：【%s】" % pname); pl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; rv.add_child(pl)
		var dl:=Label.new(); dl.text=_pot(24+i); dl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; dl.add_theme_font_size_override("font_size",15); dl.size_flags_vertical=Control.SIZE_EXPAND_FILL; rv.add_child(dl)
		var idx:=i; card.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: selected=idx+1; _refresh_cards()); grid.add_child(card); cards.append(card)
		if i+1==selected: card.theme_type_variation="CardPanelSelected"
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",12); v.add_child(bottom)
	var back:=Button.new(); back.text="返回标题"; back.custom_minimum_size=Vector2(180,44); back.pressed.connect(func(): c.show_title()); bottom.add_child(back)
	var confirm:=Button.new(); confirm.text="确认同行，踏入星塔"; confirm.custom_minimum_size=Vector2(240,44); confirm.theme_type_variation="PrimaryButton"
	confirm.pressed.connect(func(): c.start_new_game(selected)); bottom.add_child(confirm)
	_refresh_cards()
func _pot_name(id:int)->String:
	for p in c.data.potentials():
		if int(p.id)==id: return str(p.name)
	return "潜能%d" % id
func _pot(id:int)->String:
	for p in c.data.potentials():
		if int(p.id)==id: return str(p.desc)
	return ""
func _refresh_cards() -> void:
	if grid == null or not is_instance_valid(grid): grid = find_child("EmployeeGrid", true, false) as GridContainer
	if grid == null: return
	var i:=0
	for card in cards:
		if is_instance_valid(card): card.theme_type_variation="CardPanelSelected" if i+1==selected else "CardPanel"; i+=1
