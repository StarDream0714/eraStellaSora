class_name GameController
extends Node

signal page_changed(name: String)

const BondRewardOverlayScript = preload("res://src/scenes/components/bond_reward_overlay.gd")
const EmployeeUltOverlayScript = preload("res://src/scenes/components/employee_ult_overlay.gd")
const AUTO_SAVE_SLOT: int = 0

var data: EraDataRegistry
var save_manager: SaveManager
var meta: MetaProfile
var run: RunState
var tower: TowerEngine
var battle: BattleEngine
var draft: RewardDraft
var page_root: Control
var gambit_editor: Node = null
var active_modal: ModalFrame = null
var story: StoryRunner
var manual_draft_kind: String = ""
var shop_return: bool = false
var pending_story: Array[String] = []
var departing: bool = false
var depart_coins: int = 0
var depart_sealed: bool = false
var current_slot: int = 1
var _last_autosave_key: String = ""
var shell: Node = null
var current_battle_view: Node = null
var bgm: BgmManager
var pending_master_name: String = "魔王"
var pending_master_gender: String = "male"
var pending_partner_id: String = "laru"

func _ready() -> void:
	data = EraDataRegistry.new()
	save_manager = SaveManager.new("user://saves")
	draft = RewardDraft.new(data, RandomNumberGenerator.new())
	story = StoryRunner.new(data)
	page_root = get_node_or_null("UILayer")
	if page_root == null:
		page_root = Control.new(); page_root.name="UILayer"; page_root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(page_root)
	if page_root: page_root.theme = UITheme.load_theme()
	bgm = BgmManager.new()
	bgm.name = "BgmManager"
	add_child(bgm)
	UISfx.install(self)
	show_title()

func play_bgm(track_key: String) -> void:
	if bgm == null or not is_instance_valid(bgm):
		bgm = BgmManager.new()
		bgm.name = "BgmManager"
		add_child(bgm)
	bgm.play_track(track_key)

func toggle_bgm() -> bool:
	if bgm == null or not is_instance_valid(bgm):
		bgm = BgmManager.new()
		bgm.name = "BgmManager"
		add_child(bgm)
	var muted_now := bgm.toggle_mute()
	UISfx.set_muted(muted_now)
	return muted_now

func clear_page() -> void:
	DialogicStoryBridge.stop_if_running()
	for c in page_root.get_children():
		page_root.remove_child(c); c.queue_free()
	shell = null
	current_battle_view = null


## 统一 Dialogic 演出上下文：魔王名/性别 + 当前搭档名。
func current_partner_id() -> String:
	if run != null and run.partner_id != "":
		return run.partner_id
	return pending_partner_id if pending_partner_id != "" else "laru"

func current_partner_name() -> String:
	return data.partner_name(current_partner_id())

func _dialogic_ctx(partner_id_override: String = "") -> Dictionary:
	var pid: String = partner_id_override if partner_id_override != "" else current_partner_id()
	var mname: String = pending_master_name
	var mgender: String = pending_master_gender
	if run != null:
		if str(run.master_name) != "": mname = str(run.master_name)
		if str(run.master_gender) != "": mgender = str(run.master_gender)
	elif meta != null:
		if str(meta.master_name) != "": mname = str(meta.master_name)
		if str(meta.master_gender) != "": mgender = str(meta.master_gender)
	return {"master_name": mname, "master_gender": mgender, "partner_name": data.partner_name(pid), "partner_id": pid}


func show_page(scene_path: String, setup: Callable = Callable()) -> Node:
	clear_page()
	var ps: PackedScene = load(scene_path)
	if ps == null: return null
	var n := ps.instantiate(); page_root.add_child(n)
	if setup.is_valid(): setup.call(n)
	page_changed.emit(scene_path)
	return n

func show_shell() -> void:
	clear_page(); var ps: PackedScene=load("res://src/scenes/tower_shell.tscn")
	shell=ps.instantiate(); page_root.add_child(shell); shell.setup(self)

func sync_scene_bgm() -> void:
	if run == null: return
	match run.phase:
		"SHOP": play_bgm("shop")
		"CAMPFIRE": play_bgm("campfire")
		"IN_BATTLE":
			var tier := int(enemy().get("tier", 1))
			if tier >= 3: play_bgm("battle_boss")
			elif tier == 2: play_bgm("battle_elite")
			else: play_bgm("battle_normal")
		"RUN_FAILED", "RUN_VICTORY": play_bgm("white_room")
		_: play_bgm("tower")

