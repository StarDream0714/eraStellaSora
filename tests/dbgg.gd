extends SceneTree
func _initialize()->void:
 var M=load("res://src/battle/battle_modifiers.gd").new(); M.setup({"potentials":{13:1}})
 var S=load("res://src/core/models/battle_state.gd").new(); S.current_rule_conditional=true
 print(M.damage_player(100,S,0), " lv",M.lv(13)," cond",S.current_rule_conditional," bonus",S.skill_damage_bonus)
 quit(0)
