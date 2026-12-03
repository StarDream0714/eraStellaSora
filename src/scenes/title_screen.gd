extends Control

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	var bg: ColorRect = ColorRect.new()
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margins: MarginContainer = MarginContainer.new()
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 64)
	margins.add_theme_constant_override("margin_right", 64)
	margins.add_theme_constant_override("margin_top", 40)
	margins.add_theme_constant_override("margin_bottom", 40)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 32)
	margins.add_child(row)

	var art: Control = Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	PortraitLoader.apply_portrait(art, "laru", "菈露", "星塔搭档")
	row.add_child(art)

	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = "CardPanel"
	panel.custom_minimum_size = Vector2(420, 0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(panel)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)

	var title: Label = Label.new()
	title.text = "eraStellaSora"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	v.add_child(title)

	var ver: Label = Label.new()
	ver.text = "v0.9.2"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(ver)

	var bgm_row: HBoxContainer = HBoxContainer.new()
	bgm_row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(bgm_row)

	var bgm_button: Button = Button.new()
	bgm_button.name = "BgmToggle"
	bgm_button.text = _bgm_button_text()
	bgm_button.theme_type_variation = "SecondaryButton"
	bgm_button.custom_minimum_size = Vector2(112, 32)
	bgm_button.pressed.connect(_on_bgm_toggle_pressed.bind(bgm_button))
	bgm_row.add_child(bgm_button)

	var center: CenterContainer = CenterContainer.new()
	v.add_child(center)

	var buttons: VBoxContainer = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	center.add_child(buttons)

	var start: Button = Button.new()
	start.text = "开始新游戏"
	start.theme_type_variation = "PrimaryButton"
	start.custom_minimum_size = Vector2(320, 48)
	start.pressed.connect(_on_start_new_game_pressed)
	buttons.add_child(start)

	var load_button: Button = Button.new()
	load_button.text = "读取存档"
	load_button.custom_minimum_size = Vector2(320, 48)
	load_button.pressed.connect(_on_load_pressed.bind(buttons))
	buttons.add_child(load_button)

	var tutorial: Button = Button.new()
	tutorial.text = "游戏教程"
	tutorial.custom_minimum_size = Vector2(320, 48)
	tutorial.pressed.connect(_on_tutorial_pressed)
	buttons.add_child(tutorial)

	var quit: Button = Button.new()
	quit.text = "退出游戏"
	quit.custom_minimum_size = Vector2(320, 48)
	quit.theme_type_variation = "DangerButton"
	quit.pressed.connect(_on_quit_pressed)
	buttons.add_child(quit)

func _on_start_new_game_pressed() -> void:
	if c != null:
		c.show_maou_setup()

func _on_load_pressed(parent: VBoxContainer) -> void:
	_show_slots(parent)

func _on_tutorial_pressed() -> void:
	if c != null:
		c.show_tutorial()

func _on_quit_pressed() -> void:
	get_tree().quit()

func _bgm_button_text() -> String:
	if c != null and c.bgm != null and is_instance_valid(c.bgm) and c.bgm.muted:
		return "静音"
	return "♪ 音乐"

func _on_bgm_toggle_pressed(button: Button) -> void:
	if c != null:
		c.toggle_bgm()
	button.text = _bgm_button_text()

func _show_slots(parent: VBoxContainer) -> void:
	var old: Node = parent.get_node_or_null("Slots")
	if old != null:
		old.queue_free()
		return
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Slots"
	parent.add_child(box)
	for i in range(1, 4):
		var loaded_run: RunState = c.save_manager.load_run(i)
		var loaded_meta: MetaProfile = c.save_manager.load_meta_slot(i)
		var white: bool = loaded_meta != null and loaded_meta.rift_visited and (loaded_run.phase == "RUN_FAILED" or loaded_run.phase == "RUN_VICTORY") if loaded_run != null else false
		var text: String = "空槽位" if loaded_run == null else ("白色房间｜第 %d 次尝试" % loaded_meta.attempt_count if white else "槽位 %d：%dF ｜ HP %d/%d ｜ %d 币" % [i, loaded_run.current_floor, loaded_run.hp, loaded_run.max_hp, loaded_run.coins])
		var slot: Button = Button.new()
		slot.text = text
		slot.custom_minimum_size = Vector2(320, 38)
		slot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot.pressed.connect(_on_slot_pressed.bind(i))
		box.add_child(slot)
	var close_slots: Button = Button.new()
	close_slots.text = "关闭"
	close_slots.custom_minimum_size = Vector2(120, 36)
	close_slots.pressed.connect(box.queue_free)
	box.add_child(close_slots)

func _on_slot_pressed(slot: int) -> void:
	if c != null:
		c.load_game(slot)