func show_content(scene_path: String, setup: Callable = Callable()) -> Node:
	if shell == null or not is_instance_valid(shell) or shell.is_queued_for_deletion(): show_shell()
	var ps: PackedScene=load(scene_path)
	if ps==null: return null
	var n: Node = ps.instantiate()
	shell.show_content(n)
	if setup.is_valid(): setup.call(n)
	if shell and shell.hud: shell.hud.refresh()
	return n

func show_title() -> void:
	shell=null
	play_bgm("title")
	show_page("res://src/scenes/title_screen.tscn", func(n): n.setup(self))

func show_maou_setup() -> void:
	play_bgm("title")
	show_page("res://src/scenes/maou_setup.tscn", func(n): n.setup(self))

func confirm_maou_setup(gender: String, custom_name: String) -> void:
	pending_master_gender = "female" if gender == "female" else "male"
	var cleaned := custom_name.strip_edges()
	pending_master_name = cleaned if cleaned != "" else "魔王"
	show_partner_select()

func show_partner_select() -> void:
	if pending_partner_id == "":
		pending_partner_id = "laru"
	play_bgm("partner_%s" % pending_partner_id)
	show_page("res://src/scenes/partner_select.tscn", func(n): n.setup(self))


func show_employee_select() -> void:
	play_bgm("title")
	show_page("res://src/scenes/employee_select.tscn", func(n): n.setup(self))

func start_new_game(employee_id: int) -> void:
	var is_fresh_new_game := not departing
	var prev_partner_id: String = run.partner_id if run != null else ""
	if pending_partner_id == "":
		pending_partner_id = "laru"
	if not departing:
		meta = save_manager.create_new_game_profile(0)
	tower = TowerEngine.new(data, RandomNumberGenerator.new())
	tower.start_new_run(employee_id, randi(), pending_partner_id)
	tower.meta = meta
	if meta != null:
		meta.last_partner_id = pending_partner_id
	if departing:
		tower.run.master_name = meta.master_name
		tower.run.master_gender = meta.master_gender
		tower.run.coins = depart_coins; tower.run.mem_sealed = depart_sealed; departing=false
	else:
		tower.run.master_name = pending_master_name
		tower.run.master_gender = pending_master_gender
		tower.meta.master_name = pending_master_name
		tower.meta.master_gender = pending_master_gender
	run = tower.run; battle = tower.battle_engine
	tower.begin_floor()
	_last_autosave_key = ""
	auto_save_floor()
	var intro_path: String = story.get_partner_timeline(pending_partner_id, "intro")
	if intro_path == "":
		intro_path = "res://story/partners/%s/intro.dtl" % pending_partner_id
	if is_fresh_new_game:
		play_bgm("story_opening")
		show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
		_play_story_timelines(
			["res://story/common/opening.dtl", intro_path],
			func() -> void: sync_scene_bgm(),
			true
		)
	else:
		show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
		if pending_partner_id != prev_partner_id and meta != null and not meta.has_seen_timeline(intro_path):
			play_bgm("story_opening")
			_play_story_timelines([intro_path], func() -> void: sync_scene_bgm(), true)
		else:
			sync_scene_bgm()


func continue_floor() -> void:
	if tower == null: return
	if _is_floor_start_state():
		auto_save_floor()
	if run.phase == "ROUTE_SELECT": show_content("res://src/scenes/route_view.tscn", func(n): n.setup(self))
	elif run.phase == "BATTLE_PREP": show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
	elif run.phase == "SHOP": show_content("res://src/scenes/shop_view.tscn", func(n): n.setup(self))
	elif run.phase == "CAMPFIRE": show_content("res://src/scenes/campfire_view.tscn", func(n): n.setup(self))
	elif run.phase == "EVENT_ACTIVE": show_content("res://src/scenes/event_view.tscn", func(n): n.setup(self))
	elif run.phase == "EMPLOYEE_ACTIVE": show_content("res://src/scenes/employee_view.tscn", func(n): n.setup(self))
	elif run.phase == "LOOT_DRAFT": show_content("res://src/scenes/loot_draft_view.tscn", func(n): n.setup(self))
	else: show_shell()
	sync_scene_bgm()

