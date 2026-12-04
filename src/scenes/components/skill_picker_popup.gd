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

func _pid() -> String:
	return c.current_partner_id() if c != null else "laru"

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
	for sk in c.data.skills_for_partner(_pid()):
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

	var current_sid := 0
	if rule_index >= 0 and rule_index < c.run.gambit_rules.size():
		current_sid = int(c.run.gambit_rules[rule_index].skill_id)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(header)
	header.add_child(UIIcons.make_section_header("为规则 %d 选择行动技能" % [rule_index + 1], "auto-fix", UITheme.GOLD, 18))
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	header.add_child(UIIcons.make_pill("当前：%s" % GambitFormatter.skill_label(c.data, current_sid, _pid()), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))

	var hint := Label.new()
	hint.text = "点击技能即可装配到当前规则；标志（普）（主）（辅）（绝）（额外）代表技能类型。"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	skill_list = VBoxContainer.new()
	skill_list.name = "SkillList"
	skill_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_list.add_theme_constant_override("separation", 8)
	scroll.add_child(skill_list)

	for id in available_skill_ids():
		var sid: int = int(id)
		var sk := _skill_data(sid)
		var cd := int(sk.get("cd", 0))
		var cd_text := "无冷却" if cd <= 0 else "冷却 %d 回合" % cd
		var desc := str(sk.get("desc", "")).replace("%", "％")
		var is_current: bool = sid == current_sid

		var row := PanelContainer.new()
		row.theme_type_variation = "CardPanelSelected" if is_current else "SubPanel"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.clip_contents = true
		skill_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		h.add_child(UIIcons.make_skill_badge(sid, 48, _pid()))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		h.add_child(info)
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		info.add_child(name_row)
		var nl := Label.new()
		nl.text = GambitFormatter.skill_label(c.data, sid, _pid())
		nl.add_theme_font_size_override("font_size", 16)
		nl.add_theme_color_override("font_color", UITheme.GOLD)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_row.add_child(nl)
		name_row.add_child(UIIcons.make_pill(cd_text, "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		if is_current:
			name_row.add_child(UIIcons.make_pill("当前已选", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
		if desc != "":
			var dl := Label.new()
			dl.text = desc
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", UITheme.MUTED)
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(dl)
		var b := Button.new()
		b.name = "SkillButton%d" % sid
		b.text = "已装配" if is_current else "选择"
		b.custom_minimum_size = Vector2(92, 40)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.theme_type_variation = "PrimaryButton" if is_current else "AccentButton"
		var skill_id: int = sid
		b.pressed.connect(func() -> void: pick_skill(skill_id))
		h.add_child(b)

func _make_icon_frame(tex: Texture2D, outer_size: int, inner_size: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "SubPanel"
	frame.custom_minimum_size = Vector2(outer_size, outer_size)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	var center := CenterContainer.new()
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(inner_size, inner_size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

func pick_skill(sid: int) -> void:
	if on_pick.is_valid():
		on_pick.call(sid)
