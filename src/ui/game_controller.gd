class_name GameController
extends Node

signal page_changed(name: String)

const BondRewardOverlayScript = preload("res://src/scenes/components/bond_reward_overlay.gd")
const EmployeeUltOverlayScript = preload("res://src/scenes/components/employee_ult_overlay.gd")
const AUTO_SAVE_SLOT := 0
const BATTLE_UI_CFG_PATH := "user://battle_ui.cfg"
const PHASE_SCENES := {
	"ROUTE_SELECT": "res://src/scenes/route_view.tscn",
	"BATTLE_PREP": "res://src/scenes/battle_prep_view.tscn",
	"SHOP": "res://src/scenes/shop_view.tscn",
	"CAMPFIRE": "res://src/scenes/campfire_view.tscn",
	"EVENT_ACTIVE": "res://src/scenes/event_view.tscn",
	"EMPLOYEE_ACTIVE": "res://src/scenes/employee_view.tscn",
	"LOOT_DRAFT": "res://src/scenes/loot_draft_view.tscn",
}
const EMP_SLUG_NAMES := {"betty": "贝缇丽", "portia": "波西亚", "perna": "珀尔娜", "vega": "维嘉尔"}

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
var pending_draft_cache_valid: bool = false
var pending_draft_kind: String = ""
var pending_draft_options: Array[int] = []
var pending_draft_selected: int = -1
var pending_story: Array[String] = []
var departing: bool = false
var depart_coins: int = 0
var depart_sealed: bool = false
var current_slot: int = AUTO_SAVE_SLOT
var _last_autosave_key: String = ""
var shell: Node = null
var current_battle_view: Node = null
var bgm: BgmManager
var pending_master_name: String = "魔王"
var pending_master_gender: String = "male"
var pending_partner_id: String = "laru"
var battle_skip_animation: bool = true
var onboarding_dismissed: bool = false
var _battle_animating: bool = false

func _ready() -> void:
	load_battle_ui_prefs()
	data = EraDataRegistry.shared()
	save_manager = SaveManager.new("user://saves")
	draft = RewardDraft.new(data, RandomNumberGenerator.new())
	story = StoryRunner.new(data)
	page_root = get_node_or_null("UILayer") as Control
	if page_root == null:
		page_root = Control.new(); page_root.name = "UILayer"; page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(page_root)
	page_root.theme = UITheme.load_theme()
	_ensure_bgm(); UISfx.install(self); show_title()

func dismiss_onboarding() -> void: onboarding_dismissed = true

func load_battle_ui_prefs() -> void:
	var cfg := ConfigFile.new()
	battle_skip_animation = true if cfg.load(BATTLE_UI_CFG_PATH) != OK else bool(cfg.get_value("battle_ui", "skip_animation", true))

func set_battle_skip_animation(skip: bool) -> void:
	battle_skip_animation = skip; save_battle_ui_prefs()

func save_battle_ui_prefs() -> void:
	var cfg := ConfigFile.new(); cfg.load(BATTLE_UI_CFG_PATH)
	cfg.set_value("battle_ui", "skip_animation", battle_skip_animation); cfg.save(BATTLE_UI_CFG_PATH)

func _ensure_bgm() -> BgmManager:
	if bgm == null or not is_instance_valid(bgm):
		bgm = BgmManager.new(); bgm.name = "BgmManager"; add_child(bgm)
	return bgm

func play_bgm(track_key: String) -> void: _ensure_bgm().play_track(track_key)
func toggle_bgm() -> bool:
	var m := _ensure_bgm().toggle_mute(); UISfx.set_muted(m); return m

func clear_page() -> void:
	DialogicStoryBridge.stop_if_running()
	UI.clear(page_root)
	shell = null; current_battle_view = null; _battle_animating = false

func current_partner_id() -> String:
	if run != null and run.partner_id != "": return run.partner_id
	return pending_partner_id if pending_partner_id != "" else "laru"

func current_partner_name() -> String: return data.partner_name(current_partner_id())

func _dialogic_ctx(partner_id_override: String = "") -> Dictionary:
	var pid := partner_id_override if partner_id_override != "" else current_partner_id()
	var mname := pending_master_name; var mgender := pending_master_gender
	if run != null:
		if str(run.master_name) != "": mname = str(run.master_name)
		if str(run.master_gender) != "": mgender = str(run.master_gender)
	elif meta != null:
		if str(meta.master_name) != "": mname = str(meta.master_name)
		if str(meta.master_gender) != "": mgender = str(meta.master_gender)
	return {"master_name": mname, "master_gender": mgender, "partner_name": data.partner_name(pid), "partner_id": pid}

