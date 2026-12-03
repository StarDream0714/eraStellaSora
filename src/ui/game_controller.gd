class_name GameController
extends Node

signal page_changed(name: String)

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
var shell: Node = null

func _ready() -> void:
	data = EraDataRegistry.new()
	save_manager = SaveManager.new("user://saves")
	draft = RewardDraft.new(data, RandomNumberGenerator.new())
	story = StoryRunner.new(data)
	page_root = get_node_or_null("UILayer")
	if page_root == null:
		page_root = Control.new(); page_root.name="UILayer"; page_root.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(page_root)
	if page_root: page_root.theme = UITheme.load_theme()
	show_title()

func clear_page() -> void:
	for c in page_root.get_children():
		page_root.remove_child(c); c.queue_free()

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

func show_content(scene_path: String, setup: Callable = Callable()) -> Node:
	if shell==null or not is_instance_valid(shell): show_shell()
	var ps: PackedScene=load(scene_path)
	if ps==null: return null
	var n: Node = ps.instantiate()
	shell.show_content(n)
	if setup.is_valid(): setup.call(n)
	if shell and shell.hud: shell.hud.refresh()
	return n

func show_title() -> void:
	shell=null
	show_page("res://src/scenes/title_screen.tscn", func(n): n.setup(self))

func show_employee_select() -> void:
	show_page("res://src/scenes/employee_select.tscn", func(n): n.setup(self))

func start_new_game(employee_id: int) -> void:
	if not departing:
		meta = save_manager.create_new_game_profile(0)
	tower = TowerEngine.new(data, RandomNumberGenerator.new())
	tower.start_new_run(employee_id, randi())
	tower.meta = meta
	if departing:
		tower.run.coins = depart_coins; tower.run.mem_sealed = depart_sealed; departing=false
	run = tower.run; battle = tower.battle_engine
	tower.begin_floor()
	show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))

func continue_floor() -> void:
	if tower == null: return
	if run.phase == "ROUTE_SELECT": show_content("res://src/scenes/route_view.tscn", func(n): n.setup(self))
	elif run.phase == "BATTLE_PREP": show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))
	elif run.phase == "SHOP": show_content("res://src/scenes/shop_view.tscn", func(n): n.setup(self))
	elif run.phase == "CAMPFIRE": show_content("res://src/scenes/campfire_view.tscn", func(n): n.setup(self))
	elif run.phase == "EVENT_ACTIVE": show_content("res://src/scenes/event_view.tscn", func(n): n.setup(self))
	elif run.phase == "EMPLOYEE_ACTIVE": show_content("res://src/scenes/employee_view.tscn", func(n): n.setup(self))
	elif run.phase == "LOOT_DRAFT": show_content("res://src/scenes/loot_draft_view.tscn", func(n): n.setup(self))
	else: show_shell()

func open_prep() -> void:
	if tower == null: return
	show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))

func start_battle() -> void:
	if tower == null: return
	tower.start_battle(); battle = tower.battle_engine; run = tower.run
	show_content("res://src/scenes/battle_view.tscn", func(n): n.setup(self))