func open_prep() -> void:
	if tower == null: return
	show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func start_battle() -> void:
	if tower == null: return
	if run.phase != "BATTLE_PREP":
		continue_floor(); return
	tower.start_battle(); battle = tower.battle_engine; run = tower.run
	current_battle_view = show_content("res://src/scenes/battle_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func submit_command(cmd: int) -> void:
	if tower == null or battle == null: return
	tower.submit_battle(cmd); run = tower.run
	if shell != null and is_instance_valid(shell) and shell.hud != null: shell.hud.refresh()
	if current_battle_view != null and is_instance_valid(current_battle_view):
		current_battle_view.refresh()
		if run.phase == "LOOT_DRAFT" or run.phase == "RUN_VICTORY" or run.phase == "BATTLE_DEFEAT":
			current_battle_view.show_result_overlay()
	else:
		if run.phase == "LOOT_DRAFT": show_loot()
		elif run.phase == "RUN_VICTORY": finish_run()
	if not tower.last_favor_events.is_empty():
		var favor_evs: Array = tower.last_favor_events.duplicate()
		tower.last_favor_events.clear()
		_favor_story(favor_evs)

func show_loot() -> void:
	show_content("res://src/scenes/loot_draft_view.tscn", func(n): n.setup(self))

func loot_kind() -> String:
	if manual_draft_kind != "": return manual_draft_kind
	if tower == null: return "core"
	if tower.current_draft_kind != "": return tower.current_draft_kind
	if tower.pending_rewards.is_empty(): return "core"
	return tower.pending_rewards[0]

func loot_options() -> Array[int]:
	if tower == null: return []
	var kind := loot_kind()
	match kind:
		"core": return draft.draft_core_potentials(run)
		"chip": return draft.draft_chips(run)
		"extra": return draft.draft_extra_skills(run)
		_: return draft.draft_general_potentials(run)

func confirm_loot(id: int) -> bool:
	if tower == null: return false
	var kind := loot_kind()
	if manual_draft_kind != "": kind=manual_draft_kind
	elif tower.current_draft_kind != "": kind=tower.current_draft_kind
	if id >= 0:
		match kind:
			"core": draft.take_core(run,id)
			"chip": draft.take_chip(run,id)
			"extra": draft.take_extra(run,id)
			_: draft.take_general(run,id)
	tower.current_draft_kind=""; manual_draft_kind=""
	if not tower.pending_rewards.is_empty(): tower.pending_rewards.pop_front()
	run=tower.run
	if shop_return:
		shop_return=false; show_shop(); return true
	if not tower.pending_rewards.is_empty(): show_loot(); return true
	tower.advance_floor(); run=tower.run
	continue_floor()
	return true

func retry_battle() -> void:
	if tower == null: return
	tower.retry_battle(); run = tower.run
	show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func abandon_run() -> void:
	if tower != null: tower.abandon_run(); run=tower.run
	finish_run()

func _is_floor_start_state() -> bool:
	if run == null:
		return false
	if run.current_floor in [1, 6, 13, 20]:
		return run.phase == "BATTLE_PREP"
	if run.current_floor in [5, 12, 19]:
		return run.phase == "CAMPFIRE"
	return run.phase == "ROUTE_SELECT"

func auto_save_floor() -> bool:
	if run == null or tower == null or save_manager == null:
		return false
	if not _is_floor_start_state():
		return false
	var key := "%d:%d" % [run.run_seed, run.current_floor]
	if key == _last_autosave_key:
		return true
	var m: MetaProfile = tower.meta if tower.meta != null else meta
	if m == null:
		return false
	var ok := save_manager.save_run(AUTO_SAVE_SLOT, run) and save_manager.save_meta_slot(AUTO_SAVE_SLOT, m)
	if ok:
		_last_autosave_key = key
	return ok

func save_game(slot: int = 1) -> bool:
	if run == null: return false
	current_slot=slot
	var ok := save_manager.save_run(slot,run) and save_manager.save_meta_slot(slot,tower.meta)
	if ok: UISfx.play("save")
	return ok

func delete_save(slot: int) -> bool:
	var ok := save_manager.delete_slot(slot)
	if ok: UISfx.play("cancel")
	return ok

func load_game(slot: int = 1) -> bool:
	var r := save_manager.load_run(slot); var m := save_manager.load_meta_slot(slot)
	if m == null: m = save_manager.load_meta()
	current_slot = 1 if slot == AUTO_SAVE_SLOT else slot
	if r == null or m == null: return false
	run=r; meta=m
	var load_rng := RandomNumberGenerator.new()
	load_rng.seed = int(r.run_seed) + int(r.current_floor) * 97
	tower = TowerEngine.new(data, load_rng); tower.run=r; tower.meta=m; tower.battle_engine=BattleEngine.new(); tower.battle_engine.load_data()
	battle=tower.battle_engine
	_last_autosave_key = "%d:%d" % [r.run_seed, r.current_floor]
	if run.phase != "RUN_FAILED" and run.phase != "RUN_VICTORY":
		if run.phase in ["ROUTE_SELECT", "BATTLE_PREP", "CAMPFIRE"] and tower.route_options.is_empty() and tower.current_enemy_id == 0:
			tower.begin_floor()
		elif run.phase == "SHOP" and tower.shop_session == null:
			tower.shop_session = tower.shop.begin_session(run)
		elif run.phase == "EVENT_ACTIVE" and tower.current_event_id < 0:
			tower.current_event_id = tower.event_system.draw_event(run)
		elif run.phase == "EMPLOYEE_ACTIVE":
			tower.begin_floor()
		continue_floor()
	else: show_white_room()
	return true

func show_story(lines: Array[String], title: String = "", banner: String = "") -> Node:
	var o=load("res://src/scenes/components/story_overlay.tscn").instantiate(); page_root.add_child(o); o.setup(self)
	if title!="": o.play_lines(title,lines,banner)
	return o

func request_return_to_title() -> Node:
	if page_root == null:
		show_title()
		return null
	var existing := page_root.get_node_or_null("ReturnTitleConfirmOverlay")
	if existing != null:
		return existing
	var overlay := Control.new()
	overlay.name = "ReturnTitleConfirmOverlay"
	overlay.z_index = 25
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	page_root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.18, 0.34, 0.48)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(500, 0)
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var title := Label.new()
	title.text = "返回标题画面"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	v.add_child(title)

	var body := Label.new()
	body.text = "确认返回标题画面？\n每层开始时会自动保存进度；若正在层内推进，建议先点击「保存进度」手动存档。"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", UITheme.TEXT)
	v.add_child(body)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	v.add_child(buttons)

	var cancel_btn := Button.new()
	cancel_btn.name = "CancelReturnTitleBtn"
	cancel_btn.text = "继续探索"
	cancel_btn.theme_type_variation = "SecondaryButton"
	cancel_btn.custom_minimum_size = Vector2(150, 42)
	cancel_btn.pressed.connect(func() -> void:
		UISfx.play("cancel")
		overlay.queue_free()
	)
	buttons.add_child(cancel_btn)

	var confirm_btn := Button.new()
	confirm_btn.name = "ConfirmReturnTitleBtn"
	confirm_btn.text = "确认返回标题"
	confirm_btn.theme_type_variation = "DangerButton"
	confirm_btn.custom_minimum_size = Vector2(170, 42)
	confirm_btn.pressed.connect(func() -> void:
		UISfx.play("click")
		overlay.queue_free()
		show_title()
	)
	buttons.add_child(confirm_btn)

	UIMotion.pop_modal(card)
	return overlay

