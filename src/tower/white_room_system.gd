class_name WhiteRoomSystem
extends RefCounted

const _ENDINGS := {
	"star_track": ["未曾坠落的星轨", "ending_03_special"],
	"place_to_return": ["一起回去的地方", "ending_02_true"],
	"wind_at_summit": ["塔顶的风", "ending_01_normal"],
}
var data: EraDataRegistry

func _init(registry: EraDataRegistry) -> void: data = registry

static func is_carrying_memory_gift(run: RunState, meta: MetaProfile) -> bool:
	return run != null and meta != null and meta.rift_visited and not run.mem_sealed

static func can_trigger_truth_deja_vu(run: RunState, meta: MetaProfile, partner_id: String) -> bool:
	return is_carrying_memory_gift(run, meta) and meta.attempt_count >= 1 and not meta.has_partner_truth_seen(partner_id)

func get_bestiary_list(meta: MetaProfile) -> Array:
	var out: Array = []
	for e in data.enemies(): out.append(_entry_from_dict(e as Dictionary, meta))
	return out

func get_enemy_entry(eid: int, meta: MetaProfile) -> Dictionary:
	var e := data.enemy_by_id(eid)
	return {} if e.is_empty() else _entry_from_dict(e, meta)

func _entry_from_dict(e: Dictionary, meta: MetaProfile) -> Dictionary:
	var eid := int(e.get("id", 0))
	var raw_rules: Array = e.get("rules", [])
	var seen := meta.get_enemy_seen_count(eid)
	var total := raw_rules.size()
	var met := meta.enemy_met_ids.has(eid)
	var state := "UNMET" if not met else ("COMPLETE" if seen >= total else "MET")
	var seen_slots: Array = meta.enemy_seen_rules.get(str(eid), [])
	var rules: Array = []
	for idx in range(total):
		var r: Dictionary = raw_rules[idx]
		var revealed := met and seen_slots.has(idx)
		var aid := int(r.get("action_id", -1))
		rules.append({
			"slot": idx, "revealed": revealed,
			"text": GambitFormatter.enemy_rule_text(data, eid, r) if revealed else "？？？ → ？？？",
			"desc": GambitFormatter.enemy_action_summary(data, aid) if revealed else "",
			"cond_type": int(r.get("cond_type", 0)), "cond_arg": int(r.get("cond_arg", 0)),
			"cd": int(r.get("cd", 0)), "action_id": aid,
		})
	return {
		"enemy_id": eid, "name": e.get("name", ""), "hp": e.get("hp", 0), "atk": e.get("atk", 0),
		"def": e.get("def", 0), "spd": e.get("spd", 0), "tier": e.get("tier", 1), "act": _act(eid),
		"default_action_id": e.get("default_action_id", 0), "state": state, "image": e.get("image", ""),
		"weaknesses": e.get("weaknesses", []), "greyed_out": not met, "completed": state == "COMPLETE",
		"seen_count": seen, "total_rules": total, "rules": rules,
	}

func _act(eid: int) -> int:
	if eid in [21, 22, 23, 24, 25, 111, 113, 115, 116, 117]: return 2
	if eid in [41, 42, 43, 44, 45, 121, 124, 130, 131, 132]: return 3
	return 1

func enter_white_room(run: RunState, meta: MetaProfile) -> Dictionary:
	meta.attempt_count += 1; meta.rift_visited = true
	meta.last_partner_id = run.partner_id
	meta.record_partner_bond(run.partner_id, run.bond_lv)
	return {"attempt": meta.attempt_count, "rift_visited": true, "recap": _recap(run), "new_rules": 0}

func prepare_departure(run: RunState, meta: MetaProfile) -> void:
	run.coins = 0 if run.mem_sealed else meta.get_fully_seen_enemy_count(data.enemies()) * 40

func toggle_memory_seal(run: RunState) -> bool:
	run.mem_sealed = not run.mem_sealed; return run.mem_sealed

func check_deja_vu(meta: MetaProfile) -> Dictionary:
	if meta.truth_event_seen: return {"triggered": false, "truth": false}
	var seen := 0
	for v in meta.enemy_seen_rules.values():
		if (v as Array).size() > 0: seen += 1
	return {"triggered": seen >= 8, "truth": seen >= 24}

func mark_truth(meta: MetaProfile, partner_id: String = "laru") -> void:
	meta.mark_partner_truth_seen(partner_id)

func resolve_ending(run: RunState, meta: MetaProfile) -> Dictionary:
	var ending := "wind_at_summit"
	if not is_carrying_memory_gift(run, meta) and run.favor >= 100 and not run.had_defeat_or_retry:
		ending = "star_track"
	elif run.favor >= 100:
		ending = "place_to_return"
	meta.record_partner_ending(run.partner_id, ending)
	var info: Array = _ENDINGS[ending]
	return {"ending_id": ending, "title": info[0], "story_timeline": info[1]}

func _recap(run: RunState) -> String:
	match run.current_floor:
		6: return "维嘉尔：首幕的「%s」已被记录，下一轮不会再被同样的阵型拖住。" % _boss_name(run, 1)
		13: return "珀尔娜：「%s」的行动有迹可循，下一次我会替你照亮它的破绽。" % _boss_name(run, 2)
		20: return "维嘉尔：「%s」的全部行动都已写入镜面，你可以重新选择路线了。" % _boss_name(run, 3)
	return "珀尔娜：这次没走到塔顶，但赌局还没结束。"

func _boss_name(run: RunState, act: int) -> String:
	return str(data.enemy_by_id(run.get_act_boss(act)).get("name", "首领"))