func show_page(scene_path: String, setup: Callable = Callable()) -> Node:
	clear_page()
	var ps := load(scene_path) as PackedScene
	if ps == null: return null
	var n := ps.instantiate(); page_root.add_child(n)
	if n is Control: (n as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if setup.is_valid(): setup.call(n)
	page_changed.emit(scene_path); return n

func show_shell() -> void:
	clear_page(); shell = (load("res://src/scenes/tower_shell.tscn") as PackedScene).instantiate()
	page_root.add_child(shell); (shell as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shell.setup(self)

func sync_scene_bgm() -> void:
	if run == null: return
	match run.phase:
		"SHOP": play_bgm("shop")
		"CAMPFIRE": play_bgm("campfire")
		"IN_BATTLE":
			var tier := int(enemy().get("tier", 1))
			play_bgm("battle_boss" if tier >= 3 else ("battle_elite" if tier == 2 else "battle_normal"))
		"RUN_FAILED", "RUN_VICTORY": play_bgm("white_room")
		_: play_bgm("tower")

func show_content(scene_path: String, setup: Callable = Callable()) -> Node:
	if shell == null or not is_instance_valid(shell) or shell.is_queued_for_deletion(): show_shell()
	var ps := load(scene_path) as PackedScene
	if ps == null: return null
	var n := ps.instantiate(); shell.show_content(n)
	if setup.is_valid(): setup.call(n)
	if shell and shell.hud: shell.hud.refresh()
	return n

func _setup_self(n: Node) -> void: n.setup(self)

func show_title() -> void:
	shell = null; reset_pending_draft_state(); play_bgm("title")
	show_page("res://src/scenes/title_screen.tscn", _setup_self)

func show_maou_setup() -> void:
	play_bgm("title"); show_page("res://src/scenes/maou_setup.tscn", _setup_self)

func confirm_maou_setup(gender: String, custom_name: String) -> void:
	pending_master_gender = "female" if gender == "female" else "male"
	var cleaned := custom_name.strip_edges()
	pending_master_name = cleaned if cleaned != "" else "魔王"
	show_partner_select()

func show_partner_select() -> void:
	if pending_partner_id == "": pending_partner_id = "laru"
	play_bgm("partner_%s" % pending_partner_id)
	show_page("res://src/scenes/partner_select.tscn", _setup_self)

func show_employee_select() -> void:
	play_bgm("title"); show_page("res://src/scenes/employee_select.tscn", _setup_self)

func start_new_game(employee_id: int) -> void:
	var fresh := not departing; var prev_pid := run.partner_id if run != null else ""
	reset_pending_draft_state()
	if pending_partner_id == "": pending_partner_id = "laru"
	if fresh: meta = MetaProfile.new()
	current_slot = AUTO_SAVE_SLOT
	tower = TowerEngine.new(data, RandomNumberGenerator.new())
	tower.start_new_run(employee_id, randi(), pending_partner_id); tower.meta = meta
	if meta != null: meta.last_partner_id = pending_partner_id
	if departing:
		tower.run.master_name = meta.master_name; tower.run.master_gender = meta.master_gender
		tower.run.coins = depart_coins; tower.run.mem_sealed = depart_sealed; departing = false
	else:
		tower.run.master_name = pending_master_name; tower.run.master_gender = pending_master_gender
		tower.meta.master_name = pending_master_name; tower.meta.master_gender = pending_master_gender
	run = tower.run; battle = tower.battle_engine; tower.begin_floor(); _last_autosave_key = ""; auto_save_floor()
	var intro := story.get_partner_timeline(pending_partner_id, "intro")
	if intro == "": intro = "res://story/partners/%s/intro.dtl" % pending_partner_id
	show_content("res://src/scenes/battle_prep_view.tscn", _setup_self)
	if fresh:
		play_bgm("story_opening"); _play_story_timelines(["res://story/common/opening.dtl", intro], sync_scene_bgm, true)
	elif pending_partner_id != prev_pid and meta != null and not meta.has_seen_timeline(intro):
		play_bgm("story_opening"); _play_story_timelines([intro], sync_scene_bgm, true)
	else: sync_scene_bgm()

func continue_floor() -> void:
	if tower == null: return
	if _is_floor_start_state(): auto_save_floor()
	var sc := str(PHASE_SCENES.get(run.phase, ""))
	if sc != "": show_content(sc, _setup_self)
	else: show_shell()
	sync_scene_bgm()

func open_prep() -> void:
	if tower == null: return
	show_content("res://src/scenes/battle_prep_view.tscn", _setup_self); sync_scene_bgm()

func start_battle() -> void:
	if tower == null: return
	if run.phase != "BATTLE_PREP": continue_floor(); return
	tower.start_battle(); battle = tower.battle_engine; run = tower.run
	current_battle_view = show_content("res://src/scenes/battle_view.tscn", _setup_self); sync_scene_bgm()

func submit_command(cmd: int) -> void:
	if tower == null or battle == null or _battle_animating or run.phase != "IN_BATTLE": return
	run = tower.run
	var view: Node = current_battle_view if current_battle_view != null and is_instance_valid(current_battle_view) and current_battle_view.is_inside_tree() and not current_battle_view.is_queued_for_deletion() else null
	if cmd == 9 or battle_skip_animation or view == null or not view.has_method("begin_battle_playback"):
		tower.submit_battle(cmd); run = tower.run; apply_battle_settlement(); return
	_battle_animating = true; view.begin_battle_playback()
	battle.step_resolved.connect(view.on_step_resolved)
	tower.submit_battle(cmd); run = tower.run
	battle.step_resolved.disconnect(view.on_step_resolved)
	_refresh_hud()
	view.start_battle_playback()

func _refresh_hud() -> void:
	if shell != null and is_instance_valid(shell) and shell.hud != null: shell.hud.refresh()

func apply_battle_settlement() -> void:
	if tower != null and run != null and tower.battle_result == "MIRROR_SAFE" and run.phase == "ROUTE_SELECT":
		_refresh_hud(); continue_floor(); return
	_refresh_hud()
	if current_battle_view != null and is_instance_valid(current_battle_view):
		current_battle_view.refresh()
		if run.phase in ["LOOT_DRAFT", "RUN_VICTORY", "BATTLE_DEFEAT"]: current_battle_view.show_result_overlay()
	else:
		if run.phase == "LOOT_DRAFT": show_loot()
		elif run.phase == "RUN_VICTORY": finish_run()
	if tower == null or tower.last_favor_events.is_empty(): return
	var evs := tower.last_favor_events.duplicate(); tower.last_favor_events.clear(); _favor_story(evs)

func on_battle_playback_finished(view: Node) -> void:
	if view == null or view != current_battle_view or not is_instance_valid(view) or view.is_queued_for_deletion() or not _battle_animating: return
	_battle_animating = false; run = tower.run if tower != null else run; apply_battle_settlement()

func show_loot() -> void: show_content("res://src/scenes/loot_draft_view.tscn", _setup_self)

func loot_kind() -> String:
	if manual_draft_kind != "": return manual_draft_kind
	if tower == null: return "core"
	if tower.current_draft_kind != "": return tower.current_draft_kind
	if pending_draft_cache_valid and pending_draft_kind != "" and tower.pending_rewards.is_empty(): return pending_draft_kind
	return "core" if tower.pending_rewards.is_empty() else tower.pending_rewards[0]

func has_pending_draft() -> bool:
	return run != null and tower != null and (run.phase == "LOOT_DRAFT" or manual_draft_kind != "")

func invalidate_pending_draft() -> void:
	pending_draft_cache_valid = false; pending_draft_kind = ""; pending_draft_options.clear(); pending_draft_selected = -1

func reset_pending_draft_state() -> void:
	invalidate_pending_draft(); manual_draft_kind = ""; shop_return = false

func current_draft_options() -> Array[int]: return _ensure_pending_draft()
func loot_options() -> Array[int]: return current_draft_options()

func _ensure_pending_draft() -> Array[int]:
	if tower == null or run == null: return []
	var kind := loot_kind()
	if pending_draft_cache_valid and pending_draft_kind == kind: return pending_draft_options.duplicate()
	var gen: Array[int] = draft.draft_core_potentials(run) if kind == "core" else (draft.draft_chips(run) if kind == "chip" else (draft.draft_extra_skills(run) if kind == "extra" else draft.draft_general_potentials(run)))
	_set_pending_draft(kind, gen); return gen.duplicate()

func _set_pending_draft(kind: String, items: Array[int]) -> void:
	pending_draft_cache_valid = true; pending_draft_kind = kind
	pending_draft_options = items.duplicate(); pending_draft_selected = items[0] if not items.is_empty() else -1

func note_pending_draft_selection(id: int) -> void:
	if pending_draft_cache_valid: pending_draft_selected = id

func refresh_pending_draft() -> Dictionary:
	if tower == null or run == null: return {"ok": false, "error": "no_draft", "items": []}
	var kind := loot_kind(); var res := draft.refresh_draft(run, _ensure_pending_draft(), kind)
	if bool(res.get("ok", false)):
		var items: Array[int] = []
		for x in (res.get("items", []) as Array): items.append(int(x))
		_set_pending_draft(kind, items)
	return res

func return_from_side_view() -> void:
	if has_pending_draft(): show_loot(); return
	if tower == null or run == null: return
	if run.phase != "BATTLE_PREP": continue_floor()
	else: open_prep()

func confirm_loot(id: int) -> bool:
	if tower == null or (not has_pending_draft() and tower.pending_rewards.is_empty()): return false
	var kind := loot_kind()
	if id >= 0:
		match kind:
			"core": draft.take_core(run, id)
			"chip": draft.take_chip(run, id)
			"extra": draft.take_extra(run, id)
			_: draft.take_general(run, id)
	invalidate_pending_draft(); tower.current_draft_kind = ""; manual_draft_kind = ""
	if not tower.pending_rewards.is_empty(): tower.pending_rewards.pop_front()
	run = tower.run
	if shop_return: shop_return = false; show_shop(); return true
	if not tower.pending_rewards.is_empty(): show_loot(); return true
	tower.advance_floor(); run = tower.run; continue_floor(); return true

func retry_battle() -> void:
	if tower == null: return
	tower.retry_battle(); run = tower.run; open_prep()

func abandon_run() -> void:
	if tower != null: tower.abandon_run(); run = tower.run
	finish_run()

func request_abandon_run() -> void:
	if tower == null or run == null or page_root == null or (active_modal != null and is_instance_valid(active_modal)): return
	if not is_inside_tree() or page_root.find_child("AbandonRunConfirmOverlay", true, false) != null: return
	var ps := load("res://src/scenes/components/modal_frame.tscn") as PackedScene
	if ps == null: return
	var frame := ps.instantiate() as ModalFrame
	if frame == null: return
	frame.name = "AbandonRunConfirmOverlay"; frame.z_index = 25; page_root.add_child(frame)
	frame.setup(self, "放弃本局？", Vector2(480, 190), false); frame.close_button.visible = false; active_modal = frame
	var center := frame.card.get_parent() as Control
	if center != null: center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var run_before := run; var phase_before := run_before.phase
	UI.lbl(frame.body, "放弃后将结束本次探索并返回白色房间。", 14, UITheme.TEXT, true, true)
	var cancel := frame.add_footer_button("取消", func() -> void: frame.close())
	cancel.name = "CancelAbandonRunBtn"; cancel.theme_type_variation = "SecondaryButton"; cancel.set_meta("sfx_key", "cancel")
	var confirm := frame.add_footer_button("确认放弃", func() -> void:
		if active_modal != frame or run == null or tower == null: return
		frame.close()
		if run == run_before and run.phase == phase_before: abandon_run()
	)
	confirm.name = "ConfirmAbandonRunBtn"; confirm.theme_type_variation = "DangerButton"
	frame.closed.connect(func() -> void:
		if active_modal == frame: active_modal = null
	)
	cancel.grab_focus()

func _is_floor_start_state() -> bool:
	if run == null: return false
	if run.current_floor in [1, 6, 13, 20]: return run.phase == "BATTLE_PREP"
	if run.current_floor in [5, 12, 19]: return run.phase == "CAMPFIRE"
	return run.phase == "ROUTE_SELECT"

func _capture_save_run() -> RunState:
	if run == null or tower == null: return null
	var ctx := tower.export_context()
	ctx["manual_draft_kind"] = manual_draft_kind
	ctx["shop_return"] = shop_return
	ctx["draft_valid"] = pending_draft_cache_valid
	ctx["draft_kind"] = pending_draft_kind
	ctx["draft_options"] = pending_draft_options.duplicate()
	ctx["draft_selected"] = pending_draft_selected
	var pre_battle := run.phase == "IN_BATTLE" or run.phase == "BATTLE_DEFEAT"
	ctx["from_battle"] = pre_battle
	if pre_battle:
		var snap := RunState.from_dict(run.to_dict())
		snap.phase = "BATTLE_PREP"
		if tower.pre_battle_hp > 0: snap.hp = tower.pre_battle_hp
		snap.saved_context = ctx
		return snap
	run.saved_context = ctx
	return run

func auto_save_floor() -> bool:
	if run == null or tower == null or save_manager == null or not _is_floor_start_state(): return false
	var key := "%d:%d" % [run.run_seed, run.current_floor]
	if key == _last_autosave_key: return true
	var m := tower.meta if tower.meta != null else meta
	if m == null: return false
	var snap := _capture_save_run()
	if snap == null: return false
	var ok := save_manager.save_slot(AUTO_SAVE_SLOT, snap, m)
	if ok: _last_autosave_key = key
	return ok

func save_game(slot: int = 1) -> bool:
	if run == null: return false
	var snap := _capture_save_run()
	if snap == null: return false
	var ok := save_manager.save_slot(slot, snap, tower.meta)
	if ok:
		current_slot = slot
		UISfx.play("save")
	return ok

func delete_save(slot: int) -> bool:
	var ok := save_manager.delete_slot(slot)
	if ok: UISfx.play("cancel")
	return ok

func _restore_draft_context(ctx: Dictionary) -> void:
	if not bool(ctx.get("draft_valid", false)): return
	var opts: Variant = ctx.get("draft_options", [])
	if not (opts is Array): return
	manual_draft_kind = str(ctx.get("manual_draft_kind", ""))
	shop_return = bool(ctx.get("shop_return", false))
	pending_draft_cache_valid = true
	pending_draft_kind = str(ctx.get("draft_kind", ""))
	pending_draft_options.clear()
	for x in (opts as Array): pending_draft_options.append(int(x))
	pending_draft_selected = int(ctx.get("draft_selected", -1))

func load_game(slot: int = 1) -> bool:
	var r := save_manager.load_run(slot); var m := save_manager.load_meta_slot(slot)
	if m == null: m = save_manager.load_meta()
	if r == null or m == null: return false
	current_slot = slot
	departing = false
	run = r; meta = m; reset_pending_draft_state()
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.run_seed) + int(r.current_floor) * 97
	tower = TowerEngine.new(data, rng); tower.run = r; tower.meta = m
	tower.battle_engine = BattleEngine.new(); tower.battle_engine.load_data(); battle = tower.battle_engine
	_last_autosave_key = "%d:%d" % [r.run_seed, r.current_floor]
	var recovery := ""
	var ctx: Dictionary = r.saved_context
	tower.import_context(ctx)
	_restore_draft_context(ctx)
	if run.phase != "RUN_FAILED" and run.phase != "RUN_VICTORY":
		if run.phase in ["IN_BATTLE", "BATTLE_DEFEAT"] or (run.phase == "LOOT_DRAFT" and tower.pending_rewards.is_empty() and tower.current_draft_kind == "" and manual_draft_kind == "" and not pending_draft_cache_valid):
			var loot := run.phase == "LOOT_DRAFT"
			if loot: tower.advance_floor()
			else: tower.begin_floor()
			_last_autosave_key = "%d:%d" % [r.run_seed, r.current_floor]
			recovery = "无法还原的奖励已跳过。" if loot else "战斗从本层入口重新开始。"
		elif (run.phase == "ROUTE_SELECT" and tower.route_options.is_empty()) or (run.phase == "BATTLE_PREP" and tower.current_enemy_id == 0):
			tower.begin_floor()
			recovery = "已按当前楼层重新生成入口。"
		elif run.phase == "SHOP" and not ctx.has("shop_stock"):
			recovery = "商店库存已重建，已购道具和余额保留。"
		elif run.phase == "EVENT_ACTIVE" and tower.current_event_id < 0:
			tower.current_event_id = run.current_event_id
			if tower.current_event_id < 0:
				tower.current_event_id = tower.event_system.draw_event(run)
				recovery = "无法确认原事件，已重新抽取。"
		if run.phase == "RUN_VICTORY":
			show_white_room()
		elif run.phase == "LOOT_DRAFT" or manual_draft_kind != "":
			show_loot(); sync_scene_bgm()
		else:
			continue_floor()
	else:
		show_white_room()
	if recovery != "": show_notice("恢复旧存档", "旧档缺少现场信息，原档未改动。" + recovery)
	return true

func show_story(lines: Array[String], title: String = "", banner: String = "") -> Node:
	var o := (load("res://src/scenes/components/story_overlay.tscn") as PackedScene).instantiate()
	page_root.add_child(o); o.setup(self)
	if title != "": o.play_lines(title, lines, banner)
	return o

func request_return_to_title() -> Node:
	if page_root == null: show_title(); return null
	var existing := page_root.get_node_or_null("ReturnTitleConfirmOverlay")
	if existing != null: return existing
	var ov := Control.new(); ov.name = "ReturnTitleConfirmOverlay"; page_root.add_child(ov)
	var sh := UI.overlay_shell(ov, "ReturnTitle", 500.0, 25)
	var v := sh["body"] as VBoxContainer; v.add_theme_constant_override("separation", 14)
	UI.lbl(v, "返回标题画面", 24, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER)
	UI.lbl(v, "确认返回标题画面？\n每层开始时会自动保存进度；若正在层内推进，建议先点击「保存进度」手动存档。", 15, UITheme.TEXT, true, true)
	var btns := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER)
	var cb := UI.btn(btns, "继续探索", func() -> void: UISfx.play("cancel"); ov.queue_free(), "SecondaryButton", Vector2(150, 42)); cb.name = "CancelReturnTitleBtn"
	var okb := UI.btn(btns, "确认返回标题", func() -> void: UISfx.play("click"); ov.queue_free(); show_title(), "DangerButton", Vector2(170, 42)); okb.name = "ConfirmReturnTitleBtn"
	return ov

