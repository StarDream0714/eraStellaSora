extends PanelContainer

var c: GameController
var status_text: String = ""
var status_color: Color = UITheme.MUTED
var status_label: Label
var pending_action: String = ""
var pending_slot: int = -1

func setup(ctrl: GameController) -> void:
	c = ctrl
	status_text = "请选择存档槽位（当前槽位：%d）" % c.current_slot
	status_color = UITheme.MUTED
	pending_action = ""
	pending_slot = -1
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
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.text = status_text
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.add_theme_color_override("font_color", status_color)
	root.add_child(status_label)

	root.add_child(_build_auto_save_banner())

	if pending_action != "" and pending_slot > 0:
		root.add_child(_build_confirm_panel())

	for i in range(1, 4):
		root.add_child(_build_slot_row(i))

func _build_auto_save_banner() -> PanelContainer:
	var auto_run: RunState = c.save_manager.load_run(0)
	var auto_meta: MetaProfile = c.save_manager.load_meta_slot(0)
	var panel := PanelContainer.new()
	panel.name = "AutoSaveBanner"
	panel.theme_type_variation = "SubPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	var detail := _slot_detail(auto_run, auto_meta) if auto_run != null else "暂无"
	label.text = "自动存档（每层开始自动保存）：%s" % detail
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", UITheme.MUTED)
	panel.add_child(label)
	return panel

func _build_confirm_panel() -> PanelContainer:
	var is_delete := pending_action == "delete"
	var bg: Color = UITheme.RED_SOFT if is_delete else UITheme.GOLD_SOFT
	var fg: Color = UITheme.RED if is_delete else UITheme.GOLD
	var panel := PanelContainer.new()
	panel.name = "ConfirmPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var msg := Label.new()
	var detail := _slot_detail(c.save_manager.load_run(pending_slot), c.save_manager.load_meta_slot(pending_slot))
	if is_delete:
		msg.text = "确认永久删除槽位 %d 的存档？（%s）此操作不可撤销！" % [pending_slot, detail]
	else:
		msg.text = "确认覆盖槽位 %d 的已有存档？（%s）" % [pending_slot, detail]
	msg.add_theme_font_size_override("font_size", 14)
	msg.add_theme_color_override("font_color", fg)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(msg)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	btns.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(btns)
	var ok_btn := Button.new()
	ok_btn.text = "确认删除" if is_delete else "确认覆盖"
	ok_btn.theme_type_variation = "DangerButton" if is_delete else "AccentButton"
	ok_btn.custom_minimum_size = Vector2(128, 36)
	ok_btn.pressed.connect(confirm_pending)
	btns.add_child(ok_btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "取消"
	cancel_btn.theme_type_variation = "SecondaryButton"
	cancel_btn.custom_minimum_size = Vector2(96, 36)
	cancel_btn.pressed.connect(cancel_pending)
	btns.add_child(cancel_btn)
	return panel

func _build_slot_row(slot: int) -> PanelContainer:
	var loaded_run: RunState = c.save_manager.load_run(slot)
	var loaded_meta: MetaProfile = c.save_manager.load_meta_slot(slot)
	var row := PanelContainer.new()
	row.name = "SlotRow%d" % slot
	row.theme_type_variation = "SubPanel"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0, 78)
	row.clip_contents = true
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	h.add_child(info)
	var title := Label.new()
	title.text = "槽位 %d%s" % [slot, "（当前）" if slot == c.current_slot else ""]
	title.add_theme_color_override("font_color", UITheme.GOLD if slot == c.current_slot else UITheme.TEXT)
	title.add_theme_font_size_override("font_size", 17)
	info.add_child(title)
	var detail := Label.new()
	detail.text = _slot_detail(loaded_run, loaded_meta)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_color_override("font_color", UITheme.MUTED)
	info.add_child(detail)

	var slot_idx: int = slot
	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(128, 42)
	save_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if loaded_run != null:
		save_btn.text = "覆盖保存"
		save_btn.theme_type_variation = "PrimaryButton"
		save_btn.pressed.connect(func() -> void: request_overwrite(slot_idx))
	else:
		save_btn.text = "保存至此槽"
		save_btn.theme_type_variation = "SecondaryButton"
		save_btn.pressed.connect(func() -> void: save_to_slot(slot_idx))
	h.add_child(save_btn)

	var del_btn := Button.new()
	del_btn.text = "删除"
	del_btn.theme_type_variation = "DangerButton"
	del_btn.custom_minimum_size = Vector2(96, 42)
	del_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	del_btn.disabled = loaded_run == null
	if loaded_run != null:
		del_btn.pressed.connect(func() -> void: request_delete(slot_idx))
	h.add_child(del_btn)
	return row

func _slot_detail(loaded_run: RunState, loaded_meta: MetaProfile) -> String:
	if loaded_run == null:
		return "空槽位"
	var white: bool = loaded_meta != null and loaded_meta.rift_visited and (loaded_run.phase == "RUN_FAILED" or loaded_run.phase == "RUN_VICTORY")
	if white:
		return "白色房间 ｜ 第 %d 次尝试" % loaded_meta.attempt_count
	return "%dF ｜ 第%d幕 ｜ HP %d/%d ｜ %d 币" % [loaded_run.current_floor, loaded_run.act, loaded_run.hp, loaded_run.max_hp, loaded_run.coins]

func request_overwrite(slot: int) -> void:
	if slot <= 0 or slot > 3:
		return
	pending_action = "overwrite"
	pending_slot = slot
	_build()

func request_delete(slot: int) -> void:
	if slot <= 0 or slot > 3:
		return
	pending_action = "delete"
	pending_slot = slot
	_build()

func cancel_pending() -> void:
	pending_action = ""
	pending_slot = -1
	_build()

func confirm_pending() -> bool:
	var action := pending_action
	var slot := pending_slot
	if action == "" or slot <= 0:
		return false
	if action == "overwrite":
		pending_action = ""
		pending_slot = -1
		return save_to_slot(slot)
	if action == "delete":
		return delete_slot(slot)
	pending_action = ""
	pending_slot = -1
	_build()
	return false

func delete_slot(slot: int) -> bool:
	if c == null or c.save_manager == null:
		return false
	var ok := c.delete_save(slot)
	pending_action = ""
	pending_slot = -1
	if ok:
		status_text = "已删除槽位 %d 的存档。" % slot
		status_color = UITheme.GREEN
	else:
		status_text = "删除失败：槽位 %d 不存在存档或无法删除。" % slot
		status_color = UITheme.RED
	_build()
	return ok

func save_to_slot(slot: int) -> bool:
	if c == null or c.run == null:
		return false
	pending_action = ""
	pending_slot = -1
	var ok := c.save_game(slot)
	if ok:
		status_text = "已保存当前进度至槽位 %d！" % slot
		status_color = UITheme.GREEN
	else:
		status_text = "保存失败：槽位 %d" % slot
		status_color = UITheme.RED
	_build()
	return ok
