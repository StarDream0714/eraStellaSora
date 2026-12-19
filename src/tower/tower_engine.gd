class_name TowerEngine
extends RefCounted

const NORMAL_POOLS := {1: [1, 2, 3, 4, 5], 2: [21, 22, 23, 24, 25], 3: [41, 42, 43, 44, 45]}
const ELITE_POOLS := {1: [101, 104], 2: [111, 113], 3: [121, 124]}
const BOSS_POOLS := {"1": [105, 106, 107], "2": [115, 116, 117], "3": [130, 131, 132]}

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
var second_floor: String
var event_version := ""
var current_draft_kind: String = ""
var white_room: WhiteRoomSystem
var last_ending: Dictionary = {}
var last_favor_events: Array[String] = []
var last_victory_summary: Dictionary = {}

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r
	second_floor = str(data.economy().get("second_floor", "shop"))
	draft = RewardDraft.new(registry, rng)
	shop = ShopSystem.new(registry); shop.tower = self
	battle_engine = BattleEngine.new()
	event_system = EventSystem.new(registry, rng)
	employee_system = EmployeeSystem.new(registry, rng)
	white_room = WhiteRoomSystem.new(registry)

func start_new_run(employee_id: int = 1, run_seed: int = 1, partner_id: String = "laru") -> RunState:
	rng.seed = run_seed
	run = RunState.create(run_seed, employee_id, partner_id)
	var p: Dictionary = data.partner_stats(partner_id)
	run.hp = int(p.get("hp", 300)); run.max_hp = int(p.get("max_hp", run.hp))
	run.atk = int(p.get("atk", 40)); run.def = int(p.get("def", 10))
	run.spd = int(p.get("spd", 10)); run.crit = int(p.get("crit", 5))
	run.critdmg = int(p.get("critdmg", 150)); run.en_max = int(p.get("en_max", 190))
	run.current_floor = 1; run.act = 1; run.phase = "ROUTE_SELECT"
	run.act_bosses = {}
	for k in BOSS_POOLS: run.act_bosses[k] = _pick(BOSS_POOLS[k])
	employee_system.init_run(run, employee_id)
	meta = MetaProfile.new()
	_roll_routes()
	return run

func act_for_floor(f: int) -> int:
	return 1 if f <= 6 else (2 if f <= 13 else 3)

func get_next_fixed_floor_text(f: int) -> String:
	if f <= 4: return "5F 营火休整"
	if f == 5: return "6F 首领战"
	if f <= 11: return "12F 营火休整"
	if f == 12: return "13F 首领战"
	if f <= 18: return "19F 营火休整"
	return "20F 首领战" if f == 19 else ""

func begin_floor() -> void:
	var f := run.current_floor
	run.act = act_for_floor(f)
	if f == 1: current_enemy_id = _pick(NORMAL_POOLS[1]); _enter_prep(); return
	if f in [5, 12, 19]: run.phase = "CAMPFIRE"; return
	if f in [6, 13, 20]: current_enemy_id = run.get_act_boss(run.act); _enter_prep(); return
	_roll_routes(); run.phase = "ROUTE_SELECT"

func _roll_routes() -> void:
	route_options.clear()
	route_options.append({"kind": "battle", "enemy_id": _pick(NORMAL_POOLS.get(run.act, NORMAL_POOLS[1]))})
	route_options.append({"kind": "battle", "enemy_id": _pick(ELITE_POOLS.get(run.act, ELITE_POOLS[1]))})
	if run.current_floor == 2 and second_floor in ["event", "story_v1"]:
		route_options.append({"kind": "event", "version": second_floor})
	elif run.current_floor % 2 == 0:
		route_options.append({"kind": "shop"})
	elif run.employee_step < run.act and not bool(run.employee_done_in_act.get(str(run.act), false)) and run.current_floor == int(data.economy().employee_floors[run.act - 1]):
		route_options.append({"kind": "employee"})
	else:
		route_options.append({"kind": "event"})

