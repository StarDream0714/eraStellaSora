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

## 统一属性标签徽章：浅色高对比、悬停稳定弹出原生详情。
## matched=true 时边框加粗且文字前缀 ★，用于强调「弱点克制」。
static func make_element_pill(element: String, compact: bool = false, matched: bool = false) -> PanelContainer:
	var s := ElementSystem.spec(element)
	var bg: Color = s["bg"]
	var fg: Color = s["fg"]
	var border: Color = s["border"]
	var icon_name: String = str(s["icon"])
	var elem_name: String = str(s["name"])

	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.tooltip_text = ElementSystem.build_element_tooltip(element)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2 if matched else 1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", sb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(h)
	var icon_size := 13 if compact else 15
	var label_text := "%s" % elem_name if compact else "%s属性" % elem_name
	if matched:
		label_text = "★%s" % label_text
	h.add_child(make_icon(icon_name, icon_size, fg))
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 12 if compact else 13)
	lbl.add_theme_color_override("font_color", fg)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(lbl)
	return pill

## 敌方弱点展示行：弱点属性胶囊 + 匹配时的「削韧+35％」高亮，全程带悬浮详情。
static func make_weakness_row(weaknesses: Array, player_element: String = "", compact: bool = false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var caption := Label.new()
	caption.text = "弱点"
	caption.add_theme_font_size_override("font_size", 11 if compact else 12)
	caption.add_theme_color_override("font_color", UITheme.MUTED)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(caption)

	var tip := ElementSystem.build_weakness_tooltip(weaknesses, player_element)
	if weaknesses.is_empty():
		var none := Label.new()
		none.text = "无弱点"
		none.add_theme_font_size_override("font_size", 11 if compact else 12)
		none.add_theme_color_override("font_color", UITheme.MUTED)
		none.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(none)
		return row

	var matched := player_element != "" and ElementSystem.matches_weakness(player_element, weaknesses)
	var p_norm := ElementSystem.normalize(player_element) if player_element != "" else ""
	for w in weaknesses:
		var w_matched := p_norm != "" and ElementSystem.normalize(str(w)) == p_norm
		var pill := make_element_pill(str(w), true, w_matched)
		pill.tooltip_text = tip
		row.add_child(pill)

	if matched:
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_STOP
		badge.tooltip_text = tip
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = UITheme.GOLD_SOFT
		bsb.border_color = UITheme.GOLD
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(10)
		bsb.content_margin_left = 8
		bsb.content_margin_right = 8
		bsb.content_margin_top = 3
		bsb.content_margin_bottom = 3
		badge.add_theme_stylebox_override("panel", bsb)
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override("separation", 4)
		bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(bh)
		bh.add_child(make_icon("lightning-bolt", 13 if compact else 15, UITheme.GOLD))
		var bl := Label.new()
		bl.text = "削韧+35％" if compact else "弱点克制 · 削韧+35％"
		bl.add_theme_font_size_override("font_size", 12)
		bl.add_theme_color_override("font_color", UITheme.GOLD)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bh.add_child(bl)
		row.add_child(badge)
	return row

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

static func _normalize_partner_id(partner_id: String) -> String:
	var pid := partner_id.strip_edges()
	return pid if pid != "" else "laru"

static func partner_avatar_texture(partner_id: String) -> Texture2D:
	var pid := _normalize_partner_id(partner_id)
	var tex := load_tex("res://assets/icons/partners/%s/avatar.png" % pid)
	if tex != null:
		return tex
	if pid != "laru":
		return load_tex("res://assets/icons/partners/laru/avatar.png")
	return null

static func skill_texture(sid: int, partner_id: String = "laru") -> Texture2D:
	var pid := _normalize_partner_id(partner_id)
	if sid >= 0 and sid <= 3:
		var cache_key := "skill_%s_%d" % [pid, sid]
		if _tex_cache.has(cache_key):
			return _tex_cache.get(cache_key) as Texture2D
		var partner_tex := load_tex("res://assets/icons/partners/%s/skill_%d.png" % [pid, sid])
		if partner_tex != null:
			_tex_cache[cache_key] = partner_tex
			return partner_tex
		return load_tex("res://assets/icons/skill_%d.png" % sid)
	if sid >= 13:
		var extra_tex := load_tex("res://assets/icons/skill_%d.png" % sid)
		if extra_tex != null:
			return extra_tex
	return load_tex("res://assets/icons/shop_item_3.png")

static func chip_texture(chip_id: int) -> Texture2D:
	if chip_id >= 1:
		var chip_path := "res://assets/chips/chip_%d.png" % chip_id
		if ResourceLoader.exists(chip_path):
			return load_tex(chip_path)
	return null

static func shop_item_texture(item_id: int) -> Texture2D:
	if item_id >= 1 and item_id <= 4:
		return load_tex("res://assets/icons/shop_item_%d.png" % item_id)
	return null

static func spirit_texture(spirit_id: int) -> Texture2D:
	return load_tex("res://assets/icons/spirit_%d.png" % spirit_id)

static func coin_texture() -> Texture2D:
	return load_tex("res://assets/icons/coin.png")

static func potential_texture(is_core: bool, partner_id: String = "laru", pot_id: int = -1) -> Texture2D:
	if is_core and pot_id >= 0 and pot_id <= 11:
		var pid := _normalize_partner_id(partner_id)
		var cache_key := "pot_%s_%d" % [pid, pot_id]
		if _tex_cache.has(cache_key):
			return _tex_cache.get(cache_key) as Texture2D
		var partner_tex := load_tex("res://assets/icons/partners/%s/pot_%d.png" % [pid, pot_id])
		if partner_tex != null:
			_tex_cache[cache_key] = partner_tex
			return partner_tex
	return load_tex("res://assets/icons/pot_core.png" if is_core else "res://assets/icons/pot_general.png")

static func make_skill_badge(sid: int, px: int = 44, partner_id: String = "laru") -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true

	# Partner skill art ships as white line work, so use a saturated soft-tone base
	# plus a translucent inner tray to keep the glyph crisp on bright cards.
	var bg := Color("#2B7BF4")
	var border := Color("#1E64D4")
	if sid == 3:
		bg = Color("#E89B1C")
		border = Color("#C27408")
	elif sid == 2:
		bg = Color("#5A6CE6")
		border = Color("#3F50C8")
	elif sid == 1:
		bg = Color("#2B7BF4")
		border = Color("#1E64D4")
	elif sid > 3:
		bg = Color("#5C6F8F")
		border = Color("#44546E")
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(maxi(8, px / 5))
	var outer_margin := maxi(3, px / 10)
	sb.content_margin_left = outer_margin
	sb.content_margin_right = outer_margin
	sb.content_margin_top = outer_margin
	sb.content_margin_bottom = outer_margin
	frame.add_theme_stylebox_override("panel", sb)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	var tray := PanelContainer.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.clip_contents = true
	var tray_size := maxi(16, px - outer_margin * 2 - 2)
	tray.custom_minimum_size = Vector2(tray_size, tray_size)
	var tray_style := StyleBoxFlat.new()
	tray_style.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	tray_style.border_color = Color(1.0, 1.0, 1.0, 0.28)
	tray_style.set_border_width_all(1)
	tray_style.set_corner_radius_all(maxi(6, px / 6))
	tray_style.content_margin_left = 2
	tray_style.content_margin_right = 2
	tray_style.content_margin_top = 2
	tray_style.content_margin_bottom = 2
	tray.add_theme_stylebox_override("panel", tray_style)
	center.add_child(tray)
	var tr := TextureRect.new()
	tr.texture = skill_texture(sid, partner_id)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_size := maxi(14, tray_size - 6)
	tr.custom_minimum_size = Vector2(art_size, art_size)
	tray.add_child(tr)
	return frame

static func make_potential_badge(is_core: bool, px: int = 44, kind_key: String = "", partner_id: String = "laru", pot_id: int = -1) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(px, px)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true

	var pad := clampi(px / 8, 3, 10)
	var border_width := 2 if px < 56 else 3
	var bg := Color("#2B7BF4")
	var border := Color("#A9D0FF")
	var shadow_color := Color(0.18, 0.48, 0.94, 0.22)
	if kind_key == "employee":
		bg = Color("#8E54E9")
		border = Color("#DFC7FF")
		shadow_color = Color(0.56, 0.33, 0.91, 0.22)
	elif is_core or kind_key == "core":
		bg = Color("#E89B1C")
		border = Color("#FFE39A")
		shadow_color = Color(0.90, 0.60, 0.10, 0.22)

	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(999)
	sb.shadow_size = 4 if px < 56 else 8
	sb.shadow_color = shadow_color
	sb.shadow_offset = Vector2(0, 2) if px < 56 else Vector2(0, 3)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	frame.add_theme_stylebox_override("panel", sb)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(center)
	var tray_size := maxi(16, px - pad * 2 - border_width * 2)
	var tray := PanelContainer.new()
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.clip_contents = true
	tray.custom_minimum_size = Vector2(tray_size, tray_size)
	var tray_style := StyleBoxFlat.new()
	tray_style.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	tray_style.border_color = Color(1.0, 1.0, 1.0, 0.26)
	tray_style.set_border_width_all(1)
	tray_style.set_corner_radius_all(999)
	tray_style.content_margin_left = 2
	tray_style.content_margin_right = 2
	tray_style.content_margin_top = 2
	tray_style.content_margin_bottom = 2
	tray.add_theme_stylebox_override("panel", tray_style)
	center.add_child(tray)
	var tr := TextureRect.new()
	tr.texture = potential_texture(is_core or kind_key == "core" or kind_key == "employee", partner_id, pot_id)
	tr.custom_minimum_size = Vector2(maxi(14, tray_size - 6), maxi(14, tray_size - 6))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(tr)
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
