class_name TowerEngine
extends RefCounted

var data: EraDataRegistry
var rng: RandomNumberGenerator
var run: RunState
var meta: MetaProfile
var draft: RewardDraft
var shop: ShopSystem
var battle_engine: BattleEngine
var current_enemy_id: int = 0
var pre_battle_hp: int = 0
var last_battle_stats: Dictionary = {}
var last_battle_payload: Dictionary = {}
var battle_result: String = ""
var route_options: Array = []
var pending_rewards: Array[String] = []
var shop_session: ShopSystem.ShopSession = null
var event_system: EventSystem
var employee_system: EmployeeSystem
var current_event_id: int = -1
var current_draft_kind: String = ""
var white_room: WhiteRoomSystem
var last_ending: Dictionary = {}
var last_favor_events: Array[String] = []
var last_victory_summary: Dictionary = {}

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r; draft = RewardDraft.new(registry, rng); shop = ShopSystem.new(registry); battle_engine = BattleEngine.new()
	event_system = EventSystem.new(registry, rng); employee_system = EmployeeSystem.new(registry, rng); shop.tower = self
	white_room = WhiteRoomSystem.new(registry)

func start_new_run(employee_id: int = 1, run_seed: int = 1, partner_id: String = "laru") -> RunState:
	rng.seed = run_seed
	run = RunState.create(run_seed, employee_id, partner_id)
	var p: Dictionary = data.partner_stats(partner_id)
	run.hp=int(p.get("hp",300)); run.max_hp=int(p.get("max_hp",run.hp)); run.atk=int(p.get("atk",40)); run.def=int(p.get("def",10))
	run.spd=int(p.get("spd",10)); run.crit=int(p.get("crit",5)); run.critdmg=int(p.get("critdmg",150)); run.en_max=int(p.get("en_max",190))
	run.current_floor=1; run.act=1; run.phase="ROUTE_SELECT"
	run.act_bosses = {
		"1": _pick_boss([105, 106, 107]),
		"2": _pick_boss([115, 116, 117]),
		"3": _pick_boss([130, 131, 132]),
	}
	employee_system.init_run(run, employee_id)
	meta = MetaProfile.new()
	_roll_routes()
	return run

func act_for_floor(f: int) -> int:
	if f <= 6: return 1
	if f <= 13: return 2
	return 3

func get_next_fixed_floor_text(f: int) -> String:
	match f:
		1,2,3,4: return "5F 营火休整"
		5: return "6F 首领战"
		6,7,8,9,10,11: return "12F 营火休整"
		12: return "13F 首领战"
		13,14,15,16,17,18: return "19F 营火休整"
		19: return "20F 首领战"
	return ""

func begin_floor() -> void:
	run.act = act_for_floor(run.current_floor)
	if run.current_floor == 1:
		current_enemy_id = [1,2,3,4,5][rng.randi_range(0,4)]; _enter_prep(); return
	if run.current_floor in [5,12,19]:
		run.phase = "CAMPFIRE"; return
	if run.current_floor == 6: current_enemy_id=run.get_act_boss(1); _enter_prep(); return
	if run.current_floor == 13: current_enemy_id=run.get_act_boss(2); _enter_prep(); return
	if run.current_floor == 20: current_enemy_id=run.get_act_boss(3); _enter_prep(); return
	_roll_routes(); run.phase="ROUTE_SELECT"

func _roll_routes() -> void:
	route_options.clear()
	var normal: Array = {1:[1,2,3,4,5],2:[21,22,23,24,25],3:[41,42,43,44,45]}.get(run.act, [1,2,3,4,5])
	var elite: Array = {1:[101,104],2:[111,113],3:[121,124]}.get(run.act, [101,104])
	route_options.append({"kind":"battle","enemy_id":int(normal[rng.randi_range(0,normal.size()-1)])})
	route_options.append({"kind":"battle","enemy_id":int(elite[rng.randi_range(0,elite.size()-1)])})
	if run.current_floor % 2 == 0:
		route_options.append({"kind":"shop"})
	elif run.employee_step < run.act and run.employee_step < 3 and not bool(run.employee_done_in_act.get(str(run.act), false)) and run.current_floor % 3 == 0:
		route_options.append({"kind":"employee"})
	else:
		route_options.append({"kind":"event"})
