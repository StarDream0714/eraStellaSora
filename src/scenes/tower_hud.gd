extends PanelContainer

var c: GameController
var hp_bar: Control
var gambit_btn: Button
var skill_btn: Button
var bgm_btn: Button
var stats_box: HBoxContainer
var stats_text_fallback: Label

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()
	refresh()

func _build() -> void:
	theme_type_variation = "HudPanel"
	add_theme_stylebox_override("panel", _compact_hud_style())

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)

	var floor_pill: PanelContainer = _make_floor_pill()
	row.add_child(floor_pill)

	var next_box: HBoxContainer = HBoxContainer.new()
	next_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_box.add_theme_constant_override("separation", 4)
	row.add_child(next_box)
	next_box.add_child(UIIcons.make_icon("compass", 16, UITheme.MUTED))
	var next: Label = Label.new()
	next.name = "Next"
	next.add_theme_color_override("font_color", UITheme.MUTED)
	next.add_theme_font_size_override("font_size", 13)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.clip_text = true
	next.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	next_box.add_child(next)

	gambit_btn = _nav_button("战术规则", func() -> void: c.show_gambit_editor())
	row.add_child(gambit_btn)
	skill_btn = _nav_button("技能配置", func() -> void: c.show_skill_config())
	row.add_child(skill_btn)
	row.add_child(_nav_button("状态/图鉴", func() -> void: c.show_status()))
	row.add_child(_nav_button("教程", func() -> void: c.show_tutorial()))

	bgm_btn = Button.new()
	bgm_btn.name = "BgmButton"
	bgm_btn.custom_minimum_size = Vector2(82, 30)
	bgm_btn.add_theme_font_size_override("font_size", 13)
	bgm_btn.theme_type_variation = "SecondaryButton"
	bgm_btn.pressed.connect(func() -> void:
		c.toggle_bgm()
		_sync_bgm_btn()
	)
	row.add_child(bgm_btn)

	row.add_child(_nav_button("保存进度", func() -> void: c.show_save_popup()))
	var return_title_btn: Button = _nav_button("返回标题", func() -> void: c.request_return_to_title())
	return_title_btn.name = "ReturnTitleBtn"
	row.add_child(return_title_btn)

	# Row 2: Partner name + iconized stats (no redundant HP text!) + coin icon at 辉光币 + heart icon at 好感 + HP bar
	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)

	stats_box = HBoxContainer.new()
	stats_box.name = "StatsBox"
	stats_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_box.add_theme_constant_override("separation", 12)
	row2.add_child(stats_box)

	# Keep hidden Stats label for backward compatibility with any external queries
	stats_text_fallback = Label.new()
	stats_text_fallback.name = "Stats"
	stats_text_fallback.visible = false
	row2.add_child(stats_text_fallback)

	hp_bar = preload("res://src/scenes/components/stat_bar.tscn").instantiate()
	hp_bar.custom_minimum_size = Vector2(180, 24)
	hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	row2.add_child(hp_bar)

	_sync_bgm_btn()

func _compact_hud_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(1.0, 1.0, 1.0, 0.94)
	s.border_color = Color("#BFD7F0")
	s.set_border_width_all(1)
	s.set_corner_radius_all(12)
	s.shadow_size = 10
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.11)
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _make_floor_pill() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.custom_minimum_size = Vector2(132, 30)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UITheme.AZURE_SOFT
	sb.border_color = Color(0.18, 0.48, 0.94, 0.28)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	p.add_child(h)
	h.add_child(UIIcons.make_icon("star-four-points", 15, UITheme.CYAN))
	var floor_label: Label = Label.new()
	floor_label.name = "Floor"
	floor_label.add_theme_color_override("font_color", UITheme.CYAN)
	floor_label.add_theme_font_size_override("font_size", 14)
	floor_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(floor_label)
	return p

func _make_stat_item(icon_name: String, icon_color: Color, text: String, text_color: Color = UITheme.TEXT) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(UIIcons.make_icon(icon_name, 15, icon_color))
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", text_color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h

func _make_coin_item(coins: int) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tr: TextureRect = UIIcons.make_tex_rect("res://assets/icons/coin.png", Vector2(18, 18))
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tr)
	var l: Label = Label.new()
	l.text = "辉光币 %d" % coins
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UITheme.GOLD)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	return h

func _nav_button(text: String, callback: Callable) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(callback)
	return b

func _sync_bgm_btn() -> void:
	if bgm_btn == null:
		return
	var is_muted: bool = c.bgm != null and c.bgm.muted
	bgm_btn.text = "静音" if is_muted else "♪ 音乐"
	bgm_btn.tooltip_text = "开启背景音乐" if is_muted else "静音背景音乐"

func refresh() -> void:
	if c == null or c.run == null:
		return
	var r: RunState = c.run
	find_child("Floor", true, false).text = "%dF ｜ 第%d幕" % [r.current_floor, r.act]
	find_child("Next", true, false).text = "下一固定层：%s" % c.next_fixed()
	if gambit_btn:
		gambit_btn.disabled = r.phase == "IN_BATTLE"
	if skill_btn:
		skill_btn.disabled = r.phase == "IN_BATTLE"
	if hp_bar:
		hp_bar.setup("HP", r.hp, r.max_hp, "HpBar", true)
	_sync_bgm_btn()

	if stats_box != null:
		for x in stats_box.get_children():
			stats_box.remove_child(x)
			x.queue_free()
		var partner_lbl: HBoxContainer = _make_stat_item("account", UITheme.GOLD, c.current_partner_name(), UITheme.GOLD)
		stats_box.add_child(partner_lbl)
		stats_box.add_child(UIIcons.make_element_pill(c.data.partner_element(c.current_partner_id()), true))
		stats_box.add_child(_make_stat_item("sword-cross", UITheme.RED, "攻 %d" % r.atk))
		stats_box.add_child(_make_stat_item("shield", UITheme.CYAN, "防 %d" % r.def))
		stats_box.add_child(_make_stat_item("flash", UITheme.GOLD, "速 %d" % r.spd))
		stats_box.add_child(_make_stat_item("star-four-points", UITheme.GOLD, "暴击 %d％" % r.crit))
		stats_box.add_child(_make_stat_item("lightning-bolt", UITheme.CYAN, "能量上限 %d" % GambitFormatter.effective_en_max(r)))
		stats_box.add_child(_make_coin_item(r.coins))
		stats_box.add_child(_make_stat_item("heart", Color("#E24C7A"), "好感 %d（LV%d）" % [r.favor, r.bond_lv], Color("#B52B5A")))

	if stats_text_fallback != null:
		stats_text_fallback.text = "%s ｜ 攻%d 防%d 速%d ｜ 暴击%d％ ｜ 能量上限%d ｜ 辉光币%d ｜ 好感%d LV%d" % [c.current_partner_name(), r.atk, r.def, r.spd, r.crit, GambitFormatter.effective_en_max(r), r.coins, r.favor, r.bond_lv]
