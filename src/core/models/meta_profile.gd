class_name MetaProfile
extends RefCounted

var master_name: String = "魔王"
var master_gender: String = "male"
var attempt_count: int = 0
var rift_visited: bool = false
var enemy_met_ids: Array[int] = []
var enemy_seen_rules: Dictionary = {}
var tactic_presets: Array = []
var endings_unlocked: Array[String] = []
var employee_chapters_seen: Dictionary = {}
var bond_lv_max_seen: int = 0
var truth_event_seen: bool = false
var seen_timelines: Array[String] = []

func to_dict() -> Dictionary:
	return {"attempt_count":attempt_count,"rift_visited":rift_visited,"enemy_met_ids":enemy_met_ids.duplicate(),
		"enemy_seen_rules":enemy_seen_rules.duplicate(true),"tactic_presets":tactic_presets.duplicate(true),
		"endings_unlocked":endings_unlocked.duplicate(),"employee_chapters_seen":employee_chapters_seen.duplicate(true),
		"bond_lv_max_seen":bond_lv_max_seen,"truth_event_seen":truth_event_seen,"master_name":master_name,"master_gender":master_gender,
		"seen_timelines":seen_timelines.duplicate()}

static func from_dict(d: Dictionary) -> MetaProfile:
	var m := MetaProfile.new()
	m.master_name=str(d.get("master_name","魔王")); m.master_gender=str(d.get("master_gender","male"))
	m.attempt_count=int(d.get("attempt_count",0)); m.rift_visited=bool(d.get("rift_visited",false))
	for x in d.get("enemy_met_ids",[]): m.enemy_met_ids.append(int(x))
	m.enemy_seen_rules=d.get("enemy_seen_rules",{}).duplicate(true)
	m.tactic_presets=d.get("tactic_presets",[]).duplicate(true)
	for x in d.get("endings_unlocked",[]): m.endings_unlocked.append(str(x))
	m.employee_chapters_seen=d.get("employee_chapters_seen",{}).duplicate(true)
	m.bond_lv_max_seen=int(d.get("bond_lv_max_seen",0)); m.truth_event_seen=bool(d.get("truth_event_seen",false))
	if d.has("seen_timelines"):
		for x in d.get("seen_timelines", []):
			m.mark_timeline_seen(str(x))
	elif m.attempt_count >= 1:
		m._legacy_fill_seen_timelines()
	return m

## 旧存档（仅有进度字段、没有 seen_timelines）的兼容补录：
## 根据已解锁的羁绊等级、员工章节、结局与真相事件推导出对应的 .dtl 路径。
func _legacy_fill_seen_timelines() -> void:
	for lv in range(1, bond_lv_max_seen + 1):
		mark_timeline_seen("res://story/partners/laru/bond_lv%d.dtl" % lv)
	var employee_slugs := {1: "betty", 2: "portia", 3: "perna", 4: "vega"}
	for eid in employee_slugs:
		var slug: String = employee_slugs[eid]
		for ch in range(1, 4):
			if bool(employee_chapters_seen.get("emp%d_ch%d" % [eid, ch], false)):
				mark_timeline_seen("res://story/common/employees/%s_ch%d.dtl" % [slug, ch])
	var ending_timelines := {
		"wind_at_summit": "ending_01_normal",
		"place_to_return": "ending_02_true",
		"star_track": "ending_03_special",
	}
	for ending in endings_unlocked:
		var tl: String = str(ending_timelines.get(str(ending), ""))
		if tl != "":
			mark_timeline_seen("res://story/partners/laru/%s.dtl" % tl)
	if truth_event_seen:
		mark_timeline_seen("res://story/partners/laru/truth_deja_vu.dtl")

func mark_timeline_seen(path: String) -> void:
	var p := path.strip_edges()
	if p != "" and not seen_timelines.has(p):
		seen_timelines.append(p)

func has_seen_timeline(path: String) -> bool:
	return seen_timelines.has(path.strip_edges())

func record_enemy_met(eid: int) -> void:
	if not enemy_met_ids.has(eid): enemy_met_ids.append(eid)

func record_enemy_rule(eid: int, slot: int) -> void:
	var key := str(eid)
	var arr: Array = enemy_seen_rules.get(key, [])
	if not arr.has(slot): arr.append(slot)
	enemy_seen_rules[key] = arr

func unlock_all_enemy_rules(eid: int, rule_count: int) -> void:
	var arr: Array = []
	for i in range(rule_count): arr.append(i)
	enemy_seen_rules[str(eid)] = arr

func get_enemy_seen_count(eid: int) -> int:
	return (enemy_seen_rules.get(str(eid), []) as Array).size()

func get_fully_seen_enemy_count(enemies_table: Array) -> int:
	var n := 0
	for e in enemies_table:
		var eid := int(e.get("id", -1))
		if get_enemy_seen_count(eid) >= (e.get("rules", []) as Array).size(): n += 1
	return n
