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

func load_run(slot: int) -> RunState:
	var d := _read("run_%d.json" % slot)
	if d.is_empty() or int(d.get("save_version", -1)) != SAVE_VERSION: return null
	return RunState.from_dict(d)

func save_meta(meta: MetaProfile) -> bool:
	var d := meta.to_dict(); d["save_version"] = SAVE_VERSION
	return _write("meta.json", d)

func load_meta() -> MetaProfile:
	var d := _read("meta.json")
	if d.is_empty() or int(d.get("save_version", -1)) != SAVE_VERSION: return null
	return MetaProfile.from_dict(d)

func save_presets(meta: MetaProfile) -> bool:
	return _write("presets.json", {"save_version":SAVE_VERSION,"tactic_presets":meta.tactic_presets})

func load_presets() -> Array:
	var d := _read("presets.json")
	return d.get("tactic_presets", []) if int(d.get("save_version",-1))==SAVE_VERSION else []

func create_new_game_profile(slot: int = 0) -> MetaProfile:
	var clean := MetaProfile.new()
	_write("meta_slot_%d.json" % slot, {"save_version":SAVE_VERSION,"profile":clean.to_dict()})
	return clean

func save_meta_slot(slot: int, meta: MetaProfile) -> bool:
	return _write("meta_slot_%d.json" % slot, {"save_version":SAVE_VERSION,"profile":meta.to_dict()})

func load_meta_slot(slot: int) -> MetaProfile:
	var d := _read("meta_slot_%d.json" % slot)
	if int(d.get("save_version",-1)) != SAVE_VERSION: return null
	var p = d.get("profile", null)
	return MetaProfile.from_dict(p) if p is Dictionary else null

func delete_slot(slot: int) -> bool:
	var existed := false
	for fname in ["run_%d.json" % slot, "meta_slot_%d.json" % slot]:
		var path := base_dir.path_join(fname)
		if not FileAccess.file_exists(path):
			continue
		existed = true
		var abs_path := ProjectSettings.globalize_path(path)
		var err := DirAccess.remove_absolute(abs_path)
		if err != OK:
			var dir := DirAccess.open(base_dir)
			if dir != null:
				dir.remove(fname)
	if not existed:
		return false
	# Slot counts as deleted only once neither save file remains.
	return not FileAccess.file_exists(base_dir.path_join("run_%d.json" % slot)) \
		and not FileAccess.file_exists(base_dir.path_join("meta_slot_%d.json" % slot))

func apply_preset(idx: int, run: RunState, meta: MetaProfile) -> Array[String]:
	var warnings: Array[String] = []
	if idx < 0 or idx >= meta.tactic_presets.size(): warnings.append("preset_missing"); return warnings
	var p: Dictionary = meta.tactic_presets[idx]
	var rules: Array = p.get("rules", [])
	var chip_use: Dictionary = {}
	for i in range(mini(8, rules.size())):
		var src: Dictionary = rules[i]
		var g: GambitRule = run.gambit_rules[i]
		g.enabled=bool(src.get("enabled",true)); g.cond1=int(src.get("cond1",0)); g.arg1=int(src.get("arg1",0))
		g.cond2=int(src.get("cond2",0)); g.arg2=int(src.get("arg2",0)); g.skill_id=int(src.get("skill_id",0))
		if g.skill_id >= 13 and g.skill_id <= 20 and not run.unlocked_extra_skills.has(g.skill_id):
			warnings.append("skill_%d_downgraded" % g.skill_id); g.skill_id = 0
		var cid := int(src.get("chip_id",0))
		if cid > 0:
			chip_use[cid] = int(chip_use.get(cid,0)) + 1
			if int(run.chips.get(str(cid), run.chips.get(cid, 0))) < int(chip_use[cid]):
				warnings.append("chip_%d_removed" % cid); cid = 0
		g.chip_id = cid
	return warnings

func _write(name: String, data: Dictionary) -> bool:
	var f := FileAccess.open(base_dir.path_join(name), FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data, "\t"))
	return true

func _read(name: String) -> Dictionary:
	var path := base_dir.path_join(name)
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}
