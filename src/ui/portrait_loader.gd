class_name PortraitLoader
extends RefCounted

static func apply_image(target: Control, res_path: String, fallback_title: String = "", fallback_sub: String = "") -> void:
	for c in target.get_children():
		target.remove_child(c)
		c.queue_free()
	var tex: Texture2D = null
	if res_path != "":
		if ResourceLoader.exists(res_path):
			tex = load(res_path) as Texture2D
		if tex == null and FileAccess.file_exists(res_path):
			var img: Image = Image.load_from_file(ProjectSettings.globalize_path(res_path))
			if img != null:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		var tex_rect := TextureRect.new()
		tex_rect.texture = tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		target.add_child(tex_rect)
		return
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	var st := StyleBoxFlat.new()
	st.bg_color = UITheme.CARD
	st.border_color = UITheme.GOLD
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	target.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var n := Label.new()
	n.text = fallback_title
	n.add_theme_color_override("font_color", UITheme.GOLD)
	n.add_theme_font_size_override("font_size", 26)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	var s := Label.new()
	s.text = fallback_sub
	s.add_theme_color_override("font_color", UITheme.MUTED)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(s)

static func apply_portrait(target: Control, char_key: String, display_name: String, subtitle: String = "") -> void:
	apply_image(target, "res://assets/portraits/%s.png" % char_key, display_name, subtitle)

static func apply_monster(target: Control, enemy: Dictionary) -> void:
	var path := str(enemy.get("image", ""))
	if path == "":
		var eid := int(enemy.get("id", enemy.get("enemy_id", 0)))
		if eid > 0:
			path = "res://assets/monsters/enemy_%d.png" % eid
	apply_image(target, path, str(enemy.get("name", "怪物")), "星塔怪物")
