extends Control

const SKILL_ORDER: Array[int] = [3, 1, 2, 0]
const STAT_BAR_SCENE_PATH: String = "res://src/scenes/components/stat_bar.tscn"
const MODAL_FRAME_SCENE_PATH: String = "res://src/scenes/components/modal_frame.tscn"

var c: GameController
var selected_partner: String = "laru"
var details_content: VBoxContainer = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	selected_partner = "laru"
	c.play_bgm("partner_laru")
	_build()

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	details_content = null

	StellaBackdrop.attach(self, "title")

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "Margins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 24)
	margins.add_theme_constant_override("margin_right", 24)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_bottom", 16)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "PartnerRow"
	row.add_theme_constant_override("separation", 20)
	margins.add_child(row)

	# Left radiant pedestal with Laru's full portrait.
	var pedestal_card: PanelContainer = PanelContainer.new()
	pedestal_card.name = "PortraitPedestal"
	pedestal_card.theme_type_variation = "CardPanel"
	pedestal_card.custom_minimum_size = Vector2(356, 0)
	pedestal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pedestal_card.clip_contents = true
	row.add_child(pedestal_card)

	var pedestal_v: VBoxContainer = VBoxContainer.new()
	pedestal_v.add_theme_constant_override("separation", 8)
	pedestal_card.add_child(pedestal_v)

	var pedestal_head: HBoxContainer = HBoxContainer.new()
	pedestal_head.alignment = BoxContainer.ALIGNMENT_CENTER
	pedestal_v.add_child(pedestal_head)
	pedestal_head.add_child(UIIcons.make_pill("STELLA SORA · LARU", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))

	var pedestal: PanelContainer = PanelContainer.new()
	pedestal.name = "RadiantPedestal"
	pedestal.theme_type_variation = "SubPanel"
	pedestal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pedestal.clip_contents = true
	pedestal.add_theme_stylebox_override("panel", _pedestal_style())
	pedestal_v.add_child(pedestal)

	var art: Control = Control.new()
	art.name = "PartnerPortrait"
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	pedestal.add_child(art)
	PortraitLoader.apply_portrait(art, "laru", "菈露", "星塔搭档")

	# Right frosted detail card.
	var details_panel: PanelContainer = PanelContainer.new()
	details_panel.name = "DetailsPanel"
	details_panel.theme_type_variation = "CardPanel"
	details_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_panel.clip_contents = true
	row.add_child(details_panel)

	var details_scroll: ScrollContainer = ScrollContainer.new()
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_panel.add_child(details_scroll)

	details_content = VBoxContainer.new()
	details_content.name = "DetailsContent"
	details_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_content.add_theme_constant_override("separation", 9)
	details_scroll.add_child(details_content)

	_populate_details()
	UIMotion.enter_page(self)

