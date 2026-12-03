extends PanelContainer

var c: GameController
var status_text: String = ""
var status_color: Color = UITheme.MUTED
var status_label: Label

func setup(ctrl: GameController) -> void:
	c = ctrl
	status_text = "请选择存档槽位（当前槽位：%d）" % c.current_slot
	status_color = UITheme.MUTED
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
	root.add_theme_constant_override("separation", 10)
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

	for i in range(1, 4):
		root.add_child(_build_slot_row(i))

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

	var save_btn := Button.new()
	save_btn.text = "覆盖保存" if loaded_run != null else "保存至此槽"
	save_btn.theme_type_variation = "PrimaryButton" if slot == c.current_slot else "SecondaryButton"
	save_btn.custom_minimum_size = Vector2(128, 42)
	save_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slot_idx: int = slot
	save_btn.pressed.connect(func() -> void: save_to_slot(slot_idx))
	h.add_child(save_btn)
	return row

func _slot_detail(loaded_run: RunState, loaded_meta: MetaProfile) -> String:
	if loaded_run == null:
		return "空槽位"
	var white: bool = loaded_meta != null and loaded_meta.rift_visited and (loaded_run.phase == "RUN_FAILED" or loaded_run.phase == "RUN_VICTORY")
	if white:
		return "白色房间 ｜ 第 %d 次尝试" % loaded_meta.attempt_count
	return "%dF ｜ 第%d幕 ｜ HP %d/%d ｜ %d 币" % [loaded_run.current_floor, loaded_run.act, loaded_run.hp, loaded_run.max_hp, loaded_run.coins]

func save_to_slot(slot: int) -> bool:
	if c == null or c.run == null:
		return false
	var ok := c.save_game(slot)
	if ok:
		status_text = "已保存当前进度至槽位 %d！" % slot
		status_color = UITheme.GREEN
	else:
		status_text = "保存失败：槽位 %d" % slot
		status_color = UITheme.RED
	_build()
	return ok
