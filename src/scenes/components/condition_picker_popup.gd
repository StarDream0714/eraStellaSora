extends PanelContainer

var c: GameController
var rule_index: int = 0
var second: bool = false
var error_text: String = ""
var on_pick: Callable
var selected_cat: int = 1

func setup(ctrl: GameController, ri: int, is_second: bool, cb: Callable = Callable(), initial_cat: int = -1) -> void:
	c = ctrl
	rule_index = ri
	second = is_second
	on_pick = cb
	error_text = ""
	if initial_cat >= 1 and initial_cat <= 7 and (not is_second or initial_cat != 7):
		selected_cat = initial_cat
	elif not is_second and c != null and c.run != null and ri >= 0 and ri < c.run.gambit_rules.size() and GambitEvaluator.is_response(c.run.gambit_rules[ri].cond1):
		selected_cat = 7
	else:
		selected_cat = 1
	_build()

func _clear_children(node: Node) -> void:
	for x in node.get_children():
		node.remove_child(x)
		x.queue_free()

func _build() -> void:
	_clear_children(self)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var left := PanelContainer.new()
	left.theme_type_variation = "SubPanel"
	left.custom_minimum_size = Vector2(248, 0)
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	root.add_child(left)
	var nav := VBoxContainer.new()
	nav.add_theme_constant_override("separation", 5)
	left.add_child(nav)
	for cat in range(7):
		if second and cat == 0:
			continue
		var cat_idx: int = int(cat)
		var b := Button.new()
		b.text = "[%d] %s" % [cat_idx, _cat_name(cat_idx)]
		b.custom_minimum_size = Vector2(0, 38)
		b.theme_type_variation = "PrimaryButton" if cat_idx == selected_cat else "SecondaryButton"
		b.pressed.connect(func() -> void: choose_category(cat_idx))
		nav.add_child(b)
	if not second:
		nav.add_child(HSeparator.new())
		var resp_hint := Label.new()
		resp_hint.text = "⚡ 特殊触发（插队反制）"
		resp_hint.add_theme_font_size_override("font_size", 12)
		resp_hint.add_theme_color_override("font_color", Color("#C2410C"))
		nav.add_child(resp_hint)
		nav.add_child(_make_response_category_button())

	var right := PanelContainer.new()
	right.theme_type_variation = "SubPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.clip_contents = true
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	var header := Label.new()
	header.text = "[%d] %s" % [selected_cat, _cat_name(selected_cat)]
	header.add_theme_color_override("font_color", UITheme.GOLD)
	header.add_theme_font_size_override("font_size", 18)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(header)
	if error_text != "":
		var er := Label.new()
		er.text = error_text
		er.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		er.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		er.add_theme_color_override("font_color", UITheme.RED)
		rv.add_child(er)
	if selected_cat == 7:
		rv.add_child(_make_response_mechanism_banner())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 5 if selected_cat == 7 else 6)
	scroll.add_child(list)
	for id in _conditions_for(selected_cat):
		var cid: int = int(id)
		var b := Button.new()
		b.text = GambitFormatter.condition_picker_text(c.data, c.run, cid)
		b.custom_minimum_size = Vector2(0, 35) if selected_cat == 7 else Vector2(0, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if selected_cat == 7:
			b.add_theme_stylebox_override("normal", _amber_btn_style(Color("#FFF7F0"), Color("#F0A574"), 5))
			b.add_theme_stylebox_override("hover", _amber_btn_style(Color("#FFEAD9"), Color("#F0A574"), 5))
			b.add_theme_stylebox_override("pressed", _amber_btn_style(Color("#FFEAD9"), Color("#F0A574"), 5))
			b.add_theme_stylebox_override("focus", _amber_btn_style(Color("#FFF7F0"), Color("#F0A574"), 5))
			b.add_theme_color_override("font_color", Color("#9A3412"))
			b.add_theme_color_override("font_hover_color", Color("#9A3412"))
			b.add_theme_color_override("font_pressed_color", Color("#9A3412"))
			b.add_theme_color_override("font_focus_color", Color("#9A3412"))
		else:
			b.theme_type_variation = "SecondaryButton"
			if GambitFormatter.needs_arg(cid):
				b.add_theme_color_override("font_color", UITheme.CYAN)
		b.pressed.connect(func() -> void: _apply(cid, 0))
		list.add_child(b)

func _amber_btn_style(bg: Color, border: Color, margin_v: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = margin_v
	sb.content_margin_bottom = margin_v
	return sb

func _make_response_mechanism_banner() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "ResponseMechanismBanner"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF4EC")
	sb.border_color = Color("#F0935B")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = "⚡ 响应规则机制：满足敌方宣言或特定触发时机时，消耗少量能量立即插队反制（不占常规行动回合，不产生基础回能）；适合打断敌方蓄力、破盾、驱散与反击。"
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#9A3412"))
	p.add_child(lbl)
	return p

func _make_response_category_button() -> Button:
	var selected := selected_cat == 7
	var b := Button.new()
	b.name = "ResponseCategoryBtn"
	b.custom_minimum_size = Vector2(0, 48)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "将本条规则切换为【响应规则】：在敌方动作宣言或特定时机消耗少量能量立即插队反制，不占常规行动回合。"
	b.add_theme_stylebox_override("normal", _amber_btn_style(Color("#EA580C") if selected else Color("#FFF0E5"), Color("#9A3412") if selected else Color("#EA580C")))
	b.add_theme_stylebox_override("hover", _amber_btn_style(Color("#C2410C") if selected else Color("#FFE0CA"), Color("#9A3412") if selected else Color("#EA580C")))
	b.add_theme_stylebox_override("pressed", _amber_btn_style(Color("#C2410C") if selected else Color("#FFE0CA"), Color("#9A3412") if selected else Color("#EA580C")))
	b.add_theme_stylebox_override("focus", _amber_btn_style(Color("#EA580C") if selected else Color("#FFF0E5"), Color("#9A3412") if selected else Color("#EA580C")))
	var inner := MarginContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("margin_left", 10)
	inner.add_theme_constant_override("margin_right", 10)
	b.add_child(inner)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	inner.add_child(h)
	h.add_child(UIIcons.make_icon("lightning-bolt", 18, Color("#FFFFFF") if selected else Color("#9A3412")))
	var lbl := Label.new()
	lbl.text = "[7] 响应条件 · 插队"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color("#FFFFFF") if selected else Color("#9A3412"))
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(lbl)
	b.pressed.connect(func() -> void: choose_category(7))
	return b

func _cat_name(cat: int) -> String:
	return ["无条件", "自身 HP", "敌方条件与弱点", "自身能量", "护盾与回合", "双方状态与潜能", "技能冷却", "响应条件"][cat]

func _conditions_for(cat: int) -> Array[int]:
	var ids: Array[int] = []
	match cat:
		1: ids = [1, 47, 30, 50]
		2: ids = [3, 48, 49, 44, 45, 16, 46, 71, 72]
		3: ids = [4, 31, 15, 32, 69, 70]
		4: ids = [6, 7, 33, 34, 9, 51, 52, 10, 35, 36]
		5:
			ids = [14, 37, 39, 53, 54, 55, 56, 57, 71, 72]
			var pid: String = c.current_partner_id() if c != null else "laru"
			if pid == "laru":
				if c != null and c.run != null and int(c.run.potentials.get("3", 0)) > 0:
					ids.append(12)
					ids.append(43)
				if c != null and c.run != null and int(c.run.potentials.get("9", 0)) > 0:
					ids.append(13)
			else:
				ids.append(12)
				ids.append(43)
				ids.append(13)
		6: ids = [40, 58, 41, 59, 42, 60, 61, 62, 63, 64, 65, 66, 67, 68]
		7: ids = [20, 21, 22, 23, 24, 25, 26, 27]
	return ids

func choose_category(cat: int) -> void:
	if cat == 0:
		_apply(0, 0)
		return
	selected_cat = cat
	error_text = ""
	_build()

func _apply(cid: int, arg: int) -> void:
	if second:
		var r: GambitRule = c.run.gambit_rules[rule_index]
		var cf := GambitEvaluator.check_conflict(r.cond1, r.arg1, cid, arg)
		if cf != "":
			error_text = "条件冲突：%s" % cf
			_build()
			return
	if on_pick.is_valid():
		on_pick.call(cid, arg)
	visible = false
