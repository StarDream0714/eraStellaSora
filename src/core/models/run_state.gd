class_name RunState
extends RefCounted

var master_name: String = "魔王"
var master_gender: String = "male"
var run_seed: int = 1
var current_floor: int = 1
var act: int = 1
var phase: String = "ROUTE_SELECT"
var selected_employee_id: int = 1
var partner_id: String = "laru"
var employee_step: int = 0
var employee_ult_id: int = 0
var employee_done_in_act: Dictionary = {}
var hp: int = 410
var max_hp: int = 410
var atk: int = 47
var def: int = 11
var spd: int = 11
var crit: int = 12
var critdmg: int = 160
var en_max: int = 185
var coins: int = 0
var favor: int = 0
var bond_lv: int = 0
var potentials: Dictionary = {}
var chips: Dictionary = {}
var unlocked_extra_skills: Array[int] = []
var equipped_extra_skills: Array[int] = [0,0,0,0]
var gambit_rules: Array[GambitRule] = []
var spirit_buy_counts: Dictionary = {}
var shop_reset_used: int = 0
var temp_dmg_bonus_pct: int = 0
var temp_dmg_reduce_pct: int = 0
var mem_sealed: bool = false
var evt_seen_ids: Array[int] = []
var had_defeat_or_retry: bool = false
var temp_start_energy: int = 0
var last_event_id: int = -1
var current_event_id: int = -1
var is_mirror_battle: bool = false
var act_bosses: Dictionary = {}

static func create(run_seed_value: int = 1, employee_id: int = 1, partner_id_value: String = "laru") -> RunState:
	var r := RunState.new()
	r.run_seed = run_seed_value
	r.selected_employee_id = employee_id
	r.partner_id = partner_id_value
	r._init_rules()
	return r

func _init_rules() -> void:
	gambit_rules.clear()
	var order: Array[int] = [3,1,2,0,0,0,0,0]
	for i in range(8):
		var g := GambitRule.new()
		g.cond1 = 0; g.skill_id = order[i]; g.enabled = i < 4
		gambit_rules.append(g)

func recalc_bond() -> int:
	bond_lv = 5 if favor >= 100 else (4 if favor >= 80 else (3 if favor >= 60 else (2 if favor >= 40 else (1 if favor >= 20 else 0))))
	return bond_lv

## 返回指定幕的首领 ID；未抽选/旧存档缺省时回退 1->105, 2->115, 3->130。
func get_act_boss(act: int) -> int:
	var v: int = int(act_bosses.get(str(act), act_bosses.get(act, 0)))
	if v > 0:
		return v
	match act:
		2: return 115
		3: return 130
	return 105

func to_dict() -> Dictionary:
	var rules: Array = []
	for r in gambit_rules:
		rules.append({"enabled":r.enabled,"cond1":r.cond1,"arg1":r.arg1,"cond2":r.cond2,"arg2":r.arg2,"skill_id":r.skill_id,"chip_id":r.chip_id})
	return {"run_seed":run_seed,"current_floor":current_floor,"act":act,"phase":phase,"selected_employee_id":selected_employee_id,
		"employee_step":employee_step,"employee_ult_id":employee_ult_id,"employee_done_in_act":employee_done_in_act.duplicate(true),
		"hp":hp,"max_hp":max_hp,"atk":atk,"def":def,"spd":spd,"crit":crit,"critdmg":critdmg,"en_max":en_max,
		"coins":coins,"favor":favor,"bond_lv":bond_lv,"potentials":potentials.duplicate(true),"chips":chips.duplicate(true),
		"unlocked_extra_skills":unlocked_extra_skills.duplicate(),"equipped_extra_skills":equipped_extra_skills.duplicate(),
		"gambit_rules":rules,"spirit_buy_counts":spirit_buy_counts.duplicate(true),"shop_reset_used":shop_reset_used,
		"temp_dmg_bonus_pct":temp_dmg_bonus_pct,"temp_dmg_reduce_pct":temp_dmg_reduce_pct,"mem_sealed":mem_sealed,
		"evt_seen_ids":evt_seen_ids.duplicate(),"had_defeat_or_retry":had_defeat_or_retry,"temp_start_energy":temp_start_energy,"last_event_id":last_event_id,"current_event_id":current_event_id,"is_mirror_battle":is_mirror_battle,"act_bosses":act_bosses.duplicate(true),"master_name":master_name,"master_gender":master_gender,"partner_id":partner_id}

static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	r.master_name = str(d.get("master_name","魔王"))
	r.master_gender = str(d.get("master_gender","male"))
	r.partner_id = str(d.get("partner_id","laru"))
	if d.has("floor") and not d.has("current_floor"): r.current_floor=int(d["floor"])
	for k in ["run_seed","current_floor","act","phase","selected_employee_id","employee_step","employee_ult_id","hp","max_hp","atk","def","spd","crit","critdmg","en_max","coins","favor","bond_lv","shop_reset_used","temp_dmg_bonus_pct","temp_dmg_reduce_pct","mem_sealed","had_defeat_or_retry","temp_start_energy","last_event_id","current_event_id","is_mirror_battle"]:
		if d.has(k): r.set(k, d[k])
	for k in ["employee_done_in_act","potentials","chips","spirit_buy_counts"]:
		if d.has(k): r.set(k, d[k])
	if d.has("act_bosses") and d["act_bosses"] is Dictionary:
		r.act_bosses = (d["act_bosses"] as Dictionary).duplicate(true)
	else:
		r.act_bosses = {"1": 105, "2": 115, "3": 130}
	for k in ["unlocked_extra_skills","evt_seen_ids"]:
		if d.has(k):
			var a: Array[int] = []
			for x in d[k]: a.append(int(x))
			r.set(k, a)
	if d.has("equipped_extra_skills"):
		var eq: Array[int] = [0,0,0,0]
		var src: Array = d["equipped_extra_skills"]
		for i in range(mini(4, src.size())): eq[i] = int(src[i])
		r.equipped_extra_skills = eq
	r.gambit_rules.clear()
	for x in d.get("gambit_rules", []):
		r.gambit_rules.append(GambitRule.from_dict(x))
	if r.gambit_rules.is_empty(): r._init_rules()
	return r
