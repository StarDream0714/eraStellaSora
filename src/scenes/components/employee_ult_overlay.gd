class_name EmployeeUltOverlay
extends Control

var ctrl: GameController = null
var _emp_id: int = 1
var _unlock_info: Dictionary = {}
var _on_closed: Callable = Callable()

func setup(ctrl_ref: GameController, emp_id: int, unlock_info: Dictionary = {}, on_closed: Callable = Callable()) -> void:
	ctrl = ctrl_ref; _emp_id = clampi(emp_id, 1, 4); _unlock_info = unlock_info.duplicate(); _on_closed = on_closed
	_build(); UISfx.play("victory")

func _build() -> void:
	var sh := UI.overlay_shell(self, "EmployeeUlt", 680.0)
	var v := sh["body"] as VBoxContainer
	var tr := UI.hbox(v, 8, BoxContainer.ALIGNMENT_CENTER)
	tr.add_child(UIIcons.make_icon("star-four-points", 34, UITheme.GOLD))
	UI.lbl(tr, "员工绝技解锁！", 28, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER).name = "EmployeeUltTitle"
	var ename := EmployeeSystem.emp_name(_emp_id)
	UI.lbl(v, "与 %s 完成了全部 3 章同行剧情" % ename, 15, UITheme.CYAN, false, false, HORIZONTAL_ALIGNMENT_CENTER).name = "EmployeeUltSubtitle"
	var body := UI.hbox(v, 14); body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pf := UI.panel(body, "", false, false, Vector2(150, 195), true); pf.name = "EmployeeUltPortrait"
	pf.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pf.add_theme_stylebox_override("panel", UI.box(UITheme.SUB, Color("#D2E3F4"), 10, 4, 4))
	var art := Control.new(); art.size_flags_horizontal = Control.SIZE_EXPAND_FILL; art.size_flags_vertical = Control.SIZE_EXPAND_FILL; art.clip_contents = true; art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pf.add_child(art); PortraitLoader.apply_portrait(art, "emp%d" % _emp_id, ename, "同行员工")

	var ep := UI.panel(body, "SubPanel", true); ep.name = "EmployeeUltEffectPanel"; ep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ev := UI.vbox(ep, 8); ev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(UIIcons.make_pill("第 3 章绝技", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	var un := UI.lbl(ev, EmployeeSystem.ult_name(_emp_id), 20, UITheme.GOLD); un.name = "EmployeeUltName"; un.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in _lines():
		UI.lbl(ev, line.replace("%", "％"), 14, UITheme.TEXT, true, true).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cr := UI.hbox(v, 8, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(cr, "收下绝技", func() -> void:
		UISfx.play("click")
		if _on_closed.is_valid(): _on_closed.call()
		queue_free()
	, "AccentButton", Vector2(240, 46)).name = "EmployeeUltCloseBtn"

func _lines() -> Array[String]:
	match _emp_id:
		1: return ["开战获得 12％ 最大HP 护盾", "战后回复 12％ 最大HP"]
		2:
			var cid := int(_unlock_info.get("ult_bonus_chip_id", 0))
			var cname := str(ctrl.data.chip_by_id(cid).get("name", "秘纹%d" % cid)) if cid > 0 and ctrl != null and ctrl.data != null else ""
			return ["立即获得 260 辉光币", "获得 1 枚随机未满秘纹《%s》" % cname if cid > 0 else "获得 1 枚随机未满秘纹", "商店永久 75 折"]
		3: return ["全攻击终伤 +25％", "战后回复 10％ 最大HP"]
		4: return ["敌方攻击 -15％", "每次[响应]使最长冷却技能 CD -1"]
	return []
