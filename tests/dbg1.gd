extends SceneTree
func _initialize()->void:
 var E=load("res://src/battle/battle_engine.gd").new()
 E.start_battle({"enemy_id":1,"seed":1,"potentials":{1:1},"rules":[{"cond1":0,"skill_id":0}]})
 print("sh",E.state.player_shield,"en",E.state.player_energy,"hits",E._skill_spec(0).hits)
 E.state.player_energy=0; E.state.player_shield=0
 E._execute_player_skill(0,E._skill_spec(0),E.rules[0])
 print("after sh",E.state.player_shield,"en",E.state.player_energy)
 quit(0)
