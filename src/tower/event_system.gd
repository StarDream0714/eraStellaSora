class_name EventSystem
extends RefCounted

const COST_MAP := {0: {1: 100}, 2: {2: 250}, 3: {1: 200}, 5: {1: 150}, 8: {1: 260, 2: 200}, 11: {1: 120}}

var data: EraDataRegistry
var rng: RandomNumberGenerator

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r

static func option_cost(eid: int, opt: int) -> int:
	return int((COST_MAP.get(eid, {}) as Dictionary).get(opt, 0))

func draw_event(run: RunState) -> int:
	var cand: Array[int] = []
	for i in range(12):
		if not run.evt_seen_ids.has(i): cand.append(i)
	if cand.is_empty():
		run.evt_seen_ids.clear()
		for i in range(12):
			if i != run.last_event_id: cand.append(i)
	var eid: int = cand[rng.randi_range(0, cand.size() - 1)]
	run.evt_seen_ids.append(eid); run.last_event_id = eid; run.current_event_id = eid
	return eid

func apply(run: RunState, eid: int, opt: int, tower: TowerEngine) -> Dictionary:
	tower.last_favor_events.clear()
	var cost := option_cost(eid, opt)
	if cost > 0 and run.coins < cost: return {"ok": false, "error": "INSUFFICIENT_COINS"}
	if cost > 0: run.coins -= cost
	var draft_kind := ""
	match eid:
		0:
			if opt == 1: _heal(run, 20); tower.add_favor(15)
			elif opt == 2: _heal(run, 14); tower.add_favor(6)
			else: run.coins += 260
		1:
			if opt == 1: tower.add_favor(14); run.temp_start_energy += 40
			elif opt == 2: tower.add_favor(6); draft_kind = "general"
			else: run.coins += 300
		2:
			if opt == 1: _hp_cost(run, 20); draft_kind = "chip"
			elif opt == 2: draft_kind = "core"
			else: _heal(run, 8)
		3:
			if opt == 1: draft_kind = "extra"
			elif opt == 2: run.coins += 380
			else: tower.add_favor(12); run.coins += 150
		4:
			if opt == 1: run.atk += 5; _hp_cost(run, 15)
			elif opt == 2: run.max_hp += 30; run.hp = mini(run.max_hp, run.hp + 30); run.def += 4
			else: run.coins += 280
		5:
			if opt == 1: draft_kind = "chip" if rng.randi_range(0, 1) == 0 else "general"
			elif opt == 2: run.coins += 340; _hp_cost(run, 10)
			else: run.temp_start_energy += 60; _heal(run, 12)
		6:
			if opt == 1: draft_kind = "general"; run.temp_start_energy += 20
			elif opt == 2: tower.add_favor(16)
			else: run.coins += 260; run.spd += 2
		7:
			if opt == 1: _heal(run, 30); tower.add_favor(10)
			elif opt == 2: run.max_hp += 45; run.hp = mini(run.max_hp, run.hp + 45)
			else: run.coins += 220; run.crit += 6
		8:
			if opt == 1: draft_kind = "chip"
			elif opt == 2: run.crit += 8; run.critdmg += 25
			else: run.coins += 210; tower.add_favor(6)
		9:
			if opt == 1: tower.add_favor(18); _heal(run, 18)
			elif opt == 2: draft_kind = "general"; tower.add_favor(8)
			else: run.coins += 260; tower.add_favor(5)
		10:
			if opt == 1: run.atk += 4; run.critdmg += 25
			elif opt == 2: run.def += 4; _heal(run, 18)
			else: run.coins += 320
		11:
			if opt == 1: draft_kind = "chip"; tower.add_favor(8)
			elif opt == 2: run.temp_start_energy += 80; run.atk += 3
			else: _heal(run, 22); run.coins += 190
	return {"ok": true, "error": "", "draft": draft_kind, "favor_events": tower.last_favor_events.duplicate()}

func options_for(eid: int) -> Array:
	return data.event_by_id(eid).get("options", []) as Array

func _heal(run: RunState, pct: int) -> void: run.hp = mini(run.max_hp, run.hp + run.max_hp * pct / 100)
func _hp_cost(run: RunState, pct: int) -> void: run.hp = maxi(1, run.hp - run.hp * pct / 100)
