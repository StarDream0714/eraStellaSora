class_name DialogicStoryBridge
extends RefCounted

## Dialogic 2 演出桥接器：队列连播、安全清理与状态查询。

var _on_done: Callable = Callable()

## 保持活动中的桥接器引用，避免 RefCounted 在时间轴播放期间被回收。
static var _active: Array = []

## 最近一次播放请求启动的时间轴路径（连播队列则记录全部路径，按顺序），便于测试断言。
static var last_started_paths: Array[String] = []

## 连播队列状态。
static var _seq_paths: Array[String] = []
static var _seq_idx: int = 0
static var _seq_ctx: Dictionary = {}
static var _seq_on_done: Callable = Callable()

## 员工 id -> 时间轴 slug 映射（1->betty, 2->portia, 3->perna, 4->vega）。
static var EMPLOYEE_SLUGS := {1: "betty", 2: "portia", 3: "perna", 4: "vega"}


## 播放公共剧情时间轴（路径按 story/common/{key}.dtl 推导）。
static func play_common_timeline(key: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	var path := "res://story/common/%s.dtl" % key
	return play_timeline(path, ctx, on_done)


## 播放员工剧情时间轴（路径按 story/common/employees/{slug}_ch{chapter}.dtl 推导）。
static func play_employee_timeline(emp_id: int, chapter: int, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	var slug: String = EMPLOYEE_SLUGS.get(emp_id, "")
	if slug == "":
		printerr("[DialogicStoryBridge] Unknown employee id %d" % emp_id)
		if on_done.is_valid():
			on_done.call()
		return null
	var path := "res://story/common/employees/%s_ch%d.dtl" % [slug, chapter]
	return play_timeline(path, ctx, on_done)


## 播放搭档羁绊时间轴（路径按 story/partners/{partner_id}/{key}.dtl 推导）。
static func play_partner_timeline(partner_id: String, key: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	var path := "res://story/partners/%s/%s.dtl" % [partner_id, key]
	return play_timeline(path, ctx, on_done)


## 播放指定时间轴路径（单条）。
## 启动前先同步清理上一条时间轴/旧桥接器，避免连续调用时旧布局与旧回调残留。
static func play_timeline(path: String, ctx: Dictionary = {}, on_done: Callable = Callable()) -> DialogicStoryBridge:
	stop_if_running()
	last_started_paths.clear()
	last_started_paths.append(path)
	return _play_timeline_internal(path, ctx, on_done)


## 依次播放多个 .dtl：前一个 timeline_ended 后用 call_deferred 衔接下一个，全部播完后回调 on_done。
static func play_sequence(paths: Array[String], ctx: Dictionary = {}, on_done: Callable = Callable()) -> void:
	stop_if_running()
	_seq_paths = paths.duplicate()
	_seq_idx = 0
	_seq_ctx = ctx.duplicate()
	_seq_on_done = on_done
	last_started_paths.clear()
	last_started_paths.append_array(_seq_paths)
	_start_next_in_sequence()


## 若 Dialogic 正在播放时间轴，静默清除待播队列/回调并同步拆掉当前时间轴（防止切页残留）。
## 注意：绝不调用异步的 d.end_timeline()，否则其 dialog_ending_timeline（[clear]）会在下一条时间轴启动后醒来并清场。
static func stop_if_running() -> void:
	_seq_paths.clear()
	_seq_idx = 0
	_seq_on_done = Callable()
	var d := DialogicUtil.autoload()
	for b in _active.duplicate():
		if b is DialogicStoryBridge:
			var bridge := b as DialogicStoryBridge
			if d != null and d.timeline_ended.is_connected(bridge._on_timeline_ended):
				d.timeline_ended.disconnect(bridge._on_timeline_ended)
			bridge._on_done = Callable()
	_active.clear()
	if d != null and (is_playing() or (d.has_subsystem("Styles") and d.Styles.has_active_layout_node())):
		_force_teardown_dialogic(d)


## 同步彻底清理 Dialogic 当前播放现场（布局、事件回调、各子系统状态）。
## 供 stop_if_running() 与 skip_current_timeline() 共用；不触发任何异步收尾时间轴。
static func _force_teardown_dialogic(d) -> void:
	if d == null:
		return

	# 1) 断开进行中的事件回调，防止其继续 handle_next_event。
	d._cleanup_previous_event()

	# 2) 同步移除并释放当前布局节点。
	#    先移除树中节点，让 background_holder.tree_exited 正常断开过渡节点信号；
	#    再断开尚未 ready 的 ready 连接（否则旧布局 ready 后会清掉新时间轴）。
	var tree: SceneTree = d.get_tree()
	if tree != null and tree.has_meta("dialogic_layout_node"):
		var layout: Variant = tree.get_meta("dialogic_layout_node")
		tree.remove_meta("dialogic_layout_node")
		if layout is Node and is_instance_valid(layout):
			if not layout.is_node_ready():
				for conn in layout.get_signal_connection_list("ready"):
					if layout.is_connected("ready", conn["callable"]):
						layout.disconnect("ready", conn["callable"])
			if layout.get_parent() != null:
				layout.get_parent().remove_child(layout)
			layout.queue_free()

	# 3) 清理核心播放状态。
	d.current_event_idx = -1
	d.current_timeline_events = []
	d.current_state = DialogicGameHandler.States.IDLE
	d.current_timeline = null

	# 4) 输入状态：只解除强制自动推进，保留 auto_skip.enabled 跨时间轴状态。
	if d.has_subsystem("Inputs"):
		d.Inputs.auto_advance.enabled_forced = false

	# 5) 背景：清空状态并释放残留过渡动画节点。
	if d.has_subsystem("Backgrounds"):
		d.Backgrounds.scene = ""
		d.Backgrounds.argument = ""
		for child in d.Backgrounds.get_children():
			if child is DialogicBackgroundTransition:
				d.Backgrounds.remove_child(child)
				child.queue_free()

	# 6) 立绘：清空状态并释放残留动画节点。
	if d.has_subsystem("Portraits"):
		d.Portraits.portraits.clear()
		d.Portraits.character_nodes.clear()
		for child in d.Portraits.get_children():
			if child is DialogicAnimation:
				d.Portraits.remove_child(child)
				child.queue_free()

	# 7) 立绘容器位置缓存（避免新时间轴沿用旧 default_translation）。
	if d.has_subsystem("PortraitContainers"):
		d.PortraitContainers.container_info.clear()

	# 8) 文本状态。
	if d.has_subsystem("Text"):
		d.Text.dialog_text = ""
		d.Text.dialog_text_parsed = ""
		d.Text.speaker_identifier = ""
		d.Text.text_sub_index = -1

	# 9) 必须在子系统状态（尤其是 Portraits.character_nodes）清空之后再解除暂停，
	#    否则 paused setter 触发 _resume() 会访问已移除布局中的旧立绘节点。
	if d.paused:
		d.paused = false


## 跳过当前时间轴（供对话框「跳过」按钮调用）。
## 有桥接器时同步拆场并触发 on_done，保证连播队列立即、干净地衔接下一条；
## 无桥接器但仍在播放时退回 d.end_timeline(true)（跳过异步收尾）。
static func skip_current_timeline() -> void:
	var d := DialogicUtil.autoload()
	if d == null:
		return
	if _active.is_empty():
		if is_playing():
			d.end_timeline(true)
		return
	var bridges := _active.duplicate()
	_force_teardown_dialogic(d)
	for b in bridges:
		if b is DialogicStoryBridge:
			(b as DialogicStoryBridge)._on_timeline_ended()


## 是否正在播放时间轴。
static func is_playing() -> bool:
	var d := DialogicUtil.autoload()
	return d != null and d.current_timeline != null


## 内部：启动一条时间轴，不修改 last_started_paths（连播队列内部使用）。
static func _play_timeline_internal(path: String, ctx: Dictionary, on_done: Callable) -> DialogicStoryBridge:
	var bridge := DialogicStoryBridge.new()
	bridge._start(path, ctx, on_done)
	return bridge


## 连播队列：启动下一条；队列耗尽则回调 on_done。
static func _start_next_in_sequence() -> void:
	if _seq_idx >= _seq_paths.size():
		var cb := _seq_on_done
		_seq_on_done = Callable()
		_seq_paths.clear()
		_seq_idx = 0
		if cb.is_valid():
			cb.call()
		return
	var path: String = _seq_paths[_seq_idx]
	_seq_idx += 1
	_play_timeline_internal(path, _seq_ctx, _on_sequence_timeline_ended)


## 连播队列中单条时间轴结束：延迟衔接下一条。
static func _on_sequence_timeline_ended() -> void:
	(func() -> void: _start_next_in_sequence()).call_deferred()


func _start(path: String, ctx: Dictionary, on_done: Callable) -> void:
	_on_done = on_done
	_active.append(self)
	_prepare()
	_inject(ctx)
	var d = DialogicUtil.autoload()
	if d != null:
		if not d.timeline_ended.is_connected(_on_timeline_ended):
			d.timeline_ended.connect(_on_timeline_ended)
		d.start(path)
	else:
		_on_timeline_ended()


## 确保资源目录与样式目录就绪，并禁用 Dialogic 默认的异步 [clear] 收尾时间轴。
## 所有 23 条 .dtl 自身已有立绘离场演出，异步收尾只会在连播时产生竞态。
func _prepare() -> void:
	DialogicResourceUtil.update()
	DialogicStylesUtil.update_style_directory()
	var d := DialogicUtil.autoload()
	if d != null:
		d.dialog_ending_timeline = null


## 注入变量（缺省用默认魔王名/性别/搭档名）。
func _inject(ctx: Dictionary) -> void:
	var d = DialogicUtil.autoload()
	if d == null:
		return
	d.VAR.set_variable("master_name", ctx.get("master_name", "魔王"))
	d.VAR.set_variable("master_gender", ctx.get("master_gender", "male"))
	d.VAR.set_variable("partner_name", ctx.get("partner_name", "菈露"))
	d.VAR.set_variable("scene_location", ctx.get("scene_location", ""))
	d.VAR.set_variable("chapter_title", ctx.get("chapter_title", ""))
	d.VAR.set_variable("bond_banner", ctx.get("bond_banner", ""))


## 时间轴结束：断开监听，清理场景级状态，回调 on_done。
func _on_timeline_ended() -> void:
	_active.erase(self)
	var d = DialogicUtil.autoload()
	if d != null:
		if d.timeline_ended.is_connected(_on_timeline_ended):
			d.timeline_ended.disconnect(_on_timeline_ended)
		d.VAR.set_variable("scene_location", "")
		d.VAR.set_variable("chapter_title", "")
		d.VAR.set_variable("bond_banner", "")
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()
