@tool
extends "res://addons/dialogic/Modules/Character/dialogic_portrait.gd"

## 星塔旅人定制立绘：明亮晴蓝底、说话高亮 + 呼吸聚焦；非说话立绘保持原色不变暗。
## 聚焦抬升只作用于内部 Portrait 子节点，绝不与 Dialogic 入场/弹跳动画争抢根节点 transform。

@export_group('Main')
@export_file var image := ""

## 非说话态：纯白，不变暗、不偏色。
var unhighlighted_color := Color(1, 1, 1, 1)

## `state_` 前缀的变量会在同场景换差分时被 Dialogic 复制，保证焦点状态延续。
var state_highlighted := false

var _sprite_base_y := 0.0
var _sprite_base_ready := false
var _focus_tween: Tween = null


func _update_portrait(passed_character: DialogicCharacter, passed_portrait: String) -> void:
	apply_character_and_portrait(passed_character, passed_portrait)
	apply_texture($Portrait, image)
	_cache_sprite_base()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	self.modulate = Color.WHITE
	_cache_sprite_base()


func _should_do_portrait_update(_character: DialogicCharacter, _portrait: String) -> bool:
	return false


func _cache_sprite_base() -> void:
	var sprite := get_node_or_null("Portrait") as Node2D
	if sprite != null:
		_sprite_base_y = sprite.position.y
		_sprite_base_ready = true


func _kill_focus_tween() -> void:
	if _focus_tween != null and _focus_tween.is_valid():
		_focus_tween.kill()
	_focus_tween = null


func _highlight() -> void:
	# 只渐变自身透明度，并在 Portrait 子节点上做 -6px 轻微抬升。
	# 根节点的 position/scale 完全留给 Dialogic 的 Fade In Up / Bounce 等演出动画。
	if not _sprite_base_ready:
		_cache_sprite_base()
	_kill_focus_tween()
	_focus_tween = create_tween()
	_focus_tween.set_parallel(true)
	_focus_tween.set_trans(Tween.TRANS_SINE)
	_focus_tween.set_ease(Tween.EASE_OUT)
	_focus_tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	var sprite := get_node_or_null("Portrait") as Node2D
	if sprite != null and _sprite_base_ready:
		_focus_tween.tween_property(sprite, "position:y", _sprite_base_y - 6.0, 0.18)
	state_highlighted = true


func _unhighlight() -> void:
	if not _sprite_base_ready:
		_cache_sprite_base()
	_kill_focus_tween()
	_focus_tween = create_tween()
	_focus_tween.set_parallel(true)
	_focus_tween.set_trans(Tween.TRANS_SINE)
	_focus_tween.set_ease(Tween.EASE_OUT)
	_focus_tween.tween_property(self, "modulate", Color.WHITE, 0.15)
	var sprite := get_node_or_null("Portrait") as Node2D
	if sprite != null and _sprite_base_ready:
		_focus_tween.tween_property(sprite, "position:y", _sprite_base_y, 0.18)
	state_highlighted = false