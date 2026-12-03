extends PanelContainer

var c: GameController
var rule_index: int = 0
var second: bool = false
var error_text: String = ""
var on_pick: Callable
var selected_cat: int = 1

func setup(ctrl: GameController, ri: int, is_second: bool, cb: Callable = Callable()) -> void:
	c = ctrl
	rule_index = ri
	second = is_second
	on_pick = cb
	selected_cat = 1
	error_text = ""
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var left := PanelContainer.new()
	left.theme_type_variation = "SubPanel"
	left.custom_minimum_size = Vector2(230, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	root.add_child(left)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	left.add_child(nav)
	for cat in range(8):
		if second and (cat == 0 or cat == 7):
			continue
		var cat_idx: int = int(cat)
		var b := Button.new()
		b.text = "[%d] %s" % [cat_idx, _cat_name(cat_idx)]
		b.custom_minimum_size = Vector2(0, 42)
		b.theme_type_variation = "PrimaryButton" if cat_idx == selected_cat else "SecondaryButton"
		b.pressed.connect(func() -> void: choose_category(cat_idx))
		nav.add_child(b)

	var right := PanelContainer.new()
	right.theme_type_variation = "SubPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var header := Label.new()
	header.text = "[%d] %s" % [selected_cat, _cat_name(selected_cat)]
	header.add_theme_color_override("font_color", UITheme.GOLD)
	header.add_theme_font_size_override("font_size", 18)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(header)
	if error_text != "":
		var er := Label.new()
		er.text = error_text
		er.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		er.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		er.add_theme_color_override("font_color", UITheme.RED)
		rv.add_child(er)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for id in _conditions_for(selected_cat):
		var cid: int = int(id)
		var b := Button.new()
		b.text = GambitFormatter.condition_picker_text(c.data, c.run, cid)
		b.custom_minimum_size = Vector2(0, 40)
		b.theme_type_variation = "SecondaryButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if selected_cat == 7:
			b.add_theme_color_override("font_color", UITheme.YELLOW)
		elif GambitFormatter.needs_arg(cid):
			b.add_theme_color_override("font_color", UITheme.CYAN)
		b.pressed.connect(func() -> void: _apply(cid, 0))
		list.add_child(b)

func _cat_name(cat: int) -> String:
	return ["无条件", "自身 HP", "敌方 HP 与韧性", "自身能量", "护盾与回合", "双方状态与潜能", "技能冷却", "响应条件"][cat]

func _conditions_for(cat: int) -> Array[int]:
	var ids: Array[int] = []
	match cat:
		1: ids = [1, 47, 30, 50]
		2: ids = [3, 48, 49, 44, 45, 16, 46]
		3: ids = [4, 31, 15, 32, 69, 70]
		4: ids = [6, 7, 33, 34, 9, 51, 52, 10, 35, 36]
		5:
			ids = [14, 37, 39, 53, 54, 55, 56, 57]
			if int(c.run.potentials.get("3", 0)) > 0:
				ids.append(12)
				ids.append(43)
			if int(c.run.potentials.get("9", 0)) > 0:
				ids.append(13)
		6: ids = [40, 58, 41, 59, 42, 60, 61, 62, 63, 64, 65, 66, 67, 68]
		7: ids = [20, 21, 22, 23, 24, 25, 26, 27]
	return ids

func choose_category(cat: int) -> void:
	if cat == 0:
		_apply(0, 0)
		return
	selected_cat = cat
	error_text = ""
	_build()

func _apply(cid: int, arg: int) -> void:
	if second:
		var r: GambitRule = c.run.gambit_rules[rule_index]
		var cf := GambitEvaluator.check_conflict(r.cond1, r.arg1, cid, arg)
		if cf != "":
			error_text = "条件冲突：%s" % cf
			_build()
			return
	if on_pick.is_valid():
		on_pick.call(cid, arg)
	visible = false
