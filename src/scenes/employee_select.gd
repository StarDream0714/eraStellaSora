extends Control

const EMPLOYEE_ROLES := ["守护 · 回复", "商谈 · 能量", "强攻 · 血契", "解析 · 指令"]

var c: GameController
var selected: int = 1
var grid: GridContainer = null
var cards: Array[PanelContainer] = []

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	cards.clear()
	var v := UI.page_shell(self, "tower", 36, 18, 8, "EmployeeMargins")
	UI.hbox(v, 10).add_child(UIIcons.make_section_header("选择同行星塔员工", "account-group", UITheme.GOLD, 26))
	UI.lbl(v, "选择一位员工同行；专属潜能将在整局中持续生效，员工绝技于第 3 章解锁。", 14, UITheme.MUTED, false)
	grid = GridContainer.new(); grid.name = "EmployeeGrid"; grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14); grid.add_theme_constant_override("v_separation", 12); v.add_child(grid)
	for i in range(4):
		var card := UI.panel(grid, "CardPanel", true, true, Vector2(0, 208), true); card.name = "EmployeeCard%d" % (i + 1); card.mouse_filter = Control.MOUSE_FILTER_STOP
		var h := UI.hbox(card, 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pf := UI.panel(h, "", false, false, Vector2(162, 204), true); pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pf.add_theme_stylebox_override("panel", UI.box(UITheme.SUB, Color("#D2E3F4"), 10, 4, 4))
		var art := Control.new(); art.size_flags_horizontal = Control.SIZE_EXPAND_FILL; art.size_flags_vertical = Control.SIZE_EXPAND_FILL; art.clip_contents = true; art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pf.add_child(art); PortraitLoader.apply_portrait(art, "emp%d" % (i + 1), EmployeeSystem.emp_name(i + 1), "同行员工")
		var rv := UI.vbox(h, 5, true)
		var nr := UI.hbox(rv, 8)
		UI.lbl(nr, EmployeeSystem.emp_name(i + 1), 22, UITheme.GOLD, false); UI.spacer(nr)
		nr.add_child(UIIcons.make_pill(EMPLOYEE_ROLES[i], "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
		var pot := c.data.potential_by_id(24 + i)
		rv.add_child(_info_row("潜能", str(pot.get("name", "潜能%d" % (24 + i))), UITheme.CYAN, UITheme.AZURE_SOFT))
		var dl := UI.lbl(rv, str(pot.get("desc", "")), 13, UITheme.MUTED); dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rv.add_child(_info_row("绝技", "第 3 章解锁 · %s" % EmployeeSystem.ult_name(i + 1), UITheme.GOLD, UITheme.GOLD_SOFT))
		var idx := i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				selected = idx + 1; _refresh_cards()
		)
		_ignore_mouse(h); cards.append(card)
	var bot := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(bot, "返回标题", func() -> void: c.show_title(), "SecondaryButton", Vector2(170, 44))
	UI.btn(bot, "确认同行，踏入星塔", func() -> void: c.start_new_game(selected), "AccentButton", Vector2(260, 44))
	_refresh_cards(); UIMotion.enter_page(self); UIMotion.stagger_children(grid, 0.055)

func _info_row(tag: String, text: String, fg: Color, bg: Color) -> PanelContainer:
	var p := UI.panel(null, "", true, false, Vector2(0, 34)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box(bg, Color(fg, 0.24), 8, 8, 4))
	var h := UI.hbox(p, 6); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(h, tag, 12, fg, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(h, text, 13, UITheme.TEXT, true, true).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _ignore_mouse(node: Node) -> void:
	for ch in node.get_children():
		if ch is Control: (ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(ch)

func _refresh_cards() -> void:
	for i in range(cards.size()):
		if is_instance_valid(cards[i]): cards[i].theme_type_variation = "CardPanelSelected" if i + 1 == selected else "CardPanel"
