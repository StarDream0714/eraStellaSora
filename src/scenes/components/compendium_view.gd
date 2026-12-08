class_name CompendiumView
extends Control

const CAT_SHORT := {"core": "核心", "employee": "员工"}
const CAT_FULL := {"core": "核心潜能", "employee": "员工专属"}
const CAT_HINT := {"core": "核心潜能：三选一核心奖励，同分支互斥", "employee": "员工专属：同行员工剧情完成后解锁"}
const BRANCH_NAMES := ["普攻分支", "主技分支", "辅技分支", "绝招分支"]
const SKILL_KINDS := {"basic": "基础普攻", "main": "主技能", "sub": "辅助技能", "ultimate": "绝招", "extra": "额外技能"}
const SECTION_TITLES := {"skills": "技能图鉴", "chips": "秘纹图鉴", "potentials": "潜能图鉴"}
const FILTER_DEFS := {
	"potentials": [["全部", "all"], ["核心潜能", "core"], ["通用潜能", "general"], ["员工专属", "employee"]],
	"skills": [["全部", "all"], ["默认技能", "default"], ["额外技能", "extra"]],
}

var c: GameController
var mode: String = "potentials"
var selected_partner: String = ""
var filter_key: String = "all"
var selected_id: int = -1
var items: Array = []
var list_scroll: ScrollContainer = null
var item_buttons: Dictionary = {}
var detail_box: ScrollContainer = null
var detail_vbox: VBoxContainer = null

func setup(ctrl: GameController, catalog_mode: String) -> void:
	c = ctrl
	mode = catalog_mode if catalog_mode in ["potentials", "skills", "chips"] else "potentials"
	if selected_partner == "": selected_partner = c.current_partner_id() if c != null else "laru"
	if selected_partner == "": selected_partner = "laru"
	filter_key = "all"; selected_id = -1; _load_items()
	if not items.is_empty(): selected_id = int((items[0] as Dictionary).get("id", 0))
	_build()

func _load_items() -> void:
	if mode == "skills": items = c.data.skills_for_partner(selected_partner)
	elif mode == "chips": items = c.data.load_table("chips")
	else: mode = "potentials"; items = c.data.potentials_for_partner(selected_partner)

func _switch_partner(pid: String) -> void:
	if pid == selected_partner: return
	selected_partner = pid; _load_items()
	var vis := _filtered_items()
	selected_id = int((vis[0] as Dictionary).get("id", 0)) if not vis.is_empty() else (int((items[0] as Dictionary).get("id", 0)) if not items.is_empty() else -1)
	_build()

func item_count() -> int: return items.size()

static func pot_cat_full(cat: String) -> String: return str(CAT_FULL.get(cat, "通用潜能"))
static func branch_label(g: int) -> String: return BRANCH_NAMES[g] if g >= 0 and g < BRANCH_NAMES.size() else ""
static func skill_kind_text(k: String) -> String: return str(SKILL_KINDS.get(k, "技能"))

static func run_pot_lv(c_ref: GameController, pid: int) -> int:
	return int(c_ref.run.potentials.get(str(pid), c_ref.run.potentials.get(pid, 0))) if c_ref != null and c_ref.run != null else 0

static func run_chip_count(c_ref: GameController, cid: int) -> int:
	return int(c_ref.run.chips.get(str(cid), c_ref.run.chips.get(cid, 0))) if c_ref != null and c_ref.run != null else 0

static func skill_run_status(c_ref: GameController, sid: int) -> String:
	if c_ref == null or c_ref.run == null: return ""
	if sid <= 3: return "基础默认技能"
	for x in c_ref.run.equipped_extra_skills:
		if int(x) == sid: return "已装配"
	for x in c_ref.run.unlocked_extra_skills:
		if int(x) == sid: return "已习得（未装配）"
	return "未习得"

func _filtered_items() -> Array:
	var out: Array = []
	for e in items:
		var r := e as Dictionary
		if mode == "potentials" and filter_key != "all" and str(r.get("category", "general")) != filter_key: continue
		if mode == "skills":
			var sid := int(r.get("id", 0))
			if (filter_key == "default" and sid > 3) or (filter_key == "extra" and sid <= 3): continue
		out.append(r)
	return out

func _owned_count() -> int:
	if c == null or c.run == null: return 0
	if mode == "skills":
		var seen := {0: true, 1: true, 2: true, 3: true}
		for x in c.run.unlocked_extra_skills:
			if int(x) > 0: seen[int(x)] = true
		for x in c.run.equipped_extra_skills:
			if int(x) > 0: seen[int(x)] = true
		return seen.size()
	var n := 0
	for e in items:
		var id := int((e as Dictionary).get("id", 0))
		if (run_pot_lv(c, id) if mode == "potentials" else run_chip_count(c, id)) > 0: n += 1
	return n

