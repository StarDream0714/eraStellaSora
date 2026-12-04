extends Control

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	StellaBackdrop.attach(self, "title")

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "TitleMargins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 56)
	margins.add_theme_constant_override("margin_right", 56)
	margins.add_theme_constant_override("margin_top", 34)
	margins.add_theme_constant_override("margin_bottom", 34)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TitleRow"
	row.add_theme_constant_override("separation", 30)
	margins.add_child(row)

	# Left luminous brand showcase: official logo + celestial emblem (no character portrait).
	var brand_frame: PanelContainer = PanelContainer.new()
	brand_frame.name = "BrandFrame"
	brand_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brand_frame.clip_contents = true
	brand_frame.add_theme_stylebox_override("panel", _portrait_frame_style())
	row.add_child(brand_frame)

	var brand_center: CenterContainer = CenterContainer.new()
	brand_frame.add_child(brand_center)

	var brand_v: VBoxContainer = VBoxContainer.new()
	brand_v.alignment = BoxContainer.ALIGNMENT_CENTER
	brand_v.add_theme_constant_override("separation", 18)
	brand_center.add_child(brand_v)

	var logo: TextureRect = TextureRect.new()
	logo.texture = UIIcons.load_tex("res://assets/ui/stella_logo.png")
	logo.custom_minimum_size = Vector2(500, 150)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_v.add_child(logo)

	var emblem: Label = Label.new()
	emblem.text = "星 塔 旅 人"
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	emblem.add_theme_font_size_override("font_size", 30)
	emblem.add_theme_color_override("font_color", UITheme.GOLD)
	emblem.add_theme_color_override("font_shadow_color", Color(0.99, 0.84, 0.45, 0.42))
	emblem.add_theme_constant_override("shadow_offset_x", 0)
	emblem.add_theme_constant_override("shadow_offset_y", 2)
	brand_v.add_child(emblem)

	# Right frosted menu card.
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "MenuCard"
	panel.theme_type_variation = "CardPanel"
	panel.custom_minimum_size = Vector2(440, 0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(scroll)

	var v: VBoxContainer = VBoxContainer.new()
	v.name = "MenuContent"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	scroll.add_child(v)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	v.add_child(top_row)
	top_row.add_child(UIIcons.make_pill("星塔旅人 · STELLA SORA", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)

	var bgm_button: Button = Button.new()
	bgm_button.name = "BgmToggle"
	bgm_button.text = _bgm_button_text()
	bgm_button.theme_type_variation = "SecondaryButton"
	bgm_button.custom_minimum_size = Vector2(98, 32)
	bgm_button.add_theme_font_size_override("font_size", 13)
	bgm_button.pressed.connect(_on_bgm_toggle_pressed.bind(bgm_button))
	top_row.add_child(bgm_button)

	var title: Label = Label.new()
	title.name = "GameTitle"
	title.text = "eraStellaSora"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UITheme.CYAN)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.87, 0.48, 0.42))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(title)

	var ver: Label = Label.new()
	ver.text = "v0.9.2"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 15)
	ver.add_theme_color_override("font_color", UITheme.GOLD)
	v.add_child(ver)

	var divider: ColorRect = ColorRect.new()
	divider.color = Color(0.76, 0.86, 0.95, 0.75)
	divider.custom_minimum_size = Vector2(0, 1)
	v.add_child(divider)

	var center: CenterContainer = CenterContainer.new()
	v.add_child(center)

	var buttons: VBoxContainer = VBoxContainer.new()
	buttons.name = "MenuButtons"
	buttons.add_theme_constant_override("separation", 10)
	center.add_child(buttons)

	var start: Button = Button.new()
	start.text = "开始新游戏"
	start.theme_type_variation = "AccentButton"
	start.custom_minimum_size = Vector2(340, 50)
	start.add_theme_font_size_override("font_size", 18)
	start.pressed.connect(_on_start_new_game_pressed)
	buttons.add_child(start)

	var load_button: Button = Button.new()
	load_button.text = "读取存档"
	load_button.theme_type_variation = "SecondaryButton"
	load_button.custom_minimum_size = Vector2(340, 46)
	load_button.pressed.connect(_on_load_pressed.bind(buttons))
	buttons.add_child(load_button)

	var tutorial: Button = Button.new()
	tutorial.text = "游戏教程"
	tutorial.theme_type_variation = "SecondaryButton"
	tutorial.custom_minimum_size = Vector2(340, 46)
	tutorial.pressed.connect(_on_tutorial_pressed)
	buttons.add_child(tutorial)

	var quit: Button = Button.new()
	quit.text = "退出游戏"
	quit.custom_minimum_size = Vector2(340, 46)
	quit.theme_type_variation = "DangerButton"
	quit.pressed.connect(_on_quit_pressed)
	buttons.add_child(quit)

	var bottom_spacer: Control = Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.custom_minimum_size = Vector2(0, 8)
	v.add_child(bottom_spacer)

	UIMotion.enter_page(self)
	UIMotion.stagger_children(buttons, 0.05)

func _portrait_frame_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.34)
	s.border_color = Color(1.0, 0.95, 0.78, 0.95)
	s.set_border_width_all(2)
	s.set_corner_radius_all(24)
	s.shadow_size = 18
	s.shadow_color = Color(0.99, 0.84, 0.45, 0.22)
	s.shadow_offset = Vector2(0, 6)
	s.content_margin_left = 0
	s.content_margin_right = 0
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	return s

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
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	for i in range(1, 4):
		var loaded_run: RunState = c.save_manager.load_run(i)
		var loaded_meta: MetaProfile = c.save_manager.load_meta_slot(i)
		var white: bool = loaded_meta != null and loaded_meta.rift_visited and (loaded_run.phase == "RUN_FAILED" or loaded_run.phase == "RUN_VICTORY") if loaded_run != null else false
		var text: String = "空槽位" if loaded_run == null else ("白色房间｜第 %d 次尝试" % loaded_meta.attempt_count if white else "槽位 %d：%dF ｜ HP %d/%d ｜ %d 币" % [i, loaded_run.current_floor, loaded_run.hp, loaded_run.max_hp, loaded_run.coins])
		var slot: Button = Button.new()
		slot.text = text
		slot.custom_minimum_size = Vector2(340, 38)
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
