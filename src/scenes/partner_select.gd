extends Control

const ModalFrameScene := preload("res://src/scenes/components/modal_frame.tscn")
const SKILL_SHORT := {0: "普", 1: "主", 2: "辅", 3: "绝"}
const SKILL_FULL := {0: "普攻", 1: "主技能", 2: "辅技能", 3: "绝招"}
const BRANCH_TITLES := ["普攻分支", "主技分支", "辅技分支", "绝招分支"]
const BRANCH_ICONS := ["sword-cross", "flash", "auto-fix", "star-four-points"]

var c: GameController
var selected_partner: String = "laru"
var details_content: VBoxContainer = null
var portrait_art: Control = null
var english_pill_host: HBoxContainer = null
var footer_info: HBoxContainer = null
var switch_buttons: Dictionary = {}
var cta_button: Button = null

func setup(ctrl: GameController) -> void:
	c = ctrl
	var ids: Array[String] = []
	if c != null and c.data != null:
		for raw in c.data.partners():
			var pid := str((raw as Dictionary).get("id", ""))
			if pid != "" and not ids.has(pid): ids.append(pid)
	if ids.is_empty(): ids.append("laru")
	selected_partner = c.pending_partner_id if c != null and ids.has(c.pending_partner_id) else ids[0]
	_build_shell(); _refresh_switch_styles(); _refresh_portrait(); _populate_details()
	if c != null: c.play_bgm(str(c.data.partner_by_id(selected_partner).get("bgm", "partner_laru")))
	UIMotion.enter_page(self)

func _accent(p: Dictionary) -> Color:
	var raw := str(p.get("accent_color", "")); return Color(raw) if raw != "" else UITheme.GOLD

func _switch_sb(chosen: bool, ac: Color, hov: bool) -> StyleBoxFlat:
	if chosen:
		return UI.box(Color.WHITE.lerp(ac, 0.16 if hov else 0.11), ac, 14, 6, 4, 2, 6, Color(ac, 0.18), 2)
	return UI.box(Color(0.95, 0.98, 1.0, 1.0) if hov else Color(1.0, 1.0, 1.0, 0.94), Color(ac, 0.55) if hov else UITheme.BORDER, 14, 6, 4)

