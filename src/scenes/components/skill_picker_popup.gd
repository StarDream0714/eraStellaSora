extends PanelContainer

var c: GameController
var rule_index: int = 0
var on_pick: Callable
var skill_list: VBoxContainer

func setup(ctrl: GameController, ri: int, cb: Callable = Callable()) -> void:
	c = ctrl
	rule_index = ri
	on_pick = cb
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func available_skill_ids() -> Array[int]:
	var ids: Array[int] = [0, 1, 2, 3]
	if c == null or c.run == null:
		return ids
	for x in c.run.equipped_extra_skills:
		var sid := int(x)
		if sid > 0 and not ids.has(sid):
			ids.append(sid)
	return ids

func _skill_data(sid: int) -> Dictionary:
	for sk in c.data.skills():
		if int(sk.get("id", -1)) == sid:
			return sk
	return {}

func _build() -> void:
	_clear_children(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var header := Label.new()
	header.text = "为规则 %d 选择行动技能" % [rule_index + 1]
	header.add_theme_color_override("font_color", UITheme.GOLD)
	header.add_theme_font_size_override("font_size", 18)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	skill_list = VBoxContainer.new()
	skill_list.name = "SkillList"
	skill_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_list.add_theme_constant_override("separation", 8)
	scroll.add_child(skill_list)

	var current_sid := 0
	if rule_index >= 0 and rule_index < c.run.gambit_rules.size():
		current_sid = int(c.run.gambit_rules[rule_index].skill_id)

	for id in available_skill_ids():
		var sid: int = int(id)
		var sk := _skill_data(sid)
		var cd := int(sk.get("cd", 0))
		var cd_text := "无冷却" if cd <= 0 else "冷却 %d 回合" % cd
		var suffix := "  〔当前已选〕" if sid == current_sid else ""
		var desc := str(sk.get("desc", ""))
		var b := Button.new()
		b.name = "SkillButton%d" % sid
		b.text = "%s ｜ %s%s\n%s" % [GambitFormatter.skill_label(c.data, sid), cd_text, suffix, desc]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "PrimaryButton" if sid == current_sid else "SecondaryButton"
		var skill_id: int = sid
		b.pressed.connect(func() -> void: pick_skill(skill_id))
		skill_list.add_child(b)

func pick_skill(sid: int) -> void:
	if on_pick.is_valid():
		on_pick.call(sid)
