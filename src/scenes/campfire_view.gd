extends Control

var c: GameController

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	var v := UI.page_shell(self, "campfire", 24, 14, 12)
	var hh := UI.hbox(UI.panel(v, "CardPanel"), 10)
	hh.add_child(UIIcons.make_section_header("营火休整", "fire", UITheme.GOLD, 28))
	hh.add_child(UIIcons.make_pill("%dF · 星塔营地" % c.run.current_floor, "star-four-points", UITheme.AZURE_SOFT, UITheme.CYAN)); UI.spacer(hh)
	hh.add_child(UIIcons.make_pill("%s HP %d/%d" % [c.current_partner_name(), c.run.hp, c.run.max_hp], "heart", UITheme.RED_SOFT, UITheme.RED))
	hh.add_child(UIIcons.make_pill("好感 %d" % c.run.favor, "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD))
	UI.lbl(v, "火光把星塔的寒气挡在营地之外。选择今晚的休整方式，为下一段旅程积攒力量。", 14, UITheme.MUTED, false)
	var row := UI.hbox(v, 14, BoxContainer.ALIGNMENT_BEGIN, false, true); row.name = "CampfireChoices"

	var heal_cv := _card(row, "heart", UITheme.GREEN, UITheme.GREEN_SOFT, "休息回复", "在温暖的营火旁包扎伤口，让星光慢慢补满旅途的消耗。", [
		["回复 35％ 最大HP", "heart", UITheme.GREEN_SOFT, UITheme.GREEN],
		["%d → %d HP" % [c.run.hp, mini(c.run.max_hp, c.run.hp + c.run.max_hp * 35 / 100)], "heart-pulse", UITheme.RED_SOFT, UITheme.RED],
	], "休整后生命值会立即恢复，适合在首领战前稳住状态。")
	UI.btn(heal_cv, "选择休息", func() -> void: c.campfire_action(1), "AccentButton", Vector2(0, 46))

	var draft_cv := _card(row, "auto-fix", UITheme.GOLD, UITheme.GOLD_SOFT, "潜能/秘纹研习", "就着火光整理星塔赠予的力量，选择一项新的潜能或秘纹。", [
		["核心潜能 3 选 1", "star-four-points", UITheme.GOLD_SOFT, UITheme.GOLD],
		["常规秘纹 3 选 1", "auto-fix", UITheme.AZURE_SOFT, UITheme.CYAN],
	], "核心潜能会改变战斗节奏，常规秘纹则能补强既有构筑。")
	UI.btn(draft_cv, "研习核心潜能", func() -> void: c.campfire_action(2, "core"), "AccentButton", Vector2(0, 40))
	UI.btn(draft_cv, "研习常规秘纹", func() -> void: c.campfire_action(2, "chip"), "SecondaryButton", Vector2(0, 40))

	var talk_cv := _card(row, "star-four-points", UITheme.CYAN, UITheme.AZURE_SOFT, "营火夜谈", "与同行者围火夜谈，让彼此的心意成为下一次出手的底气。", [
		["好感 +15", "account-heart", UITheme.GOLD_SOFT, UITheme.GOLD],
		["下场终伤 +15％", "sword-cross", UITheme.AZURE_SOFT, UITheme.CYAN],
	], "温暖的交谈会留下长久回响，下一场战斗的第一次出手将更加有力。")
	UI.btn(talk_cv, "开始夜谈", func() -> void: c.campfire_action(3), "AccentButton", Vector2(0, 46))
	UIMotion.enter_page(self); UIMotion.stagger_children(row, 0.06)

func _card(row: HBoxContainer, icon: String, col: Color, soft: Color, title: String, intro: String, pills: Array, desc: String) -> VBoxContainer:
	var cv := UI.vbox(UI.panel(row, "CardPanel", true, true, Vector2(360, 0), true), 8, true, true)
	var ban := UI.panel(cv, "", false, false, Vector2(0, 112), true)
	ban.add_theme_stylebox_override("panel", UI.box(soft, Color(col, 0.24), 14, 10, 10, 1, 8, Color(0.12, 0.28, 0.52, 0.08), 3))
	var cc := CenterContainer.new(); ban.add_child(cc); cc.add_child(UIIcons.make_icon(icon, 56, col))
	UI.lbl(cv, title, 22, UITheme.GOLD); UI.lbl(cv, intro, 13, UITheme.TEXT)
	var pr := UI.hbox(cv, 6)
	for pl in pills: pr.add_child(UIIcons.make_pill(str(pl[0]), str(pl[1]), pl[2] as Color, pl[3] as Color))
	UI.lbl(cv, desc, 13, UITheme.MUTED).size_flags_vertical = Control.SIZE_EXPAND_FILL
	return cv
