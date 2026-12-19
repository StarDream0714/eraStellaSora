extends SceneTree

## Dialogic 2 演出原型回归测试。
## 验证：autoload 挂载、10 角色 + 表情差分/18 张实景背景有效、样式/背景/立绘入场、
## 历史回看关闭零递归、魔王半身像联动（性别/表情/名字牌/边距）、横线/双标签已移除。

var failures: Array[String] = []
var checks: int = 0

var bg_args: Array = []
var joined: Array = []
var intro_maou_info := {}

const EXPR_SETS := {
	"laru": ["normal", "closed_eyes", "talk", "smug", "soft", "happy", "serious", "worried", "dazed", "shock", "grin", "pout", "wink", "blush_happy", "angry", "excited", "shy", "flustered", "laugh", "tender"],
	"caramel": ["angry", "blush_happy", "closed_eyes", "excited", "flustered", "happy", "laugh", "normal", "pout", "serious", "shock", "shy", "smug", "soft", "talk", "tender", "wink", "worried"],
	"chitose": ["angry", "blush_happy", "closed_eyes", "dazed", "flustered", "happy", "laugh", "normal", "pout", "serious", "shock", "shy", "soft", "talk", "tender", "worried"],
	"natsuka": ["angry", "blush_happy", "closed_eyes", "dazed", "excited", "flustered", "happy", "laugh", "normal", "pout", "serious", "shadow", "shock", "shy", "smug", "soft", "talk", "tender", "wink", "worried"],
	"xiaohe": ["angry", "blush_happy", "closed_eyes", "dazed", "excited", "flustered", "grin", "happy", "laugh", "normal", "pout", "sad", "serious", "shock", "shy", "smug", "soft", "talk", "tender", "wink", "worried"],
	"betty": ["normal", "closed_eyes", "talk", "wink", "annoyed", "soft", "flustered", "angry", "serious", "glare"],
	"portia": ["normal", "closed_eyes", "talk", "smile", "surprise"],
	"perna": ["normal", "closed_eyes", "happy", "surprise", "serious", "tease", "bright", "playful", "soft", "dark"],
	"vega": ["normal", "closed_eyes", "smile", "wink", "serious", "happy", "awkward", "soft", "somber"],
}
const MAOU_EXPRS := ["normal", "closed_eyes", "smile", "surprise", "happy", "serious", "shy", "talk"]
const BG_NAMES := ["bg_arcade_hall", "bg_camp_day", "bg_camp_warm", "bg_city_sunset", "bg_convenience_bench", "bg_flavio_street", "bg_forest_day", "bg_music_stage", "bg_philae_water", "bg_rain_pavilion", "bg_rest_shop", "bg_snow_court", "bg_tea_room", "bg_tower_corridor", "bg_tower_hall", "bg_tower_ruin", "bg_tower_store", "bg_troupe_room"]
const EXPECTED_NAMES := {"laru": "菈露", "caramel": "焦糖", "chitose": "千都世", "natsuka": "夏花", "xiaohe": "小禾", "betty": "贝缇丽", "portia": "波西亚", "perna": "珀尔娜", "vega": "维嘉尔", "maou": "{master_name}"}


func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures.append(msg)
		print("FAIL ", msg)
	else:
		print("ok   ", msg)


func _initialize() -> void:
	_check_static()
	_run.call_deferred()


