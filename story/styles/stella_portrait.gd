@tool
extends "res://addons/dialogic/Modules/Character/dialogic_portrait.gd"

@export_group('Main')
@export_file var image := ""

var unhighlighted_color := Color.WHITE
var state_highlighted := false
var _sprite_base_y := 0.0
var _sprite_base_ready := false
var _focus_tween: Tween = null

func _update_portrait(passed_character: DialogicCharacter, passed_portrait: String) -> void:
	apply_character_and_portrait(passed_character, passed_portrait)
	apply_texture($Portrait, image); _cache_base()

func _ready() -> void:
	if Engine.is_editor_hint(): return
	self.modulate = Color.WHITE; _cache_base()

func _should_do_portrait_update(_c: DialogicCharacter, _p: String) -> bool: return false

func _cache_base() -> void:
	var sp := get_node_or_null("Portrait") as Node2D
	if sp != null: _sprite_base_y = sp.position.y; _sprite_base_ready = true

func _set_focus(active: bool) -> void:
	if not _sprite_base_ready: _cache_base()
	if _focus_tween != null and _focus_tween.is_valid(): _focus_tween.kill()
	_focus_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_focus_tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	var sp := get_node_or_null("Portrait") as Node2D
	if sp != null and _sprite_base_ready:
		_focus_tween.tween_property(sp, "position:y", _sprite_base_y - (6.0 if active else 0.0), 0.18)
	state_highlighted = active

func _highlight() -> void: _set_focus(true)
func _unhighlight() -> void: _set_focus(false)
