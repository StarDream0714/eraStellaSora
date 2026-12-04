extends Control

var c: GameController

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for x in get_children():
		x.queue_free()

	StellaBackdrop.attach(self, "tower")

	var m: MarginContainer = MarginContainer.new()
	m.name = "RouteMargins"
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)

	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	v.add_child(head_row)

	var title: Label = Label.new()
	title.text = "%dF 路线选择" % c.run.current_floor
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	head_row.add_child(title)

	var head_spacer: Control = Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(head_spacer)
	head_row.add_child(UIIcons.make_pill("选择下一段星塔旅程", "compass", UITheme.AZURE_SOFT, UITheme.CYAN))

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "RouteCards"
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)

	for r in c.tower.route_options:
		row.add_child(_make_route_card(r))

	UIMotion.enter_page(self)
	UIMotion.stagger_children(row, 0.06)

func _make_route_card(r: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(340, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_contents = true

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(scroll)

	var cv: VBoxContainer = VBoxContainer.new()
	cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cv.add_theme_constant_override("separation", 10)
	scroll.add_child(cv)

	match str(r.get("kind", "")):
		"battle":
			_build_battle_card(cv, r)
		"shop":
			_build_facility_card(cv, r, "星塔商店", "store", UITheme.GOLD, UITheme.GOLD_SOFT, "进入商店")
		"event":
			_build_facility_card(cv, r, "随机事件", "auto-fix", UITheme.CYAN, UITheme.AZURE_SOFT, "探索事件")
		"employee":
			_build_facility_card(cv, r, "员工事件", "account-group", UITheme.GREEN, UITheme.GREEN_SOFT, "拜访员工")
		_:
			_build_facility_card(cv, r, _title(r), "compass", UITheme.CYAN, UITheme.AZURE_SOFT, "选择此路线")
	return card

func _build_battle_card(cv: VBoxContainer, r: Dictionary) -> void:
	var e: Dictionary = c.tower._enemy(int(r.get("enemy_id", 0)))
	var rank: int = int(e.get("rank", 1))

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	cv.add_child(top)
	if rank >= 2:
		top.add_child(UIIcons.make_pill("精英强敌", "crown", Color("#FFF0E8"), Color("#C25A12"), Color(0.88, 0.42, 0.18, 0.34)))
	else:
		top.add_child(UIIcons.make_pill("普通战斗", "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	top.add_child(UIIcons.make_icon("skull" if rank >= 2 else "sword-cross", 20, UITheme.GOLD if rank >= 2 else UITheme.CYAN))

	var preview: PanelContainer = PanelContainer.new()
	preview.custom_minimum_size = Vector2(0, 206)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.clip_contents = true
	preview.add_theme_stylebox_override("panel", _preview_style(Color("#EAF5FF"), UITheme.BORDER))
	cv.add_child(preview)
	var art: Control = Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	preview.add_child(art)
	PortraitLoader.apply_monster(art, e)

	var name_label: Label = Label.new()
	name_label.text = str(e.get("name", "星塔怪物"))
	name_label.add_theme_font_size_override("font_size", 23)
	name_label.add_theme_color_override("font_color", UITheme.GOLD)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(name_label)

	var stats_row: HBoxContainer = HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 7)
	cv.add_child(stats_row)
	stats_row.add_child(UIIcons.make_pill("HP %d" % int(e.get("hp", 1)), "heart", UITheme.RED_SOFT, UITheme.RED))
	stats_row.add_child(UIIcons.make_pill("攻 %d" % int(e.get("atk", 0)), "sword-cross", UITheme.GOLD_SOFT, UITheme.GOLD))

	var desc: Label = Label.new()
	desc.text = _desc(r)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", UITheme.MUTED)
	cv.add_child(desc)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size = Vector2(0, 4)
	cv.add_child(spacer)

	var b: Button = Button.new()
	b.text = "前往迎战"
	b.custom_minimum_size = Vector2(0, 46)
	b.theme_type_variation = "PrimaryButton" if rank >= 2 else "AccentButton"
	b.pressed.connect(func() -> void: _choose(r))
	cv.add_child(b)

func _build_facility_card(cv: VBoxContainer, r: Dictionary, title_text: String, icon_name: String, color: Color, soft_color: Color, cta: String) -> void:
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	cv.add_child(top)
	var kind_pill_text: String = "星塔设施" if str(r.get("kind", "")) == "shop" else ("命运分支" if str(r.get("kind", "")) == "event" else "羁绊同行")
	top.add_child(UIIcons.make_pill(kind_pill_text, "star-four-points", soft_color, color))
	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(top_spacer)
	top.add_child(UIIcons.make_icon(icon_name, 20, color))

	var banner: PanelContainer = PanelContainer.new()
	banner.custom_minimum_size = Vector2(0, 206)
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner.add_theme_stylebox_override("panel", _preview_style(soft_color, Color(color.r, color.g, color.b, 0.22)))
	cv.add_child(banner)
	var center: CenterContainer = CenterContainer.new()
	banner.add_child(center)
	center.add_child(UIIcons.make_icon(icon_name, 56, color))

	var title: Label = Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", color)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(title)

	var desc: Label = Label.new()
	desc.text = _desc(r)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", UITheme.MUTED)
	cv.add_child(desc)

	var flavor: Label = Label.new()
	flavor.text = _flavor(r)
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor.add_theme_font_size_override("font_size", 13)
	flavor.add_theme_color_override("font_color", UITheme.TEXT)
	cv.add_child(flavor)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size = Vector2(0, 4)
	cv.add_child(spacer)

	var b: Button = Button.new()
	b.text = cta
	b.custom_minimum_size = Vector2(0, 46)
	b.theme_type_variation = "AccentButton"
	b.pressed.connect(func() -> void: _choose(r))
	cv.add_child(b)

func _preview_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.shadow_size = 10
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.09)
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _flavor(r: Dictionary) -> String:
	match str(r.get("kind", "")):
		"shop":
			return "可选购：潜能 · 秘纹 · 额外技能 · 精魄"
		"event":
			return "12 种随机事件之一，收益与代价并存。"
		"employee":
			return "推进同行剧情，第 3 步解锁员工终极增益。"
	return "星塔的道路在此分岔。"

func _kind(r: Dictionary) -> String:
	return {"battle": "战斗", "shop": "星塔商店", "event": "随机事件", "employee": "员工事件"}.get(str(r.get("kind", "")), "节点")

func _title(r: Dictionary) -> String:
	if str(r.kind) == "battle":
		var rank: int = int(c.tower._enemy(int(r.enemy_id)).get("rank", 1))
		return "%s战斗" % ("精英" if rank == 2 else ("首领" if rank == 3 else "普通"))
	return _kind(r)

func _desc(r: Dictionary) -> String:
	match str(r.kind):
		"battle":
			var rank: int = int(c.tower._enemy(int(r.enemy_id)).get("rank", 1))
			if rank == 2:
				return "强敌来袭，额外掉落常规秘纹并获得更高辉光币。"
			return "获得辉光币与潜能战利品，稳步积累构筑。"
		"shop":
			return "购买潜能、秘纹、额外技能与精魄，可重置限购。"
		"event":
			return "12 种随机事件之一，收益与代价并存。"
		"employee":
			return "推进同行员工剧情，第 3 步解锁终极增益。"
	return ""

func _choose(r: Dictionary) -> void:
	if str(r.kind) == "battle":
		c.tower.choose_route(c.tower.route_options.find(r))
		c.tower.current_enemy_id = int(r.enemy_id)
		c.tower._enter_prep()
		c.open_prep()
	else:
		c.tower.choose_route(c.tower.route_options.find(r))
		match str(r.kind):
			"shop":
				c.show_shop()
			"event":
				c.show_event()
			"employee":
				c.show_employee()
			_:
				c.finish_to_route()