func _check_static() -> void:
	var dlg = root.get_node_or_null("Dialogic")
	ck(dlg != null, "Dialogic autoload mounted")

	# 10 角色 dch 加载 + 表情差分贴图路径有效
	for char_id in EXPR_SETS:
		var dch = load("res://story/characters/%s.dch" % char_id)
		ck(dch != null and dch is DialogicCharacter, "%s.dch loads as DialogicCharacter" % char_id)
		if dch is DialogicCharacter:
			ck(dch.display_name == EXPECTED_NAMES[char_id], "%s display_name=%s" % [char_id, EXPECTED_NAMES[char_id]])
			ck(dch.portraits.size() == EXPR_SETS[char_id].size(), "%s has %d portrait slots" % [char_id, EXPR_SETS[char_id].size()])
			for expr in EXPR_SETS[char_id]:
				var p := "res://assets/portraits/expressions/%s/%s.png" % [char_id, expr]
				ck(ResourceLoader.exists(p) or FileAccess.file_exists(p), "expression %s/%s.png exists" % [char_id, expr])

	# maou 单独校验（空立绘表）
	var maou = load("res://story/characters/maou.dch")
	ck(maou != null and maou is DialogicCharacter, "maou.dch loads as DialogicCharacter")
	if maou is DialogicCharacter:
		ck(maou.display_name == "{master_name}", "maou display_name uses {master_name}")
		ck(maou.portraits.is_empty(), "maou portraits empty")

	# 魔王半身像差分（两种性别）
	for g in ["female", "male"]:
		for expr in MAOU_EXPRS:
			var p := "res://assets/portraits/maou_%s/%s.png" % [g, expr]
			ck(ResourceLoader.exists(p), "maou_%s/%s.png exists" % [g, expr])

	# 18 张实景背景加载有效
	for bg in BG_NAMES:
		var p := "res://assets/backgrounds/%s.png" % bg
		ck(ResourceLoader.exists(p) or FileAccess.file_exists(p), "background %s.png exists" % bg)
		var t = load(p) if ResourceLoader.exists(p) else null
		if t == null and FileAccess.file_exists(p):
			var bytes := FileAccess.get_file_as_bytes(p)
			var img := Image.new()
			if img.load_png_from_buffer(bytes) == OK:
				t = ImageTexture.create_from_image(img)
		ck(t is Texture2D, "background %s.png loads as texture" % bg)

	var style = load("res://story/styles/stella_vn_style.tres")
	ck(style != null, "stella_vn_style.tres loads")
	var tl = load("res://story/partners/laru/bond_lv1.dtl")
	ck(tl != null and tl is DialogicTimeline, "bond_lv1.dtl loads as DialogicTimeline")
	var intro_tl = load("res://story/partners/laru/intro.dtl")
	ck(intro_tl != null and intro_tl is DialogicTimeline, "laru/intro.dtl loads as DialogicTimeline")
	# 5 位搭档 × 10 条键 = 50 个 .dtl 均可加载；4 位新搭档 40 条原始文本零 菈露/laru。
	for pid in ["laru", "caramel", "chitose", "natsuka", "xiaohe"]:
		for key in ["intro", "bond_lv1", "bond_lv2", "bond_lv3", "bond_lv4", "bond_lv5", "truth_deja_vu", "ending_01_normal", "ending_02_true", "ending_03_special"]:
			var dtl_path := "res://story/partners/%s/%s.dtl" % [pid, key]
			var ntl = load(dtl_path)
			ck(ntl != null and ntl is DialogicTimeline, "%s/%s.dtl loads as DialogicTimeline" % [pid, key])
			if pid != "laru":
				var raw := FileAccess.get_file_as_string(dtl_path)
				ck(not raw.contains("菈露") and not raw.contains("laru"), "%s/%s.dtl has zero 菈露/laru residue" % [pid, key])

	var ia = ProjectSettings.get_setting("input/dialogic_default_action", null)
	var ia_ok := false
	if ia is Dictionary:
		ia_ok = (ia as Dictionary).get("events", []).size() >= 4
	ck(ia_ok, "dialogic_default_action has >=4 events")

	var dch_dir = ProjectSettings.get_setting("dialogic/directories/dch_directory", {})
	for id in ["laru", "caramel", "chitose", "natsuka", "xiaohe", "maou", "betty", "portia", "perna", "vega"]:
		ck(dch_dir.has(id), "dch_directory registers %s" % id)

	var vars = ProjectSettings.get_setting("dialogic/variables", {})
	ck(vars.has("master_gender"), "dialogic variables register master_gender")

	var portrait_script = load("res://story/styles/stella_portrait.gd")
	ck(portrait_script != null, "stella_portrait.gd loads")
	if portrait_script != null:
		var portrait = portrait_script.new()
		ck(portrait.unhighlighted_color == Color.WHITE, "stella_portrait unhighlighted_color == WHITE (非说话立绘不变暗)")
		portrait.free()


