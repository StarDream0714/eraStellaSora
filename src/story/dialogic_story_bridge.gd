class_name DialogicStoryBridge
extends RefCounted

var _on_done: Callable = Callable()
static var _active: Array = []
static var _prepared: bool = false
static var last_started_paths: Array[String] = []
static var _seq_paths: Array[String] = []
static var _seq_idx: int = 0
static var _seq_ctx: Dictionary = {}
static var _seq_on_done: Callable = Callable()
static var EMPLOYEE_SLUGS := {1: "betty", 2: "portia", 3: "perna", 4: "vega"}

static func play_common_timeline(key: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	return play_timeline("res://story/common/%s.dtl" % key, ctx, on_done)

static func play_employee_timeline(emp_id: int, chapter: int, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	var slug: String = EMPLOYEE_SLUGS.get(emp_id, "")
	if slug == "":
		printerr("[DialogicStoryBridge] Unknown employee id %d" % emp_id)
		if on_done.is_valid(): on_done.call()
		return null
	return play_timeline("res://story/common/employees/%s_ch%d.dtl" % [slug, chapter], ctx, on_done)

static func play_partner_timeline(partner_id: String, key: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	return play_timeline("res://story/partners/%s/%s.dtl" % [partner_id, key], ctx, on_done)

static func play_timeline(path: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	stop_if_running()
	last_started_paths = [path]
	return _play_internal(path, ctx, on_done)

static func play_sequence(paths: Array[String], ctx: Dictionary = {}, on_done: Callable = Callable()) -> void:
	stop_if_running()
	_seq_paths = paths.duplicate(); _seq_idx = 0; _seq_ctx = ctx.duplicate(); _seq_on_done = on_done
	last_started_paths = _seq_paths.duplicate()
	_start_next_in_sequence()

static func stop_if_running() -> void:
	_seq_paths.clear(); _seq_idx = 0; _seq_on_done = Callable()
	var d := DialogicUtil.autoload()
	for b in _active.duplicate():
		if b is DialogicStoryBridge:
			var br := b as DialogicStoryBridge
			if d != null and d.timeline_ended.is_connected(br._on_timeline_ended):
				d.timeline_ended.disconnect(br._on_timeline_ended)
			br._on_done = Callable()
	_active.clear()
	if d != null and (is_playing() or (d.has_subsystem("Styles") and d.Styles.has_active_layout_node())):
		_force_teardown_dialogic(d)

static func _force_teardown_dialogic(d) -> void:
	if d == null: return
	d._cleanup_previous_event()
	var tree: SceneTree = d.get_tree()
	if tree != null and tree.has_meta("dialogic_layout_node"):
		var layout: Variant = tree.get_meta("dialogic_layout_node")
		tree.remove_meta("dialogic_layout_node")
		if layout is Node and is_instance_valid(layout):
			if not layout.is_node_ready():
				for conn in layout.get_signal_connection_list("ready"):
					if layout.is_connected("ready", conn["callable"]): layout.disconnect("ready", conn["callable"])
			if layout.get_parent() != null: layout.get_parent().remove_child(layout)
			layout.queue_free()
	d.current_event_idx = -1; d.current_timeline_events = []
	d.current_state = DialogicGameHandler.States.IDLE; d.current_timeline = null
	if d.has_subsystem("Inputs"): d.Inputs.auto_advance.enabled_forced = false
	if d.has_subsystem("Backgrounds"):
		d.Backgrounds.scene = ""; d.Backgrounds.argument = ""
		for ch in d.Backgrounds.get_children():
			if ch is DialogicBackgroundTransition: d.Backgrounds.remove_child(ch); ch.queue_free()
	if d.has_subsystem("Portraits"):
		d.Portraits.portraits.clear(); d.Portraits.character_nodes.clear()
		for ch in d.Portraits.get_children():
			if ch is DialogicAnimation: d.Portraits.remove_child(ch); ch.queue_free()
	if d.has_subsystem("PortraitContainers"): d.PortraitContainers.container_info.clear()
	if d.has_subsystem("Text"):
		d.Text.dialog_text = ""; d.Text.dialog_text_parsed = ""; d.Text.speaker_identifier = ""; d.Text.text_sub_index = -1
	if d.paused: d.paused = false

static func skip_current_timeline() -> void:
	var d := DialogicUtil.autoload()
	if d == null: return
	if _active.is_empty():
		if is_playing(): d.end_timeline(true)
		return
	var bridges := _active.duplicate()
	_force_teardown_dialogic(d)
	for b in bridges:
		if b is DialogicStoryBridge: (b as DialogicStoryBridge)._on_timeline_ended()

static func is_playing() -> bool:
	var d := DialogicUtil.autoload()
	return d != null and d.current_timeline != null

static func _play_internal(path: String, ctx: Dictionary, on_done: Callable) -> DialogicStoryBridge:
	var bridge := DialogicStoryBridge.new()
	bridge._start(path, ctx, on_done)
	return bridge

static func _start_next_in_sequence() -> void:
	if _seq_idx >= _seq_paths.size():
		var cb := _seq_on_done
		_seq_on_done = Callable(); _seq_paths.clear(); _seq_idx = 0
		if cb.is_valid(): cb.call()
		return
	var path := _seq_paths[_seq_idx]
	_seq_idx += 1
	_play_internal(path, _seq_ctx, _on_sequence_timeline_ended)

static func _on_sequence_timeline_ended() -> void:
	_start_next_in_sequence.call_deferred()

func _start(path: String, ctx: Dictionary, on_done: Callable) -> void:
	_on_done = on_done
	_active.append(self)
	var d := DialogicUtil.autoload()
	if not _prepared:
		_prepared = true
		DialogicResourceUtil.update()
		DialogicStylesUtil.update_style_directory()
	if d != null:
		d.dialog_ending_timeline = null
		for pair in [["master_name", "魔王"], ["master_gender", "male"], ["partner_name", "菈露"], ["scene_location", ""], ["chapter_title", ""], ["bond_banner", ""]]:
			d.VAR.set_variable(pair[0], ctx.get(pair[0], pair[1]))
		if not d.timeline_ended.is_connected(_on_timeline_ended):
			d.timeline_ended.connect(_on_timeline_ended)
		d.start(path)
	else:
		_on_timeline_ended()

func _on_timeline_ended() -> void:
	_active.erase(self)
	var d := DialogicUtil.autoload()
	if d != null:
		if d.timeline_ended.is_connected(_on_timeline_ended):
			d.timeline_ended.disconnect(_on_timeline_ended)
		for k in ["scene_location", "chapter_title", "bond_banner"]:
			d.VAR.set_variable(k, "")
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid(): cb.call()