func show_shop() -> void: show_content("res://src/scenes/shop_view.tscn", _setup_self); sync_scene_bgm()
func shop_discount_text() -> String:
	return "后门全开 75 折" if run.employee_ult_id == 2 else ("波西亚 85 折" if int(run.potentials.get("25", 0)) > 0 else "原价")

func shop_item_price(id: int) -> int:
	var base := 0
	for it in (data.load_table("economy")["shop"]["items"] as Array):
		if int((it as Dictionary)["id"]) == id: base = int((it as Dictionary)["price"]); break
	tower.shop.run = run; tower.shop.refresh_discount(); return tower.shop.price(base)

func shop_spirit_price(id: int) -> int:
	var cfg: Dictionary = {}
	for sp in (data.load_table("economy")["spirits"] as Array):
		if int((sp as Dictionary)["id"]) == id: cfg = sp as Dictionary; break
	var p := int(cfg["base_price"]) + int(run.spirit_buy_counts.get(str(id), 0)) * int(cfg["price_step"])
	tower.shop.run = run; tower.shop.refresh_discount(); return tower.shop.price(p)

func buy_shop_item(id: int) -> Dictionary:
	var res := tower.shop_session.buy_item(id); run = tower.run
	if bool(res.ok):
		UISfx.play("coin")
		if id == 4: _favor_story(res.get("favor_events", []) as Array)
		elif id in [1, 2, 3]:
			invalidate_pending_draft(); manual_draft_kind = "general" if id == 1 else ("chip" if id == 2 else "extra")
			shop_return = true; show_loot(); return res
	show_shop(); return res

