class_name EraDataRegistry
extends RefCounted

const TABLES := {
	"manifest": "res://data/manifest.json", "skills": "res://data/skills.json", "potentials": "res://data/potentials.json",
	"enemies": "res://data/enemies.json", "actions": "res://data/actions.json", "chips": "res://data/chips.json",
	"commands": "res://data/commands.json", "responses": "res://data/responses.json", "milestones": "res://data/milestones.json",
	"economy": "res://data/economy.json", "events": "res://data/events.json", "encounters": "res://data/encounters.json",
	"player": "res://data/player.json", "partners": "res://data/partners.json", "csv_index": "res://data/csv_index.json",
	"tutorial": "res://data/tutorial.json", "functions": "res://data/functions.json", "texts": "res://data/texts.json", "flags": "res://data/flags.json",
}
const REFERENCE_TABLES: Array[String] = ["functions", "texts", "flags"]

static var _cache: Dictionary = {}
static var _skills_id: Dictionary = {}
static var _enemies_id: Dictionary = {}
static var _actions_id: Dictionary = {}
static var _pots_id: Dictionary = {}
static var _chips_id: Dictionary = {}
static var _cmds_id: Dictionary = {}
static var _events_id: Dictionary = {}
static var _resp_cond: Dictionary = {}
static var _partners_id: Dictionary = {}
static var _partner_id_list: Array[String] = []
static var _partner_skills: Dictionary = {}
static var _partner_skills_id: Dictionary = {}
static var _partner_pots: Dictionary = {}
static var _partner_pots_id: Dictionary = {}
static var _enemy_weak: Dictionary = {}
static var _shared: EraDataRegistry = null

static func shared() -> EraDataRegistry:
	if _shared == null: _shared = EraDataRegistry.new()
	return _shared

func load_table(name: String) -> Variant:
	if _cache.has(name): return _cache[name]
	var path: String = str(TABLES.get(name, ""))
	if path == "" or not FileAccess.file_exists(path):
		push_error("Missing data table: %s" % name)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if parsed == null:
		push_error("Invalid JSON: %s" % path)
		return null
	_cache[name] = parsed
	return parsed

func has_table(name: String) -> bool: return TABLES.has(name)
func table_path(name: String) -> String: return str(TABLES.get(name, ""))
func is_reference_table(name: String) -> bool: return REFERENCE_TABLES.has(name)
func tutorial() -> Dictionary: return load_table("tutorial") as Dictionary
func manifest() -> Dictionary: return load_table("manifest") as Dictionary
func skills() -> Array: return load_table("skills") as Array
func potentials() -> Array: return load_table("potentials") as Array
func enemies() -> Array: return load_table("enemies") as Array
func actions() -> Array: return load_table("actions") as Array
func chips() -> Array: return load_table("chips") as Array
func commands() -> Array: return load_table("commands") as Array
func responses() -> Array: return load_table("responses") as Array
func milestones() -> Dictionary: return load_table("milestones") as Dictionary
func economy() -> Dictionary: return load_table("economy") as Dictionary
func events() -> Array: return load_table("events") as Array
func encounters() -> Dictionary: return load_table("encounters") as Dictionary
func player() -> Dictionary: return load_table("player") as Dictionary
func partners() -> Array: return load_table("partners") as Array
func functions() -> Array: return load_table("functions") as Array

func _fill_index(dst: Dictionary, table_name: String) -> void:
	for r in (load_table(table_name) as Array):
		if r is Dictionary: dst[int((r as Dictionary).get("id", -1))] = r

func skill_by_id(id: int) -> Dictionary:
	if _skills_id.is_empty(): _fill_index(_skills_id, "skills")
	return _skills_id.get(id, {})

func enemy_by_id(id: int) -> Dictionary:
	if _enemies_id.is_empty(): _fill_index(_enemies_id, "enemies")
	return _enemies_id.get(id, {})

func action_by_id(id: int) -> Dictionary:
	if _actions_id.is_empty(): _fill_index(_actions_id, "actions")
	return _actions_id.get(id, {})

func potential_by_id(id: int) -> Dictionary:
	if _pots_id.is_empty(): _fill_index(_pots_id, "potentials")
	return _pots_id.get(id, {})

func chip_by_id(id: int) -> Dictionary:
	if _chips_id.is_empty(): _fill_index(_chips_id, "chips")
	return _chips_id.get(id, {})

func command_by_id(id: int) -> Dictionary:
	if _cmds_id.is_empty(): _fill_index(_cmds_id, "commands")
	return _cmds_id.get(id, {})

func event_by_id(id: int) -> Dictionary:
	if _events_id.is_empty(): _fill_index(_events_id, "events")
	return _events_id.get(id, {})

func response_by_cond(cond_id: int) -> Dictionary:
	if _resp_cond.is_empty():
		for r in responses():
			if r is Dictionary: _resp_cond[int((r as Dictionary).get("rule_cond", -1))] = r
	return _resp_cond.get(cond_id, {})

