class_name EraDataRegistry
extends RefCounted

## 只读数据入口（强类型 GDScript）。所有迁移数据从 res://data/*.json 读取，禁止业务代码硬编码。
## functions/flags 仅作参考索引，不驱动数值。
const TABLES := {
	"manifest": "res://data/manifest.json",
	"skills": "res://data/skills.json",
	"potentials": "res://data/potentials.json",
	"enemies": "res://data/enemies.json",
	"actions": "res://data/actions.json",
	"chips": "res://data/chips.json",
	"commands": "res://data/commands.json",
	"responses": "res://data/responses.json",
	"milestones": "res://data/milestones.json",
	"economy": "res://data/economy.json",
	"events": "res://data/events.json",
	"encounters": "res://data/encounters.json",
	"player": "res://data/player.json",
	"partners": "res://data/partners.json",
	"csv_index": "res://data/csv_index.json",
	"tutorial": "res://data/tutorial.json",
	# 仅参考：不参与玩法数值
	"functions": "res://data/functions.json",
	"texts": "res://data/texts.json",
	"flags": "res://data/flags.json",
}

const REFERENCE_TABLES: Array[String] = ["functions", "texts", "flags"]

var _cache: Dictionary = {}

func load_table(name: String) -> Variant:
	if _cache.has(name):
		return _cache[name]
	if not TABLES.has(name):
		push_error("Unknown data table: %s" % name)
		return null
	var path: String = TABLES[name]
	if not FileAccess.file_exists(path):
		push_error("Missing data table: %s" % path)
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("Invalid JSON: %s" % path)
		return null
	_cache[name] = parsed
	return parsed

func has_table(name: String) -> bool:
	return TABLES.has(name)

func table_path(name: String) -> String:
	return String(TABLES.get(name, ""))

func tutorial() -> Dictionary:
	return load_table("tutorial") as Dictionary

func manifest() -> Dictionary:
	return load_table("manifest") as Dictionary

func skills() -> Array:
	return load_table("skills") as Array

func potentials() -> Array:
	return load_table("potentials") as Array

func enemies() -> Array:
	return load_table("enemies") as Array

func actions() -> Array:
	return load_table("actions") as Array

func chips() -> Array:
	return load_table("chips") as Array

func commands() -> Array:
	return load_table("commands") as Array

func responses() -> Array:
	return load_table("responses") as Array

func milestones() -> Dictionary:
	return load_table("milestones") as Dictionary

func economy() -> Dictionary:
	return load_table("economy") as Dictionary

func events() -> Array:
	return load_table("events") as Array

func encounters() -> Dictionary:
	return load_table("encounters") as Dictionary

func player() -> Dictionary:
	return load_table("player") as Dictionary

func partners() -> Array:
	return load_table("partners") as Array

func functions() -> Array:
	return load_table("functions") as Array

func is_reference_table(name: String) -> bool:
	return REFERENCE_TABLES.has(name)

func _rows_by_id(rows: Array) -> Dictionary:
	var out: Dictionary = {}
	for r in rows:
		if r is Dictionary:
			out[int((r as Dictionary).get("id", -1))] = r
	return out

func skill_by_id(id: int) -> Dictionary:
	return _rows_by_id(skills()).get(id, {}) as Dictionary

func enemy_by_id(id: int) -> Dictionary:
	return _rows_by_id(enemies()).get(id, {}) as Dictionary

func action_by_id(id: int) -> Dictionary:
	return _rows_by_id(actions()).get(id, {}) as Dictionary

func potential_by_id(id: int) -> Dictionary:
	return _rows_by_id(potentials()).get(id, {}) as Dictionary

func chip_by_id(id: int) -> Dictionary:
	return _rows_by_id(chips()).get(id, {}) as Dictionary

func command_by_id(id: int) -> Dictionary:
	return _rows_by_id(commands()).get(id, {}) as Dictionary

func response_by_cond(cond_id: int) -> Dictionary:
	for r in responses():
		if int((r as Dictionary).get("rule_cond", -1)) == cond_id:
			return r as Dictionary
	return {}

## 返回全部搭档 id，顺序与 data/partners.json 一致。
func partner_ids() -> Array[String]:
	var out: Array[String] = []
	for p in partners():
		var pid := str((p as Dictionary).get("id", ""))
		if pid != "":
			out.append(pid)
	return out

