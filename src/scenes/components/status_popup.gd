extends Control

const CompendiumViewScript := preload("res://src/scenes/components/compendium_view.gd")

var c: GameController
var tab: int = 0
var frame: ModalFrame

var build_detail_card: PanelContainer = null
var build_detail_box: VBoxContainer = null
var build_left_scroll: ScrollContainer = null
var build_row_buttons: Dictionary = {}
var build_detail_kind: String = "skill"
var build_detail_id: int = 0

func setup(ctrl: GameController) -> void:
	c = ctrl
	frame = load("res://src/scenes/components/modal_frame.tscn").instantiate() as ModalFrame
	add_child(frame)
	frame.setup(c, "状态 / 图鉴", Vector2(1120, 630), false)
	frame.closed.connect(func() -> void: queue_free())
	_build()
	UIMotion.pop_modal(frame.card)
	UISfx.play("open")

func _pid() -> String:
	return c.current_partner_id() if c != null else "laru"

func _emp_ult_name(id: int) -> String:
	var names := ["纯白护佑", "后门全开", "深红盛宴", "全知镜域"]
	if id >= 1 and id <= 4:
		return names[id - 1]
	return "绝技"

func _emp_ult_tip(id: int) -> String:
	match id:
		1: return "纯白护佑：开战获得 12％ 最大HP 护盾；战后回复 12％ 最大HP。"
		2: return "后门全开：立即获得 260 辉光币 + 1 枚随机未满秘纹；商店永久 75 折。"
		3: return "深红盛宴：全攻击终伤 +25％；战后回复 10％ 最大HP。"
		4: return "全知镜域：敌方攻击 -15％；每次[响应]使最长冷却技能 CD -1。"
	return ""

func _pot_name(id: int) -> String:
	for p in c.data.potentials_for_partner(_pid()):
		var row: Dictionary = p
		if int(row.id) == id:
			return str(row.name)
	return "潜能%d" % id

func _chip_name(id: int) -> String:
	for ch in c.data.load_table("chips"):
		var row: Dictionary = ch
		if int(row.id) == id:
			return str(row.name)
	return "秘纹%d" % id

func _skill_name(id: int) -> String:
	for sk in c.data.skills_for_partner(_pid()):
		var row: Dictionary = sk
		if int(row.id) == id:
			return str(row.name)
	return "技能%d" % id

func _is_core_pot(id: int) -> bool:
	for p in c.data.potentials_for_partner(_pid()):
		var row: Dictionary = p
		if int(row.id) == id:
			return str(row.get("category", "")) == "core"
	return false

func _fmt_potentials(pots: Dictionary) -> String:
	var ids: Array[int] = []
	for k in pots.keys():
		if int(pots[k]) > 0:
			ids.append(int(k))
	ids.sort()
	if ids.is_empty():
		return "无"
	var parts: Array[String] = []
	for pid in ids:
		var lv := int(pots.get(str(pid), pots.get(pid, 0)))
		parts.append("%s LV %d" % [_pot_name(pid), lv])
	return "、".join(parts)

func _fmt_chips(chips: Dictionary) -> String:
	var ids: Array[int] = []
	for k in chips.keys():
		if int(chips[k]) > 0:
			ids.append(int(k))
	ids.sort()
	if ids.is_empty():
		return "无"
	var parts: Array[String] = []
	for cid in ids:
		var count := int(chips.get(str(cid), chips.get(cid, 0)))
		parts.append("%s×%d" % [_chip_name(cid), count])
	return "、".join(parts)

func _fmt_extra_skills(skills_arr: Array[int]) -> String:
	var parts: Array[String] = []
	for i in range(4):
		var sid := 0
		if i < skills_arr.size():
			sid = int(skills_arr[i])
		parts.append("%d.%s" % [i + 1, "空位" if sid == 0 else _skill_name(sid)])
	return " ｜ ".join(parts)

func _make_label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", color)
	return l

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _make_tex_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr

