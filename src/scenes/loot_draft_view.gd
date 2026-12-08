extends Control

const KIND_META := {
	"core": ["核心潜能", "star-four-points", UITheme.GOLD, UITheme.GOLD_SOFT],
	"general": ["通用潜能", "star", UITheme.CYAN, UITheme.AZURE_SOFT],
	"chip": ["5★ 秘纹", "auto-fix", UITheme.GOLD, UITheme.GOLD_SOFT],
	"extra": ["额外技能", "lightning-bolt", UITheme.CYAN, UITheme.AZURE_SOFT],
}
const ERR_TEXT := {"not_enough_coins": "辉光币不足", "no_alternative_group": "暂无其他可切换候选，未扣除辉光币", "empty_pool": "当前池无可刷新选项"}

var c: GameController
var selected: int = -1
var options: Array[int] = []
var cards: Array[PanelContainer] = []
var hint: Label = null
var hint_text: String = ""

func setup(ctrl: GameController) -> void:
	c = ctrl; hint_text = ""; options = c.current_draft_options(); selected = _restore_selection(); _build()

func _restore_selection() -> int:
	if options.is_empty(): return -1
	return c.pending_draft_selected if options.has(c.pending_draft_selected) else options[0]

func _pid() -> String: return c.current_partner_id() if c != null else "laru"

func _build() -> void:
	cards.clear(); hint = null
	var v := UI.page_shell(self, "tower", 24, 14, 10)
	var k := c.loot_kind(); var km: Array = KIND_META.get(k, ["战利品", "star-four-points", UITheme.GOLD, UITheme.GOLD_SOFT]) as Array
	var kbadge := str(km[0]); var kicon := str(km[1]); var kcol := km[2] as Color; var ksoft := km[3] as Color
	var head := UI.hbox(v, 10)
	head.add_child(UIIcons.make_section_header("战利品三选一", "star-four-points", UITheme.GOLD, 28)); UI.spacer(head)
	head.add_child(UIIcons.make_pill(kbadge, kicon, ksoft, kcol))
	UI.lbl(v, "从三份星光馈赠中选择一份；稀有秘纹与潜能会直接强化本轮构筑。", 14, UITheme.MUTED, false)
	if not options.has(selected): selected = options[0] if not options.is_empty() else -1
	var row := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true); row.name = "DraftCards"
	if options.is_empty():
		var el := UI.lbl(row, "当前没有可选的奖励。\n点击「跳过」继续旅程。", 16, UITheme.MUTED, true, true, HORIZONTAL_ALIGNMENT_CENTER)
		el.name = "DraftEmptyHint"; el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; el.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pid := _pid()
	for id in options:
		var card := UI.panel(row, "CardPanel", true, true, Vector2(360, 0), true); card.mouse_filter = Control.MOUSE_FILTER_STOP
		var cv := UI.vbox(card, 6, true, true)
		var ar := UI.hbox(cv, 4, BoxContainer.ALIGNMENT_CENTER)
		if k == "chip":
			var af := UI.panel(ar, "SubPanel", false, false, Vector2(300, 175), true); af.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			UI.tex(af, UIIcons.chip_texture(id), Vector2(300, 175), true)
		elif k == "extra": ar.add_child(UIIcons.make_skill_badge(id, 84))
		else: ar.add_child(UIIcons.make_potential_badge(k == "core", 96, "", pid, id))
		UI.hbox(cv, 4, BoxContainer.ALIGNMENT_CENTER).add_child(UIIcons.make_pill(kbadge, kicon, ksoft, kcol, Color(kcol, 0.28)))
		var item := _item_info(k, pid, id)
		UI.lbl(cv, str(item[0]), 20, UITheme.GOLD); UI.lbl(cv, str(item[1]), 13, UITheme.MUTED, false)
		var dl := UI.lbl(cv, str(item[2]), 13, UITheme.TEXT); dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_set_ignore(cv)
		var cid := id
		var hit := UI.btn(card, "", func() -> void: selected = cid; _refresh(), "")
		hit.name = "CardClick%d" % id; hit.flat = true; hit.focus_mode = Control.FOCUS_NONE
		hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hit.mouse_filter = Control.MOUSE_FILTER_STOP
		cards.append(card)
	hint = UI.lbl(v, hint_text, 0, UITheme.MUTED, false, false, HORIZONTAL_ALIGNMENT_CENTER); hint.visible = hint_text != ""
	var bot := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER)
	UI.btn(bot, "确认选择", func() -> void:
		if selected >= 0: c.confirm_loot(selected)
	, "AccentButton", Vector2(180, 44), false, options.is_empty()).name = "ConfirmLootBtn"
	var ref := UI.btn(bot, "刷新选项（120 辉光币）", _on_refresh, "SecondaryButton", Vector2(220, 44), false, c.run.coins < 120)
	ref.name = "RefreshLootBtn"; ref.icon = UIIcons.coin_texture(); ref.add_theme_constant_override("icon_max_width", 18); ref.set_meta("sfx_key", "coin")
	UI.btn(bot, "跳过", func() -> void: c.confirm_loot(-1), "SecondaryButton", Vector2(120, 44)).name = "SkipLootBtn"
	_refresh(); UIMotion.enter_page(self); UIMotion.stagger_children(row, 0.06)

func _title(id: int) -> String: return str(_item_info(c.loot_kind(), _pid(), id)[0])

func _item_info(k: String, pid: String, id: int) -> Array:
	if k == "core" or k == "general":
		var p := c.data.potential_for_partner(pid, id)
		return [str(p.get("name", "选项 %d" % id)), "LV 0/1" if k == "core" else "LV %d/3" % int(c.run.potentials.get(str(id), 0)), str(p.get("desc", ""))]
	if k == "chip":
		var ch := c.data.chip_by_id(id)
		return [str(ch.get("name", "选项 %d" % id)), "持有 %d/3" % int(c.run.chips.get(str(id), 0)), str(ch.get("full_desc", ""))]
	var sk := c.data.skill_by_id(id)
	return [str(sk.get("name", "选项 %d" % id)), "CD %d ｜ %s" % [int(sk.get("cd", 0)), "已习得" if c.run.unlocked_extra_skills.has(id) else "未习得"] if not sk.is_empty() else "未习得", str(sk.get("desc", ""))]

func _on_refresh() -> void:
	var res := c.refresh_pending_draft()
	if bool(res.get("ok", false)):
		options = c.current_draft_options(); selected = _restore_selection(); hint_text = ""
		if c.shell != null and is_instance_valid(c.shell) and c.shell.hud != null: c.shell.hud.refresh()
		_build()
	else:
		hint_text = str(ERR_TEXT.get(str(res.get("error", "")), "刷新失败"))
		if hint != null and is_instance_valid(hint): hint.text = hint_text; hint.visible = true

func _set_ignore(n: Node) -> void:
	if n is Control: (n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in n.get_children(): _set_ignore(ch)

func _refresh() -> void:
	for i in range(mini(cards.size(), options.size())):
		if is_instance_valid(cards[i]): cards[i].theme_type_variation = "CardPanelSelected" if options[i] == selected else "CardPanel"
	if c != null: c.note_pending_draft_selection(selected)
