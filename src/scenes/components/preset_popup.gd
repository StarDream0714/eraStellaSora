extends PanelContainer

var c: GameController
var warnings: Array[String] = []

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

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
	head.add_child(UIIcons.make_section_header("战术预设（跨存档 5 组）", "cards-outline", UITheme.GOLD, 20))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spacer)
	head.add_child(UIIcons.make_pill("5 组槽位", "cards", UITheme.AZURE_SOFT, UITheme.CYAN))

	var hint := Label.new()
	hint.text = "将当前 8 条战术规则保存为跨存档预设；套用时若缺少核心潜能或额外技能，会自动降级并给出提示。"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

	var presets := c.save_manager.load_presets()
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	v.add_child(rows)
	for i in range(5):
		var idx: int = int(i)
		var preset_name := "空槽位"
		if idx < presets.size():
			var row: Dictionary = presets[idx]
			if not row.is_empty():
				preset_name = str(row.get("preset_name", row.get("name", "预设%d" % (idx + 1))))
		var empty: bool = idx >= presets.size() or (presets[idx] as Dictionary).is_empty()

		var panel := PanelContainer.new()
		panel.theme_type_variation = "SubPanel"
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_child(panel)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		panel.add_child(h)
		h.add_child(UIIcons.make_pill("槽位 %d" % (idx + 1), "cards-outline", UITheme.GOLD_SOFT if not empty else UITheme.SUB, UITheme.GOLD if not empty else UITheme.MUTED))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		h.add_child(info)
		var nl := Label.new()
		nl.text = "%d. %s" % [idx + 1, preset_name]
		nl.add_theme_font_size_override("font_size", 15)
		nl.add_theme_color_override("font_color", UITheme.TEXT if not empty else UITheme.MUTED)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(nl)
		var sub := Label.new()
		sub.text = "空槽位，可保存当前战术" if empty else "已保存战术预设"
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", UITheme.MUTED)
		info.add_child(sub)

		var save := Button.new()
		save.text = "保存当前"
		save.custom_minimum_size = Vector2(108, 36)
		save.theme_type_variation = "SecondaryButton"
		save.pressed.connect(func() -> void: save_slot(idx))
		h.add_child(save)
		var apply := Button.new()
		apply.text = "套用"
		apply.custom_minimum_size = Vector2(80, 36)
		apply.theme_type_variation = "AccentButton"
		apply.disabled = empty
		apply.pressed.connect(func() -> void: apply_slot(idx))
		h.add_child(apply)
		var cl := Button.new()
		cl.text = "清空"
		cl.custom_minimum_size = Vector2(80, 36)
		cl.theme_type_variation = "DangerButton"
		cl.disabled = empty
		cl.pressed.connect(func() -> void: clear_slot(idx))
		h.add_child(cl)

	for w in warnings:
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
		er.text = w
		er.add_theme_color_override("font_color", UITheme.RED)
		er.add_theme_font_size_override("font_size", 13)
		er.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		er.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eh.add_child(er)

	UIMotion.stagger_children(rows, 0.03)

func save_slot(idx: int, preset_name: String = "") -> bool:
	var presets := c.save_manager.load_presets()
	while presets.size() <= idx:
		presets.append({})
	var rules: Array = []
	for r in c.run.gambit_rules:
		rules.append({"enabled": r.enabled, "cond1": r.cond1, "arg1": r.arg1, "cond2": r.cond2, "arg2": r.arg2, "skill_id": r.skill_id, "chip_id": r.chip_id})
	presets[idx] = {"name": preset_name if preset_name != "" else "预设%d" % (idx + 1), "rules": rules}
	c.meta.tactic_presets = presets
	var ok := c.save_manager.save_presets(c.meta)
	_build()
	return ok

func apply_slot(idx: int) -> bool:
	var presets := c.save_manager.load_presets()
	c.meta.tactic_presets = presets
	warnings = c.save_manager.apply_preset(idx, c.run, c.meta)
	if c.gambit_editor != null and is_instance_valid(c.gambit_editor):
		c.gambit_editor._build()
	_build()
	return warnings.is_empty()

func clear_slot(idx: int) -> void:
	var presets := c.save_manager.load_presets()
	if idx < presets.size():
		presets[idx] = {}
	c.meta.tactic_presets = presets
	c.save_manager.save_presets(c.meta)
	_build()