func choose_route(idx: int) -> void:
	if idx < 0 or idx >= route_options.size(): return
	var r: Dictionary = route_options[idx]
	match str(r.kind):
		"battle": current_enemy_id=int(r.enemy_id); _enter_prep()
		"shop": run.phase="SHOP"; shop_session=shop.begin_session(run)
		"event":
			current_event_id = event_system.draw_event(run); run.phase="EVENT_ACTIVE"
		"employee":
			if run.employee_step >= run.act:
				current_event_id = event_system.draw_event(run); run.phase="EVENT_ACTIVE"
			else:
				employee_system.enter(run, meta); run.phase="EMPLOYEE_ACTIVE"; run.employee_done_in_act[str(run.act)]=true

func _enter_prep() -> void:
	pre_battle_hp = run.hp; run.phase="BATTLE_PREP"; meta.record_enemy_met(current_enemy_id)

func start_battle() -> void:
	if run.phase != "BATTLE_PREP": return
	last_victory_summary = {}
	var rules: Array = []
	for g in run.gambit_rules: rules.append({"enabled":g.enabled,"cond1":g.cond1,"arg1":g.arg1,"cond2":g.cond2,"arg2":g.arg2,"skill_id":g.skill_id,"chip_id":g.chip_id})
	var fully := meta.get_enemy_seen_count(current_enemy_id) >= _enemy_rule_count(current_enemy_id)
	var cfg := {"enemy_id":current_enemy_id,"seed":rng.randi(),"rules":rules,"potentials":run.potentials,
		"partner_id":run.partner_id,"player_name":data.partner_name(run.partner_id),
		"bond_favor":run.favor,"bond_lv":run.bond_lv,"employee_ult_id":run.employee_ult_id,
		"memory_seen_count":meta.get_enemy_seen_count(current_enemy_id),"memory_sealed":not WhiteRoomSystem.is_carrying_memory_gift(run, meta),
		"temp_dmg_bonus_pct":run.temp_dmg_bonus_pct,"temp_dmg_reduce_pct":run.temp_dmg_reduce_pct,"start_energy":run.temp_start_energy,
		"enemy_fully_seen":fully,"command_points":2 if run.bond_lv>=5 else 1,
		"player_hp":run.hp,"player_max_hp":run.max_hp,"player_atk":run.atk,"player_def":run.def,
		"player_spd":run.spd,"player_crit":run.crit,"player_critdmg":run.critdmg,"player_en_max":run.en_max,
		"extra_skills":run.equipped_extra_skills}
	battle_engine.start_battle(cfg); run.phase="IN_BATTLE"; battle_result=""; last_favor_events.clear()

func submit_battle(cmd: int) -> Array[BattleEvent]:
	if run.phase != "IN_BATTLE": return []
	var evs: Array[BattleEvent] = battle_engine.submit_command(cmd)
	if battle_engine.state.phase == "VICTORY" or battle_engine.state.phase == "DEFEAT":
		_finish_battle()
	return evs

func _finish_battle() -> void:
	var st: BattleState = battle_engine.state
	for k in st.newly_seen_enemy_rules.keys(): meta.record_enemy_rule(current_enemy_id, int(k))
	last_battle_stats = st.stats.duplicate(true); last_battle_payload = st.battle_end_payload.duplicate(true)
	if st.phase == "DEFEAT":
		if run.is_mirror_battle:
			run.hp=pre_battle_hp; run.is_mirror_battle=false; run.had_defeat_or_retry=false; run.phase="ROUTE_SELECT"; battle_result="MIRROR_SAFE"
		else:
			run.phase="BATTLE_DEFEAT"; run.had_defeat_or_retry=true; battle_result="DEFEAT"
		return
	battle_result="VICTORY"; run.is_mirror_battle=false; run.hp=st.player_hp
	var hp_before_heal := run.hp
	if int(last_battle_payload.get("post_battle_heal_pct",0)) > 0:
		run.hp = mini(run.max_hp, run.hp + run.max_hp * int(last_battle_payload.post_battle_heal_pct) / 100)
	var heal_amount := run.hp - hp_before_heal
	meta.unlock_all_enemy_rules(current_enemy_id, _enemy_rule_count(current_enemy_id))
	var e: Dictionary = _enemy(current_enemy_id)
	var rank := int(e.get("rank",1))
	var coin_range: Array = _coin_range(run.act, rank)
	var base_coins := rng.randi_range(int(coin_range[0]), int(coin_range[1]))
	var bonus_coins := int(last_battle_payload.get("bonus_coins", 0))
	var coins_gained := base_coins + bonus_coins
	run.coins += coins_gained
	var favor_gained := 0
	if run.current_floor in [6,13]:
		favor_gained = 10
		add_favor(10)
	run.temp_dmg_bonus_pct=0; run.temp_dmg_reduce_pct=0; run.temp_start_energy=0
	pending_rewards.clear()
	if run.current_floor == 1: pending_rewards.append("core")
	elif run.current_floor == 20: pending_rewards.clear()
	else:
		pending_rewards.append("general")
		if rank >= 2: pending_rewards.append("chip")
	last_victory_summary = {
		"enemy_name": str(e.get("name", "")),
		"turns": int(st.stats.get("turns", 0)),
		"coins_gained": coins_gained,
		"base_coins": base_coins,
		"bonus_coins": bonus_coins,
		"favor_gained": favor_gained,
		"heal_amount": heal_amount,
		"hp": run.hp,
		"max_hp": run.max_hp,
		"coins": run.coins,
		"pending_rewards": pending_rewards.duplicate(),
		"is_run_victory": run.current_floor == 20,
	}
	if run.current_floor == 20:
		last_ending=white_room.resolve_ending(run,meta); run.phase="RUN_VICTORY"; return
	run.phase="LOOT_DRAFT"

