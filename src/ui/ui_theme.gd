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
	t.set_stylebox("normal","Button",_btn_box(SUB,BORDER))
	t.set_stylebox("hover","Button",_btn_box(Color("#26303B"),GOLD))
	t.set_stylebox("pressed","Button",_btn_box(Color("#303A46"),GOLD))
	t.set_stylebox("disabled","Button",_btn_box(Color("#141920"),BORDER))
	t.set_stylebox("background","ProgressBar",_box(SUB,BORDER,5,4))
	t.set_stylebox("fill","ProgressBar",_box(GREEN,Color.TRANSPARENT,5,4))
	for v in ["PrimaryButton","SecondaryButton","DangerButton"]:
		t.set_type_variation(v,"Button")
	t.set_stylebox("normal","PrimaryButton",_btn_box(Color("#2A2412"),GOLD))
	t.set_stylebox("hover","PrimaryButton",_btn_box(Color("#3A3115"),Color("#FFE27A")))
	t.set_stylebox("pressed","PrimaryButton",_btn_box(Color("#4A3D18"),GOLD))
	t.set_stylebox("disabled","PrimaryButton",_btn_box(Color("#1B1810"),BORDER))
	t.set_color("font_color","PrimaryButton",GOLD)
	t.set_color("font_hover_color","PrimaryButton",Color("#FFE27A"))
	t.set_color("font_disabled_color","PrimaryButton",DISABLED)
	t.set_stylebox("normal","SecondaryButton",_btn_box(SUB,BORDER))
	t.set_stylebox("hover","SecondaryButton",_btn_box(Color("#26303B"),CYAN))
	t.set_stylebox("pressed","SecondaryButton",_btn_box(Color("#303A46"),CYAN))
	t.set_stylebox("disabled","SecondaryButton",_btn_box(Color("#141920"),BORDER))
	t.set_color("font_color","SecondaryButton",TEXT)
	t.set_color("font_disabled_color","SecondaryButton",DISABLED)
	t.set_stylebox("normal","DangerButton",_btn_box(Color("#2A1416"),RED))
	t.set_stylebox("hover","DangerButton",_btn_box(Color("#3A1A1D"),Color("#FF7B72")))
	t.set_stylebox("pressed","DangerButton",_btn_box(Color("#4A1B1F"),RED))
	t.set_stylebox("disabled","DangerButton",_btn_box(Color("#1B1113"),BORDER))
	t.set_color("font_color","DangerButton",Color("#FFB3AE"))
	t.set_color("font_hover_color","DangerButton",Color("#FF7B72"))
	t.set_color("font_disabled_color","DangerButton",DISABLED)
	for v in ["CardPanel","CardPanelSelected","SubPanel"]:
		t.set_type_variation(v,"PanelContainer")
	t.set_stylebox("panel","CardPanel",_box(CARD,BORDER,10,16))
	t.set_stylebox("panel","CardPanelSelected",_box(Color("#1D232C"),GOLD,10,16))
	t.set_stylebox("panel","SubPanel",_box(SUB,BORDER,8,12))
	for v in ["HpBar","EnemyHpBar","EnergyBar","ToughnessBar","StaggeredBar"]:
		t.set_type_variation(v,"ProgressBar")
	t.set_stylebox("fill","HpBar",_box(GREEN,Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","EnemyHpBar",_box(RED,Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","EnergyBar",_box(Color("#F2C94C"),Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","ToughnessBar",_box(Color("#E6EDF3"),Color.TRANSPARENT,5,4))
	t.set_stylebox("fill","StaggeredBar",_box(RED,Color.TRANSPARENT,5,4))
	return t

static func _box(bg: Color, border: Color, radius: int, margin: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color=bg; s.border_color=border; s.set_border_width_all(1)
	s.set_corner_radius_all(radius); s.content_margin_left=margin; s.content_margin_right=margin
	s.content_margin_top=margin; s.content_margin_bottom=margin; return s

# Every button variation shares these exact margins / border / radius so that
# swapping Button <-> PrimaryButton <-> SecondaryButton <-> DangerButton can
# never change a button's height (or width) by even one pixel.
static func _btn_box(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color=bg; s.border_color=border
	s.set_border_width_all(1); s.set_corner_radius_all(radius)
	s.content_margin_left = 12; s.content_margin_right = 12
	s.content_margin_top = 10; s.content_margin_bottom = 10
	return s
