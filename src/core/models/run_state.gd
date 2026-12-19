class_name RunState
extends RefCounted

const _SCALAR_KEYS := ["run_seed", "current_floor", "act", "phase", "selected_employee_id", "employee_step", "employee_ult_id",
	"hp", "max_hp", "atk", "def", "spd", "crit", "critdmg", "en_max", "coins", "favor", "bond_lv", "shop_reset_used",
	"temp_dmg_bonus_pct", "temp_dmg_reduce_pct", "mem_sealed", "had_defeat_or_retry", "temp_start_energy",
	"last_event_id", "current_event_id", "is_mirror_battle", "master_name", "master_gender", "partner_id",
	"energy_source", "bench_choice"]
const _DICT_KEYS := ["employee_done_in_act", "potentials", "chips", "spirit_buy_counts", "act_bosses", "saved_context"]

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
var equipped_extra_skills: Array[int] = [0, 0, 0, 0]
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
var energy_source := ""
var bench_choice := ""
var is_mirror_battle: bool = false
var act_bosses: Dictionary = {}
var saved_context: Dictionary = {}

static func create(run_seed_value: int = 1, employee_id: int = 1, partner_id_value: String = "laru") -> RunState:
	var r := RunState.new()
	r.run_seed = run_seed_value; r.selected_employee_id = employee_id; r.partner_id = partner_id_value
	r._init_rules()
	return r

func _init_rules() -> void:
	gambit_rules.clear()
	var order := [3, 1, 2, 0, 0, 0, 0, 0]
	for i in range(8):
		var g := GambitRule.new()
		g.skill_id = order[i]; g.enabled = i < 4
		gambit_rules.append(g)

static func bond_at(points: int) -> int:
	var bond: Dictionary = EraDataRegistry.shared().milestones().bond
	return clampi(points / int(bond.favor_per_level), 0, int(bond.phase_cap))

func recalc_bond() -> int:
	bond_lv = bond_at(favor)
	return bond_lv

func get_act_boss(a: int) -> int:
	var v := int(act_bosses.get(str(a), act_bosses.get(a, 0)))
	return v if v > 0 else (115 if a == 2 else (130 if a == 3 else 105))

func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for k in _SCALAR_KEYS: out[k] = get(k)
	for k in _DICT_KEYS: out[k] = (get(k) as Dictionary).duplicate(true)
	out["unlocked_extra_skills"] = unlocked_extra_skills.duplicate()
	out["equipped_extra_skills"] = equipped_extra_skills.duplicate()
	out["evt_seen_ids"] = evt_seen_ids.duplicate()
	var rules: Array = []
	for r in gambit_rules:
		rules.append({"enabled": r.enabled, "cond1": r.cond1, "arg1": r.arg1, "cond2": r.cond2, "arg2": r.arg2, "skill_id": r.skill_id, "chip_id": r.chip_id})
	out["gambit_rules"] = rules
	return out

static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.new()
	if d.has("floor") and not d.has("current_floor"): r.current_floor = int(d["floor"])
	for k in _SCALAR_KEYS:
		if d.has(k): r.set(k, d[k])
	for k in _DICT_KEYS:
		if d.has(k) and d[k] is Dictionary: r.set(k, (d[k] as Dictionary).duplicate(true))
	if r.act_bosses.is_empty(): r.act_bosses = {"1": 105, "2": 115, "3": 130}
	for k in ["unlocked_extra_skills", "evt_seen_ids"]:
		if d.has(k):
			var a: Array[int] = []
			for x in d[k]: a.append(int(x))
			r.set(k, a)
	if d.has("equipped_extra_skills"):
		var eq: Array[int] = [0, 0, 0, 0]
		var src: Array = d["equipped_extra_skills"]
		for i in range(mini(4, src.size())): eq[i] = int(src[i])
		r.equipped_extra_skills = eq
	for x in d.get("gambit_rules", []): r.gambit_rules.append(GambitRule.from_dict(x))
	if r.gambit_rules.is_empty(): r._init_rules()
	return r