func buy_spirit(id: int) -> Dictionary:
	var res := tower.shop_session.buy_spirit(id); run = tower.run
	if bool(res.ok): UISfx.play("coin")
	show_shop(); return res

func reset_shop() -> Dictionary:
	var res := tower.shop_session.reset_stock(); run = tower.run; show_shop(); return res

func leave_shop() -> void: shop_return = false; tower.advance_floor(); run = tower.run; continue_floor()
func show_campfire() -> void: show_content("res://src/scenes/campfire_view.tscn", _setup_self); sync_scene_bgm()

func campfire_action(opt: int, draft_kind: String = "core") -> void:
	var res := tower.campfire(opt); run = tower.run
	if opt == 2:
		var opts: Array[int] = []
		if draft_kind == "chip": opts = draft.draft_chips(run)
		else:
			for x in (res.get("options", []) as Array): opts.append(int(x))
		pending_draft_cache_valid = false; manual_draft_kind = draft_kind; _set_pending_draft(loot_kind(), opts); show_loot(); return
	if opt == 3: _favor_story(res.get("events", []) as Array)
	tower.advance_floor(); run = tower.run; continue_floor()

func show_event() -> void: show_content("res://src/scenes/event_view.tscn", _setup_self); sync_scene_bgm()

func event_action(opt: int) -> Dictionary:
	var res := tower.choose_event_option(opt); run = tower.run
	if not bool(res.get("ok", false)): return res
	if res.has("favor_events"): _favor_story(res["favor_events"] as Array)
	if str(tower.current_draft_kind) != "": invalidate_pending_draft(); manual_draft_kind = tower.current_draft_kind; show_loot(); return res
	continue_floor(); return res