func _build() -> void:
	_clear_children(frame.body)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	frame.body.add_child(h)
	var tab_names: Array[String] = ["当前构筑", "敌人图鉴", "潜能图鉴", "技能图鉴", "秘纹图鉴"]
	for i in range(5):
		var tab_idx: int = int(i)
		var b := Button.new()
		b.text = tab_names[i]
		b.custom_minimum_size = Vector2(138, 36)
		b.theme_type_variation = "PrimaryButton" if tab_idx == tab else "SecondaryButton"
		b.pressed.connect(func() -> void:
			tab = tab_idx
			_build())
		h.add_child(b)
	var tabs_spacer := Control.new()
	tabs_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tabs_spacer)
	h.add_child(UIIcons.make_pill("当前搭档 · %s" % c.current_partner_name(), "account", UITheme.GOLD_SOFT, UITheme.GOLD))
	if tab == 1:
		_build_bestiary_tab()
	elif tab == 2:
		_build_compendium_tab("potentials")
	elif tab == 3:
		_build_compendium_tab("skills")
	elif tab == 4:
		_build_compendium_tab("chips")
	else:
		_build_build_tab()

func _build_bestiary_tab() -> void:
	var holder := PanelContainer.new()
	holder.theme_type_variation = "SubPanel"
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.clip_contents = true
	frame.body.add_child(holder)
	var bv: Node = load("res://src/scenes/components/bestiary_view.tscn").instantiate()
	if bv == null:
		return
	var bv_control := bv as Control
	if bv_control != null:
		bv_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bv_control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.add_child(bv)
	bv.call("setup", c)

func _build_compendium_tab(catalog_mode: String) -> void:
	var holder := PanelContainer.new()
	holder.theme_type_variation = "SubPanel"
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.clip_contents = true
	frame.body.add_child(holder)
	var cv: Node = CompendiumViewScript.new()
	if cv != null:
		cv.name = "CompendiumView"
	if cv == null:
		return
	var cv_control := cv as Control
	if cv_control != null:
		cv_control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv_control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.add_child(cv)
	cv.call("setup", c, catalog_mode)

func _pot_category(pid: int) -> String:
	var data := c.data.potential_for_partner(_pid(), pid)
	return str(data.get("category", "general"))

func _pot_full_category(pid: int) -> String:
	match _pot_category(pid):
		"core":
			return "核心潜能"
		"employee":
			return "员工专属"
	return "通用潜能"

func _pot_category_short(pid: int) -> String:
	match _pot_category(pid):
		"core":
			return "核心"
		"employee":
			return "员工"
	return "通用"

func _branch_label(group: int) -> String:
	match group:
		0:
			return "普攻分支"
		1:
			return "主技分支"
		2:
			return "辅技分支"
		3:
			return "绝招分支"
	return ""

func _skill_kind_text(kind: String) -> String:
	match kind:
		"basic":
			return "基础普攻"
		"main":
			return "主技能"
		"sub":
			return "辅助技能"
		"ultimate":
			return "绝招"
		"extra":
			return "额外技能"
	return "技能"

func _pot_tooltip(pid: int, lv: int) -> String:
	var data := c.data.potential_for_partner(_pid(), pid)
	var text_value := "%s\n分类：%s ｜ 本局 LV %d / 上限 LV %d\n%s" % [
		_pot_name(pid),
		_pot_full_category(pid),
		lv,
		int(data.get("max_lv", data.get("max_level", 1))),
		str(data.get("desc", "")).replace("%", "％"),
	]
	return text_value

func _skill_tooltip(sid: int) -> String:
	var data := c.data.skill_for_partner(_pid(), sid)
	var text_value := "%s\n%s ｜ 冷却 %d 回合\n%s" % [
		GambitFormatter.skill_label(c.data, sid, _pid()),
		_skill_kind_text(str(data.get("kind", ""))),
		int(data.get("cd", 0)),
		str(data.get("desc", "")).replace("%", "％"),
	]
	return text_value

func _chip_tooltip(cid: int, count: int) -> String:
	var data := c.data.chip_by_id(cid)
	return "%s\n规则简称：%s ｜ 本局持有 ×%d\n%s" % [
		_chip_name(cid),
		str(data.get("short_desc", "")).replace("%", "％"),
		count,
		str(data.get("full_desc", "")).replace("%", "％"),
	]

