extends SceneTree
func _initialize() -> void:
 var M=load("res://src/battle/battle_modifiers.gd"); var m=M.new(); m.setup({"potentials":{0:1,1:1,2:1,9:1,11:1}})
 print("lv0",m.lv(0),"has0",m.has(0)); print("spec",m.modify_skill(0,{"id":0,"hits":2,"hit_multipliers":[50,50],"energy_gain":10,"is_attack":true},null))
 quit(0)