func _item_summary(r: Dictionary) -> String:
	var id := int(r.get("id", 0))
	if mode == "potentials":
		var txt := "%s\n分类：%s ｜ 上限 LV %d\n%s" % [str(r.get("name", "")), pot_cat_full(str(r.get("category", "general"))), int(r.get("max_lv", r.get("max_level", 1))), str(r.get("desc", "")).replace("%", "％")]
		var lv := run_pot_lv(c, id)
		return txt + ("\n本局持有 LV %d" % lv if lv > 0 else "")
	if mode == "skills":
		return "%s\n%s\n%s" % [GambitFormatter.skill_label(c.data, id, selected_partner), skill_kind_text(str(r.get("kind", ""))), str(r.get("desc", "")).replace("%", "％")]
	return "%s\n规则简称：%s\n%s" % [str(r.get("name", "")), str(r.get("short_desc", "")).replace("%", "％"), str(r.get("full_desc", "")).replace("%", "％")]

func _make_item_button(r: Dictionary) -> Button:
	var id := int(r.get("id", 0))
	var b := UI.btn(null, "", func() -> void: select_item(id), "PrimaryButton" if id == selected_id else "SecondaryButton", Vector2(0, 44), true)
	b.name = "CompendiumItem%d" % id; b.tooltip_text = _item_summary(r)
	var pad := MarginContainer.new(); pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", 8); pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 4); pad.add_theme_constant_override("margin_bottom", 4); b.add_child(pad)
	var h := UI.hbox(pad, 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mode == "potentials":
		var cat := str(r.get("category", "general"))
		h.add_child(UIIcons.make_potential_badge(cat == "core", 30, cat, selected_partner, id))
		UI.ellipsis_lbl(h, str(r.get("name", "")))
		var lv := run_pot_lv(c, id)
		h.add_child(UIIcons.make_pill("LV %d" % lv, "star", UITheme.GREEN_SOFT, UITheme.GREEN) if lv > 0 else UIIcons.make_pill(str(CAT_SHORT.get(cat, "通用")), "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN))
	elif mode == "skills":
		var cd := int(r.get("cd", 0))
		h.add_child(UIIcons.make_skill_badge(id, 32, selected_partner))
		UI.ellipsis_lbl(h, GambitFormatter.skill_label(c.data, id, selected_partner))
		h.add_child(UIIcons.make_pill("CD %d" % cd if cd > 0 else "无CD", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
		if skill_run_status(c, id) == "已装配": h.add_child(UIIcons.make_pill("已装配", "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	else:
		h.add_child(UI.chip_thumb(id)); UI.ellipsis_lbl(h, str(r.get("name", "")))
		if bool(r.get("is_bond_exclusive", false)): h.add_child(UIIcons.make_pill("羁绊", "heart", UITheme.GOLD_SOFT, UITheme.GOLD))
		else:
			var cnt := run_chip_count(c, id)
			if cnt > 0: h.add_child(UIIcons.make_pill("×%d" % cnt, "puzzle", UITheme.GREEN_SOFT, UITheme.GREEN))
	item_buttons[id] = b; return b

func _build() -> void:
	UI.clear(self); size_flags_horizontal = Control.SIZE_EXPAND_FILL; size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(920, 420); list_scroll = null; item_buttons.clear(); detail_box = null; detail_vbox = null
	var outer := UI.vbox(self, 8, true, true); outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var top := UI.hbox(outer, 8)
	var title := str(SECTION_TITLES.get(mode, "潜能图鉴"))
	top.add_child(UIIcons.make_section_header(title, "book-open-variant", UITheme.GOLD, 20))
	top.add_child(UIIcons.make_pill("共 %d 项" % items.size(), "format-list-bulleted", UITheme.AZURE_SOFT, UITheme.CYAN))
	if c != null and c.run != null: top.add_child(UIIcons.make_pill("本局持有 %d 项" % _owned_count(), "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	UI.spacer(top)
	for pair in (FILTER_DEFS.get(mode, []) as Array):
		var fk := str((pair as Array)[1])
		UI.btn(top, str((pair as Array)[0]), func() -> void: set_filter(fk), "PrimaryButton" if fk == filter_key else "SecondaryButton", Vector2(96, 32))
	var ebar := UI.hbox(outer, 4, BoxContainer.ALIGNMENT_BEGIN, true); ebar.name = "ElementQuickBar"
	var cap := UI.lbl(ebar, "六属性速查（悬停看详情）", 12, UITheme.MUTED, false)
	cap.mouse_filter = Control.MOUSE_FILTER_STOP; cap.tooltip_text = ElementSystem.build_all_elements_summary(); cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for elem in ElementSystem.ELEMENTS: ebar.add_child(UIIcons.make_element_pill(str(elem), true))
	if mode in ["potentials", "skills"]:
		outer.add_child(UI.partner_bar(c.data, selected_partner, _switch_partner, "", "查看 %s 的" + title))
	var split := UI.hbox(outer, 12, BoxContainer.ALIGNMENT_BEGIN, true, true)
	var lp := UI.panel(split, "CardPanel", false, true, Vector2(370, 0), true)
	var ls := UI.scroll_vbox(lp, 4); list_scroll = ls[0] as ScrollContainer; list_scroll.name = "list_scroll"
	var lv := ls[1] as VBoxContainer
	var vis := _filtered_items()
	for e in vis: lv.add_child(_make_item_button(e as Dictionary))
	if vis.is_empty(): UI.lbl(lv, "该筛选下暂无条目", 0, UITheme.MUTED)
	var rp := UI.panel(split, "CardPanel", true, true, Vector2.ZERO, true)
	var rs := UI.scroll_vbox(rp, 6); detail_box = rs[0] as ScrollContainer; detail_box.name = "detail_box"
	detail_vbox = rs[1] as VBoxContainer; _render_detail()

func set_filter(fk: String) -> void:
	filter_key = fk; var vis := _filtered_items(); var keep := false
	for e in vis:
		if int((e as Dictionary).get("id", 0)) == selected_id: keep = true; break
	if not keep and not vis.is_empty(): selected_id = int((vis[0] as Dictionary).get("id", 0))
	_build()

func select_item(id: int) -> void:
	var keep := list_scroll.scroll_vertical if list_scroll != null else 0
	selected_id = id
	for k in item_buttons.keys():
		var b := item_buttons[k] as Button
		if b != null: b.theme_type_variation = "PrimaryButton" if int(k) == selected_id else "SecondaryButton"
	_render_detail()
	if list_scroll != null: list_scroll.scroll_vertical = keep

func _find_item(id: int) -> Dictionary:
	if mode == "skills": return c.data.skill_for_partner(selected_partner, id)
	if mode == "chips": return c.data.chip_by_id(id)
	return c.data.potential_for_partner(selected_partner, id)

func _render_detail() -> void:
	if detail_vbox == null: return
	UI.clear(detail_vbox)
	var row := _find_item(selected_id)
	if row.is_empty():
		if items.is_empty(): UI.lbl(detail_vbox, "暂无图鉴条目", 0, UITheme.MUTED); return
		row = items[0] as Dictionary; selected_id = int(row.get("id", 0))
	if mode == "skills": render_skill_detail(detail_vbox, c, selected_partner, row)
	elif mode == "chips": render_chip_detail(detail_vbox, c, row)
	else: render_potential_detail(detail_vbox, c, selected_partner, row, false, true)

static func _effect_panel(parent: Node, heading: String, body_text: String) -> void:
	var p := UI.panel(parent, "SubPanel", true); var v := UI.vbox(p, 6)
	v.add_child(UIIcons.make_section_header(heading, "text-box-outline", UITheme.GOLD, 16))
	UI.lbl(v, body_text.replace("%", "％"), 15, UITheme.TEXT, true, true)

static func render_potential_detail(box: VBoxContainer, c_ref: GameController, partner_id: String, row: Dictionary, show_unowned: bool = false, show_hint: bool = false) -> void:
	var pid := int(row.get("id", 0)); var cat := str(row.get("category", "general"))
	var top := UI.panel(box, "SubPanel"); var h := UI.hbox(top, 12)
	h.add_child(UIIcons.make_potential_badge(cat == "core", 72, cat, partner_id, pid))
	var info := UI.vbox(h, 5, true)
	UI.lbl(info, str(row.get("name", "潜能%d" % pid)), 22, UITheme.GOLD, true, true)
	var pills := UI.flow(info, 6, 6); pills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pills.add_child(UIIcons.make_pill(pot_cat_full(cat), "star-four-points", UITheme.GOLD_SOFT if cat == "core" else UITheme.AZURE_SOFT, UITheme.GOLD if cat == "core" else UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("上限 LV %d" % int(row.get("max_lv", row.get("max_level", 1))), "star", UITheme.AZURE_SOFT, UITheme.CYAN))
	if cat == "core":
		var br := branch_label(int(row.get("mutex_group", -1)))
		if br != "": pills.add_child(UIIcons.make_pill(br, "source-branch", UITheme.AZURE_SOFT, UITheme.CYAN))
	var lv := run_pot_lv(c_ref, pid)
	if lv > 0: pills.add_child(UIIcons.make_pill("本局持有 LV %d" % lv, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	elif show_unowned: pills.add_child(UIIcons.make_pill("本局未持有", "lock", UITheme.SUB, UITheme.MUTED))
	_effect_panel(box, "效果说明", str(row.get("desc", "")))
	if show_hint: UI.lbl(box, str(CAT_HINT.get(cat, "通用潜能：最高叠加至 LV 3")), 13, UITheme.MUTED, true, true)

static func render_skill_detail(box: VBoxContainer, c_ref: GameController, partner_id: String, row: Dictionary, full_stats: bool = true) -> void:
	var sid := int(row.get("id", 0)); var cd := int(row.get("cd", 0))
	var top := UI.panel(box, "SubPanel"); var h := UI.hbox(top, 12)
	h.add_child(UIIcons.make_skill_badge(sid, 70, partner_id))
	var info := UI.vbox(h, 5, true)
	UI.lbl(info, GambitFormatter.skill_label(c_ref.data, sid, partner_id), 22, UITheme.GOLD, true, true)
	var pills := UI.flow(info, 6, 6); pills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pills.add_child(UIIcons.make_pill(skill_kind_text(str(row.get("kind", ""))), "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("冷却 %d 回合" % cd if cd > 0 else "无冷却", "timer-outline", UITheme.AZURE_SOFT, UITheme.CYAN))
	if int(row.get("multiplier", 0)) > 0: pills.add_child(UIIcons.make_pill("总倍率 %d％" % int(row["multiplier"]), "chart-line", UITheme.GOLD_SOFT, UITheme.GOLD))
	if full_stats and int(row.get("hits", 0)) > 0: pills.add_child(UIIcons.make_pill("%d 段" % int(row["hits"]), "format-list-numbered", UITheme.AZURE_SOFT, UITheme.CYAN))
	if int(row.get("energy_gain", 0)) > 0: pills.add_child(UIIcons.make_pill("回能 +%d" % int(row["energy_gain"]), "lightning-bolt", UITheme.GREEN_SOFT, UITheme.GREEN))
	if full_stats and int(row.get("ignore_def_pct", 0)) > 0: pills.add_child(UIIcons.make_pill("无视防御 %d％" % int(row["ignore_def_pct"]), "shield-off", UITheme.RED_SOFT, UITheme.RED))
	var st := skill_run_status(c_ref, sid)
	if st != "":
		var g := st == "已装配" or st == "基础默认技能"
		var ic := "check-circle" if g else ("lock-open" if st == "已习得（未装配）" else "lock")
		pills.add_child(UIIcons.make_pill(st, ic, UITheme.GREEN_SOFT if g else (UITheme.AZURE_SOFT if st == "已习得（未装配）" else UITheme.SUB), UITheme.GREEN if g else (UITheme.CYAN if st == "已习得（未装配）" else UITheme.MUTED)))
	_effect_panel(box, "技能详情", str(row.get("desc", "")))

static func render_chip_detail(box: VBoxContainer, c_ref: GameController, row: Dictionary, vertical: bool = false, show_unowned: bool = false) -> void:
	var cid := int(row.get("id", 0)); var top := UI.panel(box, "SubPanel")
	var lay: BoxContainer = UI.vbox(top, 12) if vertical else UI.hbox(top, 12)
	var af := UI.panel(lay, "SubPanel", false, false, Vector2(240, 150), true)
	if vertical: af.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.tex(af, UIIcons.chip_texture(cid), Vector2(240, 150))
	var info := UI.vbox(lay, 5, true)
	UI.lbl(info, str(row.get("name", "秘纹%d" % cid)), 22, UITheme.GOLD, true, true)
	var pills := UI.flow(info, 6, 6); pills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pills.add_child(UIIcons.make_pill("持有上限 %d" % int(row.get("max_own", 1)), "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	pills.add_child(UIIcons.make_pill("羁绊专属秘纹", "heart", UITheme.GOLD_SOFT, UITheme.GOLD) if bool(row.get("is_bond_exclusive", false)) else UIIcons.make_pill("常规秘纹", "puzzle", UITheme.AZURE_SOFT, UITheme.CYAN))
	var cnt := run_chip_count(c_ref, cid)
	if cnt > 0: pills.add_child(UIIcons.make_pill("本局持有 ×%d" % cnt, "check-circle", UITheme.GREEN_SOFT, UITheme.GREEN))
	elif show_unowned: pills.add_child(UIIcons.make_pill("本局未持有", "lock", UITheme.SUB, UITheme.MUTED))
	UI.lbl(info, "规则简称：%s" % str(row.get("short_desc", "")).replace("%", "％"), 14, UITheme.MUTED, true, true)
	_effect_panel(box, "秘纹效果", str(row.get("full_desc", "")))
