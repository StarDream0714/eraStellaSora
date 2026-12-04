extends Control

const EMPLOYEE_NAMES: Array[String] = ["贝缇丽", "波西亚", "珀尔娜", "维嘉尔"]
const EMPLOYEE_ROLES: Array[String] = ["守护 · 回复", "商谈 · 能量", "强攻 · 血契", "解析 · 指令"]
const EMPLOYEE_ULT_NAMES: Array[String] = ["生命共鸣", "后门全开", "猩红绽放", "镜像推演"]

var c: GameController
var selected: int = 1
var grid: GridContainer = null
var cards: Array[PanelContainer] = []

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for x in get_children():
		x.queue_free()
	cards.clear()

	StellaBackdrop.attach(self, "tower")

	var m: MarginContainer = MarginContainer.new()
	m.name = "EmployeeMargins"
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 36)
	m.add_theme_constant_override("margin_right", 36)
	m.add_theme_constant_override("margin_top", 18)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)

	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	v.add_child(head_row)
	head_row.add_child(UIIcons.make_section_header("选择同行星塔员工", "account-group", UITheme.GOLD, 26))
	var head_spacer: Control = Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(head_spacer)
	head_row.add_child(UIIcons.make_pill("4 位星塔同行者", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))

	var subtitle: Label = Label.new()
	subtitle.text = "选择一位员工同行；专属潜能将在整局中持续生效，员工绝技于第 3 章解锁。"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(subtitle)

	grid = GridContainer.new()
	grid.name = "EmployeeGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)

	for i in range(4):
		var card: PanelContainer = PanelContainer.new()
		card.name = "EmployeeCard%d" % (i + 1)
		card.theme_type_variation = "CardPanel"
		card.custom_minimum_size = Vector2(0, 208)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.mouse_filter = Control.MOUSE_FILTER_STOP

		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(h)

		var portrait: PanelContainer = _make_portrait_frame(Vector2(162, 204), "emp%d" % (i + 1), EMPLOYEE_NAMES[i], "同行员工")
		h.add_child(portrait)

		var rv: VBoxContainer = VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 5)
		h.add_child(rv)

		var name_row: HBoxContainer = HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 8)
		rv.add_child(name_row)
		var nl: Label = Label.new()
		nl.text = EMPLOYEE_NAMES[i]
		nl.add_theme_font_size_override("font_size", 22)
		nl.add_theme_color_override("font_color", UITheme.GOLD)
		name_row.add_child(nl)
		var name_spacer: Control = Control.new()
		name_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(name_spacer)
		name_row.add_child(UIIcons.make_pill(EMPLOYEE_ROLES[i], "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))

		var pname: String = _pot_name(24 + i)
		var pdesc: String = _pot(24 + i)
		rv.add_child(_make_info_row("被动", pname, UITheme.CYAN, UITheme.AZURE_SOFT))
		rv.add_child(_make_info_row("绝技", "第 3 章解锁 · %s" % EMPLOYEE_ULT_NAMES[i], UITheme.GOLD, UITheme.GOLD_SOFT))

		var dl: Label = Label.new()
		dl.text = pdesc
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", UITheme.MUTED)
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rv.add_child(dl)

		var idx: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				selected = idx + 1
				_refresh_cards()
		)
		_set_mouse_ignore_recursive(h)
		grid.add_child(card)
		cards.append(card)

	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 12)
	v.add_child(bottom)

	var back: Button = Button.new()
	back.text = "返回标题"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(170, 44)
	back.pressed.connect(func() -> void: c.show_title())
	bottom.add_child(back)

	var confirm: Button = Button.new()
	confirm.text = "确认同行，踏入星塔"
	confirm.theme_type_variation = "AccentButton"
	confirm.custom_minimum_size = Vector2(260, 44)
	confirm.pressed.connect(func() -> void: c.start_new_game(selected))
	bottom.add_child(confirm)

	_refresh_cards()
	UIMotion.enter_page(self)
	UIMotion.stagger_children(grid, 0.055)

func _make_portrait_frame(size: Vector2, char_key: String, display_name: String, subtitle: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = size
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UITheme.SUB
	sb.border_color = Color("#D2E3F4")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var art: Control = Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(art)
	PortraitLoader.apply_portrait(art, char_key, display_name, subtitle)
	return p

func _make_info_row(tag: String, text: String, fg: Color, bg: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(0, 34)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.24)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var tag_label: Label = Label.new()
	tag_label.text = tag
	tag_label.add_theme_font_size_override("font_size", 12)
	tag_label.add_theme_color_override("font_color", fg)
	tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(tag_label)
	var l: Label = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UITheme.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return p

func _set_mouse_ignore_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_mouse_ignore_recursive(child)

func _pot_name(id: int) -> String:
	for p in c.data.potentials():
		if int(p.id) == id:
			return str(p.name)
	return "潜能%d" % id

func _pot(id: int) -> String:
	for p in c.data.potentials():
		if int(p.id) == id:
			return str(p.desc)
	return ""

func _refresh_cards() -> void:
	if grid == null or not is_instance_valid(grid):
		grid = find_child("EmployeeGrid", true, false) as GridContainer
	if grid == null:
		return
	var i: int = 0
	for card in cards:
		if is_instance_valid(card):
			card.theme_type_variation = "CardPanelSelected" if i + 1 == selected else "CardPanel"
			i += 1
