extends Control
var c: GameController
var content_host: Control
var hud: Control

func setup(ctrl: GameController) -> void:
	c = ctrl
	_build()

func _build() -> void:
	for x in get_children():
		x.queue_free()
	StellaBackdrop.attach(self, "tower")
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var hud_pad := MarginContainer.new()
	hud_pad.add_theme_constant_override("margin_left", 14)
	hud_pad.add_theme_constant_override("margin_right", 14)
	hud_pad.add_theme_constant_override("margin_top", 8)
	hud_pad.add_theme_constant_override("margin_bottom", 0)
	v.add_child(hud_pad)
	hud = preload("res://src/scenes/components/tower_hud.tscn").instantiate()
	hud.custom_minimum_size = Vector2(0, 78)
	hud_pad.add_child(hud)
	hud.setup(c)
	content_host = Control.new()
	content_host.name = "ContentHost"
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(content_host)

func show_content(node: Control) -> void:
	for x in content_host.get_children():
		content_host.remove_child(x)
		x.queue_free()
	content_host.add_child(node)
	UIMotion.enter_page(node)
	if hud:
		hud.refresh()