func _run() -> void:
	var d = DialogicUtil.autoload()
	if d == null:
		ck(false, "Dialogic autoload resolvable via DialogicUtil")
		_finish()
		return

	d.Backgrounds.background_changed.connect(_on_bg)
	d.Portraits.character_joined.connect(_on_joined)

	# 自动跳过驱动整个时间轴走完（同时验证跳过逻辑可用）。
	d.Inputs.auto_skip.enabled = true
	d.Inputs.auto_skip.time_per_event = 0.05

	var called: Array = [false]
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"bond_lv1",
		{"master_name": "星辰魔王", "bond_banner": "TEST_BANNER"},
		func() -> void: called[0] = true
	)

	var start_ms := Time.get_ticks_msec()
	while not called[0] and Time.get_ticks_msec() - start_ms < 30000:
		await create_timer(0.05).timeout

	ck(called[0], "timeline fully ended -> on_done fired")
	ck(bg_args.has("bg_tower_corridor"), "bond_lv1 background = bg_tower_corridor")
	ck(not bg_args.has("camp"), "bond_lv1 no longer switches camp")
	ck(joined.has("laru"), "laru portrait joined")

	# 抽测 laru/intro.dtl：含 maou 对白，用自定义玩家名验证变量替换与魔王半身像。
	var intro_before := bg_args.size()
	var joined_before := joined.size()
	var intro_texts: Array = []
	var rec := func(info: Dictionary) -> void:
		intro_texts.append(info)
	d.Text.about_to_show_text.connect(rec)
	var intro_called: Array = [false]
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"intro",
		{"master_name": "星辰魔王", "master_gender": "female"},
		func() -> void: intro_called[0] = true
	)
	var intro_start := Time.get_ticks_msec()
	while not intro_called[0] and Time.get_ticks_msec() - intro_start < 30000:
		await create_timer(0.05).timeout
	d.Text.about_to_show_text.disconnect(rec)
	ck(intro_called[0], "laru/intro timeline fully ended")
	ck(bg_args.size() > intro_before and bg_args.has("bg_tower_hall"), "laru/intro background = bg_tower_hall")
	ck(joined.size() > joined_before, "laru/intro joined laru")
	var maou_portrait := ""
	for info in intro_texts:
		var c = info.get("character", null)
		if c != null and c.get_identifier() == "maou":
			maou_portrait = str(info.get("portrait", ""))
			intro_maou_info = {
				"text": str(info.get("text", "")),
				"character": c,
				"portrait": maou_portrait,
				"append": false,
			}
			break
	ck(not intro_maou_info.is_empty(), "laru/intro contains maou dialogue")
	ck(maou_portrait in MAOU_EXPRS, "laru/intro maou portrait valid: %s" % maou_portrait)

	var hist = d.History.get_simple_history()
	ck(hist.size() > 0, "simple history written")
	var has_name := false
	for h in hist:
		if str(h.get("text", "")).find("星辰魔王") >= 0:
			has_name = true
	ck(has_name, "{master_name} replaced with custom 星辰魔王 in history")

	ck(str(d.VAR.get_variable("scene_location", "")) == "", "scene_location reset after end")

	# 新搭档实机回放（auto_skip 驱动）：caramel/intro 与 xiaohe/bond_lv1。
	ck(d.Inputs.auto_skip.enabled, "new partner playback uses auto_skip")
	for pair in [["caramel", "intro", "bg_tower_hall"], ["xiaohe", "bond_lv1", "bg_tower_corridor"]]:
		var np_pid := str(pair[0])
		var np_key := str(pair[1])
		var np_bg := str(pair[2])
		var np_bg_before := bg_args.size()
		var np_joined_before := joined.size()
		var np_done: Array = [false]
		DialogicStoryBridge.play_partner_timeline(
			np_pid,
			np_key,
			{"master_name": "星辰魔王", "master_gender": "female", "partner_name": EXPECTED_NAMES.get(np_pid, "")},
			func() -> void: np_done[0] = true
		)
		var np_start := Time.get_ticks_msec()
		while not np_done[0] and Time.get_ticks_msec() - np_start < 30000:
			await create_timer(0.05).timeout
		ck(np_done[0], "%s/%s timeline fully ended -> on_done fired" % [np_pid, np_key])
		var np_joined: Array = joined.slice(np_joined_before)
		ck(np_joined.has(np_pid), "%s/%s joined %s" % [np_pid, np_key, np_pid])
		var np_bgs: Array = bg_args.slice(np_bg_before)
		ck(np_bgs.has(np_bg), "%s/%s background = %s" % [np_pid, np_key, np_bg])

	await _test_dynamic()