func choose_route(idx: int) -> void:
	if idx < 0 or idx >= route_options.size(): return
	var r: Dictionary = route_options[idx]
	match str(r.kind):
		"battle": current_enemy_id = int(r.enemy_id); _enter_prep()
		"shop": run.phase = "SHOP"; shop_session = shop.begin_session(run)
		"event":
			event_version = str(r.get("version", "")) if run.current_floor == 2 else ""
			current_event_id = event_system.draw_event(run, event_version)
			if current_event_id >= 0: run.phase = "EVENT_ACTIVE"
		"employee":
			if run.employee_step >= run.act:
				current_event_id = event_system.draw_event(run); run.phase = "EVENT_ACTIVE"
			else:
				employee_system.enter(run, meta); run.phase = "EMPLOYEE_ACTIVE"; run.employee_done_in_act[str(run.act)] = true

func _enter_prep() -> void:
	pre_battle_hp = run.hp; run.phase = "BATTLE_PREP"; meta.record_enemy_met(current_enemy_id)

func _battle_config(eid: int, seed_value: int) -> Dictionary:
	var rules: Array = []
	for g in run.gambit_rules:
		rules.append({"enabled": g.enabled, "cond1": g.cond1, "arg1": g.arg1, "cond2": g.cond2, "arg2": g.arg2, "skill_id": g.skill_id, "chip_id": g.chip_id})
	var seen := meta.get_enemy_seen_count(eid)
	return {
		"enemy_id": eid, "seed": seed_value, "rules": rules, "potentials": run.potentials,
		"partner_id": run.partner_id, "player_name": data.partner_name(run.partner_id),
		"bond_favor": run.favor, "bond_lv": run.bond_lv, "employee_ult_id": run.employee_ult_id,
		"memory_seen_count": seen, "memory_sealed": not WhiteRoomSystem.is_carrying_memory_gift(run, meta),
		"temp_dmg_bonus_pct": run.temp_dmg_bonus_pct, "temp_dmg_reduce_pct": run.temp_dmg_reduce_pct,
		"start_energy": run.temp_start_energy, "enemy_fully_seen": seen >= _enemy_rule_count(eid),
		"command_points": 2 if run.bond_lv >= 5 else 1,
		"player_hp": run.hp, "player_max_hp": run.max_hp, "player_atk": run.atk, "player_def": run.def,
		"player_spd": run.spd, "player_crit": run.crit, "player_critdmg": run.critdmg, "player_en_max": run.en_max,
		"extra_skills": run.equipped_extra_skills,
	}

# 同一套开战修正，只在局部战斗中计算，不接敌、不推进本局随机数。
func prep_preview(eid: int) -> Dictionary:
	var sim := BattleEngine.new()
	sim.start_battle(_battle_config(eid, 0))
	var info := sim.preview_turn_order()
	info["energy"] = sim.state.player_energy
	info["en_max"] = sim.state.player_en_max
	return info

func start_battle() -> void:
	if run.phase != "BATTLE_PREP": return
	last_victory_summary = {}
	battle_engine.start_battle(_battle_config(current_enemy_id, rng.randi()))
	run.phase = "IN_BATTLE"; battle_result = ""; last_favor_events.clear()

func submit_battle(cmd: int) -> Array[BattleEvent]:
	if run.phase != "IN_BATTLE": return []
	var evs := battle_engine.submit_command(cmd)
	if battle_engine.state.phase == "VICTORY" or battle_engine.state.phase == "DEFEAT":
		_finish_battle()
	return evs

