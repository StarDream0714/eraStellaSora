extends SceneTree
func _initialize() -> void:
 var E=load("res://src/battle/battle_engine.gd"); var b=E.new()
 b.start_battle({"enemy_id":130,"seed":13,"rules":[{"cond1":0,"skill_id":0}]})
 b.state.player_hp=9000; b.state.player_max_hp=9000
 for i in range(6):
  b.submit_command(3)
  for e in b.events: print(e.type," ",e.format())
 print("T",b.state.turn,"EHP",b.state.enemy_hp,"PHP",b.state.player_hp,"SH",b.state.player_shield,"ATK",b.state.attack_cmd_ready)
 quit(0)
