extends SceneTree

func _initialize() -> void:
	var E = load("res://src/battle/battle_engine.gd")
	var eng = E.new()
	var evs: Array = eng.start_battle({"enemy_id": 2, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	print("START_EVENTS ", evs.size(), " HP ", eng.state.enemy_hp)
	evs = eng.submit_command(2)
	for e in evs:
		print(e.format())
	print("DODGE ", eng.state.dodge_ready, " TURN ", eng.state.turn)
	quit(0)
