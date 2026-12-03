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

	var bg: ColorRect = ColorRect.new()
	bg.name = "Background"
	bg.color = UITheme.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margins: MarginContainer = MarginContainer.new()
	margins.name = "Margins"
	margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	margins.add_theme_constant_override("margin_left", 28)
	margins.add_theme_constant_override("margin_right", 28)
	margins.add_theme_constant_override("margin_top", 20)
	margins.add_theme_constant_override("margin_bottom", 18)
	add_child(margins)

	var row: HBoxContainer = HBoxContainer.new()
	row.name = "PartnerRow"
	row.add_theme_constant_override("separation", 16)
	margins.add_child(row)

	var sidebar: PanelContainer = PanelContainer.new()
	sidebar.name = "Sidebar"
	sidebar.theme_type_variation = "CardPanel"
	sidebar.custom_minimum_size = Vector2(210, 0)
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(sidebar)

	var sidebar_content: VBoxContainer = VBoxContainer.new()
	sidebar_content.add_theme_constant_override("separation", 10)
	sidebar.add_child(sidebar_content)

	sidebar_content.add_child(_make_label("选择搭档", UITheme.GOLD, 22, false))

	var laru_button: Button = Button.new()
	laru_button.text = "菈露"
	laru_button.theme_type_variation = "PrimaryButton" if selected_partner == "laru" else "SecondaryButton"
	laru_button.custom_minimum_size = Vector2(0, 46)
	laru_button.pressed.connect(_on_partner_laru_pressed)
	sidebar_content.add_child(laru_button)

	var note: Label = _make_label("更多搭档敬请期待", UITheme.MUTED, 16, true)
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_content.add_child(note)

	var back: Button = Button.new()
	back.text = "返回魔王设定"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(0, 42)
	back.pressed.connect(_on_back_to_maou_pressed)
	sidebar_content.add_child(back)

	var details_panel: PanelContainer = PanelContainer.new()
	details_panel.name = "DetailsPanel"
	details_panel.theme_type_variation = "CardPanel"
	details_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_panel.clip_contents = true
	row.add_child(details_panel)

	details_content = VBoxContainer.new()
	details_content.name = "DetailsContent"
	details_content.add_theme_constant_override("separation", 8)
	details_panel.add_child(details_content)

	var art: Control = Control.new()
	art.name = "PartnerPortrait"
	art.custom_minimum_size = Vector2(310, 0)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art.clip_contents = true
	row.add_child(art)
	PortraitLoader.apply_portrait(art, "laru", "菈露", "星塔搭档")

	_populate_details()

func _populate_details() -> void:
	if details_content == null:
		return
	for child in details_content.get_children():
		details_content.remove_child(child)
		child.queue_free()

	var header: VBoxContainer = VBoxContainer.new()
	header.add_theme_constant_override("separation", 2)
	details_content.add_child(header)
	header.add_child(_make_label("菈露", UITheme.GOLD, 28, false))
	header.add_child(_make_label("恩赐意志采购部", UITheme.CYAN, 16, false))

	var intro_text: String = "来自恩赐意志采购部的菈露。平时总是吊儿郎当的样子，找着法子在工作中摸鱼。不过一到关键时刻却绝对不会掉链子。……真的吗？总之，大部分时候还是很可靠的，应该。\n「%s，你说是蛋糕味的薯条好，还是薯条味蛋糕好？」" % c.pending_master_name
	details_content.add_child(_make_label(intro_text, UITheme.TEXT, 14, true))

	details_content.add_child(_make_label("基础属性", UITheme.GOLD, 18, false))

	var player: Dictionary = c.data.player()
	var hp: int = int(player.get("hp", 1))
	var max_hp: int = int(player.get("max_hp", hp))
	var stat_bar_scene: PackedScene = load(STAT_BAR_SCENE_PATH) as PackedScene
	var hp_bar: Control = stat_bar_scene.instantiate() as Control
	hp_bar.name = "HpBar"
	hp_bar.custom_minimum_size = Vector2(0, 28)
	hp_bar.call("setup", "HP", hp, max_hp, "HpBar")
	details_content.add_child(hp_bar)

	var stats_text: String = "攻 %d ｜ 防 %d ｜ 速 %d\n暴击 %d％ ｜ 暴伤 %d％ ｜ 能量上限 %d" % [
		int(player.get("atk", 0)),
		int(player.get("def", 0)),
		int(player.get("spd", 0)),
		int(player.get("crit", 0)),
		int(player.get("critdmg", 0)),
		int(player.get("en_max", 0)),
	]
	details_content.add_child(_make_label(stats_text, UITheme.TEXT, 16, true))

	details_content.add_child(_make_label("技能详情（点击查看具体数值）", UITheme.GOLD, 18, false))

	for sid in SKILL_ORDER:
		var skill: Dictionary = _find_skill(sid)
		if skill.is_empty():
			continue
		var skill_button: Button = Button.new()
		skill_button.text = _skill_summary(skill, sid)
		skill_button.theme_type_variation = "SecondaryButton"
		skill_button.custom_minimum_size = Vector2(0, 40)
		skill_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		skill_button.clip_text = true
		skill_button.pressed.connect(_on_skill_pressed.bind(sid))
		details_content.add_child(skill_button)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	details_content.add_child(actions)

	var confirm: Button = Button.new()
	confirm.text = "确定搭档，选择同行员工"
	confirm.theme_type_variation = "PrimaryButton"
	confirm.custom_minimum_size = Vector2(240, 46)
	confirm.pressed.connect(_on_confirm_partner_pressed)
	actions.add_child(confirm)

	var potentials: Button = Button.new()
	potentials.text = "查看潜能"
	potentials.theme_type_variation = "SecondaryButton"
	potentials.custom_minimum_size = Vector2(140, 46)
	potentials.pressed.connect(_on_view_potentials_pressed)
	actions.add_child(potentials)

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
	body.add_child(_make_label(str(skill.get("desc", "")), UITheme.TEXT, 14, true))

func _on_view_potentials_pressed() -> void:
	var frame: ModalFrame = _open_modal("菈露・核心潜能一览", Vector2(760, 520))
	if frame == null:
		return
	var body: VBoxContainer = frame.body
	var groups: Array[Dictionary] = [
		{"title": "普攻", "ids": [0, 1, 2]},
		{"title": "主技能", "ids": [3, 4, 5]},
		{"title": "辅技能", "ids": [6, 7, 8]},
		{"title": "绝招", "ids": [9, 10, 11]},
	]
	var potential_map: Dictionary = {}
	for raw in c.data.potentials():
		var potential_row: Dictionary = raw as Dictionary
		potential_map[int(potential_row.get("id", -1))] = potential_row

	for group in groups:
		body.add_child(_make_label(str(group.get("title", "")), UITheme.GOLD, 20, false))
		var ids: Array = group.get("ids", []) as Array
		for raw_id in ids:
			var pid: int = int(raw_id)
			var potential: Dictionary = potential_map.get(pid, {}) as Dictionary
			body.add_child(_make_label("#%d %s" % [pid, str(potential.get("name", "潜能 %d" % pid))], UITheme.GOLD, 16, true))
			body.add_child(_make_label(str(potential.get("desc", "")), UITheme.TEXT, 14, true))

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
