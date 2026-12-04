extends PanelContainer

var c: GameController
var cond_id: int = 1
var min_v: int = 1
var max_v: int = 99
var error_text: String = ""
var submitted: int = 0
var on_pick: Callable
var input: LineEdit

func setup(ctrl: GameController, cid: int, lo: int, hi: int, cb: Callable = Callable()) -> void:
	c = ctrl
	cond_id = cid
	min_v = lo
	max_v = hi
	on_pick = cb
	_build()

func _title_for(cid: int) -> String:
	match cid:
		1, 2, 47, 30, 50:
			return "自身 HP"
		3, 11, 48, 49:
			return "敌方 HP"
		4, 5, 15, 31, 32, 69, 70:
			return "自身能量"
		6, 7, 33, 34:
			return "自身护盾"
		44, 45:
			return "敌方韧性"
		10, 51, 52:
			return "回合条件"
		13:
			var mech: Dictionary = {}
			if c != null and c.data != null:
				mech = c.data.partner_by_id(c.current_partner_id()).get("mechanic", {}) as Dictionary
			return str(mech.get("stack_name", "闪点"))
		_:
			if cid >= 61 and cid <= 68:
				return "额外技能冷却"
	return GambitFormatter.condition_text(c.data, c.run, cid, 0)

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	add_child(v)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(UIIcons.make_section_header(_title_for(cond_id), "tune", UITheme.GOLD, 20))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spacer)
	head.add_child(UIIcons.make_pill("范围 %d ~ %d" % [min_v, max_v], "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN))

	var hint := Label.new()
	hint.text = "选择一个快捷数值，或在下方输入 %d ~ %d 之间的整数。" % [min_v, max_v]
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

	if cond_id == 69 or cond_id == 70:
		var info_row := HBoxContainer.new()
		info_row.add_theme_constant_override("separation", 6)
		v.add_child(info_row)
		info_row.add_child(UIIcons.make_pill("当前角色能量上限：%d" % GambitFormatter.effective_en_max(c.run), "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD))

	v.add_child(UIIcons.make_section_header("快捷数值", "flash", UITheme.GOLD, 16))
	var quick := HFlowContainer.new()
	quick.add_theme_constant_override("h_separation", 7)
	quick.add_theme_constant_override("v_separation", 7)
	v.add_child(quick)
	var vals: Array[int] = []
	if cond_id == 33 or cond_id == 34:
		vals = [10, 15, 20, 25, 30, 40, 50]
	elif cond_id == 44 or cond_id == 45:
		vals = [10, 20, 25, 30, 40, 50, 60, 75]
	elif cond_id == 51 or cond_id == 52:
		vals = [1, 2, 3, 4, 5, 6]
	elif cond_id == 10:
		vals = [2, 3, 4, 5, 6]
	elif cond_id >= 61 and cond_id <= 68:
		vals = [1, 2, 3, 4, 5]
	elif cond_id == 69 or cond_id == 70:
		for x in [20, 40, 60, 80, 100, 120, 150, 180]:
			if x <= max_v:
				vals.append(x)
	else:
		for x in [10, 20, 30, 40, 50, 60, 70, 80, 90]:
			if x >= min_v and x <= max_v:
				vals.append(x)
	for x in vals:
		var val: int = int(x)
		var b := Button.new()
		b.text = "%d" % val
		b.custom_minimum_size = Vector2(64, 36)
		b.theme_type_variation = "SecondaryButton"
		b.pressed.connect(func() -> void: select_value(val))
		quick.add_child(b)

	var input_panel := PanelContainer.new()
	input_panel.theme_type_variation = "SubPanel"
	v.add_child(input_panel)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 5)
	input_panel.add_child(iv)
	iv.add_child(UIIcons.make_section_header("自定义数值", "format-list-numbered", UITheme.GOLD, 15))
	input = LineEdit.new()
	input.placeholder_text = "请输入 %d ~ %d 的整数" % [min_v, max_v]
	input.custom_minimum_size = Vector2(0, 42)
	input.add_theme_font_size_override("font_size", 18)
	iv.add_child(input)
	var confirm := Button.new()
	confirm.text = "确认"
	confirm.custom_minimum_size = Vector2(150, 42)
	confirm.theme_type_variation = "AccentButton"
	confirm.pressed.connect(func() -> void: submit_text(input.text))
	iv.add_child(confirm)

	if error_text != "":
		var er_panel := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = UITheme.RED_SOFT
		sb.border_color = Color(UITheme.RED.r, UITheme.RED.g, UITheme.RED.b, 0.30)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		er_panel.add_theme_stylebox_override("panel", sb)
		v.add_child(er_panel)
		var eh := HBoxContainer.new()
		eh.add_theme_constant_override("separation", 6)
		er_panel.add_child(eh)
		eh.add_child(UIIcons.make_icon("alert-circle", 16, UITheme.RED))
		var er := Label.new()
		er.text = error_text
		er.add_theme_color_override("font_color", UITheme.RED)
		er.add_theme_font_size_override("font_size", 13)
		er.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		er.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eh.add_child(er)

func submit_text(s: String) -> bool:
	if not s.is_valid_int():
		error_text = "请输入整数"
		_build()
		return false
	var x := int(s)
	if x < min_v or x > max_v:
		error_text = "请输入 %d ~ %d 的整数" % [min_v, max_v]
		_build()
		return false
	return select_value(x)

func select_value(x: int) -> bool:
	if x < min_v or x > max_v:
		error_text = "请输入 %d ~ %d 的整数" % [min_v, max_v]
		_build()
		return false
	submitted = x
	if on_pick.is_valid():
		on_pick.call(x)
	visible = false
	return true