func show_shop() -> void:
	show_content("res://src/scenes/shop_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func shop_discount_text() -> String:
	if run.employee_ult_id==2: return "后门全开 75 折"
	if int(run.potentials.get("25",0))>0: return "波西亚 85 折"
	return "原价"

func shop_item_price(id:int) -> int:
	var base:=0; for it in data.load_table("economy").shop.items: if int(it.id)==id: base=int(it.price)
	tower.shop.run=run; tower.shop.refresh_discount(); return tower.shop.price(base)

func shop_spirit_price(id:int) -> int:
	var cfg:Dictionary={}
	for sp in data.load_table("economy").spirits: if int(sp.id)==id: cfg=sp
	var p:=int(cfg.base_price)+int(run.spirit_buy_counts.get(str(id),0))*int(cfg.price_step)
	tower.shop.run=run; tower.shop.refresh_discount(); return tower.shop.price(p)

func buy_shop_item(id:int) -> Dictionary:
	var res:=tower.shop_session.buy_item(id); run=tower.run
	if bool(res.ok):
		UISfx.play("coin")
		if id==4: _favor_story(res.get("favor_events",[]))
		elif id==1: manual_draft_kind="general"; shop_return=true; show_loot(); return res
		elif id==2: manual_draft_kind="chip"; shop_return=true; show_loot(); return res
		elif id==3: manual_draft_kind="extra"; shop_return=true; show_loot(); return res
	show_shop(); return res

func buy_spirit(id:int) -> Dictionary:
	var res:=tower.shop_session.buy_spirit(id); run=tower.run
	if bool(res.ok): UISfx.play("coin")
	show_shop(); return res

func reset_shop() -> Dictionary:
	var res:=tower.shop_session.reset_stock(); run=tower.run; show_shop(); return res

func leave_shop() -> void:
	shop_return=false; tower.advance_floor(); run=tower.run; continue_floor()

func show_campfire() -> void:
	show_content("res://src/scenes/campfire_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func campfire_action(opt:int, draft_kind:String="core") -> void:
	var res:=tower.campfire(opt); run=tower.run
	if opt==2:
		if draft_kind=="chip" and draft.draft_chips(run).is_empty(): return
		manual_draft_kind=draft_kind; show_loot(); return
	if opt==3: _favor_story(res.get("events",[]))
	tower.advance_floor(); run=tower.run; continue_floor()

func show_event() -> void:
	show_content("res://src/scenes/event_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()

func event_action(opt:int) -> Dictionary:
	var res:=tower.choose_event_option(opt); run=tower.run
	if not bool(res.get("ok", false)): return res
	if res.has("favor_events"): _favor_story(res["favor_events"])
	if str(tower.current_draft_kind)!="": manual_draft_kind=tower.current_draft_kind; show_loot(); return res
	continue_floor(); return res

func show_employee() -> void:
	show_content("res://src/scenes/employee_view.tscn", func(n): n.setup(self))
	sync_scene_bgm()
	var emp_id := int(run.selected_employee_id)
	var chapter := clampi(run.employee_step, 1, 3)
	var slug: String = str(DialogicStoryBridge.EMPLOYEE_SLUGS.get(emp_id, ""))
	if slug != "":
		_play_story_timelines(
			["res://story/common/employees/%s_ch%d.dtl" % [slug, chapter]],
			Callable(),
			true
		)
	else:
		DialogicStoryBridge.play_employee_timeline(emp_id, chapter, _dialogic_ctx())

func employee_action(opt:int) -> Dictionary:
	var res:=tower.choose_employee_option(opt); run=tower.run
	var ult_id := int(res.get("ult_unlocked", 0))
	if bool(res.get("mirror",false)):
		open_prep()
	elif str(tower.current_draft_kind)!="":
		manual_draft_kind=tower.current_draft_kind; show_loot()
	else:
		continue_floor()
	if ult_id > 0:
		show_employee_ult_overlay(ult_id, res)
	return res

func _favor_story(events: Array, _title: String = "羁绊解锁") -> void:
	var ev_copy: Array = events.duplicate()
	if tower != null:
		tower.last_favor_events.clear()
	var pid: String = current_partner_id()
	var seq: Array[String] = []
	var bond_lvs: Array[int] = []
	for ev in ev_copy:
		var key := str(ev)
		if not key.begins_with("BOND_LV"):
			continue
		var lv := int(key.replace("BOND_LV", ""))
		var bond_path: String = story.get_partner_timeline(pid, "bond_lv%d" % lv)
		if bond_path == "":
			bond_path = "res://story/partners/%s/bond_lv%d.dtl" % [pid, lv]
		seq.append(bond_path)
		if not bond_lvs.has(lv):
			bond_lvs.append(lv)
		if lv == 5 and meta != null and tower != null and run != null and WhiteRoomSystem.can_trigger_truth_deja_vu(run, meta, pid):
			tower.white_room.mark_truth(meta, pid)
			var truth_path: String = story.get_partner_timeline(pid, "truth_deja_vu")
			if truth_path == "":
				truth_path = "res://story/partners/%s/truth_deja_vu.dtl" % pid
			seq.append(truth_path)
	if not seq.is_empty():
		var on_story_done := func() -> void:
			show_bond_reward_overlay(bond_lvs)
		_play_story_timelines(seq, on_story_done, true)
		return
	# 无 BOND_LV* 的纯系统提示走轻量纯文本弹窗兜底。
	var lines: Array[String] = []
	for e in ev_copy:
		lines.append(str(e))
	if not lines.is_empty():
		show_story(lines, _title)


func show_white_room() -> void:
	play_bgm("white_room")
	show_page("res://src/scenes/white_room_view.tscn", func(n): n.setup(self))

func finish_run() -> void:
	if tower == null: return
	if tower.run.phase=="RUN_VICTORY" and not tower.last_ending.is_empty():
		var tl_key := str(tower.last_ending.get("story_timeline", "ending_01_normal"))
		var pid := current_partner_id()
		var tl_path: String = story.get_partner_timeline(pid, tl_key)
		if tl_path == "":
			tl_path = "res://story/partners/%s/%s.dtl" % [pid, tl_key]
		_play_story_timelines(
			[tl_path],
			func() -> void: _after_run_end(),
			true
		)
	else: _after_run_end()


## 羁绊剧情结束后弹出 LV 奖励结算卡；无奖励时直接回调。
func show_bond_reward_overlay(bond_levels: Array[int], on_closed: Callable = Callable()) -> Node:
	if bond_levels.is_empty():
		if on_closed.is_valid():
			on_closed.call()
		return null
	if page_root == null:
		if on_closed.is_valid():
			on_closed.call()
		return null
	var overlay: Node = BondRewardOverlayScript.new()
	overlay.name = "BondRewardOverlay"
	page_root.add_child(overlay)
	overlay.set("z_index", 20)
	overlay.call("setup", self, bond_levels, on_closed)
	return overlay


## 员工第 3 章绝技解锁结算弹窗：挂载到 page_root，与羁绊奖励弹窗一致。
func show_employee_ult_overlay(emp_id: int, unlock_info: Dictionary = {}, on_closed: Callable = Callable()) -> Node:
	if page_root == null:
		if on_closed.is_valid():
			on_closed.call()
		return null
	var overlay: Node = EmployeeUltOverlayScript.new()
	overlay.name = "EmployeeUltOverlay"
	page_root.add_child(overlay)
	overlay.set("z_index", 20)
	overlay.call("setup", self, emp_id, unlock_info, on_closed)
	return overlay


## 统一剧情播放入口：区分已阅/未阅，第二次尝试起对已阅片段弹出跳过确认。
func _play_story_timelines(paths: Array[String], on_done: Callable = Callable(), allow_skip_prompt: bool = true) -> void:
	if paths.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	var seen_paths: Array[String] = []
	var unseen_paths: Array[String] = []
	for p in paths:
		if meta != null and meta.has_seen_timeline(p):
			seen_paths.append(p)
		else:
			unseen_paths.append(p)
	if allow_skip_prompt and meta != null and meta.attempt_count >= 1 and not seen_paths.is_empty():
		_show_seen_story_skip_overlay(paths, seen_paths, unseen_paths, on_done)
		return
	_mark_timelines_seen(paths)
	_play_story_paths(paths, on_done)


func _mark_timelines_seen(paths: Array[String]) -> void:
	if meta == null:
		return
	for p in paths:
		meta.mark_timeline_seen(p)


func _play_story_paths(paths: Array[String], on_done: Callable = Callable()) -> void:
	if paths.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	if paths.size() == 1:
		DialogicStoryBridge.play_timeline(paths[0], _dialogic_ctx(), on_done)
	else:
		DialogicStoryBridge.play_sequence(paths, _dialogic_ctx(), on_done)


func _show_seen_story_skip_overlay(paths: Array[String], seen_paths: Array[String], unseen_paths: Array[String], on_done: Callable) -> void:
	if page_root == null:
		_mark_timelines_seen(paths)
		_play_story_paths(paths, on_done)
		return

	var overlay := Control.new()
	overlay.name = "SeenStorySkipOverlay"
	overlay.z_index = 20
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	page_root.add_child(overlay)

	var shade := ColorRect.new()
	shade.name = "SeenStorySkipShade"
	shade.color = Color(0.09, 0.18, 0.34, 0.48)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.name = "SeenStorySkipCard"
	card.theme_type_variation = "CardPanel"
	card.custom_minimum_size = Vector2(620, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	UIMotion.pop_modal(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var title := Label.new()
	title.name = "SeenStorySkipTitle"
	title.text = "已阅剧情跳过提示"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	v.add_child(title)

	var seen_lines: Array[String] = []
	for p in seen_paths:
		seen_lines.append("・" + _timeline_title(p))
	var seen_list := Label.new()
	seen_list.name = "SeenStoryList"
	seen_list.text = "已观看过的剧情：\n" + "\n".join(seen_lines)
	seen_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	seen_list.add_theme_font_size_override("font_size", 15)
	seen_list.add_theme_color_override("font_color", UITheme.TEXT)
	v.add_child(seen_list)

	var prompt := Label.new()
	prompt.text = "本段剧情已在之前的旅途中观看过，是否直接跳过剧情演出？"
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 15)
	prompt.add_theme_color_override("font_color", UITheme.TEXT)
	v.add_child(prompt)

	if not unseen_paths.is_empty():
		var mixed := Label.new()
		mixed.name = "SeenStoryMixedHint"
		mixed.text = "其中包含首次触发的新剧情，选择「直接跳过」仅跳过已看过的片段并立即进入新剧情。"
		mixed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mixed.add_theme_font_size_override("font_size", 14)
		mixed.add_theme_color_override("font_color", UITheme.CYAN)
		v.add_child(mixed)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	v.add_child(btns)

	var skip_btn := Button.new()
	skip_btn.name = "SkipSeenBtn"
	skip_btn.text = "直接跳过"
	skip_btn.custom_minimum_size = Vector2(180, 44)
	skip_btn.theme_type_variation = "AccentButton"
	skip_btn.pressed.connect(func() -> void:
		overlay.queue_free()
		if not unseen_paths.is_empty():
			_mark_timelines_seen(unseen_paths)
			_play_story_paths(unseen_paths, on_done)
		elif on_done.is_valid():
			on_done.call()
	)
	btns.add_child(skip_btn)

	var watch_btn := Button.new()
	watch_btn.name = "WatchSeenBtn"
	watch_btn.text = "观看演出"
	watch_btn.custom_minimum_size = Vector2(180, 44)
	watch_btn.theme_type_variation = "SecondaryButton"
	watch_btn.pressed.connect(func() -> void:
		overlay.queue_free()
		_mark_timelines_seen(paths)
		_play_story_paths(paths, on_done)
	)
	btns.add_child(watch_btn)


## 已阅剧情中文标题映射：覆盖开场、搭档羁绊/真相/结局、员工三幕。
func _timeline_title(path: String) -> String:
	var key := path.get_file().get_basename()
	var pid: String = ""
	var marker := "/story/partners/"
	var marker_index := path.find(marker)
	if marker_index >= 0:
		var rest := path.substr(marker_index + marker.length())
		var slash_index := rest.find("/")
		if slash_index > 0:
			pid = rest.substr(0, slash_index)
	var pname: String = data.partner_name(pid) if pid != "" else ""
	var partner_suffix: String = " · %s" % pname if pname != "" else ""
	match key:
		"opening": return "序章 · 星塔启程"
		"intro": return "初遇 · %s" % pname
		"truth_deja_vu": return "既视感的真相 · %s" % pname
		"ending_01_normal": return "结局 · 塔顶的风" + partner_suffix
		"ending_02_true": return "结局 · 一起回去的地方" + partner_suffix
		"ending_03_special": return "结局 · 未曾坠落的星轨" + partner_suffix
		"betty_ch1": return "贝缇丽 · 第1章"
		"betty_ch2": return "贝缇丽 · 第2章"
		"betty_ch3": return "贝缇丽 · 第3章"
		"portia_ch1": return "波西亚 · 第1章"
		"portia_ch2": return "波西亚 · 第2章"
		"portia_ch3": return "波西亚 · 第3章"
		"perna_ch1": return "珀尔娜 · 第1章"
		"perna_ch2": return "珀尔娜 · 第2章"
		"perna_ch3": return "珀尔娜 · 第3章"
		"vega_ch1": return "维嘉尔 · 第1章"
		"vega_ch2": return "维嘉尔 · 第2章"
		"vega_ch3": return "维嘉尔 · 第3章"
	if key.begins_with("bond_lv"):
		var lv := int(key.replace("bond_lv", ""))
		return "羁绊 LV%d · %s" % [lv, pname]
	return key


func _after_run_end() -> void:
	tower.enter_white_room(); run=tower.run; meta=tower.meta
	save_manager.save_meta_slot(current_slot,meta)
	show_white_room()

func white_toggle() -> void:
	tower.white_room.toggle_memory_seal(run); run=tower.run; show_white_room()

func white_depart() -> void:
	tower.white_room.prepare_departure(run,tower.meta)
	depart_coins=run.coins; depart_sealed=run.mem_sealed; departing=true
	pending_partner_id = current_partner_id()
	show_partner_select()


func show_gallery() -> void:
	show_page("res://src/scenes/gallery_view.tscn", func(n): n.setup(self))

func show_tutorial() -> void:
	if page_root.find_child("Tutorial",true,false) != null: return
	var p=load("res://src/scenes/components/tutorial_view.tscn").instantiate(); page_root.add_child(p); p.setup(self)

func show_status() -> void:
	if page_root.find_child("StatusPopup",true,false) != null: return
	var p=load("res://src/scenes/components/status_popup.tscn").instantiate(); page_root.add_child(p); p.setup(self)

func show_gambit_editor() -> void:
	gambit_editor = show_page("res://src/scenes/gambit_editor_view.tscn", func(n): n.setup(self))

func show_skill_config() -> void:
	show_page("res://src/scenes/skill_config_view.tscn", func(n): n.setup(self))

func open_modal(scene_path: String, title: String, modal_size: Vector2, setup: Callable = Callable(), scrollable: bool = true) -> ModalFrame:
	if active_modal != null and is_instance_valid(active_modal): return active_modal
	var frame: ModalFrame=load("res://src/scenes/components/modal_frame.tscn").instantiate()
	page_root.add_child(frame); frame.setup(self, title, modal_size, scrollable); active_modal=frame
	var content: Control=load(scene_path).instantiate(); content.size_flags_horizontal=Control.SIZE_EXPAND_FILL; content.size_flags_vertical=Control.SIZE_EXPAND_FILL
	frame.body.add_child(content)
	if setup.is_valid(): setup.call(content)
	frame.closed.connect(func():
		active_modal=null
		if gambit_editor != null and is_instance_valid(gambit_editor): gambit_editor._build())
	return frame

func close_modal() -> void:
	if active_modal != null and is_instance_valid(active_modal): active_modal.close()
	active_modal=null

func show_presets() -> void:
	open_modal("res://src/scenes/components/preset_popup.tscn","战术预设",Vector2(820,560),func(n): n.setup(self))
func show_save_popup() -> void:
	open_modal("res://src/scenes/components/save_popup.tscn", "保存进度", Vector2(720, 540), func(n): n.setup(self), false)

func show_skill_picker(ri: int) -> void:
	var on_pick := func(sid: int) -> void:
		if gambit_editor != null and is_instance_valid(gambit_editor):
			gambit_editor.set_skill(sid)
		close_modal()
	var content_setup := func(n) -> void:
		n.setup(self, ri, on_pick)
	open_modal("res://src/scenes/components/skill_picker_popup.tscn", "选择行动技能", Vector2(720, 520), content_setup, false)

func show_chip_mount(ri:int) -> void:
	open_modal("res://src/scenes/components/chip_mount_popup.tscn","秘纹装配",Vector2(960,600),func(n): n.setup(self,ri),false)

func show_condition_picker(ri:int, second:bool, initial_cat:int = -1) -> void:
	open_modal("res://src/scenes/components/condition_picker_popup.tscn","选择条件",Vector2(900,600),func(n):
		n.setup(self,ri,second,func(cid,arg):
			if _needs_arg(cid):
				close_modal(); show_arg_picker(ri,second,cid)
			else:
				_apply_condition(ri,second,cid,0); close_modal(), initial_cat), false)

func show_arg_picker(ri:int, second:bool, cid:int) -> void:
	var lo=1; var hi=99
	if cid==33 or cid==34: hi=100
	elif cid==10: lo=2; hi=20
	elif cid==13:
		var mechanic: Dictionary = data.partner_by_id(current_partner_id()).get("mechanic", {}) as Dictionary
		hi = int(mechanic.get("stack_max", 5))
	elif cid==69 or cid==70: hi=GambitFormatter.effective_en_max(run)
	open_modal("res://src/scenes/components/arg_picker_popup.tscn","设定数值",Vector2(660,480),func(n): n.setup(self,cid,lo,hi,func(v):
		_apply_condition(ri,second,cid,v); close_modal()))

func _needs_arg(cid:int)->bool:
	return cid in [1,3,10,13,15,32,33,34,44,45,47,48,51,52,69,70]

func _apply_condition(ri:int,second:bool,cid:int,arg:int)->void:
	if gambit_editor==null: return
	if second: gambit_editor.set_second(cid,arg)
	else: gambit_editor.set_first(cid,arg)

func next_fixed() -> String:
	return tower.get_next_fixed_floor_text(run.current_floor) if tower != null else ""

func enemy() -> Dictionary:
	if tower == null: return {}
	return tower._enemy(tower.current_enemy_id)

func commands() -> Array:
	return data.load_table("commands")

func finish_to_route() -> void:
	if tower == null: return
	tower.advance_floor(); run=tower.run
	show_page("res://src/scenes/tower_shell.tscn", func(n): n.setup(self))