func show_employee() -> void:
	show_content("res://src/scenes/employee_view.tscn", _setup_self); sync_scene_bgm()
	var emp_id := int(run.selected_employee_id); var ch := clampi(run.employee_step, 1, 3)
	var slug := str(DialogicStoryBridge.EMPLOYEE_SLUGS.get(emp_id, ""))
	if slug != "": _play_story_timelines(["res://story/common/employees/%s_ch%d.dtl" % [slug, ch]], Callable(), true)
	else: DialogicStoryBridge.play_employee_timeline(emp_id, ch, _dialogic_ctx())

func employee_action(opt: int) -> Dictionary:
	var res := tower.choose_employee_option(opt); run = tower.run; var ult_id := int(res.get("ult_unlocked", 0))
	if bool(res.get("mirror", false)): open_prep()
	elif str(tower.current_draft_kind) != "": invalidate_pending_draft(); manual_draft_kind = tower.current_draft_kind; show_loot()
	else: continue_floor()
	if ult_id > 0: show_employee_ult_overlay(ult_id, res)
	return res

func _favor_story(events: Array, _title: String = "羁绊解锁") -> void:
	var evs := events.duplicate()
	if tower != null: tower.last_favor_events.clear()
	var pid := current_partner_id(); var seq: Array[String] = []; var lvs: Array[int] = []
	for ev in evs:
		var k := str(ev)
		if not k.begins_with("BOND_LV"): continue
		var lv := int(k.replace("BOND_LV", ""))
		var bp := story.get_partner_timeline(pid, "bond_lv%d" % lv)
		seq.append(bp if bp != "" else "res://story/partners/%s/bond_lv%d.dtl" % [pid, lv])
		if not lvs.has(lv): lvs.append(lv)
		if lv == 5 and meta != null and tower != null and run != null and WhiteRoomSystem.can_trigger_truth_deja_vu(run, meta, pid):
			tower.white_room.mark_truth(meta, pid)
			var tp := story.get_partner_timeline(pid, "truth_deja_vu")
			seq.append(tp if tp != "" else "res://story/partners/%s/truth_deja_vu.dtl" % pid)
	if not seq.is_empty(): _play_story_timelines(seq, func() -> void: show_bond_reward_overlay(lvs), true); return
	var lines: Array[String] = []
	for e in evs: lines.append(str(e))
	if not lines.is_empty(): show_story(lines, _title)