## 按 id 查找搭档；找不到时回退到 "laru"。
func partner_by_id(partner_id: String) -> Dictionary:
	for p in partners():
		if str((p as Dictionary).get("id", "")) == partner_id:
			return p as Dictionary
	if partner_id != "laru":
		return partner_by_id("laru")
	return {}

func partner_name(partner_id: String) -> String:
	return str(partner_by_id(partner_id).get("name", ""))

func partner_stats(partner_id: String) -> Dictionary:
	return partner_by_id(partner_id).get("stats", {}) as Dictionary

## 返回经 ElementSystem.normalize 规范化后的搭档属性（兼容旧「雷」→「光」）。
func partner_element(partner_id: String) -> String:
	return ElementSystem.normalize(str(partner_by_id(partner_id).get("element", "光")))

## 返回某敌人 eid 的弱点属性数组（无弱点时为空数组）。
func enemy_weaknesses(eid: int) -> Array[String]:
	var out: Array[String] = []
	for w in (enemy_by_id(eid).get("weaknesses", []) as Array):
		out.append(str(w))
	return out

## 该搭档 4 个默认技能 0..3 + skills() 中 id >= 13 的共享额外技能，按 id 排序。
func skills_for_partner(partner_id: String) -> Array:
	var out: Array = []
	var p := partner_by_id(partner_id)
	for s in (p.get("skills", []) as Array):
		out.append(s)
	for s in skills():
		if int((s as Dictionary).get("id", -1)) >= 13:
			out.append(s)
	out.sort_custom(func(a, b) -> bool: return int(a.get("id", -1)) < int(b.get("id", -1)))
	return out

func skill_for_partner(partner_id: String, sid: int) -> Dictionary:
	for s in skills_for_partner(partner_id):
		if int((s as Dictionary).get("id", -1)) == sid:
			return s as Dictionary
	return {}

## 该搭档 12 个核心潜能 0..11 + potentials() 中 id >= 12 的通用/员工潜能，按 id 排序。
func potentials_for_partner(partner_id: String) -> Array:
	var out: Array = []
	var p := partner_by_id(partner_id)
	for pot in (p.get("core_potentials", []) as Array):
		out.append(pot)
	for pot in potentials():
		if int((pot as Dictionary).get("id", -1)) >= 12:
			out.append(pot)
	out.sort_custom(func(a, b) -> bool: return int(a.get("id", -1)) < int(b.get("id", -1)))
	return out

func potential_for_partner(partner_id: String, pid: int) -> Dictionary:
	for p in potentials_for_partner(partner_id):
		if int((p as Dictionary).get("id", -1)) == pid:
			return p as Dictionary
	return {}

## 返回不一致项；空数组表示通过。
func validate_counts() -> Array[String]:
	var errors: Array[String] = []
	var m := manifest()
	if m.is_empty():
		errors.append("manifest missing")
		return errors
	var c: Dictionary = m.get("counts", {})
	if m.get("reference_tables", []) != ["functions.json", "flags.json"]:
		errors.append("manifest.reference_tables should be [functions.json, flags.json]")
	var save: Dictionary = m.get("save", {})
	if String(save.get("format", "")) != "godot_json":
		errors.append("manifest.save.format must be godot_json")
	if bool(save.get("legacy_sav_parsing", true)):
		errors.append("manifest.save.legacy_sav_parsing must be false")
	var checks := {
		"erb_functions": functions().size(),
		"skills": skills().size(),
		"potentials": potentials().size(),
		"enemies": enemies().size(),
		"actions": actions().size(),
		"chips": chips().size(),
		"commands": commands().size(),
		"responses": responses().size(),
		"events": events().size(),
		"milestones": (milestones().get("bond", {}) as Dictionary).get("levels", []).size(),
		"employee_events": (milestones().get("employee_events", []) as Array).size(),
	}
	for key in checks:
		if int(c.get(key, -1)) != int(checks[key]):
			errors.append("%s expected %s got %s" % [key, c.get(key, -1), checks[key]])
	if not (economy().get("shop", {}) as Dictionary).has("refresh"):
		errors.append("economy.shop.refresh missing")
	if float((economy().get("act_coin_drops", {}) as Dictionary).get("multiplier", 0)) != 2.0:
		errors.append("economy.act_coin_drops.multiplier should be 2")
	if skills().size() != 18:
		errors.append("skills must be 18, got %d" % skills().size())
	if actions().size() < 52:
		errors.append("actions must cover at least 52, got %d" % actions().size())
	if partners().size() != 5:
		errors.append("partners must be 5, got %d" % partners().size())
	return errors
