class_name EmployeeUltOverlay
extends Control

## 员工第 3 章绝技解锁结算弹窗：全屏半透明遮罩 + 居中奖励卡。
## 与 BondRewardOverlay 保持同一套明亮卡牌视觉、UIMotion 入场节奏与 UISfx 胜利音效。

const EMPLOYEE_NAMES: Array[String] = ["贝缇丽", "波西亚", "珀尔娜", "维嘉尔"]
const EMPLOYEE_ULT_NAMES: Array[String] = ["纯白护佑", "后门全开", "深红盛宴", "全知镜域"]

var ctrl: GameController = null
var _emp_id: int = 1
var _unlock_info: Dictionary = {}
var _on_closed: Callable = Callable()


func setup(ctrl_ref: GameController, emp_id: int, unlock_info: Dictionary = {}, on_closed: Callable = Callable()) -> void:
	ctrl = ctrl_ref
	_emp_id = clampi(emp_id, 1, 4)
	_unlock_info = unlock_info.duplicate()
	_on_closed = on_closed

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	UISfx.play("victory")


func _build() -> void:
	var shade := ColorRect.new()
	shade.name = "EmployeeUltShade"
	shade.color = Color(0.09, 0.18, 0.34, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)

	var center := CenterContainer.new()
	center.name = "EmployeeUltCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.name = "EmployeeUltCard"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(680, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	UIMotion.pop_modal(card)

	var v := VBoxContainer.new()
	v.name = "EmployeeUltBody"
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 8)
	v.add_child(title_row)
	title_row.add_child(UIIcons.make_icon("star-four-points", 34, UITheme.GOLD))
	var title := Label.new()
	title.name = "EmployeeUltTitle"
	title.text = "员工绝技解锁！"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title_row.add_child(title)

	var sub := Label.new()
	sub.name = "EmployeeUltSubtitle"
	sub.text = "与 %s 完成了全部 3 章同行剧情" % _emp_name()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UITheme.CYAN)
	v.add_child(sub)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(body)
	body.add_child(_build_portrait_frame())
	body.add_child(_build_effect_panel())

	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(close_row)
	var close_btn := Button.new()
	close_btn.name = "EmployeeUltCloseBtn"
	close_btn.text = "收下绝技"
	close_btn.custom_minimum_size = Vector2(240, 46)
	close_btn.theme_type_variation = "AccentButton"
	close_btn.pressed.connect(_on_close_pressed)
	close_row.add_child(close_btn)


func _build_portrait_frame() -> Control:
	var frame := PanelContainer.new()
	frame.name = "EmployeeUltPortrait"
	frame.custom_minimum_size = Vector2(150, 195)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.SUB
	sb.border_color = Color("#D2E3F4")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", sb)

	var art := Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	PortraitLoader.apply_portrait(art, "emp%d" % _emp_id, _emp_name(), "同行员工")
	return frame


func _build_effect_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "EmployeeUltEffectPanel"
	panel.theme_type_variation = "SubPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(v)

	v.add_child(UIIcons.make_pill("第 3 章绝技", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))

	var name := Label.new()
	name.name = "EmployeeUltName"
	name.text = _ult_name()
	name.add_theme_font_size_override("font_size", 20)
	name.add_theme_color_override("font_color", UITheme.GOLD)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name)

	for line in _effect_lines():
		var l := Label.new()
		l.text = _fullwidth(line)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", UITheme.TEXT)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	return panel


func _effect_lines() -> Array[String]:
	var lines: Array[String] = []
	match _emp_id:
		1:
			lines.append("开战获得 12％ 最大HP 护盾")
			lines.append("战后回复 12％ 最大HP")
		2:
			lines.append("立即获得 260 辉光币")
			var chip_id := int(_unlock_info.get("ult_bonus_chip_id", 0))
			if chip_id > 0:
				lines.append("获得 1 枚随机未满秘纹《%s》" % _chip_name(chip_id))
			else:
				lines.append("获得 1 枚随机未满秘纹")
			lines.append("商店永久 75 折")
		3:
			lines.append("全攻击终伤 +25％")
			lines.append("战后回复 10％ 最大HP")
		4:
			lines.append("敌方攻击 -15％")
			lines.append("每次[响应]使最长冷却技能 CD -1")
	return lines


func _emp_name() -> String:
	return EMPLOYEE_NAMES[_emp_id - 1]


func _ult_name() -> String:
	return EMPLOYEE_ULT_NAMES[_emp_id - 1]


func _chip_name(cid: int) -> String:
	if ctrl == null or ctrl.data == null:
		return "秘纹%d" % cid
	for entry in ctrl.data.chips():
		if entry is Dictionary and int((entry as Dictionary).get("id", -1)) == cid:
			return str((entry as Dictionary).get("name", "秘纹%d" % cid))
	return "秘纹%d" % cid


func _fullwidth(text: String) -> String:
	return text.replace("%", "％")


func _on_close_pressed() -> void:
	UISfx.play("click")
	if _on_closed.is_valid():
		_on_closed.call()
	queue_free()