func _test_dynamic() -> void:
	var d = DialogicUtil.autoload()
	# 关闭自动跳过并打开一条旁白时间轴，让布局层驻留（end_timeline 会释放布局，需在驻留期间检查）。
	d.Inputs.auto_skip.enabled = false
	d.start(_make_timeline("旁白测试。"))
	await create_timer(0.25).timeout

	var layer := _find_by_script(d.Styles.get_layout_node(), "res://story/styles/stella_vn_textbox_layer.gd")
	ck(layer != null, "textbox layer found in layout")

	if layer != null:
		_test_removed_nodes(layer)
		await _test_maou_bust(layer)

	await _test_history()
	await _test_maou_parser()
	await _test_consecutive_playback()

	_finish()


## 全屏背景回归：Godot 4.8 下 Root 必须锚定 (0,0) 且铺满整个视口，不得偏移为负坐标或缩成 1/4。
func _check_backdrop_rect(backdrop) -> void:
	var bg_root := backdrop.get_node_or_null("Root") as Control
	ck(bg_root != null, "StellaVnBackdrop/Root exists")
	if bg_root == null:
		return
	var r := bg_root.get_global_rect()
	var vp_size := root.get_visible_rect().size
	ck(absf(r.position.x) <= 1.0 and absf(r.position.y) <= 1.0, "backdrop Root global position %s ~= (0, 0)" % str(r.position))
	ck(absf(r.size.x - vp_size.x) <= 1.0 and absf(r.size.y - vp_size.y) <= 1.0, "backdrop Root size %s covers viewport %s" % [str(r.size), str(vp_size)])


func _make_timeline(text: String) -> DialogicTimeline:
	var tl := DialogicTimeline.new()
	tl.from_text(text)
	tl.process()
	return tl


func _test_removed_nodes(layer) -> void:
	ck(_find_by_name(layer, "TopLightBar") == null, "TopLightBar removed from textbox layer")
	ck(_find_by_name(layer, "InfoBar") == null, "InfoBar removed from textbox layer")


func _test_maou_bust(layer) -> void:
	var d = DialogicUtil.autoload()
	var maou = load("res://story/characters/maou.dch")
	var laru = load("res://story/characters/laru.dch")

	for gender in ["female", "male"]:
		for expr in ["happy", "shy"]:
			d.VAR.set_variable("master_gender", gender)
			d.Text.about_to_show_text.emit({"text": "测试", "character": maou, "portrait": expr, "append": false})
			await create_timer(0.25).timeout
			_check_maou_state(layer, gender, expr)

	# non-maou（laru）
	d.Text.about_to_show_text.emit({"text": "测试", "character": laru, "portrait": "smug", "append": false})
	await create_timer(0.05).timeout
	ck(layer.maou_bust_holder.visible == false, "non-maou hides maou bust")
	ck(layer.name_pill.visible == true, "non-maou shows name_pill")

	# 旁白
	d.Text.about_to_show_text.emit({"text": "测试", "character": null, "portrait": "", "append": false})
	await create_timer(0.05).timeout
	ck(layer.maou_bust_holder.visible == false, "narration hides maou bust")
	ck(layer.name_pill.visible == false, "narration hides name_pill")

	# laru/intro.dtl 真实 maou 事件抽测：半身像、名字牌隐藏、文本左边距 256。
	if not intro_maou_info.is_empty():
		d.VAR.set_variable("master_gender", "female")
		d.Text.about_to_show_text.emit(intro_maou_info)
		await create_timer(0.05).timeout
		_check_maou_state(layer, "female", str(intro_maou_info.get("portrait", "normal")))
		ck(str(intro_maou_info.get("text", "")).find("「") >= 0, "laru/intro maou line keeps dialogue brackets")


