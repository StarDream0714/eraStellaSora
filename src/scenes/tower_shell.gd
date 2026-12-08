extends Control

const HudScene := preload("res://src/scenes/components/tower_hud.tscn")

var c: GameController
var content_host: Control
var hud: Control

func setup(ctrl: GameController) -> void: c = ctrl; _build()

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "tower")
	var v := UI.vbox(self, 6); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hp := MarginContainer.new(); hp.add_theme_constant_override("margin_left", 14); hp.add_theme_constant_override("margin_right", 14)
	hp.add_theme_constant_override("margin_top", 8); hp.add_theme_constant_override("margin_bottom", 0); v.add_child(hp)
	hud = HudScene.instantiate(); hud.custom_minimum_size = Vector2(0, 78); hp.add_child(hud); hud.setup(c)
	content_host = Control.new(); content_host.name = "ContentHost"
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL; content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(content_host)

func show_content(node: Control) -> void:
	UI.clear(content_host); content_host.add_child(node); node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); UIMotion.enter_page(node)
	if hud: hud.refresh()
