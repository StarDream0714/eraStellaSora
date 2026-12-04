class_name WhiteRoomSystem
extends RefCounted

var data: EraDataRegistry

func _init(registry: EraDataRegistry) -> void: data=registry

## 【记忆馈赠】判定唯一真相来源：进入白色房间后（rift_visited）且未封存（not mem_sealed）即为携带。
static func is_carrying_memory_gift(run: RunState, meta: MetaProfile) -> bool:
	if run == null or meta == null:
		return false
	return meta.rift_visited and not run.mem_sealed

## 【既视感的彼端】判定唯一真相来源：第 2 次及以上尝试（attempt_count>=1）＋携带记忆馈赠＋该搭档未收录过真相。
static func can_trigger_truth_deja_vu(run: RunState, meta: MetaProfile, partner_id: String) -> bool:
	if run == null or meta == null:
		return false
	if meta.attempt_count < 1:
		return false
	if not is_carrying_memory_gift(run, meta):
		return false
	return not meta.has_partner_truth_seen(partner_id)

func get_bestiary_list(meta: MetaProfile) -> Array:
	var out: Array = []
	for e in data.enemies(): out.append(get_enemy_entry(int(e.id), meta))
	return out

func get_enemy_entry(eid: int, meta: MetaProfile) -> Dictionary:
	var e: Dictionary = {}
	for x in data.enemies():
		if int(x.id)==eid: e=x; break
	if e.is_empty(): return {}
	var seen := meta.get_enemy_seen_count(eid)
	var total := (e.get("rules", []) as Array).size()
	var met := meta.enemy_met_ids.has(eid)
	var state := "UNMET" if not met else ("COMPLETE" if seen>=total else "MET")
	var rules: Array = []
	var idx := 0
	var seen_slots: Array = meta.enemy_seen_rules.get(str(eid), [])
	for r in e.get("rules", []):
		var revealed: bool = met and seen_slots.has(idx)
		var aid := int(r.get("action_id", -1))
		var rule_txt := "？？？ → ？？？"
		var action_desc := ""
		if revealed:
			rule_txt = GambitFormatter.enemy_rule_text(data, eid, r)
			action_desc = GambitFormatter.enemy_action_summary(data, aid)
		rules.append({"slot":idx,"revealed":revealed,"text":rule_txt,"desc":action_desc,"cond_type":int(r.get("cond_type",0)),"cond_arg":int(r.get("cond_arg",0)),"cd":int(r.get("cd",0)),"action_id":aid})
		idx += 1
	return {"enemy_id":eid,"name":e.get("name",""),"hp":e.get("hp",0),"atk":e.get("atk",0),"def":e.get("def",0),"spd":e.get("spd",0),
		"tier":e.get("tier",1),"act":_act(eid),"default_action_id":e.get("default_action_id",0),"state":state,
		"image":e.get("image",""),"weaknesses":e.get("weaknesses",[]),
		"greyed_out":not met,"completed":state=="COMPLETE","seen_count":seen,"total_rules":total,"rules":rules}

func _act(eid: int) -> int:
	if eid in [1,2,3,4,5,101,104,105,106,107]: return 1
	if eid in [21,22,23,24,25,111,113,115,116,117]: return 2
	if eid in [41,42,43,44,45,121,124,130,131,132]: return 3
	return 1

func enter_white_room(run: RunState, meta: MetaProfile) -> Dictionary:
	meta.attempt_count += 1; meta.rift_visited = true
	meta.last_partner_id = run.partner_id
	meta.record_partner_bond(run.partner_id, run.bond_lv)
	var recap := _recap(run)
	return {"attempt":meta.attempt_count,"rift_visited":meta.rift_visited,"recap":recap,"new_rules":0}

func prepare_departure(run: RunState, meta: MetaProfile) -> void:
	run.mem_sealed = run.mem_sealed
	run.coins = 0 if run.mem_sealed else meta.get_fully_seen_enemy_count(data.enemies()) * 40

func toggle_memory_seal(run: RunState) -> bool:
	run.mem_sealed = not run.mem_sealed; return run.mem_sealed

func check_deja_vu(meta: MetaProfile) -> Dictionary:
	if meta.truth_event_seen: return {"triggered":false,"truth":false}
	var seen := 0
	for k in meta.enemy_seen_rules.keys(): if (meta.enemy_seen_rules[k] as Array).size() > 0: seen += 1
	return {"triggered":seen >= 8,"truth":seen >= 24}

func mark_truth(meta: MetaProfile, partner_id: String = "laru") -> void:
	meta.mark_partner_truth_seen(partner_id)

func resolve_ending(run: RunState, meta: MetaProfile) -> Dictionary:
	var ending := "wind_at_summit"
	if not WhiteRoomSystem.is_carrying_memory_gift(run, meta) and run.favor >= 100 and not run.had_defeat_or_retry:
		ending = "star_track"
	elif run.favor >= 100:
		ending = "place_to_return"
	var title: String = {"star_track":"未曾坠落的星轨","place_to_return":"一起回去的地方","wind_at_summit":"塔顶的风"}[ending]
	var tl: String = {"wind_at_summit":"ending_01_normal","place_to_return":"ending_02_true","star_track":"ending_03_special"}[ending]
	meta.record_partner_ending(run.partner_id, ending)
	return {"ending_id":ending,"title":title,"story_timeline":tl}

func _recap(run: RunState) -> String:
	match run.current_floor:
		6: return "维嘉尔：首幕的「%s」已被记录，下一轮不会再被同样的阵型拖住。" % _boss_name(run, 1)
		13: return "珀尔娜：「%s」的行动有迹可循，下一次我会替你照亮它的破绽。" % _boss_name(run, 2)
		20: return "维嘉尔：「%s」的全部行动都已写入镜面，你可以重新选择路线了。" % _boss_name(run, 3)
	return "珀尔娜：这次没走到塔顶，但赌局还没结束。"

func _boss_name(run: RunState, act: int) -> String:
	var bid := run.get_act_boss(act)
	for e in data.enemies():
		if int(e.id) == bid:
			return str(e.get("name", ""))
	return "首领"
