class_name GambitRule
extends RefCounted

var enabled: bool = true
var cond1: int = 0
var arg1: int = 0
var cond2: int = 0
var arg2: int = 0
var skill_id: int = 0
var chip_id: int = 0

static func from_dict(d: Dictionary) -> GambitRule:
	var r := GambitRule.new()
	r.enabled = bool(d.get("enabled", true))
	r.cond1 = int(d.get("cond1", 0))
	r.arg1 = int(d.get("arg1", 0))
	r.cond2 = int(d.get("cond2", 0))
	r.arg2 = int(d.get("arg2", 0))
	r.skill_id = int(d.get("skill_id", 0))
	r.chip_id = int(d.get("chip_id", 0))
	return r
