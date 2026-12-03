extends SceneTree
func _initialize()->void:
 for lv in [0,3]:
  var E=load("res://src/battle/battle_engine.gd").new(); var cfg={"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":2}]}
  if lv>0: cfg["potentials"]={22:lv}
  E.start_battle(cfg); E.state.player_crit=0; E.state.enemy_hp=1000
  print("lv",lv,"pending",E.state.first_attack_pending,"lvl",E.modifiers.lv(22))
  var b=E.state.enemy_hp; E._execute_player_skill(2,E._skill_spec(2),E.rules[0]); print("dmg",b-E.state.enemy_hp)
 quit(0)
