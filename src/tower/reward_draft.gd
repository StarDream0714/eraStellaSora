class_name RewardDraft
extends RefCounted

var data: EraDataRegistry
var rng: RandomNumberGenerator
var costs := {"refresh": 120}

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r

func _pot_lv(run: RunState, id: int) -> int:
	return int(run.potentials.get(str(id), run.potentials.get(id, 0)))

func draft_core_potentials(run: RunState) -> Array[int]:
	var by_group := _unowned_core_groups(run)
	var groups := _unowned_group_ids(by_group, -1)
	if groups.is_empty(): return []
	return _core_group_items(by_group, groups[rng.randi_range(0, groups.size() - 1)])

func _unowned_core_groups(run: RunState) -> Dictionary:
	var owned: Dictionary = {}
	var pots := data.potentials_for_partner(run.partner_id)
	for p in pots:
		var pid := int(p.id)
		if pid >= 0 and pid <= 11 and _pot_lv(run, pid) > 0: owned[int(p.mutex_group)] = true
	var by_group: Dictionary = {}
	for p in pots:
		var pid := int(p.id)
		var g := int(p.mutex_group)
		if pid < 0 or pid > 11 or owned.has(g): continue
		if not by_group.has(g): by_group[g] = []
		(by_group[g] as Array).append(pid)
	return by_group

func _unowned_group_ids(by_group: Dictionary, skip_group: int) -> Array[int]:
	var groups: Array[int] = []
	for k in by_group:
		var g := int(k)
		if g != skip_group: groups.append(g)
	groups.sort()
	return groups

func _core_group_items(by_group: Dictionary, group: int) -> Array[int]:
	var out: Array[int] = []
	for v in (by_group[group] as Array): out.append(int(v))
	out.sort()
	return out

func _general_pool(run: RunState) -> Array[int]:
	var pool: Array[int] = []
	for p in data.potentials():
		var id := int(p.id)
		if id >= 12 and id <= 23 and _pot_lv(run, id) < 3: pool.append(id)
	return pool

func _chip_pool(run: RunState) -> Array[int]:
	var pool: Array[int] = []
	for c in data.chips():
		var id := int(c.id)
		if not bool(c.get("is_bond_exclusive", false)) and int(run.chips.get(str(id), run.chips.get(id, 0))) < int(c.get("max_own", 3)):
			pool.append(id)
	return pool

func _extra_pool(run: RunState) -> Array[int]:
	var pool: Array[int] = []
	for s in data.skills():
		var id := int(s.get("id", -1))
		if id >= 13 and id != 16 and id != 17 and not run.unlocked_extra_skills.has(id): pool.append(id)
	return pool

func draft_general_potentials(run: RunState) -> Array[int]: return _pick(_general_pool(run), 3)
func draft_chips(run: RunState) -> Array[int]: return _pick(_chip_pool(run), 3)
func draft_extra_skills(run: RunState) -> Array[int]: return _pick(_extra_pool(run), 3)

func available(run: RunState, kind: String) -> int:
	match kind:
		"core": return _unowned_core_groups(run).size()
		"chip": return _chip_pool(run).size()
		"general": return _general_pool(run).size()
		"extra": return _extra_pool(run).size()
	return 0

func refresh_draft(run: RunState, old: Array[int], kind: String) -> Dictionary:
	if run.coins < 120: return {"ok": false, "error": "not_enough_coins", "items": []}
	var pool: Array[int] = []
	if kind == "core":
		var skip_group: int = int(data.potential_for_partner(run.partner_id, int(old[0])).get("mutex_group", -1)) if not old.is_empty() else -1
		var by_group := _unowned_core_groups(run)
		var groups := _unowned_group_ids(by_group, skip_group)
		if groups.is_empty(): return {"ok": false, "error": "no_alternative_group", "items": []}
		pool = _core_group_items(by_group, groups[rng.randi_range(0, groups.size() - 1)])
		run.coins -= 120
		return {"ok": true, "error": "", "items": pool}
	if kind in ["general", "chip", "extra"]:
		for _i in range(5):
			pool = draft_general_potentials(run) if kind == "general" else (draft_chips(run) if kind == "chip" else draft_extra_skills(run))
			if pool.is_empty() or not _same_items(pool, old): break
		if pool.is_empty(): return {"ok": false, "error": "empty_pool", "items": []}
		run.coins -= 120
		return {"ok": true, "error": "", "items": pool}
	return {"ok": false, "error": "unknown_kind", "items": []}

func _same_items(a: Array[int], b: Array[int]) -> bool:
	if a.size() != b.size(): return false
	var sa := a.duplicate(); var sb := b.duplicate()
	sa.sort(); sb.sort()
	return sa == sb

func take_core(run: RunState, id: int) -> void: run.potentials[str(id)] = 1

func take_general(run: RunState, id: int) -> void:
	var cur := _pot_lv(run, id)
	if cur < 3: run.potentials[str(id)] = cur + 1

func take_chip(run: RunState, id: int) -> bool:
	if id == 2: return false
	var cur := int(run.chips.get(str(id), run.chips.get(id, 0)))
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
	var copy := pool.duplicate()
	while out.size() < n and not copy.is_empty():
		var i := rng.randi_range(0, copy.size() - 1)
		out.append(copy[i]); copy.remove_at(i)
	return out
