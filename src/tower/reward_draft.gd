class_name RewardDraft
extends RefCounted

var data: EraDataRegistry
var rng: RandomNumberGenerator
var costs := {"refresh":120}

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r

func draft_core_potentials(run: RunState) -> Array[int]:
	var owned_groups: Array[int] = []
	for p in data.potentials():
		if int(p.id) <= 11 and int(run.potentials.get(str(p.id), run.potentials.get(p.id,0))) > 0:
			owned_groups.append(int(p.mutex_group))
	var by_group: Dictionary = {}
	for p in data.potentials():
		if int(p.id) > 11: continue
		var g:=int(p.mutex_group)
		if owned_groups.has(g): continue
		if not by_group.has(g): by_group[g]=[]
		(by_group[g] as Array).append(int(p.id))
	var groups:Array=by_group.keys()
	var out:Array[int]=[]
	while out.size()<3 and not groups.is_empty():
		var gi:=rng.randi_range(0,groups.size()-1)
		var g=groups[gi]; groups.remove_at(gi)
		var pool:Array=by_group[g]; out.append(int(pool[rng.randi_range(0,pool.size()-1)]))
	return out
func draft_general_potentials(run: RunState) -> Array[int]:
	var pool: Array[int] = []
	for p in data.potentials():
		var id := int(p.id)
		if id >= 12 and id <= 23 and int(run.potentials.get(str(id), run.potentials.get(id,0))) < 3: pool.append(id)
	return _pick(pool, 3)

func draft_chips(run: RunState) -> Array[int]:
	var pool: Array[int] = []
	for c in data.load_table("chips"):
		var id := int(c.id)
		if bool(c.get("is_bond_exclusive", false)): continue
		if int(run.chips.get(str(id), run.chips.get(id,0))) < int(c.get("max_own",3)): pool.append(id)
	return _pick(pool, 3)

func draft_extra_skills(run: RunState) -> Array[int]:
	var allowed: Array[int] = [13,14,15,18,19,20]
	var pool: Array[int] = []
	for id in allowed:
		if not run.unlocked_extra_skills.has(id): pool.append(id)
	return _pick(pool, 3)

func refresh_draft(run: RunState, _old: Array[int], kind: String) -> Dictionary:
	if run.coins < 120: return {"ok":false,"error":"not_enough_coins","items":[]}
	var pool: Array[int] = []
	match kind:
		"core": pool = draft_core_potentials(run)
		"general": pool = draft_general_potentials(run)
		"chip": pool = draft_chips(run)
		"extra": pool = draft_extra_skills(run)
	if pool.is_empty(): return {"ok":false,"error":"empty_pool","items":[]}
	run.coins -= 120
	return {"ok":true,"error":"","items":pool}

func take_core(run: RunState, id: int) -> void:
	run.potentials[str(id)] = 1

func take_general(run: RunState, id: int) -> void:
	var cur := int(run.potentials.get(str(id), run.potentials.get(id,0)))
	if cur < 3: run.potentials[str(id)] = cur + 1

func take_chip(run: RunState, id: int) -> bool:
	if int(id) == 2: return false
	var cur := int(run.chips.get(str(id), run.chips.get(id,0)))
	if cur >= 3: return false
	run.chips[str(id)] = cur + 1; return true

func take_extra(run: RunState, id: int) -> bool:
	if run.unlocked_extra_skills.has(id): return false
	run.unlocked_extra_skills.append(id)
	for i in range(4):
		if int(run.equipped_extra_skills[i]) == 0: run.equipped_extra_skills[i] = id; break
	return true

func _pick(pool: Array[int], n: int) -> Array[int]:
	var out: Array[int] = []
	var copy: Array[int] = pool.duplicate()
	while out.size() < n and not copy.is_empty():
		var i := rng.randi_range(0, copy.size()-1)
		out.append(copy[i]); copy.remove_at(i)
	return out
