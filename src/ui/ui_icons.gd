class_name UIIcons
extends RefCounted

const MI_FONT_PATH := "res://addons/icons-fonts/icons_fonts/MaterialIcons/material_design_icons.ttf"
const MI_JSON_PATH := "res://addons/icons-fonts/icons_fonts/MaterialIcons/icons.json"

static var _mi_font: Font = null
static var _mi_dict: Dictionary = {}
static var _mi_loaded: bool = false
static var _tex_cache: Dictionary = {}

static func _ensure_mi() -> void:
	if _mi_loaded:
		return
	_mi_loaded = true
	if ResourceLoader.exists(MI_FONT_PATH):
		_mi_font = load(MI_FONT_PATH) as Font
	if FileAccess.file_exists(MI_JSON_PATH):
		var f := FileAccess.open(MI_JSON_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				_mi_dict = parsed

static func glyph(icon_name: String) -> String:
	_ensure_mi()
	if _mi_dict.has(icon_name):
		return char(("0x" + str(_mi_dict[icon_name])).hex_to_int())
	return ""

static func mi_font() -> Font:
	_ensure_mi()
	return _mi_font

static func make_icon(icon_name: String, size: int = 18, color: Color = UITheme.CYAN) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var g := glyph(icon_name)
	var f := mi_font()
	if g != "" and f != null:
		l.text = g
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", size)
	else:
		l.text = "✦"
		l.add_theme_font_size_override("font_size", maxi(12, size - 2))
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size = Vector2(size + 2, size + 2)
	return l

static func make_pill(text: String, icon_name: String = "", bg: Color = UITheme.AZURE_SOFT, fg: Color = UITheme.CYAN, border: Color = Color(0.18, 0.48, 0.94, 0.25), tooltip: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	if tooltip != "":
		p.tooltip_text = tooltip
		p.mouse_filter = Control.MOUSE_FILTER_PASS
	else:
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if icon_name != "":
		h.add_child(make_icon(icon_name, 15, fg))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", fg)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(lbl)
	return p

static func load_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var t := load(path) as Texture2D
	if t != null:
		_tex_cache[path] = t
	return t

static func make_tex_rect(path: String, sz: Vector2 = Vector2(28, 28), keep_cover: bool = false) -> TextureRect:
	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if keep_cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = load_tex(path)
	return tr

static func skill_texture(sid: int) -> Texture2D:
	if sid >= 0 and sid <= 3:
		return load_tex("res://assets/icons/skill_%d.png" % sid)
	return load_tex("res://assets/icons/shop_item_3.png")

static func chip_texture(chip_id: int) -> Texture2D:
	if chip_id >= 1 and chip_id <= 7:
		return load_tex("res://assets/chips/chip_%d.png" % chip_id)
	return null

static func shop_item_texture(item_id: int) -> Texture2D:
	if item_id >= 1 and item_id <= 4:
		return load_tex("res://assets/icons/shop_item_%d.png" % item_id)
	return null

static func spirit_texture(spirit_id: int) -> Texture2D:
	return load_tex("res://assets/icons/spirit_%d.png" % spirit_id)

static func coin_texture() -> Texture2D:
	return load_tex("res://assets/icons/coin.png")

static func potential_texture(is_core: bool) -> Texture2D:
	return load_tex("res://assets/icons/pot_core.png" if is_core else "res://assets/icons/pot_general.png")

static func make_skill_badge(sid: int, box_size: int = 46) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(box_size, box_size)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var bg := Color("#2B7BF4")
	var bd := Color("#1E64D4")
	if sid == 3:
		bg = Color("#E89B1C")
		bd = Color("#C27408")
	elif sid == 2:
		bg = Color("#5A6CE6")
		bd = Color("#3F50C8")
	elif sid > 3:
		bg = Color("#EAF3FF")
		bd = Color("#9EC2EC")
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = bd
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	frame.add_theme_stylebox_override("panel", sb)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = skill_texture(sid)
	var inner := maxi(16, box_size - 10)
	tr.custom_minimum_size = Vector2(inner, inner)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

static func make_potential_badge(is_core: bool, box_size: int = 92, category: String = "") -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(box_size, box_size)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	var pad := clampi(box_size / 8, 4, 10)
	var bw := 2 if box_size < 56 else 3
	var inner := maxi(16, box_size - pad * 2 - bw * 2)
	var bg: Color = Color("#2B7BF4")
	var border: Color = Color("#A9D0FF")
	var shadow_color: Color = Color(0.18, 0.48, 0.94, 0.22)
	if category == "employee":
		bg = Color("#8E54E9")
		border = Color("#DFC7FF")
		shadow_color = Color(0.56, 0.33, 0.91, 0.22)
	elif is_core or category == "core":
		bg = Color("#E89B1C")
		border = Color("#FFE39A")
		shadow_color = Color(0.90, 0.60, 0.10, 0.22)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(999)
	sb.shadow_size = 4 if box_size < 56 else 10
	sb.shadow_color = shadow_color
	sb.shadow_offset = Vector2(0, 2) if box_size < 56 else Vector2(0, 4)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	frame.add_theme_stylebox_override("panel", sb)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	var tr := TextureRect.new()
	tr.texture = potential_texture(is_core or category == "core" or category == "employee")
	tr.custom_minimum_size = Vector2(inner, inner)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(tr)
	return frame

static func make_section_header(title: String, icon_name: String, color: Color = UITheme.GOLD, font_size: int = 18) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		h.add_child(make_icon(icon_name, font_size + 2, color))
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return h
