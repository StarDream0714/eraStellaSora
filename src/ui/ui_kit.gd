class_name UI
extends RefCounted

static var _box_cache: Dictionary = {}

static func box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 10, pad_h: int = 10, pad_v: int = 6, bw: int = 1, shadow: int = 0, shadow_col: Color = Color(0.12, 0.28, 0.52, 0.11), shadow_y: int = 2) -> StyleBoxFlat:
	var key := "%d|%d|%d|%d|%d|%d|%d|%d|%d" % [bg.to_rgba32(), border.to_rgba32(), radius, pad_h, pad_v, bw, shadow, shadow_col.to_rgba32(), shadow_y]
	if _box_cache.has(key): return _box_cache[key] as StyleBoxFlat
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h; s.content_margin_right = pad_h
	s.content_margin_top = pad_v; s.content_margin_bottom = pad_v
	if shadow > 0:
		s.shadow_size = shadow; s.shadow_color = shadow_col; s.shadow_offset = Vector2(0, shadow_y)
	_box_cache[key] = s
	return s

static func clear(node: Node, keep_backdrop: bool = false) -> void:
	if node == null: return
	var bg := node.get_node_or_null("StellaBackdrop") if keep_backdrop else null
	for x in node.get_children():
		if x == bg: continue
		node.remove_child(x); x.queue_free()

static func page_shell(host: Control, mood: String, pad_h: int = 24, pad_v: int = 14, sep: int = 10, margin_name: String = "") -> VBoxContainer:
	clear(host, true)
	if host.get_node_or_null("StellaBackdrop") == null: StellaBackdrop.attach(host, mood)
	var m := MarginContainer.new()
	if margin_name != "": m.name = margin_name
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", pad_h); m.add_theme_constant_override("margin_right", pad_h)
	m.add_theme_constant_override("margin_top", pad_v); m.add_theme_constant_override("margin_bottom", pad_v)
	host.add_child(m)
	return vbox(m, sep)

static func vbox(parent: Node, sep: int = 6, expand_x: bool = false, expand_y: bool = false) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	if expand_x: v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_y: v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(v)
	return v

