extends Control

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _data(eid: int) -> Dictionary:
	for e in (c.data.load_table("milestones").get("employee_events", []) as Array):
		if int((e as Dictionary).employee_id) == eid - 1: return e as Dictionary
	return {}

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "tower")
	var m := MarginContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 16); m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 12); m.add_theme_constant_override("margin_bottom", 12); add_child(m)
	var cc := CenterContainer.new(); cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cc.size_flags_vertical = Control.SIZE_EXPAND_FILL; m.add_child(cc)
	var h := UI.hbox(UI.panel(cc, "CardPanel", false, false, Vector2(1040, 0), true), 18)
	var eid := c.run.selected_employee_id; var ename := EmployeeSystem.emp_name(eid)
	var left := UI.vbox(h, 8); left.add_child(UIIcons.make_section_header("同行员工", "account-heart", UITheme.GOLD, 18))
	left.add_child(UI.portrait_frame(Vector2(290, 385), "emp%d" % eid, ename, "同行员工"))
	var v := UI.vbox(h, 8, true); var step := mini(c.run.employee_step, 3)
	var prog := "重逢" if c.run.employee_step >= 3 and c.run.employee_ult_id != 0 else "第 %d/3 章" % maxi(1, step)
	var head := UI.hbox(v, 8)
	UI.ellipsis_lbl(head, "%s ｜ %s" % [ename, prog], 26, UITheme.GOLD).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(UIIcons.make_pill("星塔同行", "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.btn(head, "重看本章演出", func() -> void: DialogicStoryBridge.play_employee_timeline(eid, clampi(step, 1, 3), c._dialogic_ctx()), "SecondaryButton", Vector2(0, 36)).set_meta("sfx_key", "open")
	v.add_child(UIIcons.make_section_header("同行对话", "book-open-variant", UITheme.CYAN, 18))
	var ed := _data(eid); var steps: Array = ed.get("steps", []) as Array; var stxt := ""
	if not steps.is_empty():
		var sd := steps[clampi(step - 1, 0, steps.size() - 1)] as Dictionary
		var tl := str(sd.get("title", "")); var ls: Array = sd.get("lines", []) as Array
		var g := str(ls[0]) if not ls.is_empty() else ""
		stxt = g if tl == "" else ("%s\n%s" % [tl, g] if g != "" else tl)
	UI.lbl(UI.panel(v, "SubPanel", false, true), stxt, 15, UITheme.TEXT, true, true).size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(UIIcons.make_section_header("你的回应", "auto-fix", UITheme.GOLD, 18))
	var opts: Array = ed.get("options", []) as Array
	for idx in range(opts.size()):
		var opt := opts[idx] as Dictionary; var oid := int(opt.id)
		var b := UI.btn(v, str(opt.text), func() -> void: c.employee_action(oid), "AccentButton" if idx == 0 else "SecondaryButton", Vector2(0, 46), true)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIMotion.enter_page(self)
