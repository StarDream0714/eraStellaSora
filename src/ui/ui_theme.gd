class_name UITheme
extends RefCounted

const BG := Color("#0E1117")
const CARD := Color("#161B22")
const SUB := Color("#1F2630")
const BORDER := Color("#30363D")
const TEXT := Color("#E6EDF3")
const MUTED := Color("#8B949E")
const DISABLED := Color("#6E7681")
const GOLD := Color("#FFCC44")
const YELLOW := Color("#FFDD55")
const RED := Color("#F85149")
const GREEN := Color("#3FB950")
const CYAN := Color("#58A6FF")
const AMBER := Color("#D29922")

static func load_theme() -> Theme:
	var th := load("res://assets/themes/stella_dark.tres") as Theme
	return th if th != null else build_theme()

static func font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","PingFang SC","Noto Sans CJK SC","SimHei"])
	return f

static func build_theme() -> Theme:
	var t := Theme.new(); t.default_font = font(); t.default_font_size = 16
	t.set_color("font_color","Label",TEXT)
	t.set_color("font_color","RichTextLabel",TEXT)
	t.set_color("font_color","Button",TEXT)
	t.set_color("font_hover_color","Button",GOLD)
	t.set_color("font_disabled_color","Button",DISABLED)
	t.set_stylebox("panel","PanelContainer",_box(CARD,BORDER,8,12))
	t.set_stylebox("normal","Button",_box(SUB,BORDER,6,10))
	t.set_stylebox("hover","Button",_box(Color("#26303B"),GOLD,6,10))
	t.set_stylebox("pressed","Button",_box(Color("#303A46"),GOLD,6,10))
	t.set_stylebox("disabled","Button",_box(Color("#141920"),BORDER,6,10))
	t.set_stylebox("background","ProgressBar",_box(SUB,BORDER,5,4))
	t.set_stylebox("fill","ProgressBar",_box(GREEN,Color.TRANSPARENT,5,4))
	for v in ["PrimaryButton","SecondaryButton","DangerButton"]:
		t.set_type_variation(v,"Button")
	t.set_stylebox("normal","PrimaryButton",_box(Color("#2A2412"),GOLD,8,14))
	t.set_stylebox("hover","PrimaryButton",_box(Color("#3A3115"),Color("#FFE27A"),8,14))
	t.set_stylebox("pressed","PrimaryButton",_box(Color("#4A3D18"),GOLD,8,14))
	t.set_color("font_color","PrimaryButton",GOLD)
	t.set_color("font_disabled_color","PrimaryButton",DISABLED)
	t.set_stylebox("normal","SecondaryButton",_box(SUB,BORDER,8,12))
	t.set_color("font_disabled_color","SecondaryButton",DISABLED)
	t.set_stylebox("hover","SecondaryButton",_box(Color("#26303B"),CYAN,8,12))
	t.set_stylebox("normal","DangerButton",_box(Color("#2A1416"),RED,8,12))
	t.set_stylebox("hover","DangerButton",_box(Color("#3A1A1D"),Color("#FF7B72"),8,12))
	t.set_color("font_color","DangerButton",Color("#FFB3AE"))
	for v in ["CardPanel","CardPanelSelected","SubPanel"]:
		t.set_type_variation(v,"PanelContainer")
	t.set_stylebox("panel","CardPanel",_box(CARD,BORDER,10,16))
	t.set_stylebox("panel","CardPanelSelected",_box(Color("#1D232C"),GOLD,10,16))
	t.set_stylebox("panel","SubPanel",_box(SUB,BORDER,8,12))
	for v in ["HpBar","EnergyBar","ToughnessBar"]:
		t.set_type_variation(v,"ProgressBar")
	t.set_stylebox("fill","HpBar",_box(GREEN,Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","EnergyBar",_box(AMBER,Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","ToughnessBar",_box(RED,Color.TRANSPARENT,5,4))
	return t

static func _box(bg: Color, border: Color, radius: int, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color=bg; s.border_color=border; s.set_border_width_all(1)
	s.set_corner_radius_all(radius); s.content_margin_left=margin; s.content_margin_right=margin
	s.content_margin_top=margin; s.content_margin_bottom=margin; return s