static func hbox(parent: Node, sep: int = 8, align: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_BEGIN, expand_x: bool = false, expand_y: bool = false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = align
	if expand_x: h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_y: h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(h)
	return h

static func flow(parent: Node, hsep: int = 5, vsep: int = 4) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", hsep); f.add_theme_constant_override("v_separation", vsep)
	if parent != null: parent.add_child(f)
	return f

static func panel(parent: Node, variation: String = "SubPanel", expand_x: bool = false, expand_y: bool = false, min_sz: Vector2 = Vector2.ZERO, clip: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	if variation != "": p.theme_type_variation = variation
	if expand_x: p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if expand_y: p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if min_sz != Vector2.ZERO: p.custom_minimum_size = min_sz
	p.clip_contents = clip
	if parent != null: parent.add_child(p)
	return p

static func scroll_vbox(parent: Node, sep: int = 6) -> Array:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(sc)
	var v := vbox(sc, sep, true)
	return [sc, v]

static func spacer(parent: Node, horiz: bool = true) -> Control:
	var s := Control.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if horiz: s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else: s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(s)
	return s

static func sep(parent: Node, color: Color = Color("#D6E5F4")) -> ColorRect:
	var r := ColorRect.new()
	r.color = color; r.custom_minimum_size = Vector2(0, 1); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(r)
	return r

static func lbl(parent: Node, text: String, size: int = 14, color: Color = UITheme.TEXT, wrap: bool = true, expand_x: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text; l.horizontal_alignment = align
	if size > 0: l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if expand_x: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if parent != null: parent.add_child(l)
	return l

static func ellipsis_lbl(parent: Node, text: String, size: int = 14, color: Color = UITheme.TEXT) -> Label:
	var l := lbl(parent, text, size, color, false, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l

static func btn(parent: Node, text: String, cb: Callable = Callable(), variation: String = "SecondaryButton", min_sz: Vector2 = Vector2.ZERO, expand_x: bool = false, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text; b.disabled = disabled
	if variation != "": b.theme_type_variation = variation
	if min_sz != Vector2.ZERO: b.custom_minimum_size = min_sz
	if expand_x: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cb.is_valid(): b.pressed.connect(cb)
	if parent != null: parent.add_child(b)
	return b

static func tex(parent: Node, t: Texture2D, sz: Vector2, cover: bool = false) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t; tr.custom_minimum_size = sz
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null: parent.add_child(tr)
	return tr

static func portrait_frame(sz: Vector2, key_or_enemy: Variant, display_name: String = "", sub: String = "", is_monster: bool = false) -> PanelContainer:
	var p := panel(null, "SubPanel", false, false, sz, true)
	var m := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]: m.add_theme_constant_override(side, 4)
	p.add_child(m)
	var art := Control.new()
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL; art.size_flags_vertical = Control.SIZE_EXPAND_FILL; art.clip_contents = true
	m.add_child(art)
	if is_monster: PortraitLoader.apply_monster(art, key_or_enemy as Dictionary)
	else: PortraitLoader.apply_portrait(art, str(key_or_enemy), display_name, sub)
	return p

static func notice(text: String, icon_name: String = "alert-circle", bg: Color = UITheme.RED_SOFT, fg: Color = UITheme.RED, font_size: int = 13) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", box(bg, Color(fg.r, fg.g, fg.b, 0.32), 10, 10, 6))
	var h := hbox(p, 6)
	h.add_child(UIIcons.make_icon(icon_name, 16, fg))
	lbl(h, text, font_size, fg, true, true)
	return p

static func coin_pill(text: String, bg: Color = UITheme.GOLD_SOFT, fg: Color = UITheme.GOLD, icon_sz: int = 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", box(bg, Color(fg.r, fg.g, fg.b, 0.25), 999, 10, 4))
	var h := hbox(p, 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tr := tex(h, UIIcons.coin_texture(), Vector2(icon_sz, icon_sz))
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl(h, text, 13, fg, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func chip_thumb(cid: int, sz: Vector2 = Vector2(44, 30)) -> PanelContainer:
	var p := panel(null, "", false, false, sz, true)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(Color.WHITE, UITheme.BORDER, 4, 1, 1))
	tex(p, UIIcons.chip_texture(cid), sz - Vector2(2, 2))
	return p

static func partner_bar(data: EraDataRegistry, selected: String, on_select: Callable, caption: String = "", tip_fmt: String = "查看 %s") -> HBoxContainer:
	var bar := hbox(null, 6)
	bar.name = "PartnerSwitcher"
	if caption != "": lbl(bar, caption, 13, UITheme.MUTED, false)
	for pid in ["laru", "caramel", "chitose", "natsuka", "xiaohe"]:
		var pname := data.partner_name(pid)
		var b := btn(bar, pname, on_select.bind(pid), "PrimaryButton" if pid == selected else "SecondaryButton", Vector2(0, 32), true)
		b.icon = UIIcons.partner_avatar_texture(pid)
		b.add_theme_constant_override("icon_max_width", 22)
		b.tooltip_text = tip_fmt % pname
	return bar

static func overlay_shell(host: Control, prefix: String, card_w: float, z: int = 0) -> Dictionary:
	if z > 0: host.z_index = z
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = prefix + "Shade"; shade.color = Color(0.09, 0.18, 0.34, 0.48)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(shade)
	var center := CenterContainer.new()
	center.name = prefix + "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(center)
	var card := panel(center, "CardPanel", false, false, Vector2(card_w, 0))
	card.name = prefix + "Card"; card.mouse_filter = Control.MOUSE_FILTER_STOP
	UIMotion.pop_modal(card)
	var body := vbox(card, 10)
	body.name = prefix + "Body"
	return {"shade": shade, "center": center, "card": card, "body": body}