func submit_command(cmd: int) -> void:
	if tower == null or battle == null: return
	tower.submit_battle(cmd); run = tower.run
	if not tower.last_favor_events.is_empty():
		_favor_story(tower.last_favor_events); tower.last_favor_events=[]
	if run.phase == "LOOT_DRAFT": show_loot()
	elif run.phase == "RUN_VICTORY": finish_run()
	else:
		var bv = page_root.get_child(0) if page_root.get_child_count()>0 else null
		if bv != null and bv.has_method("refresh"): bv.refresh()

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
	tower.retry_battle(); run=tower.run; show_page("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self))

func abandon_run() -> void:
	if tower != null: tower.abandon_run(); run=tower.run
	finish_run()

func save_game(slot: int = 1) -> bool:
	if run == null: return false
	current_slot=slot
	return save_manager.save_run(slot,run) and save_manager.save_meta_slot(slot,tower.meta)

func load_game(slot: int = 1) -> bool:
	var r := save_manager.load_run(slot); var m := save_manager.load_meta_slot(slot)
	if m == null: m = save_manager.load_meta()
	current_slot=slot
	if r == null or m == null: return false
	run=r; meta=m
	tower = TowerEngine.new(data, RandomNumberGenerator.new()); tower.run=r; tower.meta=m; tower.battle_engine=BattleEngine.new(); tower.battle_engine.load_data()
	battle=tower.battle_engine
	if run.phase=="RUN_FAILED" or run.phase=="RUN_VICTORY": show_white_room()
	else: show_page("res://src/scenes/tower_shell.tscn", func(n): n.setup(self))
	return true

func show_story(lines: Array[String], title: String = "", banner: String = "") -> Node:
	var o=load("res://src/scenes/components/story_overlay.tscn").instantiate(); page_root.add_child(o); o.setup(self)
	if title!="": o.play_lines(title,lines,banner)
	return o

func show_shop() -> void:
	show_content("res://src/scenes/shop_view.tscn", func(n): n.setup(self))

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
		if id==4: _favor_story(res.get("favor_events",[]))
		elif id==1: manual_draft_kind="general"; shop_return=true; show_loot(); return res
		elif id==2: manual_draft_kind="chip"; shop_return=true; show_loot(); return res
		elif id==3: manual_draft_kind="extra"; shop_return=true; show_loot(); return res
	show_shop(); return res

func buy_spirit(id:int) -> Dictionary:
	var res:=tower.shop_session.buy_spirit(id); run=tower.run; show_shop(); return res

func reset_shop() -> Dictionary:
	var res:=tower.shop_session.reset_stock(); run=tower.run; show_shop(); return res

func leave_shop() -> void:
	shop_return=false; tower.advance_floor(); run=tower.run; continue_floor()

func show_campfire() -> void:
	show_content("res://src/scenes/campfire_view.tscn", func(n): n.setup(self))

func campfire_action(opt:int, draft_kind:String="core") -> void:
	var res:=tower.campfire(opt); run=tower.run
	if opt==2:
		if draft_kind=="chip" and draft.draft_chips(run).is_empty(): return
		manual_draft_kind=draft_kind; show_loot(); return
	if opt==3: _favor_story(res.get("events",[]))
	tower.advance_floor(); run=tower.run; continue_floor()

func show_event() -> void:
	show_content("res://src/scenes/event_view.tscn", func(n): n.setup(self))

func event_action(opt:int) -> Dictionary:
	var res:=tower.choose_event_option(opt); run=tower.run
	if res.has("favor_events"): _favor_story(res["favor_events"])
	if str(tower.current_draft_kind)!="": manual_draft_kind=tower.current_draft_kind; show_loot(); return res
	show_content("res://src/scenes/battle_prep_view.tscn", func(n): n.setup(self)); return res

func show_employee() -> void:
	show_content("res://src/scenes/employee_view.tscn", func(n): n.setup(self))

func employee_action(opt:int) -> Dictionary:
	var res:=tower.choose_employee_option(opt); run=tower.run
	if bool(res.get("mirror",false)):
		open_prep(); return res
	if str(tower.current_draft_kind)!="": manual_draft_kind=tower.current_draft_kind; show_loot(); return res
	continue_floor(); return res

func _favor_story(events:Array, title:String="羁绊解锁") -> void:
	var levels:Array = data.load_table("milestones").get("bond",{}).get("levels",[])
	var lines:Array[String] = []
	var banners:Array[String] = []
	for ev in events:
		var key:=str(ev)
		if not key.begins_with("BOND_LV"): continue
		var lv:=int(key.replace("BOND_LV",""))
		for level in levels:
			if int(level.get("lv",0))!=lv: continue
			var parts:Array[String]=[]
			for u in level.get("unlocks",[]): parts.append(str(u))
			for r in level.get("rewards",[]):
				var typ:=str(r.get("type","")); var nm:=str(r.get("name",""))
				if typ=="extra_skill": parts.append("习得额外技能「%s」" % nm)
				elif typ=="chip": parts.append("获得秘纹「%s」" % nm)
				elif typ=="battle_start_energy": parts.append("开战初始能量+%d" % int(r.get("value",0)))
				elif typ=="command_points_base": parts.append("基础指令点提升至%d" % int(r.get("value",0)))
			lines.append("羁绊 LV%d" % lv)
			lines.append_array(parts)
			banners.append("【羁绊 LV%d 解锁】%s" % [lv,"；".join(parts)])
	if lines.is_empty():
		for e in events: lines.append(str(e))
	if lines.is_empty(): return
	show_story(lines,title,"\n".join(banners))

func show_white_room() -> void:
	show_page("res://src/scenes/white_room_view.tscn", func(n): n.setup(self))

func finish_run() -> void:
	if tower == null: return
	if tower.run.phase=="RUN_VICTORY" and not tower.last_ending.is_empty():
		var o=show_story_overlay_function(str(tower.last_ending.story_function))
		if o!=null: o.on_done=func(): _after_run_end()
		else: _after_run_end()
	else: _after_run_end()

func _after_run_end() -> void:
	tower.enter_white_room(); run=tower.run; meta=tower.meta
	var dv=tower.white_room.check_deja_vu(meta)
	if bool(dv.get("triggered",false)) and not bool(dv.get("truth",false)): _favor_story(["既视感：白房的灯光再次为你亮起。"], "既视感")
	if bool(dv.get("truth",false)) and not meta.truth_event_seen:
		tower.white_room.mark_truth(meta)
		show_story(["★ 特别事件：既视感的彼端","白房的门外，出现了上一次尝试留下的星光。","你终于想起来，这座塔已经见过你很多次。"],"既视感的彼端")
	save_manager.save_meta_slot(current_slot,meta)
	show_white_room()

func white_toggle() -> void:
	tower.white_room.toggle_memory_seal(run); run=tower.run; show_white_room()

func white_depart() -> void:
	tower.white_room.prepare_departure(run,tower.meta)
	depart_coins=run.coins; depart_sealed=run.mem_sealed; departing=true
	show_employee_select()

func show_gallery() -> void:
	show_page("res://src/scenes/gallery_view.tscn", func(n): n.setup(self))

func show_tutorial() -> void:
	if page_root.find_child("Tutorial",true,false) != null: return
	var p=load("res://src/scenes/components/tutorial_view.tscn").instantiate(); page_root.add_child(p); p.setup(self)

func show_status() -> void:
	if page_root.find_child("StatusPopup",true,false) != null: return
	var p=load("res://src/scenes/components/status_popup.tscn").instantiate(); page_root.add_child(p); p.setup(self)

func show_story_overlay_function(fn:String) -> Node:
	var o=load("res://src/scenes/components/story_overlay.tscn").instantiate(); page_root.add_child(o); o.setup(self); o.play_function(fn,{}); return o

func show_gambit_editor() -> void:
	gambit_editor = show_page("res://src/scenes/gambit_editor_view.tscn", func(n): n.setup(self))

func show_skill_config() -> void:
	show_page("res://src/scenes/skill_config_view.tscn", func(n): n.setup(self))

func open_modal(scene_path:String,title:String,size:Vector2,setup:Callable=Callable()) -> ModalFrame:
	if active_modal != null and is_instance_valid(active_modal): return active_modal
	var frame: ModalFrame=load("res://src/scenes/components/modal_frame.tscn").instantiate()
	page_root.add_child(frame); frame.setup(self,title,size); active_modal=frame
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

func show_chip_mount(ri:int) -> void:
	open_modal("res://src/scenes/components/chip_mount_popup.tscn","秘纹装配",Vector2(900,600),func(n): n.setup(self,ri))

func show_condition_picker(ri:int, second:bool) -> void:
	open_modal("res://src/scenes/components/condition_picker_popup.tscn","选择条件",Vector2(900,620),func(n):
		n.setup(self,ri,second,func(cid,arg):
			if _needs_arg(cid):
				close_modal(); show_arg_picker(ri,second,cid)
			else:
				_apply_condition(ri,second,cid,0); close_modal()))

func show_arg_picker(ri:int, second:bool, cid:int) -> void:
	var lo=1; var hi=99
	if cid==33 or cid==34: hi=100
	elif cid==10: lo=2; hi=20
	elif cid==13: hi=5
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
