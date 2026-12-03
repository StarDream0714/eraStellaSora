class_name PortraitLoader
extends RefCounted

static func apply_portrait(target: Control, char_key: String, display_name: String, subtitle: String = "") -> void:
	for c in target.get_children(): c.queue_free()
	var path := "res://assets/portraits/%s.png" % char_key
	var tex: Texture2D = null
	if FileAccess.file_exists(path): tex = load(path) as Texture2D
	if tex != null:
		var tex_rect := TextureRect.new(); tex_rect.texture=tex; tex_rect.expand_mode=TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex_rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT); target.add_child(tex_rect)
		return
	var p := PanelContainer.new(); p.set_anchors_preset(Control.PRESET_FULL_RECT)
	var st:=StyleBoxFlat.new(); st.bg_color=UITheme.CARD; st.border_color=UITheme.GOLD; st.set_border_width_all(1); st.set_corner_radius_all(8); p.add_theme_stylebox_override("panel",st)
	target.add_child(p)
	var v:=VBoxContainer.new(); p.add_child(v)
	var n:=Label.new(); n.text=display_name; n.add_theme_color_override("font_color",UITheme.GOLD); n.add_theme_font_size_override("font_size",26); v.add_child(n)
	var s:=Label.new(); s.text=subtitle; s.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(s)
