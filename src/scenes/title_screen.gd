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
	var app_ver: String = str(ProjectSettings.get_setting("application/config/version", "0.9.6")).strip_edges()
	ver.text = app_ver if app_ver.begins_with("v") else "v%s" % app_ver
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

	# Lightweight fan-work notice anchored at the bottom of the menu card.
	var disclaimer_footer: VBoxContainer = VBoxContainer.new()
	disclaimer_footer.name = "DisclaimerFooter"
	disclaimer_footer.add_theme_constant_override("separation", 6)
	v.add_child(disclaimer_footer)

	var footer_divider: ColorRect = ColorRect.new()
	footer_divider.name = "DisclaimerFooterDivider"
	footer_divider.color = Color(0.76, 0.86, 0.95, 0.55)
	footer_divider.custom_minimum_size = Vector2(0, 1)
	disclaimer_footer.add_child(footer_divider)

	var copyright_row: HBoxContainer = HBoxContainer.new()
	copyright_row.name = "DisclaimerFooterRow"
	copyright_row.add_theme_constant_override("separation", 8)
	copyright_row.alignment = BoxContainer.ALIGNMENT_CENTER
	disclaimer_footer.add_child(copyright_row)

	var micro_notice: Label = Label.new()
	micro_notice.name = "CopyrightMicroNotice"
	micro_notice.text = "本作为《星塔旅人》个人非商业同人作品，与 Yostar 无关联。"
	micro_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	micro_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	micro_notice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	micro_notice.add_theme_font_size_override("font_size", 12)
	micro_notice.add_theme_color_override("font_color", UITheme.MUTED)
	copyright_row.add_child(micro_notice)

	var disclaimer_btn: Button = Button.new()
	disclaimer_btn.name = "DisclaimerBtn"
	disclaimer_btn.text = "创作声明"
	disclaimer_btn.theme_type_variation = "SecondaryButton"
	disclaimer_btn.custom_minimum_size = Vector2(96, 32)
	disclaimer_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disclaimer_btn.add_theme_font_size_override("font_size", 12)
	disclaimer_btn.pressed.connect(_open_disclaimer_modal)
	copyright_row.add_child(disclaimer_btn)

	UIMotion.enter_page(self)
	UIMotion.stagger_children(buttons, 0.05)