func show_white_room() -> void: play_bgm("white_room"); show_page("res://src/scenes/white_room_view.tscn", _setup_self)

func finish_run() -> void:
	if tower == null: return
	if tower.run.phase == "RUN_VICTORY" and not tower.last_ending.is_empty():
		var k := str(tower.last_ending.get("story_timeline", "ending_01_normal")); var pid := current_partner_id()
		var p := story.get_partner_timeline(pid, k)
		_play_story_timelines([p if p != "" else "res://story/partners/%s/%s.dtl" % [pid, k]], _after_run_end, true)
	else: _after_run_end()

func show_bond_reward_overlay(bond_levels: Array[int], on_closed: Callable = Callable()) -> Node:
	if bond_levels.is_empty() or page_root == null:
		if on_closed.is_valid(): on_closed.call()
		return null
	var ov: Node = BondRewardOverlayScript.new(); ov.name = "BondRewardOverlay"; page_root.add_child(ov)
	ov.set("z_index", 20); ov.call("setup", self, bond_levels, on_closed); return ov

func show_employee_ult_overlay(emp_id: int, unlock_info: Dictionary = {}, on_closed: Callable = Callable()) -> Node:
	if page_root == null:
		if on_closed.is_valid(): on_closed.call()
		return null
	var ov: Node = EmployeeUltOverlayScript.new(); ov.name = "EmployeeUltOverlay"; page_root.add_child(ov)
	ov.set("z_index", 20); ov.call("setup", self, emp_id, unlock_info, on_closed); return ov

func _play_story_timelines(paths: Array[String], on_done: Callable = Callable(), allow_skip_prompt: bool = true) -> void:
	if paths.is_empty():
		if on_done.is_valid(): on_done.call()
		return
	var seen: Array[String] = []; var unseen: Array[String] = []
	for p in paths:
		if meta != null and meta.has_seen_timeline(p): seen.append(p)
		else: unseen.append(p)
	if allow_skip_prompt and meta != null and meta.attempt_count >= 1 and not seen.is_empty():
		_show_seen_story_skip_overlay(paths, seen, unseen, on_done); return
	_mark_timelines_seen(paths); _play_story_paths(paths, on_done)

