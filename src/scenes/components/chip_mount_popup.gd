extends PanelContainer

var c: GameController
var rule_index: int = 0
var error_text: String = ""

func setup(ctrl: GameController, ri: int) -> void:
	c = ctrl
	rule_index = ri
	error_text = ""
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _owned(id: int) -> int:
	return int(c.run.chips.get(str(id), c.run.chips.get(id, 0)))

func _used(id: int) -> int:
	var used := 0
	for r in c.run.gambit_rules:
		var rule: GambitRule = r
		if rule.chip_id == id:
			used += 1
	return used

func _rule_text(i: int) -> String:
	var rule: GambitRule = c.run.gambit_rules[i]
	var chip_text := "未装配"
	if rule.chip_id > 0:
		chip_text = "秘纹%d" % rule.chip_id
		for ch in c.data.load_table("chips"):
			if int(ch.id) == rule.chip_id:
				chip_text = "%s ｜ %s" % [str(ch.name), str(ch.short_desc)]
				break
	return "%d. %s ｜ %s" % [i + 1, GambitFormatter.skill_label(c.data, rule.skill_id), chip_text]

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
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	lv.add_child(head)
	var title := Label.new()
	title.text = "8 条规则秘纹总览"
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var all_off := Button.new()
	all_off.text = "全部卸下"
	all_off.theme_type_variation = "DangerButton"
	all_off.custom_minimum_size = Vector2(110, 36)
	all_off.pressed.connect(unmount_all)
	head.add_child(all_off)

	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(list)
	for i in range(8):
		var rule_idx: int = int(i)
		var rule: GambitRule = c.run.gambit_rules[rule_idx]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		list.add_child(row)
		var b := Button.new()
		b.text = _rule_text(rule_idx)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 42)
		b.theme_type_variation = "PrimaryButton" if rule_idx == rule_index else "SecondaryButton"
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.pressed.connect(func() -> void:
			rule_index = rule_idx
			error_text = ""
			_build())
		row.add_child(b)
		var un := Button.new()
		un.text = "卸下"
		un.custom_minimum_size = Vector2(64, 42)
		un.theme_type_variation = "SecondaryButton"
		un.disabled = rule.chip_id == 0
		un.pressed.connect(func() -> void:
			var target: GambitRule = c.run.gambit_rules[rule_idx]
			target.chip_id = 0
			error_text = ""
			_build())
		row.add_child(un)

	var right := PanelContainer.new()
	right.theme_type_variation = "SubPanel"
	right.custom_minimum_size = Vector2(360, 0)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var rhead := Label.new()
	rhead.text = "当前选中：规则 %d（%s）" % [rule_index + 1, GambitFormatter.skill_label(c.data, c.run.gambit_rules[rule_index].skill_id)]
	rhead.add_theme_color_override("font_color", UITheme.GOLD)
	rhead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rhead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(rhead)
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
	var chips_box := VBoxContainer.new()
	chips_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_box.add_theme_constant_override("separation", 6)
	scroll.add_child(chips_box)
	var owned_count := 0
	for ch in c.data.load_table("chips"):
		var id := int(ch.id)
		var own := _owned(id)
		if own <= 0:
			continue
		owned_count += 1
		var used := _used(id)
		var b := Button.new()
		b.text = "%s ｜ 已装配 %d / 持有 %d\n%s" % [str(ch.name), used, own, str(ch.full_desc)]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = used >= own
		b.pressed.connect(func() -> void: mount(id))
		chips_box.add_child(b)
	if owned_count == 0:
		var none_label := Label.new()
		none_label.text = "当前未持有任何秘纹"
		none_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_label.add_theme_color_override("font_color", UITheme.MUTED)
		chips_box.add_child(none_label)

func mount(id: int) -> bool:
	var own := _owned(id)
	var used := _used(id)
	if used >= own:
		error_text = "该秘纹已全部装配"
		_build()
		return false
	c.run.gambit_rules[rule_index].chip_id = id
	error_text = ""
	_build()
	return true

func unmount() -> void:
	c.run.gambit_rules[rule_index].chip_id = 0
	error_text = ""
	_build()

func unmount_all() -> void:
	for r in c.run.gambit_rules:
		var rule: GambitRule = r
		rule.chip_id = 0
	error_text = ""
	_build()