func _finish_battle() -> void:
	var st: BattleState = battle_engine.state
	for k in st.newly_seen_enemy_rules: meta.record_enemy_rule(current_enemy_id, int(k))
	last_battle_stats = st.stats.duplicate(true)
	last_battle_payload = st.battle_end_payload.duplicate(true)
	if st.phase == "DEFEAT":
		if run.is_mirror_battle:
			run.hp = pre_battle_hp; run.is_mirror_battle = false
			run.phase = "ROUTE_SELECT"; battle_result = "MIRROR_SAFE"
			for route in route_options:
				if route.kind == "employee": route.kind = "event"
		else:
			run.phase = "BATTLE_DEFEAT"; run.had_defeat_or_retry = true; battle_result = "DEFEAT"
		return
	battle_result = "VICTORY"; run.is_mirror_battle = false; run.hp = st.player_hp
	var hp0 := run.hp
	var heal_pct := int(last_battle_payload.get("post_battle_heal_pct", 0))
	if heal_pct > 0: run.hp = mini(run.max_hp, run.hp + run.max_hp * heal_pct / 100)
	meta.unlock_all_enemy_rules(current_enemy_id, _enemy_rule_count(current_enemy_id))
	var e := _enemy(current_enemy_id)
	var rank := int(e.get("rank", 1))
	var cr := _coin_range(run.act, rank)
	var base_coins := rng.randi_range(int(cr[0]), int(cr[1]))
	var bonus_coins := int(last_battle_payload.get("bonus_coins", 0))
	run.coins += base_coins + bonus_coins
	var favor_gained := 0
	if run.current_floor in [6, 13]: favor_gained = 10; add_favor(10)
	run.temp_dmg_bonus_pct = 0; run.temp_dmg_reduce_pct = 0; run.temp_start_energy = 0
	run.energy_source = ""
	pending_rewards.clear()
	if run.current_floor == 1: pending_rewards.append("core")
	elif run.current_floor != 20:
		pending_rewards.append("general")
		if rank >= 2: pending_rewards.append("chip")
	last_victory_summary = {
		"enemy_name": str(e.get("name", "")), "turns": int(st.stats.get("turns", 0)),
		"coins_gained": base_coins + bonus_coins, "base_coins": base_coins, "bonus_coins": bonus_coins,
		"favor_gained": favor_gained, "heal_amount": run.hp - hp0, "hp": run.hp, "max_hp": run.max_hp,
		"coins": run.coins, "pending_rewards": pending_rewards.duplicate(), "is_run_victory": run.current_floor == 20,
	}
	if run.current_floor == 20:
		last_ending = white_room.resolve_ending(run, meta); run.phase = "RUN_VICTORY"; return
	run.phase = "LOOT_DRAFT"

func retry_battle() -> void:
	if run.phase == "BATTLE_DEFEAT":
		run.hp = pre_battle_hp; run.had_defeat_or_retry = true; run.phase = "BATTLE_PREP"

func abandon_run() -> void: run.phase = "RUN_FAILED"

func add_favor(amount: int) -> Array[String]:
	var events: Array[String] = []
	run.favor += amount
	var old := run.bond_lv; run.recalc_bond()
	for lv in range(old + 1, run.bond_lv + 1):
		events.append("BOND_LV%d" % lv)
		if lv == 1 and not run.unlocked_extra_skills.has(16): run.unlocked_extra_skills.append(16)
		if lv == 3 and not run.unlocked_extra_skills.has(17): run.unlocked_extra_skills.append(17)
		if lv == 5: run.chips["2"] = int(run.chips.get("2", 0)) + 1
	last_favor_events = events
	return events

func favor_preview(gain: int) -> Dictionary:
	var points := run.favor + gain
	var level := RunState.bond_at(points)
	var levels: Array = data.milestones().bond.levels
	return {"favor": points, "level": level, "remaining": int(levels[level].favor_required) - points if level < levels.size() else 0}

func _camp_heal() -> int:
	return mini(run.max_hp - run.hp, run.max_hp * int(data.economy().campfire.heal_pct_max_hp) / 100)

func camp_preview() -> Dictionary:
	var cfg: Dictionary = data.economy().campfire
	var eid := run.get_act_boss(run.act)
	var seen: Array = meta.enemy_seen_rules.get(str(eid), [])
	var known: Array[int] = []
	for idx in _enemy_rule_count(eid):
		if idx in seen: known.append(idx)
	var slots := 0
	for g in run.gambit_rules:
		if g.enabled and g.chip_id == 0: slots += 1
	return {"boss": eid, "known": known, "order": prep_preview(eid), "free_slots": slots,
		"heal": _camp_heal(),
		"talk": favor_preview(int(cfg.favor)), "bonus": int(cfg.next_battle_damage_bonus_pct),
		"groups": draft.available(run, "core"), "chips": draft.available(run, "chip")}

func employee_opportunity() -> Dictionary:
	var future: Array = data.economy().employee_floors.filter(func(f) -> bool: return int(f) > run.current_floor)
	var total := int(data.economy().employee_floors.size())
	return {"chapter": run.employee_step + 1, "total": total, "next": int(future[0]) if future else 0,
		"can_finish": run.employee_step + 1 + future.size() >= total}