func _pedestal_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.93, 0.97, 1.0, 0.92)
	s.border_color = UITheme.BORDER
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	s.shadow_size = 16
	s.shadow_color = Color(0.18, 0.48, 0.94, 0.15)
	s.shadow_offset = Vector2(0, 5)
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _populate_details() -> void:
	if details_content == null:
		return
	for child in details_content.get_children():
		details_content.remove_child(child)
		child.queue_free()

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	details_content.add_child(header)

	var name_box: VBoxContainer = VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 1)
	header.add_child(name_box)
	name_box.add_child(_make_label("菈露", UITheme.GOLD, 28, false))
	name_box.add_child(_make_label("恩赐意志采购部", UITheme.CYAN, 16, false))

	header.add_child(UIIcons.make_pill("闪点核爆", "flash", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.76, 0.45, 0.03, 0.30), "暴击蓄能流派：围绕【闪点核爆】【引雷点刺】【过载雷暴】叠满闪点与能量，以高倍率绝招一击终结。"))
	header.add_child(UIIcons.make_pill("雷幕爆盾", "shield", UITheme.AZURE_SOFT, UITheme.CYAN, Color(0.18, 0.48, 0.94, 0.30), "护盾攻防流派：围绕【蓄电枪舞】【雷幕护壁】【爆盾雷枪】叠加护盾并引爆护盾造成高额真实伤害。"))
	header.add_child(UIIcons.make_pill("响应循环", "auto-fix", Color("#F0EBFF"), Color("#6C5CE7"), Color(0.42, 0.36, 0.91, 0.30), "减CD连携流派：围绕【连缀枪舞】【超导引流】【余震循环】【瞬雷截击】高频衔接技能与[响应]反击。"))

	var intro_text: String = "来自恩赐意志采购部的菈露。平时总是吊儿郎当的样子，找着法子在工作中摸鱼。不过一到关键时刻却绝对不会掉链子。……真的吗？总之，大部分时候还是很可靠的，应该。\n「%s，你说是蛋糕味的薯条好，还是薯条味蛋糕好？」" % c.pending_master_name
	details_content.add_child(_make_label(intro_text, UITheme.TEXT, 14, true))

	details_content.add_child(UIIcons.make_section_header("基础属性", "shield", UITheme.GOLD, 18))

	var player: Dictionary = c.data.player()
	var hp: int = int(player.get("hp", 1))
	var max_hp: int = int(player.get("max_hp", hp))
	var stat_defs: Array[Dictionary] = [
		{"text": "HP %d/%d" % [hp, max_hp], "icon": "heart", "color": UITheme.GREEN},
		{"text": "攻击 %d" % int(player.get("atk", 0)), "icon": "sword-cross", "color": UITheme.RED},
		{"text": "防御 %d" % int(player.get("def", 0)), "icon": "shield", "color": UITheme.CYAN},
		{"text": "速度 %d" % int(player.get("spd", 0)), "icon": "flash", "color": UITheme.GOLD},
		{"text": "暴击 %d％" % int(player.get("crit", 0)), "icon": "star-four-points", "color": UITheme.GOLD},
		{"text": "暴伤 %d％" % int(player.get("critdmg", 0)), "icon": "auto-fix", "color": UITheme.RED},
		{"text": "能量上限 %d" % int(player.get("en_max", 0)), "icon": "creation", "color": UITheme.CYAN},
	]
	var stats_grid: GridContainer = GridContainer.new()
	stats_grid.columns = 3
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_grid.add_theme_constant_override("h_separation", 8)
	stats_grid.add_theme_constant_override("v_separation", 8)
	details_content.add_child(stats_grid)
	for def in stat_defs:
		stats_grid.add_child(_make_stat_badge(str(def.get("text", "")), str(def.get("icon", "")), Color(def.get("color", UITheme.CYAN))))

	details_content.add_child(UIIcons.make_section_header("技能详情（点击查看具体数值）", "flash", UITheme.GOLD, 18))

	for sid in SKILL_ORDER:
		var skill: Dictionary = _find_skill(sid)
		if skill.is_empty():
			continue
		var skill_row: HBoxContainer = HBoxContainer.new()
		skill_row.add_theme_constant_override("separation", 10)
		details_content.add_child(skill_row)
		skill_row.add_child(UIIcons.make_skill_badge(sid, 48))
		var skill_button: Button = Button.new()
		var type_short: String = _skill_type_short(sid, str(skill.get("kind", "")))
		var tail: String = "消耗全部能量" if sid == 3 else "能量 +%d" % int(skill.get("energy_gain", 0))
		skill_button.text = "%s（%s）　倍率 %s　｜　CD %d　｜　%s" % [
			str(skill.get("name", "技能")),
			type_short,
			_format_multiplier_list(skill.get("hit_multipliers", [])),
			int(skill.get("cd", 0)),
			tail,
		]
		skill_button.theme_type_variation = "SecondaryButton"
		skill_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skill_button.custom_minimum_size = Vector2(0, 48)
		skill_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		skill_button.add_theme_font_size_override("font_size", 15)
		skill_button.pressed.connect(_on_skill_pressed.bind(sid))
		skill_row.add_child(skill_button)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	details_content.add_child(actions)

	var confirm: Button = Button.new()
	confirm.text = "确认搭档，选择星塔员工"
	confirm.theme_type_variation = "AccentButton"
	confirm.custom_minimum_size = Vector2(250, 44)
	confirm.pressed.connect(_on_confirm_partner_pressed)
	actions.add_child(confirm)

	var potentials: Button = Button.new()
	potentials.text = "查看潜能"
	potentials.theme_type_variation = "SecondaryButton"
	potentials.custom_minimum_size = Vector2(124, 44)
	potentials.pressed.connect(_on_view_potentials_pressed)
	actions.add_child(potentials)

	var back: Button = Button.new()
	back.text = "返回魔王设定"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(140, 44)
	back.pressed.connect(_on_back_to_maou_pressed)
	actions.add_child(back)

	var note: Label = _make_label("更多搭档敬请期待", UITheme.MUTED, 13, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details_content.add_child(note)

func _make_stat_badge(text: String, icon_name: String, color: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.theme_type_variation = "SubPanel"
	p.custom_minimum_size = Vector2(0, 38)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = UITheme.SUB
	sb.border_color = UITheme.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	p.add_child(h)
	if icon_name != "":
		h.add_child(UIIcons.make_icon(icon_name, 16, color))
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", UITheme.TEXT)
	h.add_child(l)
	return p

func _on_partner_laru_pressed() -> void:
	selected_partner = "laru"
	if c != null:
		c.play_bgm("partner_laru")
	_populate_details()

func _on_back_to_maou_pressed() -> void:
	if c != null:
		c.show_maou_setup()

func _on_confirm_partner_pressed() -> void:
	if c != null:
		c.show_employee_select()

func _on_skill_pressed(sid: int) -> void:
	var skill: Dictionary = _find_skill(sid)
	if skill.is_empty():
		return
	var type_full: String = _skill_type_full(sid, str(skill.get("kind", "")))
	var frame: ModalFrame = _open_modal("技能详情・%s（%s）" % [str(skill.get("name", "技能")), type_full], Vector2(560, 360))
	if frame == null:
		return
	var body: VBoxContainer = frame.body
	body.add_child(_make_label("类型：%s" % type_full, UITheme.TEXT, 16, true))
	body.add_child(_make_label("倍率：%s" % _format_multiplier_list(skill.get("hit_multipliers", [])), UITheme.GOLD, 16, true))
	var cooldown: int = int(skill.get("cd", 0))
	body.add_child(_make_label("冷却：%d（基础 CD %d）" % [cooldown, cooldown], UITheme.TEXT, 16, true))
	if sid == 3:
		body.add_child(_make_label("释放条件：当前能量达到能量上限", UITheme.CYAN, 16, true))
	else:
		body.add_child(_make_label("能量获取：+%d" % int(skill.get("energy_gain", 0)), UITheme.CYAN, 16, true))
	body.add_child(_make_label("技能效果：", UITheme.GOLD, 16, false))
	body.add_child(_make_label(str(skill.get("desc", "")).replace("%", "％"), UITheme.TEXT, 14, true))

func _on_view_potentials_pressed() -> void:
	var frame: ModalFrame = _open_modal("菈露 · 核心潜能一览", Vector2(860, 560))
	if frame == null:
		return
	var body: VBoxContainer = frame.body
	var groups: Array[Dictionary] = [
		{"title": "普攻分支 · 雷霆枪舞", "icon": "sword-cross", "ids": [0, 1, 2]},
		{"title": "主技能分支 · 震雷刺击", "icon": "flash", "ids": [3, 4, 5]},
		{"title": "辅技能分支 · 天雷地涌", "icon": "lightning-bolt", "ids": [6, 7, 8]},
		{"title": "绝招分支 · 疾雷落枪", "icon": "star-four-points", "ids": [9, 10, 11]},
	]
	var potential_map: Dictionary = {}
	for raw in c.data.potentials():
		var potential_row: Dictionary = raw as Dictionary
		potential_map[int(potential_row.get("id", -1))] = potential_row

	for group in groups:
		var group_head: HBoxContainer = HBoxContainer.new()
		group_head.add_theme_constant_override("separation", 8)
		body.add_child(group_head)
		group_head.add_child(UIIcons.make_section_header(str(group.get("title", "")), str(group.get("icon", "")), UITheme.GOLD, 18))
		var group_spacer: Control = Control.new()
		group_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		group_head.add_child(group_spacer)
		group_head.add_child(UIIcons.make_pill("同分支三选一互斥", "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
		var ids: Array = group.get("ids", []) as Array
		for raw_id in ids:
			var pid: int = int(raw_id)
			var potential: Dictionary = potential_map.get(pid, {}) as Dictionary
			var pot_card: PanelContainer = PanelContainer.new()
			pot_card.theme_type_variation = "SubPanel"
			pot_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			body.add_child(pot_card)
			var pot_row: HBoxContainer = HBoxContainer.new()
			pot_row.add_theme_constant_override("separation", 10)
			pot_card.add_child(pot_row)
			pot_row.add_child(UIIcons.make_potential_badge(true, 42, "core"))
			var pot_info: VBoxContainer = VBoxContainer.new()
			pot_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pot_info.add_theme_constant_override("separation", 3)
			pot_row.add_child(pot_info)
			var pot_title_row: HBoxContainer = HBoxContainer.new()
			pot_title_row.add_theme_constant_override("separation", 8)
			pot_info.add_child(pot_title_row)
			var pot_name: Label = Label.new()
			pot_name.text = str(potential.get("name", ""))
			pot_name.add_theme_font_size_override("font_size", 16)
			pot_name.add_theme_color_override("font_color", UITheme.GOLD)
			pot_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pot_name.clip_text = true
			pot_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			pot_title_row.add_child(pot_name)
			pot_title_row.add_child(UIIcons.make_pill("核心潜能", "star", UITheme.GOLD_SOFT, UITheme.GOLD))
			var pot_desc: Label = Label.new()
			pot_desc.text = str(potential.get("desc", "")).replace("%", "％")
			pot_desc.add_theme_font_size_override("font_size", 14)
			pot_desc.add_theme_color_override("font_color", UITheme.TEXT)
			pot_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pot_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pot_info.add_child(pot_desc)

func _open_modal(title: String, modal_size: Vector2) -> ModalFrame:
	if c == null:
		return null
	if c.active_modal != null and is_instance_valid(c.active_modal):
		c.active_modal.close()
	var frame_scene: PackedScene = load(MODAL_FRAME_SCENE_PATH) as PackedScene
	var frame: ModalFrame = frame_scene.instantiate() as ModalFrame
	c.page_root.add_child(frame)
	frame.setup(c, title, modal_size)
	c.active_modal = frame
	frame.closed.connect(_on_modal_closed.bind(frame))
	return frame

func _on_modal_closed(frame: ModalFrame) -> void:
	if c != null and c.active_modal == frame:
		c.active_modal = null

func _find_skill(id: int) -> Dictionary:
	for raw in c.data.skills():
		var skill: Dictionary = raw as Dictionary
		if int(skill.get("id", -1)) == id:
			return skill
	return {}

func _skill_summary(skill: Dictionary, sid: int) -> String:
	var type_short: String = _skill_type_short(sid, str(skill.get("kind", "")))
	var multiplier: String = _format_multiplier_list(skill.get("hit_multipliers", []))
	var tail: String = "消耗全部能量" if sid == 3 else "能量 +%d" % int(skill.get("energy_gain", 0))
	return "%s（%s）　倍率 %s ｜ CD %d ｜ %s" % [
		str(skill.get("name", "技能")),
		type_short,
		multiplier,
		int(skill.get("cd", 0)),
		tail,
	]

func _skill_type_short(sid: int, kind: String) -> String:
	if sid == 3 or kind == "ultimate":
		return "绝"
	if sid == 1 or kind == "main":
		return "主"
	if sid == 2 or kind == "sub":
		return "辅"
	if sid == 0 or kind == "basic":
		return "普"
	return "技"

func _skill_type_full(sid: int, kind: String) -> String:
	if sid == 3 or kind == "ultimate":
		return "绝招"
	if sid == 1 or kind == "main":
		return "主技能"
	if sid == 2 or kind == "sub":
		return "辅技能"
	if sid == 0 or kind == "basic":
		return "普攻"
	return "技能"

func _format_multiplier_list(raw: Variant) -> String:
	var list: Array = []
	if raw is Array:
		list = raw as Array
	if list.is_empty():
		return "—"
	var values: Array[int] = []
	for item in list:
		values.append(int(item))
	if values.size() > 1:
		var all_same: bool = true
		for value in values:
			if value != values[0]:
				all_same = false
				break
		if all_same:
			return "%d％×%d" % [values[0], values.size()]
	var parts: Array[String] = []
	for value in values:
		parts.append("%d％" % value)
	return "+".join(parts)

func _make_label(text: String, color: Color, font_size: int, wrap: bool) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