func _check_maou_state(layer, gender: String, expr: String) -> void:
	var folder := "maou_female" if gender == "female" else "maou_male"
	ck(layer.maou_bust_holder.visible == true, "maou(%s/%s) shows bust" % [gender, expr])
	var tex: Texture2D = layer.maou_bust.texture
	ck(tex != null, "maou(%s) bust texture loaded" % gender)
	if tex != null:
		var rp := str(tex.resource_path)
		ck(rp.find(folder) >= 0 and rp.get_file() == ("%s.png" % expr), "maou bust texture = %s/%s.png" % [folder, expr])
	ck(layer.name_pill.visible == false, "maou(%s) hides name_pill" % gender)
	ck(layer.text_margin.get_theme_constant("margin_left") == 256, "maou(%s) text_margin left == 256" % gender)
	ck(layer.maou_bust.position.y >= 10.0, "maou(%s/%s) bust top y=%.1f >= 10 (头顶与呆毛无截断)" % [gender, expr, layer.maou_bust.position.y])


func _test_history() -> void:
	var d = DialogicUtil.autoload()
	var layer := _find_by_script(d.Styles.get_layout_node(), "res://story/styles/stella_vn_history_layer.gd")
	ck(layer != null, "history layer found in layout")
	if layer == null:
		return

	d.History.open_requested.emit()
	await create_timer(0.05).timeout
	ck(layer.modal.visible == true, "history modal opened")
	ck(d.paused == true, "dialogic paused on history open")

	d.History.close_requested.emit()
	await create_timer(0.05).timeout
	ck(layer.modal.visible == false, "history modal closed via close_requested")
	ck(d.paused == false, "dialogic unpaused on history close")

	layer._on_close()
	ck(layer.modal.visible == false and d.paused == false, "history close idempotent (no recursion)")


func _test_maou_parser() -> void:
	var d = DialogicUtil.autoload()
	d.Inputs.auto_skip.enabled = true
	d.Inputs.auto_skip.time_per_event = 0.05
	var captured: Array = []
	var done: Array = [false]
	var rec := func(info: Dictionary) -> void:
		var c = info.get("character", null)
		captured.append({
			"id": (c.get_identifier() if c != null else ""),
			"portrait": str(info.get("portrait", ""))
		})
	d.Text.about_to_show_text.connect(rec)
	var done_cb := func() -> void: done[0] = true
	d.timeline_ended.connect(done_cb, CONNECT_ONE_SHOT)

	var tl := DialogicTimeline.new()
	tl.from_text('maou (happy): 「这是一句测试台词。」')
	tl.process()
	d.start(tl)

	var start_ms := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - start_ms < 10000:
		await create_timer(0.05).timeout

	d.Text.about_to_show_text.disconnect(rec)
	ck(done[0], "maou (happy) timeline ended")

	var ok := false
	for c in captured:
		if c["id"] == "maou" and c["portrait"] == "happy":
			ok = true
	ck(ok, "maou (happy) delivers portrait=happy to about_to_show_text")


