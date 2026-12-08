class_name UITheme
extends RefCounted

const BG := Color("#EAF3FC")
const CARD := Color(1.0, 1.0, 1.0, 0.95)
const SUB := Color("#F1F7FE")
const BORDER := Color("#C2D8EE")
const TEXT := Color("#1A2B46")
const MUTED := Color("#556D8E")
const DISABLED := Color("#99AEC7")
const GOLD := Color("#C27408")
const GOLD_BRIGHT := Color("#F2A522")
const YELLOW := Color("#AD6800")
const RED := Color("#D63646")
const GREEN := Color("#149459")
const CYAN := Color("#1E6CE0")
const AMBER := Color("#C27408")
const AZURE_SOFT := Color("#E5F1FF")
const GOLD_SOFT := Color("#FFF5DC")
const RED_SOFT := Color("#FFF0F2")
const GREEN_SOFT := Color("#E8F8F0")

static var _cached_theme: Theme = null
static var _cached_font: SystemFont = null

static func load_theme() -> Theme:
	if _cached_theme == null: _cached_theme = build_theme()
	return _cached_theme

static func font() -> SystemFont:
	if _cached_font == null:
		_cached_font = SystemFont.new()
		_cached_font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
	return _cached_font

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16
	for pair in [["font_color", "Label", TEXT], ["font_color", "RichTextLabel", TEXT], ["default_color", "RichTextLabel", TEXT],
		["font_color", "LineEdit", TEXT], ["font_placeholder_color", "LineEdit", MUTED], ["caret_color", "LineEdit", CYAN],
		["selection_color", "LineEdit", Color(0.18, 0.48, 0.94, 0.25)], ["font_color", "TooltipLabel", TEXT],
		["font_shadow_color", "TooltipLabel", Color.TRANSPARENT], ["font_outline_color", "TooltipLabel", Color.TRANSPARENT]]:
		t.set_color(pair[0], pair[1], pair[2])
	t.set_constant("shadow_offset_x", "TooltipLabel", 0); t.set_constant("shadow_offset_y", "TooltipLabel", 0)
	t.set_font_size("font_size", "TooltipLabel", 14)
	t.set_stylebox("normal", "LineEdit", UI.box(Color.WHITE, BORDER, 10, 10, 10))
	t.set_stylebox("focus", "LineEdit", UI.box(Color.WHITE, CYAN, 10, 10, 10, 2))
	t.set_stylebox("panel", "PanelContainer", UI.box(CARD, BORDER, 14, 14, 14, 1, 8, Color(0.12, 0.28, 0.52, 0.11), 4))
	t.set_stylebox("panel", "TooltipPanel", UI.box(Color(1, 1, 1, 0.98), Color("#84B4EB"), 10, 12, 8, 2, 10, Color(0.12, 0.28, 0.52, 0.11), 4))

	# Button base + variations (identical border=2 & margins 14/10 -> 0px jitter)
	var btn_defs := {
		"Button": [[Color.WHITE, BORDER], [Color("#EDF5FF"), Color("#4B93F7")], [Color("#DCEBFF"), CYAN], [Color("#F4F9FF"), Color("#4B93F7")], [Color("#F0F4F9"), Color("#D7E2EE")], [TEXT, CYAN, Color("#1450B0"), CYAN, DISABLED]],
		"SecondaryButton": [[Color.WHITE, BORDER], [Color("#EDF5FF"), Color("#4B93F7")], [Color("#DCEBFF"), CYAN], [Color("#F4F9FF"), Color("#4B93F7")], [Color("#F0F4F9"), Color("#D7E2EE")], [TEXT, CYAN, Color("#1450B0"), CYAN, DISABLED]],
		"PrimaryButton": [[Color("#FFF6DC"), GOLD_BRIGHT], [Color("#FFECBC"), Color("#D9870A")], [Color("#FDE09A"), GOLD], [Color("#FFF6DC"), Color("#D9870A")], [Color("#F6F3EC"), Color("#DDD5C5")], [Color("#8C4E00"), Color("#6E3B00"), Color("#6E3B00"), Color("#6E3B00"), DISABLED]],
		"AccentButton": [[Color("#2D7DF6"), Color("#1E64D4")], [Color("#438EFF"), Color("#1E64D4")], [Color("#1D66D6"), Color("#154FAD")], [Color("#3886FB"), Color("#154FAD")], [Color("#BDD2EE"), Color("#AFC6E6")], [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color("#F4F8FC")]],
		"VioletButton": [[Color("#6C5CE7"), Color("#5343C9")], [Color("#7D6EF2"), Color("#5343C9")], [Color("#5848CF"), Color("#4234AD")], [Color("#7464ED"), Color("#4234AD")], [Color("#CFCBEF"), Color("#C0BBE6")], [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color("#F2F0FF")]],
		"DangerButton": [[Color("#FFF1F3"), Color("#E6838F")], [Color("#FFE2E6"), RED], [Color("#FBD0D6"), Color("#B52434")], [Color("#FFF1F3"), RED], [Color("#F7F2F3"), Color("#E0D2D4")], [Color("#B92535"), Color("#961826"), Color("#961826"), Color("#961826"), DISABLED]],
	}
	var states := ["normal", "hover", "pressed", "focus", "disabled"]
	var ckeys := ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]
	var elev := [true, true, false, true, false]
	for v in btn_defs:
		if v != "Button": t.set_type_variation(v, "Button")
		var d: Array = btn_defs[v]
		for i in range(5):
			t.set_stylebox(states[i], v, UI.box(d[i][0], d[i][1], 10, 14, 10, 2, 4 if elev[i] else 0, Color(0.14, 0.30, 0.54, 0.08), 2))
			t.set_color(ckeys[i], v, d[5][i])

	for v in ["CardPanel", "CardPanelSelected", "SubPanel", "HudPanel"]: t.set_type_variation(v, "PanelContainer")
	t.set_stylebox("panel", "CardPanel", UI.box(CARD, Color("#C6DCF2"), 14, 16, 16, 1, 12, Color(0.12, 0.28, 0.52, 0.11), 4))
	t.set_stylebox("panel", "CardPanelSelected", UI.box(Color("#FFFCF2"), GOLD_BRIGHT, 14, 16, 16, 2, 14, Color(0.12, 0.28, 0.52, 0.11), 4))
	t.set_stylebox("panel", "SubPanel", UI.box(SUB, Color("#D2E3F4"), 10, 12, 12, 1))
	t.set_stylebox("panel", "HudPanel", UI.box(Color(1, 1, 1, 0.94), Color("#BFD7F0"), 12, 10, 10, 1, 10, Color(0.12, 0.28, 0.52, 0.11), 4))

	var bars := {
		"ProgressBar": [Color("#D6E4F2"), Color("#BFD2E6"), GREEN, Color.TRANSPARENT, 0],
		"HpBar": [Color("#D8EEE3"), Color("#BBE0CE"), Color("#22B573"), Color.TRANSPARENT, 0],
		"ShieldBar": [Color("#DFF1FD"), Color("#B4DAFA"), Color("#2BB4F6"), Color.TRANSPARENT, 0],
		"EnemyHpBar": [Color("#F6DCE0"), Color("#EBC1C8"), Color("#E54858"), Color.TRANSPARENT, 0],
		"EnergyBar": [Color("#F2E8C9"), Color("#E3D29F"), Color("#F2B705"), Color.TRANSPARENT, 0],
		"ToughnessBar": [Color("#4E6584"), Color("#3E5470"), Color.WHITE, Color("#7B95B5"), 2],
		"StaggeredBar": [Color("#F7D9DC"), Color("#E8B0B7"), Color("#E54858"), Color.TRANSPARENT, 0],
	}
	for v in bars:
		if v != "ProgressBar": t.set_type_variation(v, "ProgressBar")
		var b: Array = bars[v]
		t.set_stylebox("background", v, UI.box(b[0], b[1], 6, 2, 2, 1))
		t.set_stylebox("fill", v, UI.box(b[2], b[3], 6, 2, 2, b[4]))

	var sb_hl := UI.box(Color("#87AED8"), Color.TRANSPARENT, 4, 2, 2, 0)
	t.set_stylebox("grabber", "VScrollBar", UI.box(Color("#B6CBE2"), Color.TRANSPARENT, 4, 2, 2, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", sb_hl)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb_hl)
	t.set_stylebox("scroll", "VScrollBar", UI.box(Color(0.84, 0.90, 0.96, 0.45), Color.TRANSPARENT, 4, 2, 2, 0))
	return t