func _build_build_tab() -> void:
	var r: RunState = c.run
	build_row_buttons.clear()
	build_left_scroll = null
	build_detail_card = null
	build_detail_box = null

	var split := HBoxContainer.new()
	split.name = "BuildSplit"
	split.add_theme_constant_override("separation", 12)
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.body.add_child(split)

	# ── Left column: full scrollable build list ────────────────
	build_left_scroll = ScrollContainer.new()
	build_left_scroll.name = "BuildLeftScroll"
	build_left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_left_scroll.size_flags_stretch_ratio = 1.45
	split.add_child(build_left_scroll)
	var pv := VBoxContainer.new()
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_theme_constant_override("separation", 8)
	build_left_scroll.add_child(pv)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	pv.add_child(title_row)
	title_row.add_child(UIIcons.make_section_header("当前构筑", "cards-outline", UITheme.GOLD, 20))
	var title_spacer := Control.new()
	title_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title_spacer)
	title_row.add_child(UIIcons.make_pill("第 %d 层" % r.current_floor, "castle", UITheme.AZURE_SOFT, UITheme.CYAN))
	title_row.add_child(UIIcons.make_pill("辉光币 %d" % r.coins, "circle", UITheme.GOLD_SOFT, UITheme.GOLD))

	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 6)
	stats.add_theme_constant_override("v_separation", 6)
	pv.add_child(stats)
	stats.add_child(UIIcons.make_pill("HP %d / %d" % [r.hp, r.max_hp], "heart", UITheme.GREEN_SOFT, UITheme.GREEN))
	stats.add_child(UIIcons.make_pill("攻 %d ｜ 防 %d ｜ 速 %d" % [r.atk, r.def, r.spd], "sword", UITheme.RED_SOFT, UITheme.RED))
	stats.add_child(UIIcons.make_pill("暴击 %d％ ｜ 暴伤 %d％" % [r.crit, r.critdmg], "star-four-points", UITheme.GOLD_SOFT, UITheme.YELLOW))
	stats.add_child(UIIcons.make_pill("能量上限 %d" % r.en_max, "lightning-bolt", UITheme.AZURE_SOFT, UITheme.CYAN))
	stats.add_child(UIIcons.make_pill("好感 %d LV%d" % [r.favor, r.bond_lv], "heart", UITheme.RED_SOFT, UITheme.RED))
	var _carrying := WhiteRoomSystem.is_carrying_memory_gift(r, c.meta)
	var _mem_icon: String = "lock"
	var _mem_bg: Color = UITheme.SUB
	var _mem_fg: Color = UITheme.MUTED
	var _mem_text: String = "记忆馈赠：未携带"
	var _mem_tip: String = "尚未进入白色房间，未携带【记忆馈赠】；零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。"
	if c.meta != null and c.meta.rift_visited:
		if _carrying:
			_mem_icon = "lock-open"
			_mem_bg = UITheme.GREEN_SOFT
			_mem_fg = UITheme.GREEN
			_mem_text = "记忆馈赠：携带"
			_mem_tip = "记忆馈赠已携带：对抗已解析敌人每条规则终伤 +5％、受伤 -5％（不设上限），出发获赠辉光币；可触发「既视感的彼端」，通关不会进入结局 3。"
		else:
			_mem_icon = "lock"
			_mem_bg = UITheme.RED_SOFT
			_mem_fg = UITheme.RED
			_mem_text = "记忆馈赠：已封存"
			_mem_tip = "记忆馈赠已封存：本局不生效规则加减伤与出发赠币；不触发「既视感的彼端」；零战败重试满好感通关 20F 可触发结局 3「未曾坠落的星轨」。"
	stats.add_child(UIIcons.make_pill(_mem_text, _mem_icon, _mem_bg, _mem_fg, Color(_mem_fg.r, _mem_fg.g, _mem_fg.b, 0.25), _mem_tip))
	if r.employee_ult_id > 0:
		stats.add_child(UIIcons.make_pill("绝技：%s" % _emp_ult_name(r.employee_ult_id), "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD, Color(0.90, 0.72, 0.20, 0.35), _emp_ult_tip(r.employee_ult_id)))

	# ── Partner element overview (six-element break resonance + command synergy) ──
	var player_elem := c.data.partner_element(_pid())
	var elem_spec := ElementSystem.spec(player_elem)
	var elem_tip := ElementSystem.build_element_tooltip(player_elem)
	var elem_panel := PanelContainer.new()
	elem_panel.theme_type_variation = "SubPanel"
	pv.add_child(elem_panel)
	var elem_row := HBoxContainer.new()
	elem_row.add_theme_constant_override("separation", 8)
	elem_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elem_panel.add_child(elem_row)
	elem_row.add_child(UIIcons.make_element_pill(player_elem, false))
	var elem_desc := Label.new()
	elem_desc.text = "破韧效果 · %s ｜ 魔王指令协同 · %s" % [str(elem_spec["break_short"]), str(elem_spec["cmd_short"])]
	elem_desc.tooltip_text = elem_tip
	elem_desc.mouse_filter = Control.MOUSE_FILTER_STOP
	elem_desc.add_theme_font_size_override("font_size", 13)
	elem_desc.add_theme_color_override("font_color", UITheme.TEXT)
	elem_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elem_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	elem_desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	elem_row.add_child(elem_desc)

	# ── Potentials ─────────────────────────────────────────────
	pv.add_child(UIIcons.make_section_header("潜能", "star-four-points", UITheme.GOLD, 18))
	var pot_panel := PanelContainer.new()
	pot_panel.theme_type_variation = "SubPanel"
	pv.add_child(pot_panel)
	var pot_box := VBoxContainer.new()
	pot_box.add_theme_constant_override("separation", 4)
	pot_panel.add_child(pot_box)
	var pot_ids: Array[int] = []
	for k in r.potentials.keys():
		if int(r.potentials[k]) > 0:
			pot_ids.append(int(k))
	pot_ids.sort()
	if pot_ids.is_empty():
		pot_box.add_child(_make_label("暂未获得潜能。", UITheme.MUTED))
	for pid in pot_ids:
		pot_box.add_child(_make_build_potential_row(pid, int(r.potentials.get(str(pid), r.potentials.get(pid, 0)))))

	# ── Default skills (always all 4) ──────────────────────────
	pv.add_child(UIIcons.make_section_header("默认技能（4 项）", "flash", UITheme.GOLD, 18))
	var default_panel := PanelContainer.new()
	default_panel.theme_type_variation = "SubPanel"
	pv.add_child(default_panel)
	var default_box := VBoxContainer.new()
	default_box.add_theme_constant_override("separation", 4)
	default_panel.add_child(default_box)
	for sid in range(4):
		default_box.add_child(_make_build_default_skill_row(sid))

	# ── Extra skills ───────────────────────────────────────────
	pv.add_child(UIIcons.make_section_header("额外技能", "auto-fix", UITheme.GOLD, 18))
	var skill_panel := PanelContainer.new()
	skill_panel.theme_type_variation = "SubPanel"
	pv.add_child(skill_panel)
	var skill_box := VBoxContainer.new()
	skill_box.add_theme_constant_override("separation", 4)
	skill_panel.add_child(skill_box)
	for i in range(4):
		var sid := 0
		if i < r.equipped_extra_skills.size():
			sid = int(r.equipped_extra_skills[i])
		skill_box.add_child(_make_build_extra_slot_row(i, sid))
	var unequipped: Array[int] = []
	for x in r.unlocked_extra_skills:
		var sid2 := int(x)
		if sid2 > 0 and not r.equipped_extra_skills.has(sid2) and not unequipped.has(sid2):
			unequipped.append(sid2)
	if not unequipped.is_empty():
		var sub_head := Label.new()
		sub_head.text = "已习得未装配"
		sub_head.add_theme_font_size_override("font_size", 13)
		sub_head.add_theme_color_override("font_color", UITheme.MUTED)
		skill_box.add_child(sub_head)
		for sid3 in unequipped:
			skill_box.add_child(_make_build_learned_skill_row(sid3))

	# ── Chips ──────────────────────────────────────────────────
	pv.add_child(UIIcons.make_section_header("秘纹", "puzzle", UITheme.GOLD, 18))
	var chip_panel := PanelContainer.new()
	chip_panel.theme_type_variation = "SubPanel"
	pv.add_child(chip_panel)
	var chip_box := VBoxContainer.new()
	chip_box.add_theme_constant_override("separation", 4)
	chip_panel.add_child(chip_box)
	var chip_ids: Array[int] = []
	for k in r.chips.keys():
		if int(r.chips[k]) > 0:
			chip_ids.append(int(k))
	chip_ids.sort()
	if chip_ids.is_empty():
		chip_box.add_child(_make_label("暂未持有秘纹。", UITheme.MUTED))
	for cid in chip_ids:
		chip_box.add_child(_make_build_chip_row(cid, int(r.chips.get(str(cid), r.chips.get(cid, 0)))))

	# ── Right column: persistent inspector ─────────────────────
	build_detail_card = PanelContainer.new()
	build_detail_card.name = "BuildDetailCard"
	build_detail_card.theme_type_variation = "CardPanel"
	build_detail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_detail_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_detail_card.size_flags_stretch_ratio = 0.95
	build_detail_card.clip_contents = true
	split.add_child(build_detail_card)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_detail_card.add_child(detail_scroll)
	build_detail_box = VBoxContainer.new()
	build_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_detail_box.add_theme_constant_override("separation", 6)
	detail_scroll.add_child(build_detail_box)

	# Auto-select the first owned potential when present, otherwise skill 0.
	if not pot_ids.is_empty():
		build_detail_kind = "potential"
		build_detail_id = pot_ids[0]
	else:
		build_detail_kind = "skill"
		build_detail_id = 0
	_apply_build_row_selection()
	_show_build_detail(build_detail_kind, build_detail_id)

func _build_row_pad(button: Button) -> HBoxContainer:
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	button.add_child(pad)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	pad.add_child(h)
	return h

func _make_row_label(text_value: String, color: Color = UITheme.TEXT) -> Label:
	var l := Label.new()
	l.text = text_value
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", color)
	return l

func _base_row_button() -> Button:
	var b := Button.new()
	b.text = ""
	b.custom_minimum_size = Vector2(0, 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.theme_type_variation = "SecondaryButton"
	return b

func _make_build_potential_row(pid: int, lv: int) -> Button:
	var b := _base_row_button()
	var cat := _pot_category(pid)
	b.tooltip_text = _pot_tooltip(pid, lv)
	var h := _build_row_pad(b)
	h.add_child(UIIcons.make_potential_badge(cat == "core", 34, cat, _pid(), pid))
	h.add_child(_make_row_label(_pot_name(pid)))
	h.add_child(UIIcons.make_pill("LV %d" % lv, "star", UITheme.GOLD_SOFT, UITheme.GOLD))
	var captured_pid := pid
	b.pressed.connect(func() -> void: _select_build_detail("potential", captured_pid))
	build_row_buttons["potential:%d" % pid] = b
	return b

func _make_build_default_skill_row(sid: int) -> Button:
	var b := _base_row_button()
	var data := c.data.skill_for_partner(_pid(), sid)
	var cd := int(data.get("cd", 0))
	b.tooltip_text = _skill_tooltip(sid)
	var h := _build_row_pad(b)
	h.add_child(UIIcons.make_skill_badge(sid, 34, _pid()))
	h.add_child(_make_row_label(GambitFormatter.skill_label(c.data, sid, _pid())))
	h.add_child(UIIcons.make_pill("CD %d" % cd if cd > 0 else "无CD", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	var captured_sid := sid
	b.pressed.connect(func() -> void: _select_build_detail("skill", captured_sid))
	build_row_buttons["skill:%d" % sid] = b
	return b

func _make_build_extra_slot_row(slot: int, sid: int) -> Button:
	var b := _base_row_button()
	if sid <= 0:
		b.disabled = true
		b.add_theme_color_override("font_disabled_color", UITheme.DISABLED)
		var h := _build_row_pad(b)
		h.add_child(UIIcons.make_icon("auto-fix", 18, UITheme.DISABLED))
		h.add_child(_make_row_label("栏位 %d ｜ 空位" % [slot + 1], UITheme.MUTED))
		return b
	b.tooltip_text = _skill_tooltip(sid)
	var h2 := _build_row_pad(b)
	h2.add_child(UIIcons.make_skill_badge(sid, 34, _pid()))
	h2.add_child(_make_row_label("栏位 %d ｜ %s" % [slot + 1, GambitFormatter.skill_label(c.data, sid, _pid())]))
	h2.add_child(UIIcons.make_pill("已装配", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	var captured_sid := sid
	b.pressed.connect(func() -> void: _select_build_detail("skill", captured_sid))
	build_row_buttons["skill:%d" % sid] = b
	return b

func _make_build_learned_skill_row(sid: int) -> Button:
	var b := _base_row_button()
	b.tooltip_text = _skill_tooltip(sid)
	var h := _build_row_pad(b)
	h.add_child(UIIcons.make_skill_badge(sid, 34, _pid()))
	h.add_child(_make_row_label(GambitFormatter.skill_label(c.data, sid, _pid())))
	h.add_child(UIIcons.make_pill("已习得（未装配）", "lock-open", UITheme.AZURE_SOFT, UITheme.CYAN))
	var captured_sid := sid
	b.pressed.connect(func() -> void: _select_build_detail("skill", captured_sid))
	build_row_buttons["skill:%d" % sid] = b
	return b

func _make_build_chip_thumb(cid: int) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(44, 30)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFFFFF")
	sb.border_color = UITheme.BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 1
	sb.content_margin_right = 1
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	frame.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.texture = UIIcons.chip_texture(cid)
	tr.custom_minimum_size = Vector2(42, 28)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tr)
	return frame

func _make_build_chip_row(cid: int, count: int) -> Button:
	var b := _base_row_button()
	b.tooltip_text = _chip_tooltip(cid, count)
	var h := _build_row_pad(b)
	h.add_child(_make_build_chip_thumb(cid))
	h.add_child(_make_row_label(_chip_name(cid)))
	h.add_child(UIIcons.make_pill("×%d" % count, "puzzle", UITheme.GREEN_SOFT, UITheme.GREEN))
	var captured_cid := cid
	b.pressed.connect(func() -> void: _select_build_detail("chip", captured_cid))
	build_row_buttons["chip:%d" % cid] = b
	return b

func _apply_build_row_selection() -> void:
	var wanted := "%s:%d" % [build_detail_kind, build_detail_id]
	for key in build_row_buttons.keys():
		var b := build_row_buttons[key] as Button
		if b == null:
			continue
		b.theme_type_variation = "PrimaryButton" if str(key) == wanted else "SecondaryButton"

func _select_build_detail(kind: String, id: int) -> void:
	# Update only the right inspector; left list (and its scroll position) stays intact.
	var keep_scroll: int = build_left_scroll.scroll_vertical if build_left_scroll != null else 0
	build_detail_kind = kind
	build_detail_id = id
	_apply_build_row_selection()
	_show_build_detail(kind, id)
	if build_left_scroll != null:
		build_left_scroll.scroll_vertical = keep_scroll

func _detail_title(text_value: String) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_color_override("font_color", UITheme.GOLD)
	l.add_theme_font_size_override("font_size", 22)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _detail_pill_flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return flow

func _detail_effect_panel(heading: String, body_text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "SubPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UIIcons.make_section_header(heading, "text-box-outline", UITheme.GOLD, 16))
	var body := Label.new()
	body.text = body_text.replace("%", "％")
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", UITheme.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	return panel

func _show_build_detail(kind: String, id: int) -> void:
	if build_detail_box == null:
		return
	_clear_children(build_detail_box)
	match kind:
		"potential":
			_show_potential_detail(id)
		"chip":
			_show_chip_detail(id)
		_:
			_show_skill_detail(id)

func _show_potential_detail(pid: int) -> void:
	var data := c.data.potential_for_partner(_pid(), pid)
	if data.is_empty():
		build_detail_box.add_child(_make_label("潜能数据缺失。", UITheme.MUTED))
		return
	var cat := str(data.get("category", "general"))
	var lv := int(c.run.potentials.get(str(pid), c.run.potentials.get(pid, 0))) if c.run != null else 0
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	build_detail_box.add_child(top)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	top.add_child(h)
	h.add_child(UIIcons.make_potential_badge(cat == "core", 72, cat, _pid(), pid))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	h.add_child(info)
	info.add_child(_detail_title(_pot_name(pid)))
	var pills := _detail_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill(_pot_full_category(pid), "star-four-points", UITheme.GOLD_SOFT if cat == "core" else UITheme.AZURE_SOFT, UITheme.GOLD if cat == "core" else UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("上限 LV %d" % int(data.get("max_lv", data.get("max_level", 1))), "star", UITheme.AZURE_SOFT, UITheme.CYAN))
	if cat == "core":
		var branch := _branch_label(int(data.get("mutex_group", -1)))
		if branch != "":
			pills.add_child(UIIcons.make_pill(branch, "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
	if lv > 0:
		pills.add_child(UIIcons.make_pill("本局持有 LV %d" % lv, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	else:
		pills.add_child(UIIcons.make_pill("本局未持有", "lock", UITheme.SUB, UITheme.MUTED))
	build_detail_box.add_child(_detail_effect_panel("效果说明", str(data.get("desc", ""))))

func _show_skill_detail(sid: int) -> void:
	var data := c.data.skill_for_partner(_pid(), sid)
	if data.is_empty():
		build_detail_box.add_child(_make_label("技能数据缺失。", UITheme.MUTED))
		return
	var kind := str(data.get("kind", ""))
	var cd := int(data.get("cd", 0))
	var mult := int(data.get("multiplier", 0))
	var energy_gain := int(data.get("energy_gain", 0))
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	build_detail_box.add_child(top)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	top.add_child(h)
	h.add_child(UIIcons.make_skill_badge(sid, 70, _pid()))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	h.add_child(info)
	info.add_child(_detail_title(GambitFormatter.skill_label(c.data, sid, _pid())))
	var pills := _detail_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill(_skill_kind_text(kind), "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	if mult > 0:
		pills.add_child(UIIcons.make_pill("总倍率 %d％" % mult, "chart-line", UITheme.GOLD_SOFT, UITheme.GOLD))
	if energy_gain > 0:
		pills.add_child(UIIcons.make_pill("回能 +%d" % energy_gain, "lightning-bolt", UITheme.GREEN_SOFT, UITheme.GREEN))
	if sid > 3:
		var equipped := false
		var unlocked := false
		if c.run != null:
			for x in c.run.equipped_extra_skills:
				if int(x) == sid:
					equipped = true
			for x in c.run.unlocked_extra_skills:
				if int(x) == sid:
					unlocked = true
		if equipped:
			pills.add_child(UIIcons.make_pill("已装配", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
		elif unlocked:
			pills.add_child(UIIcons.make_pill("已习得（未装配）", "lock-open", UITheme.AZURE_SOFT, UITheme.CYAN))
		else:
			pills.add_child(UIIcons.make_pill("未习得", "lock", UITheme.SUB, UITheme.MUTED))
	else:
		pills.add_child(UIIcons.make_pill("基础默认技能", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	build_detail_box.add_child(_detail_effect_panel("技能详情", str(data.get("desc", ""))))

func _show_chip_detail(cid: int) -> void:
	var data := c.data.chip_by_id(cid)
	if data.is_empty():
		build_detail_box.add_child(_make_label("秘纹数据缺失。", UITheme.MUTED))
		return
	var count := int(c.run.chips.get(str(cid), c.run.chips.get(cid, 0))) if c.run != null else 0
	var top := PanelContainer.new()
	top.theme_type_variation = "SubPanel"
	build_detail_box.add_child(top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	top.add_child(v)
	var art_frame := PanelContainer.new()
	art_frame.theme_type_variation = "SubPanel"
	art_frame.custom_minimum_size = Vector2(240, 150)
	art_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art_frame.clip_contents = true
	v.add_child(art_frame)
	var art := TextureRect.new()
	art.texture = UIIcons.chip_texture(cid)
	art.custom_minimum_size = Vector2(240, 150)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(art)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 5)
	v.add_child(info)
	info.add_child(_detail_title(_chip_name(cid)))
	var pills := _detail_pill_flow()
	info.add_child(pills)
	pills.add_child(UIIcons.make_pill("持有上限 %d" % int(data.get("max_own", 1)), "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	if bool(data.get("is_bond_exclusive", false)):
		pills.add_child(UIIcons.make_pill("羁绊专属秘纹", "heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	else:
		pills.add_child(UIIcons.make_pill("常规秘纹", "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	if count > 0:
		pills.add_child(UIIcons.make_pill("本局持有 ×%d" % count, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	else:
		pills.add_child(UIIcons.make_pill("本局未持有", "lock", UITheme.SUB, UITheme.MUTED))
	var short_label := Label.new()
	short_label.text = "规则简称：%s" % str(data.get("short_desc", "")).replace("%", "％")
	short_label.add_theme_font_size_override("font_size", 14)
	short_label.add_theme_color_override("font_color", UITheme.MUTED)
	short_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	short_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(short_label)
	build_detail_box.add_child(_detail_effect_panel("秘纹效果", str(data.get("full_desc", ""))))