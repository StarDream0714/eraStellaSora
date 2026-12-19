class_name SaveManager
extends RefCounted

const SAVE_VERSION := 1
var base_dir: String

func _init(dir: String = "user://saves") -> void:
	base_dir = dir
	DirAccess.make_dir_recursive_absolute(base_dir)

func save_run(slot: int, run: RunState) -> bool:
	var d := run.to_dict(); d["save_version"] = SAVE_VERSION
	return _write("run_%d.json" % slot, d)

# The previous pair stays authoritative until both v1 files have been written.
func save_slot(slot: int, run: RunState, meta: MetaProfile) -> bool:
	var journal := "pending_%d.json" % slot
	var path := base_dir.path_join(journal)
	if not FileAccess.file_exists(path):
		var old := {"run": _read("run_%d.json" % slot), "meta": _read("meta_slot_%d.json" % slot)}
		if not _write(journal, old): return false
	if not save_run(slot, run) or not save_meta_slot(slot, meta): return false
	return DirAccess.remove_absolute(path) == OK

func _slot_data(slot: int, key: String, file: String) -> Dictionary:
	var journal := "pending_%d.json" % slot
	if FileAccess.file_exists(base_dir.path_join(journal)):
		return _read(journal).get(key, {})
	return _read(file % slot)

func load_run(slot: int) -> RunState:
	var d := _slot_data(slot, "run", "run_%d.json")
	return RunState.from_dict(d) if int(d.get("save_version", -1)) == SAVE_VERSION else null

func save_meta(meta: MetaProfile) -> bool:
	var d := meta.to_dict(); d["save_version"] = SAVE_VERSION
	return _write("meta.json", d)

func load_meta() -> MetaProfile:
	var d := _read("meta.json")
	return MetaProfile.from_dict(d) if int(d.get("save_version", -1)) == SAVE_VERSION else null

func save_presets(meta: MetaProfile) -> bool:
	return _write("presets.json", {"save_version": SAVE_VERSION, "tactic_presets": meta.tactic_presets})

func load_presets() -> Array:
	var d := _read("presets.json")
	return d.get("tactic_presets", []) if int(d.get("save_version", -1)) == SAVE_VERSION else []

func create_new_game_profile(slot: int = 0) -> MetaProfile:
	var clean := MetaProfile.new()
	save_meta_slot(slot, clean)
	return clean

func save_meta_slot(slot: int, meta: MetaProfile) -> bool:
	return _write("meta_slot_%d.json" % slot, {"save_version": SAVE_VERSION, "profile": meta.to_dict()})

func load_meta_slot(slot: int) -> MetaProfile:
	var d := _slot_data(slot, "meta", "meta_slot_%d.json")
	if int(d.get("save_version", -1)) != SAVE_VERSION: return null
	var p = d.get("profile", null)
	return MetaProfile.from_dict(p) if p is Dictionary else null

func delete_slot(slot: int) -> bool:
	var existed := false
	for fname in ["run_%d.json" % slot, "meta_slot_%d.json" % slot, "pending_%d.json" % slot]:
		var path := base_dir.path_join(fname)
		if not FileAccess.file_exists(path): continue
		existed = true
		if DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) != OK:
			var dir := DirAccess.open(base_dir)
			if dir != null: dir.remove(fname)
		if FileAccess.file_exists(path): return false
	return existed

func apply_preset(idx: int, run: RunState, meta: MetaProfile) -> Array[String]:
	var warnings: Array[String] = []
	if idx < 0 or idx >= meta.tactic_presets.size(): return ["preset_missing"]
	var rules: Array = (meta.tactic_presets[idx] as Dictionary).get("rules", [])
	var chip_use: Dictionary = {}
	for i in range(mini(8, rules.size())):
		var src: Dictionary = rules[i]
		var g: GambitRule = run.gambit_rules[i]
		g.enabled = bool(src.get("enabled", true)); g.cond1 = int(src.get("cond1", 0)); g.arg1 = int(src.get("arg1", 0))
		g.cond2 = int(src.get("cond2", 0)); g.arg2 = int(src.get("arg2", 0)); g.skill_id = int(src.get("skill_id", 0))
		if g.skill_id >= 13 and not run.unlocked_extra_skills.has(g.skill_id):
			warnings.append("skill_%d_downgraded" % g.skill_id); g.skill_id = 0
		var cid := int(src.get("chip_id", 0))
		if cid > 0:
			chip_use[cid] = int(chip_use.get(cid, 0)) + 1
			if int(run.chips.get(str(cid), run.chips.get(cid, 0))) < int(chip_use[cid]):
				warnings.append("chip_%d_removed" % cid); cid = 0
		g.chip_id = cid
	return warnings

func _write(fname: String, data: Dictionary) -> bool:
	var path := base_dir.path_join(fname)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null: return false
	var ok := f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	if ok and DirAccess.rename_absolute(tmp, path) == OK: return true
	DirAccess.remove_absolute(tmp)
	return false

func _read(fname: String) -> Dictionary:
	var path := base_dir.path_join(fname)
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}
