extends Control

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "event")
	var sc := ScrollContainer.new(); sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; add_child(sc)
	var cc := CenterContainer.new(); cc.size_flags_vertical = Control.SIZE_EXPAND_FILL; cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(cc)
	var v := UI.vbox(UI.panel(cc, "CardPanel", false, false, Vector2(920, 0), true), 12)
	var eid := c.tower.current_event_id
	var e := c.tower.event_system.scene(eid, c.tower.event_version)
	var br := UI.hbox(v, 8)
	br.add_child(UIIcons.make_pill("星塔奇遇", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
	br.add_child(UIIcons.make_pill("%dF · %s同行" % [c.run.current_floor, c.current_partner_name()], "compass", UITheme.AZURE_SOFT, UITheme.CYAN))
	UI.lbl(v, str(c.data.event_by_id(eid).get("name", "")), 26, UITheme.GOLD)
	UI.lbl(UI.panel(v, "SubPanel"), str(e.get("desc", "")), 15, UITheme.TEXT, true, true)
	v.add_child(UIIcons.make_section_header("命运抉择", "cards", UITheme.CYAN, 18))
	var choices := UI.vbox(v, 10); choices.name = "EventChoices"
	var opts: Array = e.get("options", []) as Array
	for i in range(opts.size()):
		var oi := i + 1
		var story := opts[i] is Dictionary
		var offer := c.tower.event_system.offer(c.tower, opts[i]) if story else {}
		var cost := int(offer.cost) if story else EventSystem.option_cost(eid, oi)
		var lack: bool = offer.reason != "" if story else c.run.coins < cost
		var row := UI.hbox(choices, 8)
		var fg := UITheme.RED if lack else UITheme.CYAN
		var bp := UI.panel(row, "", false, false, Vector2(38, 38)); bp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bp.add_theme_stylebox_override("panel", UI.box(UITheme.RED_SOFT if lack else UITheme.AZURE_SOFT, Color(fg, 0.30), 999, 6, 6))
		var bcc := CenterContainer.new(); bp.add_child(bcc)
		UI.lbl(bcc, str(oi), 15, fg, false, false, HORIZONTAL_ALIGNMENT_CENTER).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var txt := str(opts[i])
		var key := ""
		if story:
			key = str(opts[i].key)
			txt = "%s\n%s" % [opts[i].text, offer.text]
		elif cost > 0: txt = "%s（需 %d 辉光币）%s" % [txt, cost, "〔辉光币不足〕" if lack else ""]
		var b := UI.btn(row, txt, c.event_action.bind(oi, key), "SecondaryButton" if story else "AccentButton", Vector2(0, 66 if story else 52), true, lack)
		if lack: b.add_theme_color_override("font_disabled_color", UITheme.MUTED)
		b.name = "EventOption%d" % oi
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if cost > 0: b.icon = UIIcons.coin_texture(); b.add_theme_constant_override("icon_max_width", 18)
	UIMotion.enter_page(self); UIMotion.stagger_children(choices, 0.06)
