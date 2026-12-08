extends PanelContainer

const CAT_NAMES := ["无条件", "自身 HP", "敌方条件与弱点", "自身能量", "护盾与回合", "双方状态与潜能", "技能冷却", "响应条件"]
const CAT_IDS := {
	1: [1, 47, 30, 50],
	2: [3, 48, 49, 44, 45, 16, 46, 71, 72],
	3: [4, 31, 15, 32, 69, 70],
	4: [6, 7, 33, 34, 9, 51, 52, 10, 35, 36],
	6: [40, 58, 41, 59, 42, 60, 61, 62, 63, 64, 65, 66, 67, 68],
	7: [20, 21, 22, 23, 24, 25, 26, 27],
}

var c: GameController
var rule_index: int = 0
var second: bool = false
var error_text: String = ""
var on_pick: Callable
var selected_cat: int = 1

func setup(ctrl: GameController, ri: int, is_second: bool, cb: Callable = Callable(), initial_cat: int = -1) -> void:
	c = ctrl; rule_index = ri; second = is_second; on_pick = cb; error_text = ""
	if initial_cat >= 1 and initial_cat <= 7 and (not is_second or initial_cat != 7): selected_cat = initial_cat
	elif not is_second and c != null and c.run != null and ri >= 0 and ri < c.run.gambit_rules.size() and GambitEvaluator.is_response(c.run.gambit_rules[ri].cond1): selected_cat = 7
	else: selected_cat = 1
	_build()

func _style_amber(b: Button, bg: Color, hbg: Color, bd: Color, mv: int) -> void:
	var n := UI.box(bg, bd, 10, 14, mv, 2); var hv := UI.box(hbg, bd, 10, 14, mv, 2)
	b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("focus", n)
	b.add_theme_stylebox_override("hover", hv); b.add_theme_stylebox_override("pressed", hv)

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL; clip_contents = true
	var root := UI.hbox(self, 12, BoxContainer.ALIGNMENT_BEGIN, true, true)
	var nav := UI.vbox(UI.panel(root, "SubPanel", false, true, Vector2(248, 0), true), 5)
	for cat in range(7):
		if second and cat == 0: continue
		var ci := cat
		UI.btn(nav, "[%d] %s" % [ci, CAT_NAMES[ci]], func() -> void: choose_category(ci), "PrimaryButton" if ci == selected_cat else "SecondaryButton", Vector2(0, 38))
	if not second:
		nav.add_child(HSeparator.new())
		UI.lbl(nav, "⚡ 特殊触发（插队反制）", 12, Color("#C2410C"), false)
		var sel := selected_cat == 7
		var rb := UI.btn(nav, "", func() -> void: choose_category(7), "", Vector2(0, 48))
		rb.name = "ResponseCategoryBtn"; rb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		rb.tooltip_text = "将本条规则切换为【响应规则】：在敌方动作宣言或特定时机消耗少量能量立即插队反制，不占常规行动回合。"
		_style_amber(rb, Color("#EA580C") if sel else Color("#FFF0E5"), Color("#C2410C") if sel else Color("#FFE0CA"), Color("#9A3412") if sel else Color("#EA580C"), 8)
		var pad := MarginContainer.new(); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_theme_constant_override("margin_left", 10); pad.add_theme_constant_override("margin_right", 10); rb.add_child(pad)
		var h := UI.hbox(pad, 8, BoxContainer.ALIGNMENT_CENTER); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fg := Color.WHITE if sel else Color("#9A3412")
		h.add_child(UIIcons.make_icon("lightning-bolt", 18, fg))
		var rl := UI.lbl(h, "[7] 响应条件 · 插队", 15, fg, false); rl.mouse_filter = Control.MOUSE_FILTER_IGNORE; rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var rv := UI.vbox(UI.panel(root, "SubPanel", true, true, Vector2.ZERO, true), 8)
	UI.lbl(rv, "[%d] %s" % [selected_cat, CAT_NAMES[selected_cat]], 18, UITheme.GOLD, false, true)
	if error_text != "": UI.lbl(rv, error_text, 0, UITheme.RED, true, true)
	if selected_cat == 7:
		var ban := UI.panel(rv, "", true); ban.name = "ResponseMechanismBanner"
		ban.add_theme_stylebox_override("panel", UI.box(Color("#FFF4EC"), Color("#F0935B"), 10, 10, 6))
		UI.lbl(ban, "⚡ 响应规则机制：满足敌方宣言或特定触发时机时，消耗少量能量立即插队反制（不占常规行动回合，不产生基础回能）；适合打断敌方蓄力、破盾、驱散与反击。", 12, Color("#9A3412"))
	var list := UI.scroll_vbox(rv, 5 if selected_cat == 7 else 6)[1] as VBoxContainer
	for cid in _conditions_for(selected_cat):
		var id := cid
		var b := UI.btn(list, GambitFormatter.condition_picker_text(c.data, c.run, id), func() -> void: _apply(id, 0), "" if selected_cat == 7 else "SecondaryButton", Vector2(0, 35 if selected_cat == 7 else 40))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if selected_cat == 7:
			_style_amber(b, Color("#FFF7F0"), Color("#FFEAD9"), Color("#F0A574"), 5)
			for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(k, Color("#9A3412"))
		elif GambitFormatter.needs_arg(id): b.add_theme_color_override("font_color", UITheme.CYAN)

func _conditions_for(cat: int) -> Array[int]:
	var out: Array[int] = []
	if cat == 5:
		out = [14, 37, 39, 53, 54, 55, 56, 57, 71, 72]
		var pid := c.current_partner_id() if c != null else "laru"
		if pid == "laru":
			if c != null and c.run != null and int(c.run.potentials.get("3", 0)) > 0: out.append(12); out.append(43)
			if c != null and c.run != null and int(c.run.potentials.get("9", 0)) > 0: out.append(13)
		else: out.append(12); out.append(43); out.append(13)
		return out
	for x in (CAT_IDS.get(cat, []) as Array): out.append(int(x))
	return out

func choose_category(cat: int) -> void:
	if cat == 0: _apply(0, 0); return
	selected_cat = cat; error_text = ""; _build()

func _apply(cid: int, arg: int) -> void:
	if second:
		var r: GambitRule = c.run.gambit_rules[rule_index]
		var cf := GambitEvaluator.check_conflict(r.cond1, r.arg1, cid, arg)
		if cf != "": error_text = "条件冲突：%s" % cf; _build(); return
	if on_pick.is_valid(): on_pick.call(cid, arg)
	visible = false
