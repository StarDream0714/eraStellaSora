extends Control

var c: GameController
var error_text: String = ""

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _pid() -> String:
	return c.current_partner_id() if c != null else "laru"

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _skill_data(sid: int) -> Dictionary:
	for sk in c.data.skills_for_partner(_pid()):
		if int(sk.id) == sid:
			return sk
	return {}

func _build() -> void:
	var bg := get_node_or_null("StellaBackdrop")
	for x in get_children():
		if x == bg:
			continue
		remove_child(x)
		x.queue_free()
	if bg == null:
		StellaBackdrop.attach(self, "tower")

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 28)
	m.add_theme_constant_override("margin_right", 28)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	# ── Bright celestial header ────────────────────────────────
	var head_card := PanelContainer.new()
	head_card.theme_type_variation = "CardPanel"
	v.add_child(head_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 4)
	head_card.add_child(hv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	hv.add_child(head)
	head.add_child(UIIcons.make_section_header("技能配置", "auto-fix", UITheme.GOLD, 26))
	var head_spacer := Control.new()
	head_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spacer)
	var equipped_count := 0
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) > 0:
			equipped_count += 1
	head.add_child(UIIcons.make_pill("额外技能栏 %d / 4" % equipped_count, "auto-fix", UITheme.AZURE_SOFT, UITheme.CYAN))
	head.add_child(UIIcons.make_pill("已习得 %d 项" % _unlocked_count(), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	var back := Button.new()
	back.text = "← 返回"
	back.custom_minimum_size = Vector2(104, 38)
	back.theme_type_variation = "SecondaryButton"
	back.set_meta("sfx_key", "cancel")
	back.pressed.connect(func() -> void: c.continue_floor())
	head.add_child(back)
	var subtitle := Label.new()
	subtitle.text = "将已习得的额外技能装配到 4 个栏位中；同一技能不能重复装配。战斗中会与基础四技能一同进入战术规则选择。"
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", UITheme.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hv.add_child(subtitle)

	if error_text != "":
		v.add_child(_notice_box(error_text, UITheme.RED_SOFT, UITheme.RED))

	v.add_child(UIIcons.make_section_header("装配栏位", "cards-outline", UITheme.GOLD, 18))
	var slots := GridContainer.new()
	slots.columns = 4
	slots.add_theme_constant_override("h_separation", 10)
	v.add_child(slots)
	for i in range(4):
		var slot_idx: int = int(i)
		var sid: int = int(c.run.equipped_extra_skills[slot_idx])
		var card := PanelContainer.new()
		card.theme_type_variation = "CardPanelSelected" if sid > 0 else "SubPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		slots.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		cv.add_child(top)
		top.add_child(UIIcons.make_pill("栏位 %d" % (slot_idx + 1), "cards-outline", UITheme.AZURE_SOFT if sid == 0 else UITheme.GOLD_SOFT, UITheme.CYAN if sid == 0 else UITheme.GOLD))
		var top_spacer := Control.new()
		top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(top_spacer)
		if sid > 0:
			var un := Button.new()
			un.text = "卸下"
			un.custom_minimum_size = Vector2(64, 30)
			un.theme_type_variation = "SecondaryButton"
			un.pressed.connect(func() -> void: unequip(slot_idx))
			top.add_child(un)
		var body := HBoxContainer.new()
		body.add_theme_constant_override("separation", 8)
		cv.add_child(body)
		var sk := _skill_data(sid)
		if sid > 0:
			body.add_child(UIIcons.make_skill_badge(sid, 48, _pid()))
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 2)
			body.add_child(info)
			var nl := Label.new()
			nl.text = str(sk.get("name", GambitFormatter.skill_name(c.data, sid, _pid())))
			nl.add_theme_font_size_override("font_size", 16)
			nl.add_theme_color_override("font_color", UITheme.GOLD)
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(nl)
			info.add_child(UIIcons.make_pill("冷却 %d 回合" % int(sk.get("cd", 0)) if int(sk.get("cd", 0)) > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		else:
			var empty_frame := PanelContainer.new()
			empty_frame.theme_type_variation = "SubPanel"
			empty_frame.custom_minimum_size = Vector2(48, 48)
			empty_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			body.add_child(empty_frame)
			var ec := CenterContainer.new()
			empty_frame.add_child(ec)
			ec.add_child(UIIcons.make_icon("auto-fix", 26, UITheme.DISABLED))
			var empty_info := VBoxContainer.new()
			empty_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_info.add_theme_constant_override("separation", 2)
			body.add_child(empty_info)
			var el := Label.new()
			el.text = "空栏位"
			el.add_theme_font_size_override("font_size", 16)
			el.add_theme_color_override("font_color", UITheme.MUTED)
			empty_info.add_child(el)
			var ed := Label.new()
			ed.text = "从下方技能池选择装配"
			ed.add_theme_font_size_override("font_size", 12)
			ed.add_theme_color_override("font_color", UITheme.DISABLED)
			ed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			empty_info.add_child(ed)

	var pool_head := HBoxContainer.new()
	pool_head.add_theme_constant_override("separation", 8)
	v.add_child(pool_head)
	pool_head.add_child(UIIcons.make_section_header("额外技能池（含未习得）", "star-four-points", UITheme.GOLD, 18))
	var pool_spacer := Control.new()
	pool_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pool_head.add_child(pool_spacer)
	pool_head.add_child(UIIcons.make_pill("已习得技能可装配 · 未习得仅作预览", "information", UITheme.AZURE_SOFT, UITheme.CYAN))

	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var grid: GridContainer = null
	var shown := 0
	for sk in c.data.skills_for_partner(_pid()):
		var id := int(sk.id)
		if id < 13 or not _has_skill_data(id):
			continue
		if grid == null:
			grid = GridContainer.new()
			grid.columns = 3
			grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 8)
			sc.add_child(grid)
		shown += 1
		var card := PanelContainer.new()
		card.theme_type_variation = "SubPanel"
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		grid.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		cv.add_child(top)
		top.add_child(UIIcons.make_skill_badge(id, 48, _pid()))
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		top.add_child(info)
		var nl := Label.new()
		nl.text = str(sk.name)
		nl.add_theme_font_size_override("font_size", 16)
		nl.add_theme_color_override("font_color", UITheme.GOLD)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(nl)
		var cd := int(sk.get("cd", 0))
		info.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		var unlocked := _unlocked(id)
		var equipped := c.run.equipped_extra_skills.has(id)
		info.add_child(UIIcons.make_pill("已装配" if equipped else ("已习得" if unlocked else "未习得"), "check-circle" if equipped else ("lock-open" if unlocked else "lock"), UITheme.GREEN_SOFT if equipped else (UITheme.AZURE_SOFT if unlocked else UITheme.SUB), UITheme.GREEN if equipped else (UITheme.CYAN if unlocked else UITheme.MUTED)))
		var d := Label.new()
		d.text = str(sk.desc).replace("%", "％")
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_font_size_override("font_size", 13)
		d.add_theme_color_override("font_color", UITheme.TEXT)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_child(d)
		var b := Button.new()
		b.text = "已装配" if equipped else ("装配" if unlocked else "未习得")
		b.custom_minimum_size = Vector2(100, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = "SecondaryButton" if (equipped or not unlocked) else "AccentButton"
		b.disabled = equipped or not unlocked
		b.pressed.connect(func() -> void: equip(id))
		cv.add_child(b)
	if shown == 0:
		sc.add_child(_make_empty_pool_card())

	UIMotion.enter_page(self)

func _make_empty_pool_card() -> PanelContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = "SubPanel"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 132)
	card.clip_contents = true
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UIIcons.make_icon("star-four-points", 30, UITheme.DISABLED))
	var l := Label.new()
	l.text = "尚未习得额外技能。可在星塔商店购买技能三选一，或通过星塔奇遇与羁绊解锁获得。"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", UITheme.MUTED)
	v.add_child(l)
	return card

func _unlocked_count() -> int:
	var n := 0
	for sk in c.data.skills_for_partner(_pid()):
		var id := int(sk.id)
		if _unlocked(id):
			n += 1
	return n

func _notice_box(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(fg.r, fg.g, fg.b, 0.30)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	p.add_child(h)
	h.add_child(UIIcons.make_icon("alert-circle", 17, fg))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", fg)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p

func _make_icon_frame(tex: Texture2D, outer_size: int, inner_size: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "SubPanel"
	frame.custom_minimum_size = Vector2(outer_size, outer_size)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.clip_contents = true
	var center := CenterContainer.new()
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(inner_size, inner_size)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

func _has_skill_data(id: int) -> bool:
	for sk in c.data.skills():
		if int((sk as Dictionary).get("id", -1)) == id:
			return true
	return false

func _unlocked(id: int) -> bool:
	if id < 13 or not _has_skill_data(id):
		return false
	return c.run.unlocked_extra_skills.has(id) or c.run.equipped_extra_skills.has(id)

func equip(id: int) -> bool:
	if not _unlocked(id):
		error_text = "技能尚未习得，无法装配"
		_build()
		return false
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) == id:
			error_text = "技能已位于栏位 %d" % (i + 1)
			_build()
			return false
	for i in range(4):
		if int(c.run.equipped_extra_skills[i]) == 0:
			c.run.equipped_extra_skills[i] = id
			_build()
			return true
	error_text = "四个栏位已满"
	_build()
	return false

func unequip(slot: int) -> void:
	c.run.equipped_extra_skills[slot] = 0
	_build()