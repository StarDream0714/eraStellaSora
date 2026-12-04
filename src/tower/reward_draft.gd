class_name RewardDraft
extends RefCounted

var data: EraDataRegistry
var rng: RandomNumberGenerator
var costs := {"refresh":120}

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r

func draft_core_potentials(run: RunState) -> Array[int]:
	var by_group: Dictionary = _unowned_core_groups(run)
	var groups: Array[int] = _unowned_group_ids(by_group, -1)
	if groups.is_empty(): return []
	var g: int = groups[rng.randi_range(0, groups.size()-1)]
	return _core_group_items(by_group, g)

func _unowned_core_groups(run: RunState) -> Dictionary:
	var owned_groups: Dictionary = {}
	for p in data.potentials_for_partner(run.partner_id):
		var pid := int(p.id)
		if pid < 0 or pid > 11: continue
		if int(run.potentials.get(str(pid), run.potentials.get(pid, 0))) > 0:
			owned_groups[int(p.mutex_group)] = true
	var by_group: Dictionary = {}
	for p in data.potentials_for_partner(run.partner_id):
		var pid := int(p.id)
		if pid < 0 or pid > 11: continue
		var g := int(p.mutex_group)
		if owned_groups.has(g): continue
		if not by_group.has(g): by_group[g] = []
		(by_group[g] as Array).append(pid)
	return by_group

func _unowned_group_ids(by_group: Dictionary, skip_group: int) -> Array[int]:
	var groups: Array[int] = []
	for k in by_group.keys():
		var g := int(k)
		if g == skip_group: continue
		groups.append(g)
	groups.sort()
	return groups

func _core_group_items(by_group: Dictionary, group: int) -> Array[int]:
	var out: Array[int] = []
	for v in (by_group[group] as Array): out.append(int(v))
	out.sort()
	return out

func _core_group_of(id: int, partner_id: String = "laru") -> int:
	for p in data.potentials_for_partner(partner_id):
		if int(p.id) == id: return int(p.mutex_group)
	return -1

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
	var pool: Array[int] = []
	for s in data.skills():
		var id := int(s.get("id", -1))
		if id >= 13 and id != 16 and id != 17 and not run.unlocked_extra_skills.has(id):
			pool.append(id)
	return _pick(pool, 3)

func refresh_draft(run: RunState, old: Array[int], kind: String) -> Dictionary:
	if run.coins < 120: return {"ok":false,"error":"not_enough_coins","items":[]}
	var pool: Array[int] = []
	if kind == "core":
		var skip_group: int = -1
		if not old.is_empty(): skip_group = _core_group_of(int(old[0]), run.partner_id)
		var by_group: Dictionary = _unowned_core_groups(run)
		var groups: Array[int] = _unowned_group_ids(by_group, skip_group)
		if groups.is_empty(): return {"ok":false,"error":"no_alternative_group","items":[]}
		var g: int = groups[rng.randi_range(0, groups.size()-1)]
		pool = _core_group_items(by_group, g)
		run.coins -= 120
		return {"ok":true,"error":"","items":pool}
	if kind in ["general", "chip", "extra"]:
		for _attempt in range(5):
			match kind:
				"general": pool = draft_general_potentials(run)
				"chip": pool = draft_chips(run)
				"extra": pool = draft_extra_skills(run)
			if pool.is_empty(): break
			if not _same_items(pool, old): break
		if pool.is_empty(): return {"ok":false,"error":"empty_pool","items":[]}
		run.coins -= 120
		return {"ok":true,"error":"","items":pool}
	return {"ok":false,"error":"unknown_kind","items":[]}

func _same_items(a: Array[int], b: Array[int]) -> bool:
	if a.size() != b.size(): return false
	var sa: Array = a.duplicate()
	var sb: Array = b.duplicate()
	sa.sort(); sb.sort()
	return sa == sb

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
