extends Control

var c: GameController
var tab: int = 0
var frame: ModalFrame

func setup(ctrl: GameController) -> void:
	c = ctrl
	frame = load("res://src/scenes/components/modal_frame.tscn").instantiate() as ModalFrame
	add_child(frame)
	frame.setup(c, "状态 / 图鉴", Vector2(1080, 620), false)
	frame.closed.connect(func() -> void: queue_free())
	_build()

func _pot_name(id: int) -> String:
	for p in c.data.potentials():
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
	for sk in c.data.skills():
		var row: Dictionary = sk
		if int(row.id) == id:
			return str(row.name)
	return "技能%d" % id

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

func _build() -> void:
	for x in frame.body.get_children():
		frame.body.remove_child(x)
		x.queue_free()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	frame.body.add_child(h)
	for i in range(2):
		var b := Button.new()
		b.text = ["当前构筑", "敌人图鉴"][i]
		b.custom_minimum_size = Vector2(160, 38)
		b.theme_type_variation = "PrimaryButton" if i == tab else "SecondaryButton"
		var tab_idx: int = int(i)
		b.pressed.connect(func() -> void: tab = tab_idx; _build())
		h.add_child(b)
	if tab == 1:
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
	else:
		var r: RunState = c.run
		var panel := PanelContainer.new()
		panel.theme_type_variation = "SubPanel"
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		panel.clip_contents = true
		frame.body.add_child(panel)
		var pv := VBoxContainer.new()
		pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pv.add_theme_constant_override("separation", 8)
		panel.add_child(pv)
		pv.add_child(_make_label("HP %d/%d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 暴击 %d％ ｜ 暴伤 %d％ ｜ 能量上限 %d ｜ 辉光币 %d ｜ 好感 %d LV%d ｜ 记忆%s" % [r.hp, r.max_hp, r.atk, r.def, r.spd, r.crit, r.critdmg, r.en_max, r.coins, r.favor, r.bond_lv, "封存" if r.mem_sealed else "携带"], UITheme.TEXT))
		pv.add_child(_make_label("潜能：%s" % _fmt_potentials(r.potentials), UITheme.TEXT))
		pv.add_child(_make_label("秘纹：%s" % _fmt_chips(r.chips), UITheme.TEXT))
		pv.add_child(_make_label("额外技：%s" % _fmt_extra_skills(r.equipped_extra_skills), UITheme.TEXT))
