class_name BondRewardOverlay
extends Control

var ctrl: GameController = null
var _bond_levels: Array[int] = []
var _on_closed: Callable = Callable()

func setup(ctrl_ref: GameController, bond_levels: Array[int], on_closed: Callable = Callable()) -> void:
	ctrl = ctrl_ref; _bond_levels = bond_levels.duplicate(); _on_closed = on_closed
	_build(); UISfx.play("victory")

func _build() -> void:
	var sh := UI.overlay_shell(self, "BondReward", 620.0)
	var v := sh["body"] as VBoxContainer
	var tr := UI.hbox(v, 8, BoxContainer.ALIGNMENT_CENTER)
	tr.add_child(UIIcons.make_icon("heart", 34, Color("#E85D88")))
	UI.lbl(tr, _title_text(), 28, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER).name = "BondRewardTitle"
	var pname := ctrl.current_partner_name() if ctrl != null else ""
	UI.lbl(v, "与 %s 的羁绊更加深厚了" % pname, 15, UITheme.CYAN, false, false, HORIZONTAL_ALIGNMENT_CENTER).name = "BondRewardSubtitle"
	var levels: Array = ((ctrl.data.load_table("milestones") as Dictionary).get("bond", {}) as Dictionary).get("levels", []) as Array if ctrl != null and ctrl.data != null else []
	for lv in _bond_levels: v.add_child(_level_card(int(lv), levels))
	var cr := UI.hbox(v, 8, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(cr, "收下奖励", func() -> void:
		UISfx.play("click")
		if _on_closed.is_valid(): _on_closed.call()
		queue_free()
	, "AccentButton", Vector2(240, 46)).name = "BondRewardCloseBtn"

func _title_text() -> String:
	if _bond_levels.is_empty(): return "羁绊升级！"
	var lo := _bond_levels[0]; var hi := lo
	for lv in _bond_levels: lo = mini(lo, int(lv)); hi = maxi(hi, int(lv))
	return "羁绊升级！LV %d → LV %d" % [lo, hi] if lo != hi else "羁绊升级！LV %d" % hi

func _level_card(lv: int, levels: Array) -> PanelContainer:
	var sub := UI.panel(null, "SubPanel"); sub.name = "BondLevelCard%d" % lv; sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(sub, 7); var cfg: Dictionary = {}
	for entry in levels:
		if entry is Dictionary and int((entry as Dictionary).get("lv", -1)) == lv: cfg = entry as Dictionary; break
	var head := UI.hbox(v, 10); head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := UIIcons.make_pill("LV %d" % lv, "heart", UITheme.GOLD_SOFT, UITheme.GOLD); pill.name = "BondLevelPill%d" % lv; head.add_child(pill)
	var parts: Array[String] = []
	for u in (cfg.get("unlocks", []) as Array):
		var t := str(u).replace("%", "％")
		if t != "": parts.append(t)
	UI.lbl(head, "\n".join(parts) if not parts.is_empty() else "羁绊能力进一步提升", 15, UITheme.TEXT, true, true).name = "BondUnlock%d" % lv
	var pid := ctrl.current_partner_id() if ctrl != null else ""
	for r in (cfg.get("rewards", []) as Array):
		if not (r is Dictionary): continue
		var rw := r as Dictionary; var rt := str(rw.get("type", ""))
		if rt == "extra_skill":
			var sid := int(rw.get("id", 0))
			var inf := ctrl.data.skill_for_partner(pid, sid) if ctrl != null and ctrl.data != null else {}
			_reward_row(v, UIIcons.make_skill_badge(sid, 34, pid), "BondSkillReward%d" % sid, "习得额外技能：《%s》" % str(inf.get("name", rw.get("name", ""))), str(inf.get("desc", "")).replace("%", "％"))
		elif rt == "chip":
			var cid := int(rw.get("id", 0))
			var inf := ctrl.data.chip_by_id(cid) if ctrl != null and ctrl.data != null else {}
			var tex := UIIcons.chip_texture(cid)
			var lead: Control = UI.tex(null, tex, Vector2(34, 34)) if tex != null else UIIcons.make_icon("star-four-points", 30, Color("#E85D88"))
			_reward_row(v, lead, "BondChipReward%d" % cid, "获得专属秘纹：《%s》" % str(inf.get("name", rw.get("name", ""))), str(inf.get("full_desc", inf.get("short_desc", ""))).replace("%", "％"))
		elif rt == "battle_start_energy":
			_simple_row(v, "每场开战初始能量 +%d" % int(rw.get("value", 0)), UITheme.CYAN)
		elif rt == "command_points_base":
			_simple_row(v, "基础魔王指令点提升至 %d" % int(rw.get("value", 0)), UITheme.GOLD)
	return sub

func _reward_row(parent: Node, lead: Control, lbl_name: String, title: String, desc: String) -> void:
	var row := UI.hbox(parent, 9); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(lead)
	var box := UI.vbox(row, 2, true); box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(box, title, 14, UITheme.TEXT).name = lbl_name
	if desc != "": UI.lbl(box, desc, 13, UITheme.MUTED)

func _simple_row(parent: Node, text: String, col: Color) -> void:
	var row := UI.hbox(parent, 8); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UIIcons.make_icon("star-four-points", 18, col))
	UI.lbl(row, text.replace("%", "％"), 14, UITheme.TEXT, true, true)
