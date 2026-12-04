class_name UIMotion
extends RefCounted

static func _enabled(node: Node) -> bool:
	return node != null and is_instance_valid(node) and node.is_inside_tree() and DisplayServer.get_name() != "headless" and not Engine.is_editor_hint()

static func enter_page(node: Control, duration: float = 0.22) -> void:
	if not _enabled(node):
		return
	if node.has_meta("_ui_entered"):
		return
	node.set_meta("_ui_entered", true)
	node.modulate.a = 0.0
	var tw := node.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, duration)

static func pop_modal(panel: Control, duration: float = 0.22) -> void:
	if not _enabled(panel):
		return
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.94, 0.94)
	var center_fn := func() -> void:
		if is_instance_valid(panel):
			panel.pivot_offset = panel.size * 0.5
	center_fn.call_deferred()
	var tw := panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, duration * 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func stagger_children(container: Node, delay_step: float = 0.045, duration: float = 0.22) -> void:
	if not _enabled(container):
		return
	var idx := 0
	for child in container.get_children():
		if child is Control:
			var c := child as Control
			c.modulate.a = 0.0
			var tw := c.create_tween()
			tw.tween_interval(delay_step * idx)
			tw.tween_property(c, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			idx += 1

static func shake_hit(node: Control, intensity: float = 10.0, tint: Color = Color(1.0, 0.78, 0.80, 1.0)) -> void:
	if not _enabled(node):
		return
	# Never mutate position.x of HBox/VBoxContainer children (can overwrite container layout).
	# Use pivot-centered rotational jolt + squash + hit flash instead!
	var deg: float = clampf(intensity * 0.14, 0.8, 2.4)
	node.pivot_offset = node.size * 0.5
	node.modulate = tint
	var tw := node.create_tween()
	tw.tween_property(node, "rotation_degrees", -deg, 0.04)
	tw.parallel().tween_property(node, "scale", Vector2(1.015, 0.985), 0.04)
	tw.tween_property(node, "rotation_degrees", deg * 0.85, 0.045)
	tw.tween_property(node, "rotation_degrees", -deg * 0.45, 0.045)
	tw.tween_property(node, "rotation_degrees", 0.0, 0.05)
	tw.parallel().tween_property(node, "scale", Vector2.ONE, 0.05)
	tw.parallel().tween_property(node, "modulate", Color.WHITE, 0.14)

static func pulse_node(node: Control, tint: Color = Color(1.0, 0.96, 0.84, 1.0)) -> void:
	if not _enabled(node):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "modulate", tint, 0.10)
	tw.tween_property(node, "modulate", Color.WHITE, 0.18)

static func animate_bar(bar: ProgressBar, target_val: float, duration: float = 0.22) -> void:
	if bar == null or not is_instance_valid(bar):
		return
	if not _enabled(bar):
		bar.value = target_val
		return
	var tw := bar.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(bar, "value", target_val, duration)
