class_name BondRewardOverlay
extends Control

## 羁绊等级奖励结算弹窗：全屏半透明遮罩 + 居中奖励卡。
## 与 BattleView.show_result_overlay() 保持同一套明亮卡牌视觉与 UIMotion 入场节奏。

var ctrl: GameController = null
var _bond_levels: Array[int] = []
var _on_closed: Callable = Callable()


func setup(ctrl_ref: GameController, bond_levels: Array[int], on_closed: Callable = Callable()) -> void:
	ctrl = ctrl_ref
	_bond_levels = bond_levels.duplicate()
	_on_closed = on_closed

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	UISfx.play("victory")


func _build() -> void:
	var shade := ColorRect.new()
	shade.name = "BondRewardShade"
	shade.color = Color(0.09, 0.18, 0.34, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.name = "BondRewardCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.name = "BondRewardCard"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(620, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	UIMotion.pop_modal(card)

	var v := VBoxContainer.new()
	v.name = "BondRewardBody"
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 8)
	v.add_child(title_row)
	title_row.add_child(UIIcons.make_icon("heart", 34, Color("#E85D88")))
	var title := Label.new()
	title.name = "BondRewardTitle"
	title.text = _title_text()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title_row.add_child(title)

	var sub := Label.new()
	sub.name = "BondRewardSubtitle"
	sub.text = "与 %s 的羁绊更加深厚了" % _partner_name()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UITheme.CYAN)
	v.add_child(sub)

	var levels: Array = _milestone_levels()
	for lv in _bond_levels:
		v.add_child(_build_level_card(int(lv), levels))

	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(close_row)
	var close_btn := Button.new()
	close_btn.name = "BondRewardCloseBtn"
	close_btn.text = "收下奖励"
	close_btn.custom_minimum_size = Vector2(240, 46)
	close_btn.theme_type_variation = "AccentButton"
	close_btn.pressed.connect(_on_close_pressed)
	close_row.add_child(close_btn)


func _title_text() -> String:
	if _bond_levels.is_empty():
		return "羁绊升级！"
	var lo: int = _bond_levels[0]
	var hi: int = _bond_levels[0]
	for lv in _bond_levels:
		lo = mini(lo, int(lv))
		hi = maxi(hi, int(lv))
	if lo != hi:
		return "羁绊升级！LV %d → LV %d" % [lo, hi]
	return "羁绊升级！LV %d" % hi


func _milestone_levels() -> Array:
	if ctrl == null or ctrl.data == null:
		return []
	var milestones: Variant = ctrl.data.load_table("milestones")
	if not (milestones is Dictionary):
		return []
	var bond: Variant = (milestones as Dictionary).get("bond", {})
	if not (bond is Dictionary):
		return []
	var levels: Variant = (bond as Dictionary).get("levels", [])
	return levels if levels is Array else []


func _build_level_card(level: int, levels: Array) -> PanelContainer:
	var sub := PanelContainer.new()
	sub.name = "BondLevelCard%d" % level
	sub.theme_type_variation = "SubPanel"
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	sub.add_child(v)

	var cfg: Dictionary = {}
	for entry in levels:
		if entry is Dictionary and int((entry as Dictionary).get("lv", -1)) == level:
			cfg = entry as Dictionary
			break

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var pill := UIIcons.make_pill("LV %d" % level, "heart", UITheme.GOLD_SOFT, UITheme.GOLD)
	pill.name = "BondLevelPill%d" % level
	head.add_child(pill)

	var unlock_label := Label.new()
	unlock_label.name = "BondUnlock%d" % level
	unlock_label.text = _fullwidth(_unlocks_text(cfg))
	unlock_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unlock_label.add_theme_font_size_override("font_size", 15)
	unlock_label.add_theme_color_override("font_color", UITheme.TEXT)
	head.add_child(unlock_label)

	var rewards: Variant = cfg.get("rewards", [])
	if rewards is Array:
		for reward in rewards:
			if reward is Dictionary:
				var row := _build_reward_row(reward as Dictionary)
				if row != null:
					v.add_child(row)
	return sub


func _unlocks_text(cfg: Dictionary) -> String:
	var unlocks: Variant = cfg.get("unlocks", [])
	var parts: Array[String] = []
	if unlocks is Array:
		for u in unlocks:
			var text := _fullwidth(str(u))
			if text != "":
				parts.append(text)
	if parts.is_empty():
		return "羁绊能力进一步提升"
	return "\n".join(parts)


func _build_reward_row(reward: Dictionary) -> Control:
	var rtype := str(reward.get("type", ""))
	match rtype:
		"extra_skill":
			return _build_skill_reward(reward)
		"chip":
			return _build_chip_reward(reward)
		"battle_start_energy":
			return _simple_reward_line("每场开战初始能量 +%d" % int(reward.get("value", 0)), UITheme.CYAN)
		"command_points_base":
			return _simple_reward_line("基础魔王指令点提升至 %d" % int(reward.get("value", 0)), UITheme.GOLD)
	return null


func _build_skill_reward(reward: Dictionary) -> Control:
	var sid := int(reward.get("id", 0))
	var pid := _partner_id()
	var info := _skill_info(sid, pid)
	var skill_name := str(info.get("name", reward.get("name", "")))
	var desc := _fullwidth(str(info.get("desc", "")))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UIIcons.make_skill_badge(sid, 34, pid))

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)

	var line := Label.new()
	line.name = "BondSkillReward%d" % sid
	line.text = "习得额外技能：《%s》" % skill_name
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 14)
	line.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(line)

	if desc != "":
		var d := Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", UITheme.MUTED)
		box.add_child(d)
	return row


func _build_chip_reward(reward: Dictionary) -> Control:
	var cid := int(reward.get("id", 0))
	var info := _chip_info(cid)
	var chip_name := str(info.get("name", reward.get("name", "")))
	var desc := _fullwidth(str(info.get("full_desc", info.get("short_desc", ""))))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := UIIcons.chip_texture(cid)
	if tex != null:
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(34, 34)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = tex
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	else:
		row.add_child(UIIcons.make_icon("star-four-points", 30, Color("#E85D88")))

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)

	var line := Label.new()
	line.name = "BondChipReward%d" % cid
	line.text = "获得专属秘纹：《%s》" % chip_name
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 14)
	line.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(line)

	if desc != "":
		var d := Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", UITheme.MUTED)
		box.add_child(d)
	return row


func _simple_reward_line(text: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UIIcons.make_icon("star-four-points", 18, color))
	var line := Label.new()
	line.text = _fullwidth(text)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_font_size_override("font_size", 14)
	line.add_theme_color_override("font_color", UITheme.TEXT)
	row.add_child(line)
	return row


func _partner_id() -> String:
	if ctrl == null:
		return ""
	return ctrl.current_partner_id()


func _partner_name() -> String:
	if ctrl == null:
		return ""
	return ctrl.current_partner_name()


func _skill_info(sid: int, pid: String) -> Dictionary:
	if ctrl == null or ctrl.data == null:
		return {}
	return ctrl.data.skill_for_partner(pid, sid)


func _chip_info(cid: int) -> Dictionary:
	if ctrl == null or ctrl.data == null:
		return {}
	for entry in ctrl.data.chips():
		if entry is Dictionary and int((entry as Dictionary).get("id", -1)) == cid:
			return entry as Dictionary
	return {}


func _fullwidth(text: String) -> String:
	return text.replace("%", "％")


func _on_close_pressed() -> void:
	UISfx.play("click")
	if _on_closed.is_valid():
		_on_closed.call()
	queue_free()