## 连续播放回归：第 1 条时间轴未结束时强切第 2 条，必须无残留异步 [clear] 清掉新背景、
## 无立绘容器被 reset 回最左 (x≈128px)。同时验证 play_sequence + 跳过能干净衔接。
func _test_consecutive_playback() -> void:
	var d = DialogicUtil.autoload()
	d.Inputs.auto_skip.enabled = false

	# 1) 启动第 1 条时间轴，等待 0.65s（此时仍在第 1 句对白）。
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"intro",
		{"master_name": "测试魔王", "master_gender": "female"}
	)
	await create_timer(0.65).timeout

	# 2) 立即连续启动第 2 条（内部 stop_if_running() 同步拆场），推进到 laru 入场。
	DialogicStoryBridge.play_partner_timeline(
		"laru",
		"bond_lv4",
		{"master_name": "测试魔王", "master_gender": "male"}
	)
	var joined_ok := false
	var wait_start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - wait_start < 8000:
		if d.Styles.has_active_layout_node() and d.Portraits.character_nodes.has("laru"):
			joined_ok = true
			break
		if d.Styles.has_active_layout_node():
			d.Inputs.handle_input()
		await create_timer(0.15).timeout
	ck(joined_ok, "consecutive playback: laru joined after switching to bond_lv4")
	# 额外等待，确认没有滞后 2~3s 的异步 [clear] 协程破坏现场。
	await create_timer(1.2).timeout

	# 3) 背景与立绘位置断言。
	var layout = d.Styles.get_layout_node()
	var backdrop = _find_by_script(layout, "res://story/styles/stella_vn_backdrop.gd")
	ck(backdrop != null, "consecutive playback: StellaVnBackdrop instance exists")
	ck(d.Backgrounds.argument == "bg_tower_ruin", "consecutive playback: background argument = bg_tower_ruin")
	if backdrop != null:
		_check_backdrop_rect(backdrop)
		var current_photo := str(backdrop.get("current_photo"))
		ck(current_photo.find("bg_tower_ruin.png") >= 0, "consecutive playback: current_photo = bg_tower_ruin.png")
		var photo_rect := backdrop.get("_photo_front") as TextureRect
		ck(photo_rect != null and photo_rect.visible and photo_rect.modulate.a >= 0.9,
			"consecutive playback: visible background TextureRect alpha >= 0.9")

	ck(d.Portraits.character_nodes.has("laru"), "consecutive playback: laru character node present")
	if d.Portraits.character_nodes.has("laru"):
		var character_node = d.Portraits.character_nodes["laru"]
		var container := character_node.get_parent() as Control
		ck(container != null, "consecutive playback: laru portrait container present")
		if container != null:
			var center_x: float = container.position.x + container.size.x * 0.5
			ck(absf(center_x - 640.0) < 40.0,
				"consecutive playback: laru container center x=%.1f near 640" % center_x)

	# 4) play_sequence + skip_current_timeline 跳过 opening，干净衔接到 intro。
	var seq_done: Array = [false]
	DialogicStoryBridge.play_sequence(
		["res://story/common/opening.dtl", "res://story/partners/laru/intro.dtl"],
		{"master_name": "测试魔王", "master_gender": "female"},
		func() -> void: seq_done[0] = true
	)
	var seq_wait := Time.get_ticks_msec()
	while d.current_timeline == null and Time.get_ticks_msec() - seq_wait < 5000:
		await create_timer(0.05).timeout
	await create_timer(0.2).timeout
	ck(d.current_timeline != null and str(d.current_timeline.resource_path).find("opening.dtl") >= 0,
		"sequence: opening.dtl started")

	DialogicStoryBridge.skip_current_timeline()
	var switched := false
	seq_wait = Time.get_ticks_msec()
	while Time.get_ticks_msec() - seq_wait < 5000:
		if d.current_timeline != null and str(d.current_timeline.resource_path).find("laru/intro.dtl") >= 0:
			switched = true
			break
		await create_timer(0.05).timeout
	ck(switched, "sequence: skip opening.dtl advances to laru/intro.dtl")
	await create_timer(0.8).timeout
	ck(d.Backgrounds.argument == "bg_tower_hall", "sequence: intro background = bg_tower_hall")

	DialogicStoryBridge.skip_current_timeline()
	seq_wait = Time.get_ticks_msec()
	while not seq_done[0] and Time.get_ticks_msec() - seq_wait < 3000:
		await create_timer(0.05).timeout
	ck(seq_done[0], "sequence: on_done fired after final skip")

	# 5) 清理干净。
	DialogicStoryBridge.stop_if_running()
	ck(d.current_timeline == null, "consecutive playback: cleanup stops timeline")
	ck(not d.Styles.has_active_layout_node(), "consecutive playback: cleanup removes layout")


func _find_by_script(node: Node, script_path: String) -> Node:
	if node == null:
		return null
	for child in node.get_children():
		var s := child.get_script() as Script
		if s != null and s.resource_path == script_path:
			return child
		var r := _find_by_script(child, script_path)
		if r != null:
			return r
	return null


func _find_by_name(node: Node, node_name: String) -> Node:
	if node == null:
		return null
	if node.name == node_name:
		return node
	for child in node.get_children():
		var r := _find_by_name(child, node_name)
		if r != null:
			return r
	return null


func _on_bg(info: Dictionary) -> void:
	bg_args.append(str(info.get("argument", "")))


func _on_joined(info: Dictionary) -> void:
	var c = info.get("character", null)
	if c != null and "get_identifier" in c:
		joined.append(c.get_identifier())


func _finish() -> void:
	if failures.is_empty():
		print("ALL CHECKS PASSED (", checks, ")")
		quit(0)
	else:
		print("FAILURES: ", failures.size(), " / ", checks)
		quit(1)
