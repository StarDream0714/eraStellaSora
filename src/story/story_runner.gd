class_name StoryRunner
extends RefCounted

var data: EraDataRegistry
var index: Dictionary = {}
var current: Array = []
var cursor: int = 0
var context: Dictionary = {}

func _init(registry: EraDataRegistry) -> void:
	data = registry; _load()

func _load() -> void:
	var dir := DirAccess.open("res://data")
	if dir == null: return
	dir.list_dir_begin(); var f := dir.get_next()
	while f != "":
		if f.begins_with("story_") and f.ends_with(".json"):
			var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + f))
			if raw is Dictionary:
				for fn in raw.get("functions", []): index[str(fn.function)] = fn
		f = dir.get_next()
	dir.list_dir_end()
	for fn in data.load_table("functions"):
		if bool(fn.get("is_kojo", false)): index[str(fn.name)] = index.get(str(fn.name), {"function":fn.name,"lines":[],"choices":[]})

func has_function(fn: String) -> bool: return index.has(fn)

func start_function(fn: String, ctx: Dictionary = {}) -> bool:
	if not index.has(fn): return false
	context = ctx.duplicate(true); current.clear(); cursor=0
	var e: Dictionary = index[fn]
	for ln in e.get("lines", []): current.append({"type":"LINE","speaker":"","text":format_text(str(ln.text),context),"raw":str(ln.text)})
	for c in e.get("choices", []): current.append({"type":"CHOICE","speaker":"","text":format_text(str(c),context),"raw":str(c)})
	return true

func next_step() -> Dictionary:
	if cursor >= current.size(): return {}
	var s: Dictionary = current[cursor]; cursor += 1; return s

func play_all(fn: String, ctx: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not start_function(fn, ctx): return out
	while cursor < current.size(): out.append(next_step())
	return out

func dispatch_kojo(char_id: int, scene: String, event: String, ctx: Dictionary = {}) -> Array[Dictionary]:
	var prefix := "KOJO_K%d" % char_id
	var candidates: Array[String] = []
	if event != "": candidates.append("%s_EVT_%s" % [prefix,event])
	if scene != "": candidates.append("%s_SCENE_%s" % [prefix,scene])
	for fn in candidates:
		if index.has(fn): return play_all(fn,ctx)
	return []

func format_text(raw: String, ctx: Dictionary = {}) -> String:
	var c := ctx.duplicate(true)
	c["MASTER"] = c.get("MASTER","魔王"); c["TARGET"] = c.get("TARGET","菈露")
	c["NAME"] = c.get("NAME",c["TARGET"]); c["PARTNER"] = c.get("PARTNER",c["TARGET"])
	var s := raw
	s = s.replace("%CALLNAME:MASTER%", str(c["MASTER"])).replace("%CALLNAME:TARGET%", str(c["TARGET"]))
	s = s.replace("%MASTER%", str(c["MASTER"])).replace("%TARGET%", str(c["TARGET"]))
	s = s.replace("%NAME%", str(c["NAME"])).replace("%PARTNER%", str(c["PARTNER"]))
	s = s.replace("{FLOOR}", str(c.get("FLOOR",1))).replace("{ATTEMPT}", str(c.get("ATTEMPT",0))).replace("{COINS}", str(c.get("COINS",0)))
	var re := RegEx.new(); re.compile("%([A-Za-z0-9_]+)%")
	for m in re.search_all(s):
		var key := m.get_string(1)
		if c.has(key): s = s.replace(m.get_string(0), str(c[key]))
	return s
