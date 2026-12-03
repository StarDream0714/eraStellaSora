extends SceneTree
func _initialize() -> void:
 var E=load("res://src/battle/battle_engine.gd"); var e=E.new()
 e.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0}]})
 e.state.enemy_hp=1000; e.state.enemy_max_hp=1000; e.state.toughness=1.0; e.state.toughness_remainder=0.0
 e._deal_enemy_damage(10,"player")
 e.state.staggered=true; e.state.stagger_recover_pending=true
 e._resolve_current_turn()
 print("T",e.state.toughness,"stag",e.state.staggered,"rec",e.state.stagger_recover_pending,"php",e.state.player_hp,"ehp",e.state.enemy_hp,"phase",e.state.phase)
 quit(0)
