extends PanelContainer

var c: GameController
var cond_id: int = 1
var min_v: int = 1
var max_v: int = 99
var error_text: String = ""
var submitted: int = 0
var on_pick: Callable
var input: LineEdit

func setup(ctrl: GameController, cid: int, lo: int, hi: int, cb: Callable = Callable()) -> void:
	c = ctrl; cond_id = cid; min_v = lo; max_v = hi; on_pick = cb; _build()

func _title_for(cid: int) -> String:
	match cid:
		1, 2, 47, 30, 50: return "自身 HP"
		3, 11, 48, 49: return "敌方 HP"
		4, 5, 15, 31, 32, 69, 70: return "自身能量"
		6, 7, 33, 34: return "自身护盾"
		44, 45: return "敌方韧性"
		10, 51, 52: return "回合条件"
		13:
			var m: Dictionary = c.data.partner_by_id(c.current_partner_id()).get("mechanic", {}) as Dictionary if c != null and c.data != null else {}
			return str(m.get("stack_name", "闪点"))
	return "额外技能冷却" if cid >= 61 and cid <= 68 else GambitFormatter.condition_text(c.data, c.run, cid, 0)

func _quick_vals() -> Array[int]:
	if cond_id in [33, 34]: return [10, 15, 20, 25, 30, 40, 50]
	if cond_id in [44, 45]: return [10, 20, 25, 30, 40, 50, 60, 75]
	if cond_id in [51, 52]: return [1, 2, 3, 4, 5, 6]
	if cond_id == 10: return [2, 3, 4, 5, 6]
	if cond_id >= 61 and cond_id <= 68: return [1, 2, 3, 4, 5]
	var out: Array[int] = []
	for x in ([20, 40, 60, 80, 100, 120, 150, 180] if cond_id in [69, 70] else [10, 20, 30, 40, 50, 60, 70, 80, 90]):
		if x >= min_v and x <= max_v: out.append(x)
	return out

func _build() -> void:
	UI.clear(self); var v := UI.vbox(self, 9)
	var head := UI.hbox(v, 8)
	head.add_child(UIIcons.make_section_header(_title_for(cond_id), "tune", UITheme.GOLD, 20)); UI.spacer(head)
	head.add_child(UIIcons.make_pill("范围 %d ~ %d" % [min_v, max_v], "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.lbl(v, "选择一个快捷数值，或在下方输入 %d ~ %d 之间的整数。" % [min_v, max_v], 13, UITheme.MUTED)
	if cond_id in [69, 70]:
		UI.hbox(v, 6).add_child(UIIcons.make_pill("当前角色能量上限：%d" % GambitFormatter.effective_en_max(c.run), "lightning-bolt", UITheme.GOLD_SOFT, UITheme.GOLD))
	v.add_child(UIIcons.make_section_header("快捷数值", "flash", UITheme.GOLD, 16))
	var quick := UI.flow(v, 7, 7)
	for val in _quick_vals():
		var x := val
		UI.btn(quick, "%d" % x, func() -> void: select_value(x), "SecondaryButton", Vector2(64, 36))
	var iv := UI.vbox(UI.panel(v, "SubPanel"), 5)
	iv.add_child(UIIcons.make_section_header("自定义数值", "format-list-numbered", UITheme.GOLD, 15))
	input = LineEdit.new(); input.placeholder_text = "请输入 %d ~ %d 的整数" % [min_v, max_v]
	input.custom_minimum_size = Vector2(0, 42); input.add_theme_font_size_override("font_size", 18); iv.add_child(input)
	UI.btn(iv, "确认", func() -> void: submit_text(input.text), "AccentButton", Vector2(150, 42))
	if error_text != "": v.add_child(UI.notice(error_text))

func submit_text(s: String) -> bool:
	if not s.is_valid_int(): error_text = "请输入整数"; _build(); return false
	return select_value(int(s))

func select_value(x: int) -> bool:
	if x < min_v or x > max_v: error_text = "请输入 %d ~ %d 的整数" % [min_v, max_v]; _build(); return false
	submitted = x
	if on_pick.is_valid(): on_pick.call(x)
	visible = false; return true