func _init_partners() -> void:
	var shared_skills: Array = []
	for s in skills():
		if int((s as Dictionary).get("id", -1)) >= 13: shared_skills.append(s)
	var shared_pots: Array = []
	for pot in potentials():
		if int((pot as Dictionary).get("id", -1)) >= 12: shared_pots.append(pot)
	var by_id_sort := func(a, b) -> bool: return int(a.get("id", -1)) < int(b.get("id", -1))
	for p in partners():
		var pd: Dictionary = p
		var pid := str(pd.get("id", ""))
		if pid == "": continue
		_partners_id[pid] = pd
		_partner_id_list.append(pid)
		var sl: Array = (pd.get("skills", []) as Array) + shared_skills
		sl.sort_custom(by_id_sort)
		var sm: Dictionary = {}
		for r in sl: sm[int((r as Dictionary).get("id", -1))] = r
		_partner_skills[pid] = sl; _partner_skills_id[pid] = sm
		var pl: Array = (pd.get("core_potentials", []) as Array) + shared_pots
		pl.sort_custom(by_id_sort)
		var pm: Dictionary = {}
		for r in pl: pm[int((r as Dictionary).get("id", -1))] = r
		_partner_pots[pid] = pl; _partner_pots_id[pid] = pm

func partner_ids() -> Array[String]:
	if _partners_id.is_empty(): _init_partners()
	return _partner_id_list.duplicate()

func partner_by_id(partner_id: String) -> Dictionary:
	if _partners_id.is_empty(): _init_partners()
	return _partners_id.get(partner_id, _partners_id.get("laru", {}))

func partner_name(partner_id: String) -> String: return str(partner_by_id(partner_id).get("name", ""))
func partner_stats(partner_id: String) -> Dictionary: return partner_by_id(partner_id).get("stats", {}) as Dictionary
func partner_element(partner_id: String) -> String: return ElementSystem.normalize(str(partner_by_id(partner_id).get("element", "光")))

func enemy_weaknesses(eid: int) -> Array[String]:
	if not _enemy_weak.has(eid):
		var out: Array[String] = []
		for w in (enemy_by_id(eid).get("weaknesses", []) as Array): out.append(str(w))
		_enemy_weak[eid] = out
	return (_enemy_weak[eid] as Array[String]).duplicate()

func actions_map() -> Dictionary:
	if _actions_id.is_empty(): _fill_index(_actions_id, "actions")
	return _actions_id

func skills_map_for_partner(partner_id: String) -> Dictionary:
	if _partners_id.is_empty(): _init_partners()
	return _partner_skills_id.get(partner_id, _partner_skills_id.get("laru", {}))

func skills_for_partner(partner_id: String) -> Array:
	if _partners_id.is_empty(): _init_partners()
	return _partner_skills.get(partner_id, _partner_skills.get("laru", []))

func skill_for_partner(partner_id: String, sid: int) -> Dictionary:
	if _partners_id.is_empty(): _init_partners()
	var m: Dictionary = _partner_skills_id.get(partner_id, _partner_skills_id.get("laru", {}))
	return m.get(sid, {})

func potentials_for_partner(partner_id: String) -> Array:
	if _partners_id.is_empty(): _init_partners()
	return _partner_pots.get(partner_id, _partner_pots.get("laru", []))

func potential_for_partner(partner_id: String, pid: int) -> Dictionary:
	if _partners_id.is_empty(): _init_partners()
	var m: Dictionary = _partner_pots_id.get(partner_id, _partner_pots_id.get("laru", {}))
	return m.get(pid, {})

func validate_counts() -> Array[String]:
	var errors: Array[String] = []
	var m := manifest()
	if m.is_empty(): return ["manifest missing"]
	var c: Dictionary = m.get("counts", {})
	if m.get("reference_tables", []) != ["functions.json", "flags.json"]: errors.append("manifest.reference_tables should be [functions.json, flags.json]")
	var save: Dictionary = m.get("save", {})
	if str(save.get("format", "")) != "godot_json": errors.append("manifest.save.format must be godot_json")
	if bool(save.get("legacy_sav_parsing", true)): errors.append("manifest.save.legacy_sav_parsing must be false")
	var checks := {
		"erb_functions": functions().size(), "skills": skills().size(), "potentials": potentials().size(),
		"enemies": enemies().size(), "actions": actions().size(), "chips": chips().size(),
		"commands": commands().size(), "responses": responses().size(), "events": events().size(),
		"milestones": (milestones().get("bond", {}) as Dictionary).get("levels", []).size(),
		"employee_events": (milestones().get("employee_events", []) as Array).size(),
	}
	for k in checks:
		if int(c.get(k, -1)) != int(checks[k]): errors.append("%s expected %s got %s" % [k, c.get(k, -1), checks[k]])
	if not (economy().get("shop", {}) as Dictionary).has("refresh"): errors.append("economy.shop.refresh missing")
	if float((economy().get("act_coin_drops", {}) as Dictionary).get("multiplier", 0)) != 2.0: errors.append("economy.act_coin_drops.multiplier should be 2")
	if skills().size() != 18: errors.append("skills must be 18, got %d" % skills().size())
	if actions().size() < 52: errors.append("actions must cover at least 52, got %d" % actions().size())
	if partners().size() != 5: errors.append("partners must be 5, got %d" % partners().size())
	return errors