func _mark_timelines_seen(paths: Array[String]) -> void:
	if meta == null: return
	for p in paths: meta.mark_timeline_seen(p)

func _play_story_paths(paths: Array[String], on_done: Callable = Callable()) -> void:
	if paths.is_empty():
		if on_done.is_valid(): on_done.call()
		return
	if paths.size() == 1: DialogicStoryBridge.play_timeline(paths[0], _dialogic_ctx(), on_done)
	else: DialogicStoryBridge.play_sequence(paths, _dialogic_ctx(), on_done)

func _show_seen_story_skip_overlay(paths: Array[String], seen: Array[String], unseen: Array[String], on_done: Callable) -> void:
	if page_root == null: _mark_timelines_seen(paths); _play_story_paths(paths, on_done); return
	var ov := Control.new(); ov.name = "SeenStorySkipOverlay"; page_root.add_child(ov)
	var sh := UI.overlay_shell(ov, "SeenStorySkip", 620.0, 20)
	var v := sh["body"] as VBoxContainer; v.add_theme_constant_override("separation", 12)
	UI.lbl(v, "已阅剧情跳过提示", 26, UITheme.GOLD, false, false, HORIZONTAL_ALIGNMENT_CENTER).name = "SeenStorySkipTitle"
	var lines: Array[String] = []
	for p in seen: lines.append("・" + _timeline_title(p))
	UI.lbl(v, "已观看过的剧情：\n" + "\n".join(lines), 15, UITheme.TEXT).name = "SeenStoryList"
	UI.lbl(v, "本段剧情已在之前的旅途中观看过，是否直接跳过剧情演出？", 15, UITheme.TEXT)
	if not unseen.is_empty():
		UI.lbl(v, "其中包含首次触发的新剧情，选择「直接跳过」仅跳过已看过的片段并立即进入新剧情。", 14, UITheme.CYAN).name = "SeenStoryMixedHint"
	var btns := UI.hbox(v, 12, BoxContainer.ALIGNMENT_CENTER)
	var sb := UI.btn(btns, "直接跳过", func() -> void:
		ov.queue_free()
		if not unseen.is_empty(): _mark_timelines_seen(unseen); _play_story_paths(unseen, on_done)
		elif on_done.is_valid(): on_done.call()
	, "AccentButton", Vector2(180, 44)); sb.name = "SkipSeenBtn"
	var wb := UI.btn(btns, "观看演出", func() -> void:
		ov.queue_free(); _mark_timelines_seen(paths); _play_story_paths(paths, on_done)
	, "SecondaryButton", Vector2(180, 44)); wb.name = "WatchSeenBtn"

func _timeline_title(path: String) -> String:
	var key := path.get_file().get_basename(); var pid := ""
	var mi := path.find("/story/partners/")
	if mi >= 0:
		var rest := path.substr(mi + 16); var si := rest.find("/")
		if si > 0: pid = rest.substr(0, si)
	var pname := data.partner_name(pid) if pid != "" else ""
	var sfx := " · %s" % pname if pname != "" else ""
	match key:
		"opening": return "序章 · 星塔启程"
		"intro": return "初遇 · %s" % pname
		"truth_deja_vu": return "既视感的真相 · %s" % pname
		"ending_01_normal": return "结局 · 塔顶的风" + sfx
		"ending_02_true": return "结局 · 一起回去的地方" + sfx
		"ending_03_special": return "结局 · 未曾坠落的星轨" + sfx
	if key.begins_with("bond_lv"): return "羁绊 LV%d · %s" % [int(key.replace("bond_lv", "")), pname]
	var parts := key.split("_ch")
	if parts.size() == 2 and EMP_SLUG_NAMES.has(parts[0]): return "%s · 第%s章" % [EMP_SLUG_NAMES[parts[0]], parts[1]]
	return key

func _after_run_end() -> void:
	tower.enter_white_room(); run = tower.run; meta = tower.meta
	var ok := save_manager.save_slot(AUTO_SAVE_SLOT, _capture_save_run(), meta)
	show_white_room()
	if not ok: show_notice("自动保存失败", "请检查存储空间和文件权限，修复后再点击保存。")

func save_white_room() -> void:
	if save_game(current_slot): show_title()
	else: show_notice("保存失败", "未返回标题。请检查存储空间和文件权限后重试。")

func show_notice(title: String, message: String, action: Callable = Callable(), label: String = "确认") -> void:
	if is_instance_valid(active_modal): return
	var frame := (load("res://src/scenes/components/modal_frame.tscn") as PackedScene).instantiate() as ModalFrame
	page_root.add_child(frame)
	active_modal = frame
	frame.setup(self, title, Vector2(490, 200), false)
	UI.lbl(frame.body, message, 16, UITheme.TEXT, true, true)
	frame.closed.connect(func() -> void: active_modal = null)
	if action.is_valid():
		frame.add_footer_button("取消", frame.close).grab_focus()
	frame.add_footer_button(label, func() -> void:
		frame.close()
		if action.is_valid(): action.call()
	).theme_type_variation = "AccentButton"

