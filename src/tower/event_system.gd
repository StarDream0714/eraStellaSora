class_name EventSystem
extends RefCounted

const COST_MAP := {0: {1: 100}, 2: {2: 250}, 3: {1: 200}, 5: {1: 150}, 8: {1: 260, 2: 200}, 11: {1: 120}}

var data: EraDataRegistry
var rng: RandomNumberGenerator

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r

static func option_cost(eid: int, opt: int) -> int:
	return int((COST_MAP.get(eid, {}) as Dictionary).get(opt, 0))

func draw_event(run: RunState, version: String = "") -> int:
	var pool: Array[int] = []
	for row in data.events():
		var id := int(row.get("id", -1))
		if id < 0 or id in pool or row.get("options", []).is_empty(): continue
		if version == "story_v1" and not row.has(version): continue
		pool.append(id)
	if pool.is_empty(): return -1
	var cand := pool.filter(func(id: int) -> bool: return id not in run.evt_seen_ids)
	if cand.is_empty():
		run.evt_seen_ids.clear()
		cand = pool.duplicate()
		if cand.size() > 1: cand.erase(run.last_event_id)
	var eid: int = cand[rng.randi_range(0, cand.size() - 1)]
	run.evt_seen_ids.append(eid); run.last_event_id = eid; run.current_event_id = eid
	return eid

func scene(eid: int, version: String) -> Dictionary:
	var e := data.event_by_id(eid)
	return e.get(version, {}) if version == "story_v1" else e

func camp_echo(run: RunState) -> String:
	if run.current_floor != 5 or run.bench_choice == "": return ""
	for opt in scene(9, "story_v1").get("options", []):
		if opt.key == run.bench_choice: return str(opt.echo)
	return ""

# 预览和领取共用实际回复、损失与抽取资格。预览不会抽奖。
func offer(tower: TowerEngine, opt: Dictionary) -> Dictionary:
	var r := tower.run
	var heal := mini(r.max_hp - r.hp, r.max_hp * int(opt.get("heal_pct", 0)) / 100)
	var loss := mini(maxi(0, r.hp - 1), r.hp * int(opt.get("loss_pct", 0)) / 100)
	var cost := int(opt.get("cost", 0))
	var reason := ""
	if r.coins < cost: reason = "辉光币不足"
	elif (opt.has("draft") or opt.has("chip_pct")) and tower.draft.available(r, "general") == 0: reason = "通用潜能已满"
	elif opt.has("chip_pct") and tower.draft.available(r, "chip") == 0: reason = "常规秘纹已满"
	var info: PackedStringArray = []
	if opt.has("favor"): info.append("好感 +%d" % opt.favor)
	if opt.has("heal_pct"): info.append("回复 %d HP" % heal if heal else "生命已满")
	if opt.has("energy"): info.append("下战初始能量 +%d" % opt.energy)
	if opt.has("loss_pct"): info.append("损失 %d HP（至少留 1 HP）" % loss)
	if opt.has("coins"): info.append("辉光币 +%d" % opt.coins)
	if opt.has("spd"): info.append("速度 +%d" % opt.spd)
	if opt.has("draft"): info.append("通用潜能三选一")
	if opt.has("chip_pct"):
		info.append("花 %d 币 · %d％ 常规秘纹 / %d％ 通用潜能，抽中后选一" % [cost, opt.chip_pct, 100 - int(opt.chip_pct)])
	if reason != "": info.append(reason)
	return {"cost": cost, "hp": r.hp + heal - loss, "reason": reason, "text": "　".join(info)}

func _story_choice(tower: TowerEngine, eid: int, opt: Dictionary) -> Dictionary:
	var r := tower.run
	var effect := offer(tower, opt)
	if effect.reason != "": return {"ok": false, "error": "INSUFFICIENT_COINS" if r.coins < effect.cost else "empty_pool"}
	var kind := str(opt.get("draft", ""))
	if opt.has("chip_pct"): kind = "chip" if rng.randi_range(1, 100) <= int(opt.chip_pct) else "general"
	r.hp = effect.hp
	r.coins += int(opt.get("coins", 0)) - int(effect.cost)
	r.spd += int(opt.get("spd", 0))
	if opt.has("favor"): tower.add_favor(int(opt.favor))
	if opt.has("energy"):
		r.temp_start_energy += int(opt.energy)
		r.energy_source = str(data.event_by_id(eid).name)
	if opt.has("echo"): r.bench_choice = str(opt.key)
	return {"ok": true, "draft": kind, "favor_events": tower.last_favor_events.duplicate()}

func apply(run: RunState, eid: int, opt: int, tower: TowerEngine, key: String = "") -> Dictionary:
	var choices: Array = scene(eid, tower.event_version).get("options", [])
	if opt < 1 or opt > choices.size(): return {"ok": false, "error": "bad_option"}
	tower.last_favor_events.clear()
	if tower.event_version == "story_v1":
		var choice: Dictionary = choices[opt - 1]
		if key != "" and key != choice.key: return {"ok": false, "error": "stale_choice"}
		return _story_choice(tower, eid, choice)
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
