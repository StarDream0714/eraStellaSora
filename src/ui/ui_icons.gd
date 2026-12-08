class_name UIIcons
extends RefCounted

const MI_FONT_PATH := "res://addons/icons-fonts/icons_fonts/MaterialIcons/material_design_icons.ttf"
const MI_JSON_PATH := "res://addons/icons-fonts/icons_fonts/MaterialIcons/icons.json"
const _GLYPHS := {
	"account": 0xF0004, "account-group": 0xF0849, "account-heart": 0xF0899, "alert-circle": 0xF0028,
	"arrow-down-bold": 0xF072E, "auto-fix": 0xF0068, "bomb": 0xF0691, "book-open-variant": 0xF14F7,
	"campfire": 0xF0EDD, "cancel": 0xF073A, "cards": 0xF0638, "cards-outline": 0xF0639,
	"castle": 0xF011A, "chart-bar": 0xF0128, "chart-line": 0xF012A, "check-circle": 0xF05E0,
	"circle": 0xF0765, "close": 0xF0156, "cog": 0xF0493, "compass": 0xF018B, "creation": 0xF0674,
	"crosshairs": 0xF01A3, "crown": 0xF01A5, "delete": 0xF01B4, "dice-multiple": 0xF076E,
	"eye": 0xF0208, "filter-variant": 0xF0236, "fire": 0xF0238, "flash": 0xF0241, "flower": 0xF024A,
	"format-list-bulleted": 0xF0279, "format-list-numbered": 0xF027B, "gift": 0xF0E44, "heart": 0xF02D1,
	"heart-pulse": 0xF05F6, "help-circle-outline": 0xF0625, "home": 0xF02DC, "human-female": 0xF0649,
	"human-male": 0xF064D, "information": 0xF02FC, "lightbulb": 0xF0335, "lightning-bolt": 0xF140B,
	"lock": 0xF033E, "lock-open": 0xF033F, "lock-outline": 0xF0341, "map-marker": 0xF034E,
	"mirror": 0xF11FD, "music-note": 0xF0387, "puzzle": 0xF0431, "refresh": 0xF0450, "restart": 0xF0709,
	"sale": 0xF046F, "shield": 0xF0498, "shield-off": 0xF099E, "shield-star": 0xF113B, "skull": 0xF068C,
	"source-branch": 0xF062C, "speaker": 0xF04C3, "star": 0xF04CE, "star-circle": 0xF04CF,
	"star-four-points": 0xF0AE2, "store": 0xF04DC, "swap-vertical": 0xF04E2, "sword": 0xF04E5,
	"sword-cross": 0xF0787, "terrain": 0xF0509, "text-box-outline": 0xF09ED, "timer-outline": 0xF051B,
	"trophy": 0xF0538, "tune": 0xF062E, "water": 0xF058C, "weather-night": 0xF0594,
	"weather-tornado": 0xF0F38, "weather-windy": 0xF059D, "white-balance-sunny": 0xF05A8,
}

static var _mi_font: Font = null
static var _mi_font_loaded: bool = false
static var _mi_dict: Dictionary = {}
static var _mi_json_loaded: bool = false
static var _tex_cache: Dictionary = {}

static func mi_font() -> Font:
	if not _mi_font_loaded:
		_mi_font_loaded = true
		if ResourceLoader.exists(MI_FONT_PATH): _mi_font = load(MI_FONT_PATH) as Font
	return _mi_font

static func glyph(icon_name: String) -> String:
	if _GLYPHS.has(icon_name): return char(int(_GLYPHS[icon_name]))
	if not _mi_json_loaded:
		_mi_json_loaded = true
		if FileAccess.file_exists(MI_JSON_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.open(MI_JSON_PATH, FileAccess.READ).get_as_text())
			if parsed is Dictionary: _mi_dict = parsed
	return char(("0x" + str(_mi_dict[icon_name])).hex_to_int()) if _mi_dict.has(icon_name) else ""