func white_toggle() -> void: tower.white_room.toggle_memory_seal(run); run = tower.run; show_white_room()
func white_depart() -> void:
	tower.white_room.prepare_departure(run, tower.meta)
	depart_coins = run.coins; depart_sealed = run.mem_sealed; departing = true
	pending_partner_id = current_partner_id(); show_partner_select()

func show_gallery() -> void: show_page("res://src/scenes/gallery_view.tscn", _setup_self)
func show_tutorial() -> void:
	if page_root.find_child("Tutorial", true, false) != null: return
	var p := (load("res://src/scenes/components/tutorial_view.tscn") as PackedScene).instantiate(); page_root.add_child(p); p.setup(self)
func show_status() -> void:
	if page_root.find_child("StatusPopup", true, false) != null: return
	var p := (load("res://src/scenes/components/status_popup.tscn") as PackedScene).instantiate(); page_root.add_child(p); p.setup(self)
func show_gambit_editor() -> void: gambit_editor = show_page("res://src/scenes/gambit_editor_view.tscn", _setup_self)
func show_skill_config() -> void: show_page("res://src/scenes/skill_config_view.tscn", _setup_self)

func open_modal(scene_path: String, title: String, modal_size: Vector2, setup: Callable = Callable(), scrollable: bool = true) -> ModalFrame:
	if active_modal != null and is_instance_valid(active_modal): return active_modal
	var frame := (load("res://src/scenes/components/modal_frame.tscn") as PackedScene).instantiate() as ModalFrame
	page_root.add_child(frame); frame.setup(self, title, modal_size, scrollable); active_modal = frame
	var content := (load(scene_path) as PackedScene).instantiate() as Control
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL; content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.body.add_child(content)
	if setup.is_valid(): setup.call(content)
	frame.closed.connect(func() -> void:
		active_modal = null
		if gambit_editor != null and is_instance_valid(gambit_editor): gambit_editor._build()
	)
	return frame

func close_modal() -> void:
	if active_modal != null and is_instance_valid(active_modal): active_modal.close()
	active_modal = null

func show_presets() -> void: open_modal("res://src/scenes/components/preset_popup.tscn", "战术预设", Vector2(820, 560), _setup_self)
func show_save_popup() -> void: open_modal("res://src/scenes/components/save_popup.tscn", "保存进度", Vector2(720, 540), _setup_self, false)

func show_skill_picker(ri: int) -> void:
	var on_pick := func(sid: int) -> void:
		if gambit_editor != null and is_instance_valid(gambit_editor): gambit_editor.set_skill(sid)
		close_modal()
	open_modal("res://src/scenes/components/skill_picker_popup.tscn", "选择行动技能", Vector2(720, 520), func(n: Node) -> void: n.setup(self, ri, on_pick), false)

func show_chip_mount(ri: int) -> void:
	open_modal("res://src/scenes/components/chip_mount_popup.tscn", "秘纹装配", Vector2(960, 600), func(n: Node) -> void: n.setup(self, ri), false)

func show_condition_picker(ri: int, second: bool, initial_cat: int = -1) -> void:
	open_modal("res://src/scenes/components/condition_picker_popup.tscn", "选择条件", Vector2(900, 600), func(n: Node) -> void:
		n.setup(self, ri, second, func(cid: int, arg: int) -> void:
			if _needs_arg(cid): close_modal(); show_arg_picker(ri, second, cid)
			else: _apply_condition(ri, second, cid, 0); close_modal()
		, initial_cat)
	, false)

func show_arg_picker(ri: int, second: bool, cid: int) -> void:
	var lo := 1; var hi := 99
	if cid == 33 or cid == 34: hi = 100
	elif cid == 10: lo = 2; hi = 20
	elif cid == 13: hi = int((data.partner_by_id(current_partner_id()).get("mechanic", {}) as Dictionary).get("stack_max", 5))
	elif cid == 69 or cid == 70: hi = GambitFormatter.effective_en_max(run)
	open_modal("res://src/scenes/components/arg_picker_popup.tscn", "设定数值", Vector2(660, 480), func(n: Node) -> void:
		n.setup(self, cid, lo, hi, func(v: int) -> void: _apply_condition(ri, second, cid, v); close_modal())
	)

func _needs_arg(cid: int) -> bool: return cid in [1, 3, 10, 13, 15, 32, 33, 34, 44, 45, 47, 48, 51, 52, 69, 70]
func _apply_condition(ri: int, second: bool, cid: int, arg: int) -> void:
	if gambit_editor == null: return
	if second: gambit_editor.set_second(cid, arg)
	else: gambit_editor.set_first(cid, arg)

func next_fixed() -> String: return tower.get_next_fixed_floor_text(run.current_floor) if tower != null else ""
func enemy() -> Dictionary: return tower._enemy(tower.current_enemy_id) if tower != null else {}
func commands() -> Array: return data.load_table("commands")
func finish_to_route() -> void:
	if tower == null: return
	tower.advance_floor(); run = tower.run; show_page("res://src/scenes/tower_shell.tscn", _setup_self)
