class_name BattleEvent
extends RefCounted

var type: String
var data: Dictionary
var text: String

func _init(t: String, d: Dictionary = {}, txt: String = "") -> void:
	type = t
	data = d
	text = txt

func format() -> String:
	if text != "":
		return text
	return "[%s] %s" % [type, JSON.stringify(data)]

static func make(t: String, d: Dictionary = {}, txt: String = "") -> BattleEvent:
	return BattleEvent.new(t, d, txt)