func _build_shell() -> void:
	var v := UI.page_shell(self, "title", 24, 10, 6, "PartnerMargins"); v.name = "PartnerRoot"
	var header := UI.hbox(v, 12); header.name = "PartnerHeader"
	UI.vbox(header, 1, true).add_child(UIIcons.make_section_header("选择星塔搭档", "account-group", UITheme.GOLD, 26))
	var strip := UI.hbox(v, 8); strip.name = "PartnerSwitchStrip"
	for raw in c.data.partners():
		var p := raw as Dictionary; var pid := str(p.get("id", "laru")); var ac := _accent(p)
		var b := UI.btn(strip, "", func() -> void: _select_partner(pid), "", Vector2(0, 64), true)
		b.name = "PartnerSwitch_%s" % pid; b.clip_contents = true; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var pad := MarginContainer.new(); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(pad); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.add_theme_constant_override("margin_left", 8); pad.add_theme_constant_override("margin_right", 8)
		pad.add_theme_constant_override("margin_top", 6); pad.add_theme_constant_override("margin_bottom", 6)
		var h := UI.hbox(pad, 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var av := UI.panel(h, "", false, false, Vector2(40, 40), true); av.size_flags_vertical = Control.SIZE_SHRINK_CENTER; av.mouse_filter = Control.MOUSE_FILTER_IGNORE
		av.add_theme_stylebox_override("panel", UI.box(Color.WHITE.lerp(ac, 0.10), Color(ac, 0.45), 999, 0, 0))
		UI.tex(av, UIIcons.partner_avatar_texture(pid), Vector2(40, 40), true)
		var info := UI.vbox(h, 1, true); info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.lbl(info, str(p.get("name", "")), 16, UITheme.TEXT, true, true)
		var ep := UIIcons.make_element_pill(ElementSystem.normalize(str(p.get("element", ""))), true); ep.mouse_filter = Control.MOUSE_FILTER_PASS; info.add_child(ep)
		switch_buttons[pid] = b

	var mid := UI.hbox(v, 18, BoxContainer.ALIGNMENT_BEGIN, false, true); mid.name = "PartnerMain"
	var pcard := UI.panel(mid, "CardPanel", false, true, Vector2(340, 0), true); pcard.name = "PortraitPedestal"
	var pv := UI.vbox(pcard, 8)
	english_pill_host = UI.hbox(pv, 4, BoxContainer.ALIGNMENT_CENTER); english_pill_host.name = "EnglishTagHost"
	var ped := UI.panel(pv, "SubPanel", false, true, Vector2.ZERO, true); ped.name = "RadiantPedestal"
	ped.add_theme_stylebox_override("panel", UI.box(Color(0.93, 0.97, 1.0, 0.92), UITheme.BORDER, 18, 6, 6, 1, 16, Color(0.18, 0.48, 0.94, 0.15), 5))
	portrait_art = Control.new(); portrait_art.name = "PartnerPortrait"; portrait_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_art.size_flags_vertical = Control.SIZE_EXPAND_FILL; portrait_art.clip_contents = true; portrait_art.mouse_filter = Control.MOUSE_FILTER_IGNORE; ped.add_child(portrait_art)
	footer_info = UI.hbox(pv, 6, BoxContainer.ALIGNMENT_CENTER); footer_info.name = "PortraitFooter"

	var dcard := UI.panel(mid, "CardPanel", true, true, Vector2.ZERO, true); dcard.name = "DetailsPanel"
	details_content = UI.vbox(dcard, 4, true, true); details_content.name = "DetailsContent"

	var bot := UI.hbox(v, 10, BoxContainer.ALIGNMENT_CENTER); bot.name = "PartnerBottomBar"
	UI.btn(bot, "返回白色房间" if c != null and c.departing else "返回魔王设定", func() -> void:
		if c == null: return
		if c.departing: c.show_white_room()
		else: c.show_maou_setup()
	, "SecondaryButton", Vector2(180, 40))
	UI.btn(bot, "查看潜能", _on_view_potentials_pressed, "SecondaryButton", Vector2(140, 40))
	cta_button = UI.btn(bot, "", func() -> void:
		if c != null: c.pending_partner_id = selected_partner; c.show_employee_select()
	, "AccentButton", Vector2(300, 40))
	_update_cta()

func _select_partner(pid: String) -> void:
	if c == null or c.data.partner_by_id(pid).is_empty(): return
	selected_partner = pid
	c.play_bgm(str(c.data.partner_by_id(pid).get("bgm", "partner_laru")))
	_refresh_switch_styles(); _refresh_portrait(); _populate_details()

func _refresh_switch_styles() -> void:
	if c == null: return
	for raw in c.data.partners():
		var p := raw as Dictionary; var pid := str(p.get("id", "")); var ac := _accent(p)
		var b := switch_buttons.get(pid) as Button
		if b == null: continue
		var ch := pid == selected_partner
		var n := _switch_sb(ch, ac, false); var hv := _switch_sb(ch, ac, true)
		b.add_theme_stylebox_override("normal", n); b.add_theme_stylebox_override("pressed", n)
		b.add_theme_stylebox_override("hover", hv); b.add_theme_stylebox_override("focus", hv)

func _refresh_portrait() -> void:
	if c == null or portrait_art == null: return
	var p := c.data.partner_by_id(selected_partner); var ac := _accent(p)
	PortraitLoader.apply_portrait(portrait_art, selected_partner, str(p.get("name", "")), "星塔搭档")
	if english_pill_host != null:
		UI.clear(english_pill_host)
		english_pill_host.add_child(UIIcons.make_pill(str(p.get("english_tag", "")), "star-four-points", Color.WHITE.lerp(ac, 0.12), ac, Color(ac, 0.35)))
	if footer_info != null:
		UI.clear(footer_info); footer_info.visible = false

func _fill(text: String, p: Dictionary) -> String:
	var mn := c.pending_master_name if c != null else "魔王"
	return text.replace("{master_name}", mn).replace("{partner_name}", str(p.get("name", ""))).replace("%", "％")

func _populate_details() -> void:
	if details_content == null or c == null: return
	UI.clear(details_content)
	var p := c.data.partner_by_id(selected_partner); var ac := _accent(p); var pname := str(p.get("name", ""))
	var hdr := UI.hbox(details_content, 10, BoxContainer.ALIGNMENT_CENTER)
	var nb := UI.vbox(hdr, 0, true)
	UI.lbl(nb, pname, 26, ac, true, true)
	var elem := ElementSystem.normalize(str(p.get("element", ""))); var es := ElementSystem.spec(elem)
	var ec := UI.panel(details_content, "", true); ec.name = "ElementSynergyCard"; ec.mouse_filter = Control.MOUSE_FILTER_STOP
	ec.tooltip_text = ElementSystem.build_element_tooltip(elem)
	ec.add_theme_stylebox_override("panel", UI.box(es["bg"] as Color, es["border"] as Color, 10, 8, 8))
	var ecr := UI.hbox(ec, 10); ecr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ecr.add_child(UIIcons.make_element_pill(elem, false))
	var ecol := UI.vbox(ecr, 2, true); ecol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(ecol, "破韧效果 —— %s" % str(es["break_short"]), 13, es["fg"] as Color, true, true).mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.lbl(ecol, "魔王指令协同 —— %s" % str(es["cmd_short"]), 12, es["fg"] as Color, true, true).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arow := UI.hbox(details_content, 6)
	for raw in (p.get("archetypes", []) as Array):
		var a := raw as Dictionary
		arow.add_child(UIIcons.make_pill(str(a.get("name", "")), str(a.get("icon", "star-four-points")), Color(str(a.get("bg", "#E5F1FF"))), Color(str(a.get("fg", "#1E6CE0"))), Color(str(a.get("border", "#1E6CE04D"))), str(a.get("tooltip", ""))))
	var ip := UI.panel(details_content, ""); ip.add_theme_stylebox_override("panel", UI.box(Color.WHITE.lerp(ac, 0.05), Color(ac, 0.18), 10, 8, 8))
	var iv := UI.vbox(ip, 2)
	UI.lbl(iv, _fill(str(p.get("intro", "")), p), 13, UITheme.TEXT, true, true)
	UI.lbl(iv, _fill(str(p.get("quote", "")), p), 13, ac, true, true)
	var mech: Dictionary = p.get("mechanic", {}) as Dictionary
	if not mech.is_empty():
		var mp := UI.panel(details_content, ""); mp.add_theme_stylebox_override("panel", UI.box(UITheme.SUB, UITheme.BORDER, 10, 8, 8))
		var mv := UI.vbox(mp, 2); var mh := UI.hbox(mv, 6)
		mh.add_child(UIIcons.make_icon("auto-fix", 16, ac))
		UI.lbl(mh, "核心机制 · %s" % str(mech.get("field_name", "")), 15, ac, true, true)
		mh.add_child(UIIcons.make_pill("%s上限 %d" % [str(mech.get("stack_name", "层数")), int(mech.get("stack_max", 5))], "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD))
		UI.lbl(mv, str(mech.get("summary", "")).replace("%", "％"), 13, UITheme.TEXT, true, true)
	details_content.add_child(UIIcons.make_section_header("基础面板", "shield", UITheme.GOLD, 16))
	var st := c.data.partner_stats(selected_partner); var mhp := int(st.get("max_hp", st.get("hp", 1)))
	var grid := GridContainer.new(); grid.columns = 4; grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6); grid.add_theme_constant_override("v_separation", 5); details_content.add_child(grid)
	for def in [
		["HP", "%d/%d" % [int(st.get("hp", mhp)), mhp], "heart", UITheme.GREEN],
		["攻击", str(int(st.get("atk", 0))), "sword-cross", UITheme.RED],
		["防御", str(int(st.get("def", 0))), "shield", UITheme.CYAN],
		["速度", str(int(st.get("spd", 0))), "flash", UITheme.GOLD],
		["暴击", "%d％" % int(st.get("crit", 0)), "star-four-points", UITheme.GOLD],
		["暴伤", "%d％" % int(st.get("critdmg", 0)), "auto-fix", UITheme.RED],
		["能量", str(int(st.get("en_max", 0))), "creation", UITheme.CYAN],
	]:
		var bp := UI.panel(grid, "", true, false, Vector2(0, 30)); bp.add_theme_stylebox_override("panel", UI.box(UITheme.SUB, UITheme.BORDER, 8, 8, 4))
		var bh := UI.hbox(bp, 4); bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bh.add_child(UIIcons.make_icon(str(def[2]), 14, def[3] as Color))
		UI.lbl(bh, str(def[0]), 12, UITheme.MUTED, false)
		UI.lbl(bh, str(def[1]), 13, def[3] as Color, false, true, HORIZONTAL_ALIGNMENT_RIGHT)
	details_content.add_child(UIIcons.make_section_header("默认技能（点击查看具体数值）", "flash", UITheme.GOLD, 16))
	var srow := UI.hbox(details_content, 6, BoxContainer.ALIGNMENT_BEGIN, true)
	for sid in range(4):
		var sk := c.data.skill_for_partner(selected_partner, sid)
		if sk.is_empty(): continue
		var b := UI.btn(srow, "", _on_skill_pressed.bind(sid), "SecondaryButton", Vector2(0, 50), true); b.clip_contents = true
		var tail := "消耗全部能量" if sid == 3 else "能量 +%d" % int(sk.get("energy_gain", 0))
		b.tooltip_text = "%s（%s）　倍率 %s ｜ CD %d ｜ %s" % [str(sk.get("name", "技能")), str(SKILL_SHORT.get(sid, "技")), _fmt_mults(sk.get("hit_multipliers", [])), int(sk.get("cd", 0)), tail]
		var pad := MarginContainer.new(); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(pad); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.add_theme_constant_override("margin_left", 4); pad.add_theme_constant_override("margin_right", 4)
		pad.add_theme_constant_override("margin_top", 3); pad.add_theme_constant_override("margin_bottom", 3)
		var sh := UI.hbox(pad, 7); sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sh.add_child(UIIcons.make_skill_badge(sid, 40, selected_partner))
		var si := UI.vbox(sh, 0, true); si.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.lbl(si, str(sk.get("name", "技能")), 13, UITheme.TEXT, true, true)
		UI.lbl(si, "%s · CD %d · %s" % [str(SKILL_SHORT.get(sid, "技")), int(sk.get("cd", 0)), tail], 11, UITheme.MUTED, true, true)
	_update_cta()

func _on_skill_pressed(sid: int) -> void:
	var sk := c.data.skill_for_partner(selected_partner, sid)
	if sk.is_empty(): return
	var tf := str(SKILL_FULL.get(sid, "技能"))
	var fr := _open_modal("技能详情 · %s（%s）" % [str(sk.get("name", "技能")), tf], Vector2(600, 380))
	if fr == null: return
	var head := UI.hbox(fr.body, 10); head.add_child(UIIcons.make_skill_badge(sid, 48, selected_partner))
	var hi := UI.vbox(head, 2, true); UI.lbl(hi, str(sk.get("name", "技能")), 20, UITheme.GOLD, true, true); UI.lbl(hi, "类型：%s" % tf, 14, UITheme.TEXT)
	UI.lbl(fr.body, "倍率：%s" % _fmt_mults(sk.get("hit_multipliers", [])), 15, UITheme.GOLD)
	UI.lbl(fr.body, "冷却：%d 回合" % int(sk.get("cd", 0)), 15, UITheme.TEXT)
	UI.lbl(fr.body, "释放条件：当前能量达到能量上限" if sid == 3 else "能量获取：+%d" % int(sk.get("energy_gain", 0)), 15, UITheme.CYAN)
	UI.lbl(fr.body, "技能效果：", 15, UITheme.GOLD); UI.lbl(fr.body, str(sk.get("desc", "")).replace("%", "％"), 14, UITheme.TEXT)

func _on_view_potentials_pressed() -> void:
	if c == null: return
	var fr := _open_modal("%s · 核心潜能一览" % c.data.partner_name(selected_partner), Vector2(920, 580))
	if fr == null: return
	var groups := [[], [], [], []]
	for raw in c.data.potentials_for_partner(selected_partner):
		var pot := raw as Dictionary
		if str(pot.get("category", "")) == "core":
			var g := int(pot.get("mutex_group", -1))
			if g >= 0 and g < 4: (groups[g] as Array).append(pot)
	for gi in range(4):
		var gp := groups[gi] as Array
		if gp.is_empty(): continue
		var gh := UI.hbox(fr.body, 8)
		gh.add_child(UIIcons.make_section_header("%s · %s" % [BRANCH_TITLES[gi], str(c.data.skill_for_partner(selected_partner, gi).get("name", "技能%d" % gi))], BRANCH_ICONS[gi], UITheme.GOLD, 17))
		UI.spacer(gh); gh.add_child(UIIcons.make_pill("同分支三选一互斥", "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
		for pot in gp:
			var pd := pot as Dictionary; var h := UI.hbox(UI.panel(fr.body, "SubPanel", true), 9)
			h.add_child(UIIcons.make_potential_badge(true, 42, "core", selected_partner, int(pd.get("id", -1))))
			var inf := UI.vbox(h, 2, true); var tr := UI.hbox(inf, 8)
			UI.lbl(tr, str(pd.get("name", "")), 15, UITheme.GOLD, true, true)
			tr.add_child(UIIcons.make_pill("核心潜能", "star", UITheme.GOLD_SOFT, UITheme.GOLD))
			UI.lbl(inf, str(pd.get("desc", "")).replace("%", "％"), 13, UITheme.TEXT, true, true)

func _open_modal(title: String, sz: Vector2) -> ModalFrame:
	if c == null: return null
	if c.active_modal != null and is_instance_valid(c.active_modal): c.active_modal.close()
	var fr := ModalFrameScene.instantiate() as ModalFrame
	c.page_root.add_child(fr); fr.setup(c, title, sz); c.active_modal = fr
	fr.closed.connect(func() -> void:
		if c != null and c.active_modal == fr: c.active_modal = null
	)
	return fr

func _fmt_mults(raw: Variant) -> String:
	if not (raw is Array) or (raw as Array).is_empty(): return "—"
	var vals: Array[int] = []
	for x in (raw as Array): vals.append(int(x))
	var same := vals.size() > 1
	for x in vals:
		if x != vals[0]: same = false; break
	if same: return "%d％×%d" % [vals[0], vals.size()]
	var parts: Array[String] = []
	for x in vals: parts.append("%d％" % x)
	return "+".join(parts)

func _update_cta() -> void:
	if cta_button != null and c != null: cta_button.text = "以 %s 为搭档继续" % c.data.partner_name(selected_partner)