func retry_battle() -> void:
	if run.phase != "BATTLE_DEFEAT": return
	run.hp=pre_battle_hp; run.had_defeat_or_retry=true; run.phase="BATTLE_PREP"

func abandon_run() -> void:
	run.phase="RUN_FAILED"

func add_favor(amount: int) -> Array[String]:
	var events: Array[String] = []
	last_favor_events = events
	run.favor += amount
	var old := run.bond_lv; run.recalc_bond()
	for lv in range(old+1, run.bond_lv+1):
		events.append("BOND_LV%d" % lv)
		if lv == 1 and not run.unlocked_extra_skills.has(16): run.unlocked_extra_skills.append(16)
		if lv == 3 and not run.unlocked_extra_skills.has(17): run.unlocked_extra_skills.append(17)
		if lv == 5: run.chips["2"] = int(run.chips.get("2",0)) + 1
	last_favor_events = events
	return events

func campfire(option: int) -> Dictionary:
	if run.phase != "CAMPFIRE": return {"ok":false,"error":"not_campfire"}
	match option:
		1: run.hp=mini(run.max_hp, run.hp + run.max_hp*35/100); return {"ok":true,"kind":"heal"}
		2: return {"ok":true,"kind":"draft","options":draft.draft_core_potentials(run)}
		3:
			var ev=add_favor(15); run.temp_dmg_bonus_pct += 15; return {"ok":true,"kind":"talk","events":ev}
	return {"ok":false,"error":"bad_option"}

func advance_floor() -> void:
	run.current_floor += 1
	if run.current_floor > 20: run.phase="RUN_VICTORY"; return
	begin_floor()

func choose_event_option(opt: int) -> Dictionary:
	if run.phase != "EVENT_ACTIVE": return {"ok":false,"error":"not_event"}
	var res := event_system.apply(run, current_event_id, opt, self)
	if not bool(res.get("ok",false)): return res
	pending_rewards.clear()
	var dk := str(res.get("draft",""))
	if dk != "": current_draft_kind=dk; run.phase="LOOT_DRAFT"
	else: advance_floor()
	return res

func choose_employee_option(opt: int) -> Dictionary:
	if run.phase != "EMPLOYEE_ACTIVE": return {"ok":false,"error":"not_employee"}
	var res := employee_system.apply(run, opt, self)
	if not bool(res.get("ok", false)): return res
	pending_rewards.clear()
	if bool(res.get("mirror",false)):
		run.is_mirror_battle=true; current_enemy_id=1; _enter_prep(); return res
	var dk := str(res.get("draft",""))
	if dk != "": current_draft_kind=dk; run.phase="LOOT_DRAFT"; return res
	advance_floor(); return res

func enter_white_room() -> Dictionary:
	return white_room.enter_white_room(run,meta)

func prepare_departure() -> void:
	white_room.prepare_departure(run,meta)

func get_bestiary_list() -> Array:
	return white_room.get_bestiary_list(meta)

func _enemy_rule_count(eid: int) -> int:
	return (_enemy(eid).get("rules", []) as Array).size()

func _enemy(eid: int) -> Dictionary:
	for e in data.enemies():
		if int(e.id)==eid: return e
	return {}

func _coin_range(act: int, rank: int) -> Array:
	var cfg: Dictionary = data.load_table("economy").act_coin_drops.acts
	var act_key := "act%d" % act
	var kind := "normal" if rank==1 else ("elite" if rank==2 else "boss")
	var r: Array = cfg[act_key][kind]
	return r

func _pick_boss(pool: Array) -> int:
	return int(pool[rng.randi_range(0, pool.size() - 1)])