func campfire(option: int, kind: String = "core") -> Dictionary:
	if run.phase != "CAMPFIRE": return {"ok": false, "error": "not_campfire"}
	match option:
		1:
			var heal := _camp_heal()
			if heal <= 0: return {"ok": false, "error": "full_hp"}
			run.hp += heal
			return {"ok": true, "kind": "heal"}
		2:
			if kind not in ["core", "chip"]: return {"ok": false, "error": "bad_draft"}
			return {"ok": true, "kind": "draft", "options": draft.draft_chips(run) if kind == "chip" else draft.draft_core_potentials(run)}
		3:
			var cfg: Dictionary = data.economy().campfire
			var ev := add_favor(int(cfg.favor))
			run.temp_dmg_bonus_pct += int(cfg.next_battle_damage_bonus_pct)
			return {"ok": true, "kind": "talk", "events": ev}
	return {"ok": false, "error": "bad_option"}

func advance_floor() -> void:
	run.current_floor += 1
	if run.current_floor > 20: run.phase = "RUN_VICTORY"; return
	begin_floor()

func choose_event_option(opt: int, key: String = "") -> Dictionary:
	if run.phase != "EVENT_ACTIVE": return {"ok": false, "error": "not_event"}
	var res := event_system.apply(run, current_event_id, opt, self, key)
	if not bool(res.get("ok", false)): return res
	pending_rewards.clear()
	var dk := str(res.get("draft", ""))
	if dk != "": current_draft_kind = dk; run.phase = "LOOT_DRAFT"
	else: advance_floor()
	return res

func choose_employee_option(opt: int) -> Dictionary:
	if run.phase != "EMPLOYEE_ACTIVE": return {"ok": false, "error": "not_employee"}
	var res := employee_system.apply(run, opt, self)
	if not bool(res.get("ok", false)): return res
	pending_rewards.clear()
	if bool(res.get("mirror", false)):
		run.is_mirror_battle = true
		var pool: Array = NORMAL_POOLS.get(run.act, NORMAL_POOLS[1])
		var picked := int(pool[0])
		if meta != null:
			for eid in pool:
				if meta.enemy_met_ids.has(int(eid)):
					picked = int(eid); break
		current_enemy_id = picked; _enter_prep(); return res
	var dk := str(res.get("draft", ""))
	if dk != "": current_draft_kind = dk; run.phase = "LOOT_DRAFT"; return res
	advance_floor(); return res

func export_context() -> Dictionary:
	var ctx := {
		"current_enemy_id": current_enemy_id, "pre_battle_hp": pre_battle_hp,
		"route_options": route_options.duplicate(true), "pending_rewards": pending_rewards.duplicate(),
		"current_draft_kind": current_draft_kind, "current_event_id": current_event_id, "event_version": event_version,
	}
	if shop_session != null: ctx["shop_stock"] = shop_session.to_dict()
	return ctx

func import_context(ctx: Dictionary) -> void:
	current_enemy_id = int(ctx.get("current_enemy_id", 0))
	pre_battle_hp = int(ctx.get("pre_battle_hp", 0))
	route_options = []
	var routes: Variant = ctx.get("route_options", [])
	if routes is Array:
		for r in routes:
			if not (r is Dictionary): continue
			var d: Dictionary = (r as Dictionary).duplicate(true)
			if d.has("enemy_id"): d["enemy_id"] = int(d["enemy_id"])
			route_options.append(d)
	pending_rewards.clear()
	var rewards: Variant = ctx.get("pending_rewards", [])
	if rewards is Array:
		for r in rewards: pending_rewards.append(str(r))
	current_draft_kind = str(ctx.get("current_draft_kind", ""))
	current_event_id = int(ctx.get("current_event_id", -1))
	event_version = str(ctx.get("event_version", ""))
	shop_session = null
	if run != null and run.phase == "SHOP":
		shop_session = shop.begin_session(run)
		var stock: Variant = ctx.get("shop_stock", {})
		if stock is Dictionary: shop_session.apply_dict(stock)

func enter_white_room() -> Dictionary: return white_room.enter_white_room(run, meta)
func prepare_departure() -> void: white_room.prepare_departure(run, meta)
func get_bestiary_list() -> Array: return white_room.get_bestiary_list(meta)
func _enemy_rule_count(eid: int) -> int: return (_enemy(eid).get("rules", []) as Array).size()
func _enemy(eid: int) -> Dictionary: return data.enemy_by_id(eid)

func _coin_range(act: int, rank: int) -> Array:
	var kind := "normal" if rank == 1 else ("elite" if rank == 2 else "boss")
	return data.economy().act_coin_drops.acts["act%d" % act][kind] as Array

func _pick(pool: Array) -> int: return int(pool[rng.randi_range(0, pool.size() - 1)])