func _open_disclaimer_modal() -> void:
	if get_node_or_null("DisclaimerOverlay") != null:
		return

	var overlay: Control = Control.new()
	overlay.name = "DisclaimerOverlay"
	overlay.z_index = 30
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var shade: ColorRect = ColorRect.new()
	shade.name = "DisclaimerShade"
	shade.color = Color(0.09, 0.18, 0.34, 0.52)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center: CenterContainer = CenterContainer.new()
	center.name = "DisclaimerCenter"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card: PanelContainer = PanelContainer.new()
	card.name = "DisclaimerCard"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(820, 560)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	UIMotion.pop_modal(card)

	var body: VBoxContainer = VBoxContainer.new()
	body.name = "DisclaimerBody"
	body.add_theme_constant_override("separation", 12)
	card.add_child(body)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.name = "DisclaimerTitleRow"
	title_row.add_theme_constant_override("separation", 10)
	body.add_child(title_row)

	var star: Label = UIIcons.make_icon("star-four-points", 28, UITheme.GOLD)
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(star)

	var title: Label = Label.new()
	title.name = "DisclaimerTitle"
	title.text = "《星塔旅人》同人游戏创作声明"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title_row.add_child(title)

	var top_close: Button = Button.new()
	top_close.name = "DisclaimerCloseTopBtn"
	top_close.text = "关闭"
	top_close.theme_type_variation = "SecondaryButton"
	top_close.custom_minimum_size = Vector2(76, 32)
	top_close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_close.add_theme_font_size_override("font_size", 12)
	top_close.pressed.connect(_close_disclaimer_modal.bind(overlay))
	title_row.add_child(top_close)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "DisclaimerScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.name = "DisclaimerContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	var summary: PanelContainer = PanelContainer.new()
	summary.name = "DisclaimerSummary"
	summary.theme_type_variation = "SubPanel"
	content.add_child(summary)
	var summary_v: VBoxContainer = VBoxContainer.new()
	summary_v.name = "DisclaimerSummaryBody"
	summary_v.add_theme_constant_override("separation", 5)
	summary.add_child(summary_v)
	var summary_title: Label = Label.new()
	summary_title.name = "DisclaimerSummaryTitle"
	summary_title.text = "核心要点"
	summary_title.add_theme_font_size_override("font_size", 15)
	summary_title.add_theme_color_override("font_color", UITheme.GOLD)
	summary_v.add_child(summary_title)
	var summary_points: Array[String] = [
		"作品名：eraStellaSora",
		"性质：严格非商业、完全免费的同人作品",
		"开源仓库：https://github.com/StarDream0714/eraStellaSora",
		"原创代码：MIT License（不覆盖官方素材与第三方素材）",
		"官方素材权利：归 Yostar 及相关权利人所有",
		"权利人联络：2468599729@qq.com",
	]
	for point in summary_points:
		summary_v.add_child(_disclaimer_body_label(point))

	var sections: Array[Dictionary] = [
		{
			"title": "一、非官方性质",
			"body": "《eraStellaSora》是由个人创作者 StarDream0714 独立制作的非商业同人衍生游戏，与《星塔旅人》（Stella Sora）著作权人 Yostar 及其关联方之间不存在隶属、合作、赞助或背书关系。本作不代表官方立场，也不应被误认为官方作品或官方授权产品。",
		},
		{
			"title": "二、原作权利归属",
			"body": "《星塔旅人》及其角色、名称、美术、音乐、文本等内容的著作权及相关权利，均归 Yostar 及关联权利人所有。本作仅基于对原作世界观与角色的喜爱进行非商业同人创作，不对上述权利主张任何所有权。",
		},
		{
			"title": "三、素材使用说明",
			"body": "本作包含源自《星塔旅人》的角色立绘、表情差分、Logo、背景图、秘纹卡面、技能／潜能／道具图标、怪物立绘与 BGM 等官方素材。该等素材仅用于本作的非商业同人展示与游玩，不构成对任何素材的再许可或独立使用授权；禁止从本作中分离、提取、转载或挪作其他用途。",
		},
		{
			"title": "四、非商业与开源分发边界",
			"body": "本作完全免费，不设置付费下载、内购、广告、赞助分成或周边销售。MIT License 仅适用于 StarDream0714 原创的源代码、数据结构配置与原创同人剧情文本，不适用于任何官方素材或第三方素材。任何 Fork 或再分发者不得依据 MIT License 对官方素材主张任何权利或许可。",
		},
		{
			"title": "五、权利人通知与移除机制",
			"body": "如权利人认为本作使用了其享有权利的素材，请通过本声明所列联络方式提供必要的权利证明与具体素材位置。制作方将在核实后尽快移除或替换相关素材，并在必要时停止分发包含该素材的版本。",
		},
		{
			"title": "六、规则遵循",
			"body": "本作遵循 Yostar 发布的《星塔旅人》二次创作规则、TapTap《星塔旅人》社区规则及特定素材配布规则。若上述规则之间存在冲突，本作按更严格的要求执行；如规则更新，制作方将据此调整相关内容。",
		},
		{
			"title": "七、联系方式",
			"body": "权利人通知及一般联络：2468599729@qq.com。也可通过 GitHub 仓库 Issues（https://github.com/StarDream0714/eraStellaSora/issues）与制作方联系。",
		},
	]
	for section in sections:
		var section_head: Label = Label.new()
		section_head.text = str(section["title"])
		section_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		section_head.add_theme_font_size_override("font_size", 15)
		section_head.add_theme_color_override("font_color", UITheme.CYAN)
		content.add_child(section_head)
		content.add_child(_disclaimer_body_label(str(section["body"])))

	var close_row: HBoxContainer = HBoxContainer.new()
	close_row.name = "DisclaimerCloseRow"
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(close_row)

	var close_btn: Button = Button.new()
	close_btn.name = "DisclaimerCloseBtn"
	close_btn.text = "我已知晓"
	close_btn.theme_type_variation = "PrimaryButton"
	close_btn.custom_minimum_size = Vector2(180, 40)
	close_btn.pressed.connect(_close_disclaimer_modal.bind(overlay))
	close_row.add_child(close_btn)


func _disclaimer_body_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", UITheme.TEXT)
	return label


func _close_disclaimer_modal(overlay: Control) -> void:
	UISfx.play("click")
	if is_instance_valid(overlay):
		overlay.queue_free()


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
	var auto_run: RunState = c.save_manager.load_run(0)
	var _auto_meta: MetaProfile = c.save_manager.load_meta_slot(0)
	var auto_btn: Button = Button.new()
	auto_btn.name = "AutoSaveSlotBtn"
	if auto_run != null:
		auto_btn.text = "自动存档：%dF ｜ HP %d/%d ｜ %d 币" % [auto_run.current_floor, auto_run.hp, auto_run.max_hp, auto_run.coins]
		auto_btn.theme_type_variation = "PrimaryButton"
		auto_btn.pressed.connect(_on_slot_pressed.bind(0))
	else:
		auto_btn.text = "自动存档：暂无（每层开始时自动保存）"
		auto_btn.disabled = true
		auto_btn.theme_type_variation = "SecondaryButton"
	auto_btn.custom_minimum_size = Vector2(340, 40)
	auto_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(auto_btn)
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