static func make_icon(icon_name: String, size: int = 18, color: Color = UITheme.CYAN) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var g := glyph(icon_name); var f := mi_font()
	if g != "" and f != null:
		l.text = g; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", size)
	else:
		l.text = "✦"; l.add_theme_font_size_override("font_size", maxi(12, size - 2))
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size = Vector2(size + 2, size + 2)
	return l

static func make_pill(text: String, icon_name: String = "", bg: Color = UITheme.AZURE_SOFT, fg: Color = UITheme.CYAN, border: Color = Color(0.18, 0.48, 0.94, 0.25), tooltip: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.tooltip_text = tooltip
	p.mouse_filter = Control.MOUSE_FILTER_PASS if tooltip != "" else Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", UI.box(bg, border, 999, 10, 4, 1))
	var h := UI.hbox(p, 5); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "": h.add_child(make_icon(icon_name, 15, fg))
	UI.lbl(h, text, 13, fg, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func make_element_pill(element: String, compact: bool = false, matched: bool = false) -> PanelContainer:
	var s := ElementSystem.spec(element)
	var fg: Color = s["fg"]
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.tooltip_text = ElementSystem.build_element_tooltip(element)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", UI.box(s["bg"], s["border"], 10, 8, 3, 2 if matched else 1))
	var h := UI.hbox(pill, 4); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(make_icon(str(s["icon"]), 13 if compact else 15, fg))
	var txt := str(s["name"]) if compact else "%s属性" % s["name"]
	UI.lbl(h, ("★" + txt) if matched else txt, 12 if compact else 13, fg, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pill

static func make_weakness_row(weaknesses: Array, player_element: String = "", compact: bool = false) -> HBoxContainer:
	var row := UI.hbox(null, 6); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := 11 if compact else 12
	UI.lbl(row, "弱点", fs, UITheme.MUTED, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if weaknesses.is_empty():
		UI.lbl(row, "无弱点", fs, UITheme.MUTED, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
		return row
	var tip := ElementSystem.build_weakness_tooltip(weaknesses, player_element)
	var p_norm := ElementSystem.normalize(player_element) if player_element != "" else ""
	var matched := false
	for w in weaknesses:
		var wm := p_norm != "" and ElementSystem.normalize(str(w)) == p_norm
		if wm: matched = true
		var pill := make_element_pill(str(w), true, wm)
		pill.tooltip_text = tip
		row.add_child(pill)
	if matched:
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_STOP; badge.tooltip_text = tip; badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", UI.box(UITheme.GOLD_SOFT, UITheme.GOLD, 10, 8, 3, 1))
		var bh := UI.hbox(badge, 4); bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bh.add_child(make_icon("lightning-bolt", 13 if compact else 15, UITheme.GOLD))
		UI.lbl(bh, "削韧+35％" if compact else "弱点克制 · 削韧+35％", 12, UITheme.GOLD, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
	return row

static func load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path): return _tex_cache[path] as Texture2D
	var t: Texture2D = null
	if ResourceLoader.exists(path): t = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null: t = ImageTexture.create_from_image(img)
	_tex_cache[path] = t
	return t

static func make_tex_rect(path: String, sz: Vector2 = Vector2(28, 28), keep_cover: bool = false) -> TextureRect:
	return UI.tex(null, load_tex(path), sz, keep_cover)

static func _pid(partner_id: String) -> String:
	var p := partner_id.strip_edges()
	return p if p != "" else "laru"

static func partner_avatar_texture(partner_id: String) -> Texture2D:
	var pid := _pid(partner_id)
	var t := load_tex("res://assets/icons/partners/%s/avatar.png" % pid)
	return t if t != null or pid == "laru" else load_tex("res://assets/icons/partners/laru/avatar.png")

static func skill_texture(sid: int, partner_id: String = "laru") -> Texture2D:
	if sid >= 0 and sid <= 3:
		var t := load_tex("res://assets/icons/partners/%s/skill_%d.png" % [_pid(partner_id), sid])
		return t if t != null else load_tex("res://assets/icons/skill_%d.png" % sid)
	if sid >= 13:
		var t := load_tex("res://assets/icons/skill_%d.png" % sid)
		if t != null: return t
	return load_tex("res://assets/icons/shop_item_3.png")

static func chip_texture(chip_id: int) -> Texture2D:
	return load_tex("res://assets/chips/chip_%d.png" % chip_id) if chip_id >= 1 else null

static func shop_item_texture(item_id: int) -> Texture2D:
	return load_tex("res://assets/icons/shop_item_%d.png" % item_id) if item_id >= 1 and item_id <= 4 else null

static func spirit_texture(spirit_id: int) -> Texture2D: return load_tex("res://assets/icons/spirit_%d.png" % spirit_id)
static func coin_texture() -> Texture2D: return load_tex("res://assets/icons/coin.png")

static func potential_texture(is_core: bool, partner_id: String = "laru", pot_id: int = -1) -> Texture2D:
	if is_core and pot_id >= 0 and pot_id <= 11:
		var t := load_tex("res://assets/icons/partners/%s/pot_%d.png" % [_pid(partner_id), pot_id])
		if t != null: return t
	return load_tex("res://assets/icons/pot_core.png" if is_core else "res://assets/icons/pot_general.png")

static func _make_badge(tex: Texture2D, px: int, bg: Color, border: Color, bw: int, radius: int, pad: int, tray_radius: int, shadow_sz: int = 0, shadow_col: Color = Color.TRANSPARENT, shadow_y: int = 2) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UI.box(bg, border, radius, pad, pad, bw, shadow_sz, shadow_col, shadow_y))
	var center := CenterContainer.new(); center.mouse_filter = Control.MOUSE_FILTER_IGNORE; frame.add_child(center)
	var tray_sz := maxi(16, px - pad * 2 - bw * 2)
	var tray := PanelContainer.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE; tray.clip_contents = true; tray.custom_minimum_size = Vector2(tray_sz, tray_sz)
	tray.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.28), tray_radius, 2, 2, 1))
	center.add_child(tray)
	UI.tex(tray, tex, Vector2(maxi(14, tray_sz - 6), maxi(14, tray_sz - 6)))
	return frame

static func make_skill_badge(sid: int, px: int = 44, partner_id: String = "laru") -> Control:
	var bg := Color("#E89B1C") if sid == 3 else (Color("#5A6CE6") if sid == 2 else (Color("#5C6F8F") if sid > 3 else Color("#2B7BF4")))
	var bd := Color("#C27408") if sid == 3 else (Color("#3F50C8") if sid == 2 else (Color("#44546E") if sid > 3 else Color("#1E64D4")))
	return _make_badge(skill_texture(sid, partner_id), px, bg, bd, 2, maxi(8, px / 5), maxi(3, px / 10), maxi(6, px / 6))

static func make_potential_badge(is_core: bool, px: int = 44, kind_key: String = "", partner_id: String = "laru", pot_id: int = -1) -> Control:
	var bg := Color("#8E54E9") if kind_key == "employee" else (Color("#E89B1C") if is_core or kind_key == "core" else Color("#2B7BF4"))
	var bd := Color("#DFC7FF") if kind_key == "employee" else (Color("#FFE39A") if is_core or kind_key == "core" else Color("#A9D0FF"))
	var sc := Color(0.56, 0.33, 0.91, 0.22) if kind_key == "employee" else (Color(0.90, 0.60, 0.10, 0.22) if is_core or kind_key == "core" else Color(0.18, 0.48, 0.94, 0.22))
	return _make_badge(potential_texture(is_core or kind_key == "core" or kind_key == "employee", partner_id, pot_id), px, bg, bd, 2 if px < 56 else 3, 999, clampi(px / 8, 3, 10), 999, 4 if px < 56 else 8, sc, 2 if px < 56 else 3)

static func make_section_header(title: String, icon_name: String, color: Color = UITheme.GOLD, font_size: int = 18) -> HBoxContainer:
	var h := UI.hbox(null, 6); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "": h.add_child(make_icon(icon_name, font_size + 2, color))
	UI.lbl(h, title, font_size, color, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h
