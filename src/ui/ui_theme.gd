class_name UITheme
extends RefCounted

# Bright Stella Sora Daylight Celestial Palette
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

static func load_theme() -> Theme:
	if _cached_theme == null:
		_cached_theme = build_theme()
	return _cached_theme

static func font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "SimHei"])
	return f

static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 16

	# Base text colors
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "RichTextLabel", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", CYAN)
	t.set_color("font_pressed_color", "Button", Color("#1450B0"))
	t.set_color("font_focus_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", DISABLED)

	# LineEdit (bright input box)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", CYAN)
	t.set_color("selection_color", "LineEdit", Color(0.18, 0.48, 0.94, 0.25))
	t.set_stylebox("normal", "LineEdit", _box(Color("#FFFFFF"), BORDER, 10, 10, 1))
	t.set_stylebox("focus", "LineEdit", _box(Color("#FFFFFF"), CYAN, 10, 10, 2))

	# Base PanelContainer
	t.set_stylebox("panel", "PanelContainer", _card_box(CARD, BORDER, 14, 14, 1, 8))

	# Base Button (identical border=2 & margins across ALL button variations -> 0px layout jitter)
	t.set_stylebox("normal", "Button", _btn_box(Color("#FFFFFF"), BORDER, 10, true))
	t.set_stylebox("hover", "Button", _btn_box(Color("#EDF5FF"), Color("#4B93F7"), 10, true))
	t.set_stylebox("pressed", "Button", _btn_box(Color("#DCEBFF"), CYAN, 10, false))
	t.set_stylebox("focus", "Button", _btn_box(Color("#F4F9FF"), Color("#4B93F7"), 10, true))
	t.set_stylebox("disabled", "Button", _btn_box(Color("#F0F4F9"), Color("#D7E2EE"), 10, false))

	# ProgressBar base
	t.set_stylebox("background", "ProgressBar", _bar_box(Color("#D6E4F2"), Color("#BFD2E6"), 6))
	t.set_stylebox("fill", "ProgressBar", _bar_box(GREEN, Color.TRANSPARENT, 6))

	# Button variations
	for v in ["PrimaryButton", "SecondaryButton", "DangerButton", "AccentButton", "VioletButton"]:
		t.set_type_variation(v, "Button")

	# PrimaryButton: warm Stella Starlight Gold (selected states & primary choices)
	t.set_stylebox("normal", "PrimaryButton", _btn_box(Color("#FFF6DC"), GOLD_BRIGHT, 10, true))
	t.set_stylebox("hover", "PrimaryButton", _btn_box(Color("#FFECBC"), Color("#D9870A"), 10, true))
	t.set_stylebox("pressed", "PrimaryButton", _btn_box(Color("#FDE09A"), GOLD, 10, false))
	t.set_stylebox("focus", "PrimaryButton", _btn_box(Color("#FFF6DC"), Color("#D9870A"), 10, true))
	t.set_stylebox("disabled", "PrimaryButton", _btn_box(Color("#F6F3EC"), Color("#DDD5C5"), 10, false))
	t.set_color("font_color", "PrimaryButton", Color("#8C4E00"))
	t.set_color("font_hover_color", "PrimaryButton", Color("#6E3B00"))
	t.set_color("font_pressed_color", "PrimaryButton", Color("#6E3B00"))
	t.set_color("font_focus_color", "PrimaryButton", Color("#6E3B00"))
	t.set_color("font_disabled_color", "PrimaryButton", DISABLED)

	# AccentButton: vivid Stella Celestial Azure CTA with crisp white text
	t.set_stylebox("normal", "AccentButton", _btn_box(Color("#2D7DF6"), Color("#1E64D4"), 10, true))
	t.set_stylebox("hover", "AccentButton", _btn_box(Color("#438EFF"), Color("#1E64D4"), 10, true))
	t.set_stylebox("pressed", "AccentButton", _btn_box(Color("#1D66D6"), Color("#154FAD"), 10, false))
	t.set_stylebox("focus", "AccentButton", _btn_box(Color("#3886FB"), Color("#154FAD"), 10, true))
	t.set_stylebox("disabled", "AccentButton", _btn_box(Color("#BDD2EE"), Color("#AFC6E6"), 10, false))
	t.set_color("font_color", "AccentButton", Color("#FFFFFF"))
	t.set_color("font_hover_color", "AccentButton", Color("#FFFFFF"))
	t.set_color("font_pressed_color", "AccentButton", Color("#FFFFFF"))
	t.set_color("font_focus_color", "AccentButton", Color("#FFFFFF"))
	t.set_color("font_disabled_color", "AccentButton", Color("#F4F8FC"))

	# VioletButton: arcane violet CTA (secret-crest mounting, stands apart from gold selection)
	t.set_stylebox("normal", "VioletButton", _btn_box(Color("#6C5CE7"), Color("#5343C9"), 10, true))
	t.set_stylebox("hover", "VioletButton", _btn_box(Color("#7D6EF2"), Color("#5343C9"), 10, true))
	t.set_stylebox("pressed", "VioletButton", _btn_box(Color("#5848CF"), Color("#4234AD"), 10, false))
	t.set_stylebox("focus", "VioletButton", _btn_box(Color("#7464ED"), Color("#4234AD"), 10, true))
	t.set_stylebox("disabled", "VioletButton", _btn_box(Color("#CFCBEF"), Color("#C0BBE6"), 10, false))
	t.set_color("font_color", "VioletButton", Color("#FFFFFF"))
	t.set_color("font_hover_color", "VioletButton", Color("#FFFFFF"))
	t.set_color("font_pressed_color", "VioletButton", Color("#FFFFFF"))
	t.set_color("font_focus_color", "VioletButton", Color("#FFFFFF"))
	t.set_color("font_disabled_color", "VioletButton", Color("#F2F0FF"))

	# SecondaryButton: clean white frost button
	t.set_stylebox("normal", "SecondaryButton", _btn_box(Color("#FFFFFF"), BORDER, 10, true))
	t.set_stylebox("hover", "SecondaryButton", _btn_box(Color("#EDF5FF"), Color("#4B93F7"), 10, true))
	t.set_stylebox("pressed", "SecondaryButton", _btn_box(Color("#DCEBFF"), CYAN, 10, false))
	t.set_stylebox("focus", "SecondaryButton", _btn_box(Color("#F4F9FF"), Color("#4B93F7"), 10, true))
	t.set_stylebox("disabled", "SecondaryButton", _btn_box(Color("#F0F4F9"), Color("#D7E2EE"), 10, false))
	t.set_color("font_color", "SecondaryButton", TEXT)
	t.set_color("font_hover_color", "SecondaryButton", CYAN)
	t.set_color("font_pressed_color", "SecondaryButton", Color("#1450B0"))
	t.set_color("font_focus_color", "SecondaryButton", CYAN)
	t.set_color("font_disabled_color", "SecondaryButton", DISABLED)

	# DangerButton: crisp coral-rose button
	t.set_stylebox("normal", "DangerButton", _btn_box(Color("#FFF1F3"), Color("#E6838F"), 10, true))
	t.set_stylebox("hover", "DangerButton", _btn_box(Color("#FFE2E6"), RED, 10, true))
	t.set_stylebox("pressed", "DangerButton", _btn_box(Color("#FBD0D6"), Color("#B52434"), 10, false))
	t.set_stylebox("focus", "DangerButton", _btn_box(Color("#FFF1F3"), RED, 10, true))
	t.set_stylebox("disabled", "DangerButton", _btn_box(Color("#F7F2F3"), Color("#E0D2D4"), 10, false))
	t.set_color("font_color", "DangerButton", Color("#B92535"))
	t.set_color("font_hover_color", "DangerButton", Color("#961826"))
	t.set_color("font_pressed_color", "DangerButton", Color("#961826"))
	t.set_color("font_focus_color", "DangerButton", Color("#961826"))
	t.set_color("font_disabled_color", "DangerButton", DISABLED)

	# PanelContainer variations
	for v in ["CardPanel", "CardPanelSelected", "SubPanel", "HudPanel"]:
		t.set_type_variation(v, "PanelContainer")
	t.set_stylebox("panel", "CardPanel", _card_box(CARD, Color("#C6DCF2"), 14, 16, 1, 12))
	t.set_stylebox("panel", "CardPanelSelected", _card_box(Color("#FFFCF2"), GOLD_BRIGHT, 14, 16, 2, 14))
	t.set_stylebox("panel", "SubPanel", _box(SUB, Color("#D2E3F4"), 10, 12, 1))
	t.set_stylebox("panel", "HudPanel", _card_box(Color(1.0, 1.0, 1.0, 0.94), Color("#BFD7F0"), 12, 10, 1, 10))

	# Tooltip (bright frosted ivory card with deep navy ink!)
	var tip_box := _card_box(Color(1.0, 1.0, 1.0, 0.98), Color("#84B4EB"), 10, 10, 2, 10)
	tip_box.content_margin_left = 12
	tip_box.content_margin_right = 12
	tip_box.content_margin_top = 8
	tip_box.content_margin_bottom = 8
	t.set_stylebox("panel", "TooltipPanel", tip_box)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	t.set_color("font_outline_color", "TooltipLabel", Color.TRANSPARENT)
	t.set_constant("shadow_offset_x", "TooltipLabel", 0)
	t.set_constant("shadow_offset_y", "TooltipLabel", 0)
	t.set_font_size("font_size", "TooltipLabel", 14)

	# ProgressBar variations (high contrast on bright ivory cards!)
	for v in ["HpBar", "ShieldBar", "EnemyHpBar", "EnergyBar", "ToughnessBar", "StaggeredBar"]:
		t.set_type_variation(v, "ProgressBar")
	t.set_stylebox("background", "HpBar", _bar_box(Color("#D8EEE3"), Color("#BBE0CE"), 6))
	t.set_stylebox("fill", "HpBar", _bar_box(Color("#22B573"), Color.TRANSPARENT, 6))

	t.set_stylebox("background", "ShieldBar", _bar_box(Color("#DFF1FD"), Color("#B4DAFA"), 6))
	t.set_stylebox("fill", "ShieldBar", _bar_box(Color("#2BB4F6"), Color.TRANSPARENT, 6))

	t.set_stylebox("background", "EnemyHpBar", _bar_box(Color("#F6DCE0"), Color("#EBC1C8"), 6))
	t.set_stylebox("fill", "EnemyHpBar", _bar_box(Color("#E54858"), Color.TRANSPARENT, 6))

	t.set_stylebox("background", "EnergyBar", _bar_box(Color("#F2E8C9"), Color("#E3D29F"), 6))
	t.set_stylebox("fill", "EnergyBar", _bar_box(Color("#F2B705"), Color.TRANSPARENT, 6))

	# White Toughness bar sits on a slate-blue trough with a crisp rim so it pops even at 100/100!
	t.set_stylebox("background", "ToughnessBar", _bar_box(Color("#4E6584"), Color("#3E5470"), 6))
	var tough_fill := _bar_box(Color("#FFFFFF"), Color("#7B95B5"), 6)
	tough_fill.set_border_width_all(2)
	t.set_stylebox("fill", "ToughnessBar", tough_fill)

	t.set_stylebox("background", "StaggeredBar", _bar_box(Color("#F7D9DC"), Color("#E8B0B7"), 6))
	t.set_stylebox("fill", "StaggeredBar", _bar_box(Color("#E54858"), Color.TRANSPARENT, 6))

	# Subtle bright scrollbars
	var sb_grab := _bar_box(Color("#B6CBE2"), Color.TRANSPARENT, 4)
	var sb_grab_hl := _bar_box(Color("#87AED8"), Color.TRANSPARENT, 4)
	var sb_bg := _bar_box(Color(0.84, 0.90, 0.96, 0.45), Color.TRANSPARENT, 4)
	t.set_stylebox("grabber", "VScrollBar", sb_grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb_grab_hl)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb_grab_hl)
	t.set_stylebox("scroll", "VScrollBar", sb_bg)

	return t

static func _box(bg: Color, border: Color, radius: int, margin: int, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin
	s.content_margin_bottom = margin
	return s

static func _card_box(bg: Color, border: Color, radius: int, margin: int, border_w: int, shadow_sz: int) -> StyleBoxFlat:
	var s := _box(bg, border, radius, margin, border_w)
	s.shadow_size = shadow_sz
	s.shadow_color = Color(0.12, 0.28, 0.52, 0.11)
	s.shadow_offset = Vector2(0, 4)
	return s

static func _bar_box(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1 if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 2
	s.content_margin_right = 2
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s

# Every button variation shares exact border_width=2 & content_margins (14/10/14/10)
# so swapping variations never shifts a button's size by even 1 pixel.
static func _btn_box(bg: Color, border: Color, radius: int = 10, elevate: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if elevate:
		s.shadow_size = 4
		s.shadow_color = Color(0.14, 0.30, 0.54, 0.08)
		s.shadow_offset = Vector2(0, 2)
	return s
