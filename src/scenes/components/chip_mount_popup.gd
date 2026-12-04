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

func _chip_data(id: int) -> Dictionary:
	for ch in c.data.load_table("chips"):
		if int(ch.id) == id:
			return ch
	return {}

func _rule_text(i: int) -> String:
	var rule: GambitRule = c.run.gambit_rules[i]
	var chip_text := "未装配"
	if rule.chip_id > 0:
		chip_text = "秘纹%d" % rule.chip_id
		for ch in c.data.load_table("chips"):
			if int(ch.id) == rule.chip_id:
				chip_text = "%s ｜ %s" % [str(ch.name), str(ch.short_desc)]
				break
	return "%d. %s ｜ %s" % [i + 1, GambitFormatter.skill_label(c.data, rule.skill_id, c.current_partner_id()), chip_text]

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

	# ── Left: 8-rule batch overview ────────────────────────────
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
	head.add_child(UIIcons.make_section_header("8 条规则秘纹总览", "format-list-bulleted", UITheme.GOLD, 17))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spacer)
	var all_off := Button.new()
	all_off.text = "全部卸下"
	all_off.theme_type_variation = "DangerButton"
	all_off.custom_minimum_size = Vector2(110, 36)
	all_off.pressed.connect(unmount_all)
	head.add_child(all_off)

	var list_scroll := ScrollContainer.new()
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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

	# ── Right: owned chip collection with official thumbnails ──
	var right := PanelContainer.new()
	right.theme_type_variation = "SubPanel"
	right.custom_minimum_size = Vector2(410, 0)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var rhead := Label.new()
	rhead.text = "当前选中：规则 %d" % [rule_index + 1]
	rhead.add_theme_color_override("font_color", UITheme.GOLD)
	rhead.add_theme_font_size_override("font_size", 17)
	rhead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rhead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(rhead)
	var rsub := Label.new()
	rsub.text = "行动技能：%s" % GambitFormatter.skill_label(c.data, c.run.gambit_rules[rule_index].skill_id, c.current_partner_id())
	rsub.add_theme_font_size_override("font_size", 13)
	rsub.add_theme_color_override("font_color", UITheme.MUTED)
	rsub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(rsub)
	if error_text != "":
		var er := Label.new()
		er.text = error_text
		er.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		er.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		er.add_theme_color_override("font_color", UITheme.RED)
		rv.add_child(er)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
		var card := PanelContainer.new()
		card.theme_type_variation = "SubPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		chips_box.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 9)
		card.add_child(h)
		h.add_child(_make_chip_frame(id))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		h.add_child(info)
		var nl := Label.new()
		nl.text = str(ch.name)
		nl.add_theme_font_size_override("font_size", 15)
		nl.add_theme_color_override("font_color", UITheme.GOLD)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(nl)
		info.add_child(UIIcons.make_pill("已装配 %d / 持有 %d" % [used, own], "puzzle", UITheme.GREEN_SOFT if used < own else UITheme.RED_SOFT, UITheme.GREEN if used < own else UITheme.RED))
		var dl := Label.new()
		dl.text = str(ch.full_desc).replace("%", "％")
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", UITheme.MUTED)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(dl)
		var b := Button.new()
		b.text = "已满" if used >= own else "装配"
		b.custom_minimum_size = Vector2(84, 38)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.theme_type_variation = "SecondaryButton" if used >= own else "AccentButton"
		b.disabled = used >= own
		var chip_id: int = id
		b.pressed.connect(func() -> void: mount(chip_id))
		h.add_child(b)
	if owned_count == 0:
		var none_label := Label.new()
		none_label.text = "当前未持有任何秘纹。可在星塔商店购买秘纹三选一。"
		none_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_label.add_theme_color_override("font_color", UITheme.MUTED)
		chips_box.add_child(none_label)

func _make_chip_frame(chip_id: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "SubPanel"
	frame.custom_minimum_size = Vector2(64, 48)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	var center := CenterContainer.new()
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = UIIcons.chip_texture(chip_id)
	tr.custom_minimum_size = Vector2(56, 40)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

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
