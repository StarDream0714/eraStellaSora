class_name PortraitLoader
extends RefCounted

static func apply_image(target: Control, res_path: String, fallback_title: String = "", fallback_sub: String = "") -> void:
	var tex: Texture2D = UIIcons.load_tex(res_path) if res_path != "" else null
	if tex != null:
		if target.get_child_count() == 1 and target.get_child(0) is TextureRect:
			(target.get_child(0) as TextureRect).texture = tex
			return
		UI.clear(target)
		var tr := UI.tex(target, tex, Vector2.ZERO)
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	UI.clear(target)
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_theme_stylebox_override("panel", UI.box(UITheme.CARD, UITheme.GOLD, 8, 10, 10))
	target.add_child(p)
	var v := UI.vbox(p, 4)
	UI.lbl(v, fallback_title, 26, UITheme.GOLD)
	UI.lbl(v, fallback_sub, 14, UITheme.MUTED)

static func apply_portrait(target: Control, char_key: String, display_name: String, subtitle: String = "") -> void:
	apply_image(target, "res://assets/portraits/%s.png" % char_key, display_name, subtitle)

static func apply_monster(target: Control, enemy: Dictionary) -> void:
	var path := str(enemy.get("image", ""))
	if path == "":
		var eid := int(enemy.get("id", enemy.get("enemy_id", 0)))
		if eid > 0: path = "res://assets/monsters/enemy_%d.png" % eid
	apply_image(target, path, str(enemy.get("name", "怪物")), "星塔怪物")
