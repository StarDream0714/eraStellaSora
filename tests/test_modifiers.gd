extends SceneTree

var fail: Array[String] = []
var n: int = 0

func ck(ok: bool, msg: String) -> void:
	n += 1
	if not ok: fail.append(msg); print("FAIL ", msg)

func _initialize() -> void:
	var M = load("res://src/battle/battle_modifiers.gd")
	var S = load("res://src/core/models/battle_state.gd")
	var m = M.new(); m.setup({"potentials": {0:1,3:1,9:1,10:1,11:1}})
	var st = S.new(); st.player_en_max = 190
	var sk = {"id":0,"name":"普攻","hits":2,"hit_multipliers":[50,50],"energy_gain":10,"is_attack":true}
	var a = m.modify_skill(0, sk, st)
	ck(a.hits == 3 and a.hit_multipliers.size() == 3, "core 0 skill override")
	ck(a.hit_multipliers[0] == 50, "core 0 50x3")
	var m4 = M.new(); m4.setup({"potentials": {4:1}})
	var b4 = m4.modify_skill(1, {"hits":1,"hit_multipliers":[100],"is_attack":true}, st)
	ck(int(b4.get("ignore_def_pct",0)) == 60, "core 4 pen")
	var m5 = M.new(); m5.setup({"potentials": {5:1}})
	var b = m5.modify_skill(1, {"hits":1,"hit_multipliers":[100],"is_attack":true}, st)
	ck(b.hits == 1 and b.hit_multipliers[0] == 240, "core 5 skill1")
	var m8 = M.new(); m8.setup({"potentials": {8:1}})
	var c = m8.modify_skill(2, {"hits":4,"hit_multipliers":[50,50,50,50],"energy_gain":60,"is_attack":true}, st)
	ck(c.energy_gain == 85 and c.hit_multipliers[0] == 65, "core 8 skill2")
	var d = m.modify_skill(3, {"hits":1,"hit_multipliers":[600],"is_attack":true}, st)
	ck(d.hit_multipliers[0] == 480, "core 11 ult")
	# start effects
	var s2 = S.new(); s2.player_en_max = 185; s2.player_hp = 300; s2.player_max_hp = 300
	m.start(s2)
	ck(s2.player_en_max == 115, "core 9+11 enmax")
	# general
	var g = M.new(); g.setup({"potentials": {16:3, 20:2, 22:3, 23:2}})
	ck(g.response_cost(40) == 25, "general 16 cost")
	var gs = S.new(); gs.player_en_max = 190; gs.player_energy = 0; gs.player_hp = 300; gs.player_max_hp = 300
	g.start(gs)
	ck(gs.player_energy == 90, "general 22 start energy")
	g.on_energy_overflow(gs, 100)
	ck(gs.player_shield == 60, "general 20 overflow shield")
	gs.player_hp = 100
	ck(g.player_atk(40, gs) == 56 and g.player_spd(10, gs) == 14, "general 23 low hp stats")
	# chip 4/6
	var em = load("res://src/battle/battle_engine.gd").new()
	em.start_battle({"enemy_id": 1, "seed": 2, "rules": [{"cond1": 0, "skill_id": 0, "chip_id": 4}]})
	var base = em._damage_player(100, 0)
	ck(base > 0, "chip4 executes")
	# bond/memory
	var bm = M.new(); bm.setup({"bond_lv":2,"bond_favor":50,"memory_seen_count":3,"memory_sealed":false})
	var bs = S.new(); bs.player_en_max = 190; bs.player_energy = 0
	bm.start(bs)
	ck(bs.player_energy == 20, "bond2 start energy")
	ck(bm.memory_bonus() == 15, "memory 3x5")
	bm.memory_sealed = true
	ck(bm.memory_bonus() == 0, "memory sealed")
	# 12 core potential checks
	var core := {}
	core[0] = M.new(); core[0].setup({"potentials": {0:1}})
	var cst: RefCounted = S.new(); cst.player_cd[1] = 3; cst.player_cd[2] = 2
	core[0].after_skill(0, cst, true)
	ck(int(cst.player_cd[1]) == 2, "core0 cd reduce")
	var e1 = load("res://src/battle/battle_engine.gd").new(); e1.start_battle({"enemy_id":1,"seed":1,"potentials":{1:1},"rules":[{"cond1":0,"skill_id":0}]})
	e1.state.player_energy = 0; e1.state.player_shield = 0
	e1._execute_player_skill(0, e1._skill_spec(0), e1.rules[0])
	ck(e1.state.player_energy >= 40 and e1.state.player_shield >= 20, "core1 energy/shield")
	var e2 = load("res://src/battle/battle_engine.gd").new(); e2.start_battle({"enemy_id":1,"seed":1,"potentials":{2:1},"rules":[{"cond1":0,"skill_id":0}]})
	var spec2 = e2.modifiers.modify_skill(0, e2._skill_spec(0), e2.state)
	ck(int(spec2.get("ignore_def_pct",0)) == 50 and spec2.hits == 1, "core2 pierce")
	var e3 = load("res://src/battle/battle_engine.gd").new(); e3.start_battle({"enemy_id":1,"seed":1,"potentials":{3:1},"rules":[{"cond1":0,"skill_id":1}]})
	e3._execute_player_skill(1, e3._skill_spec(1), e3.rules[0])
	ck(e3.state.field_turns == 2 and e3.modifiers.field_turns == 2, "core3 field")
	var e5 = load("res://src/battle/battle_engine.gd").new(); e5.start_battle({"enemy_id":1,"seed":1,"potentials":{5:1},"rules":[{"cond1":0,"skill_id":1}]})
	e5.state.player_shield = 100; e5.state.enemy_hp = 1000; e5._execute_player_skill(1, e5._skill_spec(1), e5.rules[0])
	ck(e5.state.player_shield == 0 and e5.state.enemy_hp < 1000, "core5 shield true damage")
	var e6 = load("res://src/battle/battle_engine.gd").new(); e6.start_battle({"enemy_id":1,"seed":1,"potentials":{6:1},"rules":[{"cond1":0,"skill_id":2}]})
	e6._execute_player_skill(2, e6._skill_spec(2), e6.rules[0])
	ck(e6.modifiers.next_response_cost_delta == -20 and e6.modifiers.next_response_amp == 25, "core6 response amp")
	var e7 = load("res://src/battle/battle_engine.gd").new(); e7.start_battle({"enemy_id":1,"seed":1,"potentials":{7:1},"rules":[{"cond1":0,"skill_id":2}]})
	e7._execute_player_skill(2, e7._skill_spec(2), e7.rules[0])
	ck(e7.state.player_shield >= 49, "core7 shield")
	var e8 = load("res://src/battle/battle_engine.gd").new(); e8.start_battle({"enemy_id":1,"seed":1,"potentials":{8:1},"rules":[{"cond1":0,"skill_id":2}]})
	e8.state.player_hp = 300; e8._execute_player_skill(2, e8._skill_spec(2), e8.rules[0])
	ck(e8.state.player_hp == 276 and e8.state.player_energy >= 85, "core8 self cost/energy")
	var e9 = load("res://src/battle/battle_engine.gd").new(); e9.start_battle({"enemy_id":1,"seed":1,"potentials":{9:1},"rules":[{"cond1":0,"skill_id":0}]})
	ck(e9.state.player_en_max == 155, "core9 enmax")
	e9.modifiers.on_enemy_hit(e9.state); ck(e9.state.flash_stacks == 1, "core9 flash")
	var e10 = load("res://src/battle/battle_engine.gd").new(); e10.start_battle({"enemy_id":1,"seed":1,"potentials":{10:1},"rules":[{"cond1":0,"skill_id":3}]})
	e10.state.player_cd[1] = 3; e10.state.player_energy = 0; e10._execute_player_skill(3, e10._skill_spec(3), e10.rules[0])
	ck(e10.state.player_energy == 60 and int(e10.state.player_cd[1]) == 0, "core10 retain/cd")
	var e11 = load("res://src/battle/battle_engine.gd").new(); e11.start_battle({"enemy_id":1,"seed":1,"potentials":{11:1},"rules":[{"cond1":0,"skill_id":3}]})
	ck(e11.state.player_en_max == 145, "core11 enmax")
	var s11 = e11.modifiers.modify_skill(3, e11._skill_spec(3), e11.state)
	ck(s11.hit_multipliers[0] == 480, "core11 mult")
	# chips
	var ch1 = load("res://src/battle/battle_engine.gd").new(); ch1.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":1}]})
	ch1.state.player_energy = 0; ch1._execute_player_skill(0, ch1._skill_spec(0), ch1.rules[0]); ck(ch1.state.player_energy >= 20, "chip1 energy")
	var ch5 = load("res://src/battle/battle_engine.gd").new(); ch5.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":5}]})
	ch5.state.current_chip = 5; var d5 = ch5._damage_player(100,0); ck(d5 > 0, "chip5 damage")
	var ch6 = load("res://src/battle/battle_engine.gd").new(); ch6.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":6}]})
	var s6 = ch6.modifiers.modify_skill(0, ch6._skill_spec(0), ch6.state); ck(s6.hit_multipliers[0] == 50, "chip6 base spec")
	var ch7 = load("res://src/battle/battle_engine.gd").new(); ch7.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":2,"chip_id":7}]})
	ch7.state.player_shield = 0; ch7._execute_player_skill(2, ch7._skill_spec(2), ch7.rules[0]); ck(ch7.state.player_shield >= 48, "chip7 shield")
	for cid in range(12):
		var cm = M.new(); cm.setup({"potentials": {cid:1}})
		var cs = S.new()
		var sp = cm.modify_skill(0, {"hits":1,"hit_multipliers":[100],"energy_gain":10,"is_attack":true}, cs)
		ck(sp.has("hit_multipliers"), "core id %d structured" % cid)
	var ch2 = load("res://src/battle/battle_engine.gd").new(); ch2.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":2}]})
	ch2.state.player_energy = 0; ch2._execute_player_skill(0, ch2._skill_spec(0), ch2.rules[0]); ck(ch2.state.chip2_used and ch2.state.player_energy >= 20, "chip2 double cast energy")
	var ch3 = load("res://src/battle/battle_engine.gd").new(); ch3.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":3}]})
	ch3.state.player_cd[0] = 1; ch3.state.player_hp = 100; var picked = ch3._pick_rule(); ck(picked != null and ch3.state.player_hp == 90, "chip3 force cd1 hp cost")
	# M1-B1 leftovers
	var e4 = load("res://src/battle/battle_engine.gd").new(); e4.start_battle({"enemy_id":1,"seed":1,"potentials":{4:1},"rules":[{"cond1":0,"skill_id":1}]})
	e4.state.enemy_atk_buff_turns = 2; e4.state.enemy_atk_buff_pct = 20; e4._execute_player_skill(1, e4._skill_spec(1), e4.rules[0])
	ck(e4.state.enemy_atk_buff_turns == 0, "core4 dispel")
	var e11b = load("res://src/battle/battle_engine.gd").new(); e11b.start_battle({"enemy_id":1,"seed":1,"potentials":{11:1},"rules":[{"cond1":0,"skill_id":3}]})
	e11b.state.player_hp = 100; e11b.state.player_energy = 150; e11b._responding = true
	e11b._execute_player_skill(3, e11b._skill_spec(3), e11b.rules[0]); e11b._responding = false
	ck(e11b.state.player_hp == 141, "core11 response heal 10% max hp")
	var e2m = load("res://src/battle/battle_engine.gd").new(); e2m.start_battle({"enemy_id":1,"seed":1,"potentials":{2:1},"rules":[{"cond1":0,"skill_id":0}]})
	e2m._execute_player_skill(0, e2m._skill_spec(0), e2m.rules[0]); ck(e2m.state.skill_damage_bonus == 30, "core2 next +30")
	var e6m = load("res://src/battle/battle_engine.gd").new(); e6m.start_battle({"enemy_id":1,"seed":1,"potentials":{6:1},"rules":[{"cond1":0,"skill_id":2}]})
	e6m._execute_player_skill(2, e6m._skill_spec(2), e6m.rules[0]); ck(e6m.modifiers.next_response_cost_delta == -20, "core6 respond -20")
	var e7m = load("res://src/battle/battle_engine.gd").new(); e7m.start_battle({"enemy_id":1,"seed":1,"potentials":{7:1},"rules":[{"cond1":0,"skill_id":2}]})
	e7m._execute_player_skill(2, e7m._skill_spec(2), e7m.rules[0]); ck(e7m.state.enemy_next_attack_reduce == 25, "core7 next attack -25")
	var e8m = load("res://src/battle/battle_engine.gd").new(); e8m.start_battle({"enemy_id":1,"seed":1,"potentials":{8:1},"rules":[{"cond1":0,"skill_id":2}]})
	e8m._execute_player_skill(2, e8m._skill_spec(2), e8m.rules[0]); ck(e8m.state.self_taken_up_turn == 15, "core8 self +15")
	var c5 = load("res://src/battle/battle_engine.gd").new(); c5.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":15,"chip_id":5}]})
	c5.state.current_chip = 5; c5._apply_player_utility(15, {}); ck(c5.state.player_shield >= 76, "chip5 shield +25")
	# generic potentials
	var g12 = load("res://src/battle/battle_modifiers.gd").new(); g12.setup({"potentials":{12:3},"disabled_rules":2})
	var st12 = load("res://src/core/models/battle_state.gd").new(); st12.player_hp=300; st12.player_max_hp=300
	ck(g12.damage_player(100, st12, 0) == 130, "generic12 lv3 +30")
	var g13 = load("res://src/battle/battle_modifiers.gd").new(); g13.setup({"potentials":{13:3}})
	var st13 = load("res://src/core/models/battle_state.gd").new(); st13.current_rule_conditional=false
	ck(g13.damage_player(100, st13, 0) == 85, "generic13 unconditional -15")
	st13.current_rule_conditional=true; ck(g13.damage_player(100, st13, 0) == 115, "generic13 conditional +15")
	var g14 = load("res://src/battle/battle_modifiers.gd").new(); g14.setup({"potentials":{14:2}})
	var st14 = load("res://src/core/models/battle_state.gd").new(); st14.current_rule_index=0; st14.player_hp=300; st14.player_max_hp=300
	st14.skill_damage_bonus=0; ck(g14.damage_player(100, st14, 0) == 120, "generic14 slot0 +20")
	var g15 = load("res://src/battle/battle_modifiers.gd").new(); g15.setup({"potentials":{15:3}})
	var st15 = load("res://src/core/models/battle_state.gd").new(); st15.player_en_max=190; st15.player_energy=0; g15.last_skill_id=1
	g15.after_skill(2, st15, true); ck(st15.player_energy == 15, "generic15 +15")
	var g16 = load("res://src/battle/battle_modifiers.gd").new(); g16.setup({"potentials":{16:3}})
	ck(g16.response_cost(40) == 25, "generic16 -15")
	var g18 = load("res://src/battle/battle_modifiers.gd").new(); g18.setup({"potentials":{18:3}})
	var st18 = load("res://src/core/models/battle_state.gd").new(); st18.player_cd[1]=5; g18.on_command(st18); ck(st18.player_cd[1]==2, "generic18 cd -3")
	var e19 = load("res://src/battle/battle_engine.gd").new(); e19.start_battle({"enemy_id":1,"seed":1,"potentials":{19:3}})
	e19.state.player_hp=60; e19.state.player_max_hp=300; e19.state.command_points=0; e19._check_low_hp_triggers(); ck(e19.state.player_shield==54 and e19.state.command_points==1, "generic19 shield/point")
	var g20 = load("res://src/battle/battle_modifiers.gd").new(); g20.setup({"potentials":{20:2}})
	var st20 = load("res://src/core/models/battle_state.gd").new(); st20.player_shield=0
	ck(g20.on_energy_overflow(st20,100)==40 and st20.player_shield==60, "generic20 overflow shield")
	var g21 = load("res://src/battle/battle_modifiers.gd").new(); g21.setup({"potentials":{21:3}})
	var st21 = load("res://src/core/models/battle_state.gd").new(); st21.player_energy=0; st21.player_en_max=190; g21.on_shield_absorb(100, st21); ck(st21.player_energy==60, "generic21 shield to energy")
	var g23 = load("res://src/battle/battle_modifiers.gd").new(); g23.setup({"potentials":{23:3}})
	var st23 = load("res://src/core/models/battle_state.gd").new(); st23.player_hp=100; st23.player_max_hp=300
	ck(g23.player_atk(40, st23)==64 and g23.player_spd(10, st23)==16, "generic23 stats +60")
	# LV1/LV3 matrix for generic 12,13,14,15,16,18,20,21,22,23
	for lv in [1,3]:
		var gm = load("res://src/battle/battle_modifiers.gd").new()
		var sm = load("res://src/core/models/battle_state.gd").new()
		gm.setup({"potentials":{12:lv},"disabled_rules":2}); sm.player_hp=300; sm.player_max_hp=300
		ck(gm.damage_player(100,sm,0) == 100 + 10*lv, "g12 lv%d" % lv)
		gm.setup({"potentials":{13:lv}}); sm.current_rule_conditional=true
		ck(gm.damage_player(100,sm,0) == 100 + 5*lv, "g13 lv%d" % lv)
		gm.setup({"potentials":{14:lv}}); sm.current_rule_index=0; sm.current_rule_conditional=false
		ck(gm.damage_player(100,sm,0) == 100 + 10*lv, "g14 lv%d" % lv)
		gm.setup({"potentials":{15:lv}}); sm.player_energy=0; sm.player_en_max=190; gm.last_skill_id=1
		gm.after_skill(2,sm,true); ck(sm.player_energy == 5*lv, "g15 lv%d" % lv)
		gm.setup({"potentials":{16:lv}}); ck(gm.response_cost(40) == 40 - 5*lv, "g16 lv%d" % lv)
		gm.setup({"potentials":{18:lv}}); sm.player_cd[1]=5; gm.on_command(sm); ck(int(sm.player_cd[1]) == 5-lv, "g18 lv%d" % lv)
		gm.setup({"potentials":{20:lv}}); sm.player_shield=0
		var waste = gm.on_energy_overflow(sm,100)
		ck(sm.player_shield == 30*lv and waste == 100 - 30*lv, "g20 lv%d" % lv)
		gm.setup({"potentials":{21:lv}}); sm.player_energy=0; sm.player_en_max=300; gm.on_shield_absorb(100,sm); ck(sm.player_energy == 20*lv, "g21 lv%d" % lv)
		gm.setup({"potentials":{22:lv}}); sm.player_energy=0; sm.player_en_max=300; sm.player_hp=300; sm.player_max_hp=300
		gm.start(sm); ck(sm.player_energy == 30*lv, "g22 lv%d" % lv)
		gm.setup({"potentials":{23:lv}}); sm.player_hp=100; sm.player_max_hp=300
		ck(gm.player_atk(40,sm) == 40 + 8*lv, "g23 lv%d" % lv)
	var e19a = load("res://src/battle/battle_engine.gd").new(); e19a.start_battle({"enemy_id":1,"seed":1,"potentials":{19:1}})
	e19a.state.player_hp=60; e19a.state.player_max_hp=300; e19a.state.command_points=0; e19a._check_low_hp_triggers(); ck(e19a.state.player_shield==18 and e19a.state.command_points==1, "generic19 lv1")
	# end-to-end #22 and chip6
	var base22 = load("res://src/battle/battle_engine.gd").new(); base22.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":2}]})
	base22.state.player_crit=0; base22.state.enemy_hp=1000; var eb0=base22.state.enemy_hp; base22._execute_player_skill(2,base22._skill_spec(2),base22.rules[0]); var d0=eb0-base22.state.enemy_hp
	var lv22 = load("res://src/battle/battle_engine.gd").new(); lv22.start_battle({"enemy_id":1,"seed":1,"potentials":{22:3},"rules":[{"cond1":0,"skill_id":2}]})
	lv22.state.player_crit=0; lv22.state.enemy_hp=1000; var eb1=lv22.state.enemy_hp; lv22._execute_player_skill(2,lv22._skill_spec(2),lv22.rules[0]); var d1=eb1-lv22.state.enemy_hp
	ck(d1 > d0, "endtoend 22 first attack")
	ck(not lv22.state.first_attack_pending, "endtoend 22 consumed")
	var c6 = load("res://src/battle/battle_engine.gd").new(); c6.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":2,"chip_id":6}]})
	c6.state.player_crit=0; c6.state.enemy_def=10; c6.state.enemy_hp=1000; var eb2=c6.state.enemy_hp; c6._execute_player_skill(2,c6._skill_spec(2),c6.rules[0]); var d6=eb2-c6.state.enemy_hp
	ck(d6 == 156, "endtoend chip6 156")
	ck(d6 > d0, "endtoend chip6 greater base")
	# pipeline end-to-end checks
	var h23 = load("res://src/battle/battle_engine.gd").new(); h23.start_battle({"enemy_id":1,"seed":1,"potentials":{23:1},"rules":[{"cond1":0,"skill_id":20}]})
	h23.state.player_hp=100; h23.state.player_max_hp=300; h23._execute_player_skill(20,h23._skill_spec(20),h23.rules[0]); ck(h23.state.player_hp==133, "e2e 23 heal half 22%")
	ck(h23.modifiers.player_spd(10,h23.state)==12, "e2e 23 low speed +20")
	var h0 = load("res://src/battle/battle_engine.gd").new(); h0.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":20}]})
	h0.state.player_hp=100; h0.state.player_max_hp=300; h0._execute_player_skill(20,h0._skill_spec(20),h0.rules[0]); ck(h0.state.player_hp==166, "e2e 20 heal base 22%")
	var s12 = load("res://src/battle/battle_engine.gd").new(); s12.start_battle({"enemy_id":1,"seed":1,"potentials":{12:1},"disabled_rules":6,"rules":[{"cond1":0,"skill_id":15}]})
	s12.state.player_shield=0; s12._execute_player_skill(15,s12._skill_spec(15),s12.rules[0]); ck(s12.state.player_shield==79, "e2e 12 shield +30")
	var s14 = load("res://src/battle/battle_engine.gd").new(); s14.start_battle({"enemy_id":1,"seed":1,"potentials":{14:1},"rules":[{"cond1":0,"skill_id":15}]})
	s14.state.player_shield=0; s14._execute_player_skill(15,s14._skill_spec(15),s14.rules[0]); ck(s14.state.player_shield==67, "e2e 14 shield +10")
	var p19 = load("res://src/battle/battle_engine.gd").new(); p19.start_battle({"enemy_id":1,"seed":1,"potentials":{19:1},"rules":[{"cond1":0,"skill_id":0}]})
	p19.state.player_hp=100; p19.state.player_max_hp=300; p19.state.player_shield=0; p19.state.command_points=0; p19._damage_player_self(20)
	ck(p19.state.player_shield==18 and p19.state.command_points==1, "e2e 19 self damage trigger")
	var c17 = load("res://src/battle/battle_engine.gd").new(); c17.start_battle({"enemy_id":1,"seed":1,"potentials":{17:1},"rules":[{"cond1":0,"skill_id":0}]})
	c17.state.player_crit=0; c17.modifiers.seize_ready=true; c17.state.enemy_def=0; var before17=c17.state.enemy_hp; c17._execute_player_skill(0,c17._skill_spec(0),c17.rules[0]); ck(c17.state.enemy_hp < before17 and not c17.modifiers.seize_ready, "e2e 17 seize crit")
	var r7 = load("res://src/battle/battle_engine.gd").new(); r7.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0}]})
	r7.state.enemy_next_attack_reduce=25; var raw7=r7._enemy_damage(100,0,false); var tak7=r7.modifiers.damage_taken(raw7,r7.state); ck(tak7 < raw7, "e2e 7 attack reduce")
	var r8 = load("res://src/battle/battle_engine.gd").new(); r8.start_battle({"enemy_id":1,"seed":1,"potentials":{8:1},"rules":[{"cond1":0,"skill_id":0}]})
	r8.state.self_taken_up_turn=15; var raw8=r8._enemy_damage(100,0,false); ck(r8.modifiers.damage_taken(raw8,r8.state) > raw8, "e2e 8 self taken up")
	var eg15 = load("res://src/battle/battle_engine.gd").new(); eg15.start_battle({"enemy_id":1,"seed":1,"potentials":{15:1},"rules":[{"cond1":0,"skill_id":0}]})
	eg15.state.player_energy=0; eg15.modifiers.last_skill_id=0; eg15._execute_player_skill(0,eg15._skill_spec(0),eg15.rules[0]); ck(eg15.state.player_energy==10, "e2e 15 same skill no bonus")
	var ch5h = load("res://src/battle/battle_engine.gd").new(); ch5h.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":20,"chip_id":5}]})
	ch5h.state.player_hp=100; ch5h.state.player_max_hp=300; ch5h._execute_player_skill(20,ch5h._skill_spec(20),ch5h.rules[0]); ck(ch5h.state.player_hp==182, "e2e chip5 heal +25")
	var c4a = load("res://src/battle/battle_engine.gd").new(); c4a.start_battle({"enemy_id":1,"seed":1,"potentials":{4:1},"rules":[{"cond1":0,"skill_id":1}]})
	c4a.state.player_crit=0; c4a.state.enemy_def=0; c4a.state.enemy_atk_buff_turns=2; var b4a=c4a.state.enemy_hp; c4a._execute_player_skill(1,c4a._skill_spec(1),c4a.rules[0]); var d4a=b4a-c4a.state.enemy_hp
	var c4b = load("res://src/battle/battle_engine.gd").new(); c4b.start_battle({"enemy_id":1,"seed":1,"potentials":{4:1},"rules":[{"cond1":0,"skill_id":1}]})
	c4b.state.player_crit=0; c4b.state.enemy_def=0; var b4b=c4b.state.enemy_hp; c4b._execute_player_skill(1,c4b._skill_spec(1),c4b.rules[0]); var d4b=b4b-c4b.state.enemy_hp
	ck(d4a > d4b, "e2e 4 buff damage +45")
	var c6a = load("res://src/battle/battle_engine.gd").new(); c6a.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0}]})
	c6a.state.player_crit=0; c6a.state.enemy_def=0; var b6a=c6a.state.enemy_hp; c6a.state.response_amp=25; c6a._execute_player_skill(0,c6a._skill_spec(0),c6a.rules[0]); var d6a=b6a-c6a.state.enemy_hp
	var c6b = load("res://src/battle/battle_engine.gd").new(); c6b.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0}]})
	c6b.state.player_crit=0; c6b.state.enemy_def=0; var b6b=c6b.state.enemy_hp; c6b._execute_player_skill(0,c6b._skill_spec(0),c6b.rules[0]); var d6b=b6b-c6b.state.enemy_hp
	ck(d6a > d6b, "e2e 6 response amp damage")
	var sw = load("res://src/battle/battle_engine.gd").new(); sw.start_battle({"enemy_id":1,"seed":1,"potentials":{15:1},"rules":[{"cond1":0,"skill_id":0}]})
	sw.state.player_energy=0; sw.modifiers.last_skill_id=1; sw._execute_player_skill(0,sw._skill_spec(0),sw.rules[0]); ck(sw.state.player_energy==15, "e2e 15 switch +5")
	var e18 = load("res://src/battle/battle_engine.gd").new(); e18.start_battle({"enemy_id":1,"seed":1,"potentials":{18:1},"rules":[{"cond1":0,"skill_id":0}]})
	e18.state.player_cd[1]=3; e18._apply_command(1); ck(int(e18.state.player_cd[1])==2, "e2e 18 command cd")
	var e19e = load("res://src/battle/battle_engine.gd").new(); e19e.start_battle({"enemy_id":1,"seed":1,"potentials":{19:1},"rules":[{"cond1":0,"skill_id":0}]})
	e19e.state.player_hp=80; e19e.state.player_max_hp=300; e19e.state.player_shield=0; e19e._check_low_hp_triggers(); ck(e19e.state.player_shield==18, "e2e 19 low hp")
	var c2r = load("res://src/battle/battle_engine.gd").new(); c2r.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":20,"skill_id":0,"chip_id":2}]})
	c2r.state.player_energy=15; c2r._try_response(0); ck(c2r.state.player_energy==0, "e2e chip2 response one cost")
	var c3n = load("res://src/battle/battle_engine.gd").new(); c3n.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":3}]})
	c3n.state.player_cd[0]=2; c3n.state.player_hp=100; var pk=c3n._pick_rule(); ck(pk==null and c3n.state.player_hp==100, "e2e chip3 cd2 no force")
	var sp14 = load("res://src/battle/battle_engine.gd").new(); sp14.start_battle({"enemy_id":1,"seed":1,"potentials":{14:1},"rules":[{"cond1":0,"skill_id":0}]})
	ck(sp14.modifiers.slot1_used == 0, "e2e 14 unused initial")
	var c5a = load("res://src/battle/battle_engine.gd").new(); c5a.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0,"chip_id":5}]})
	c5a.state.player_crit=0; c5a.state.enemy_def=0; c5a.state.current_chip=5; var b5a=c5a.state.enemy_hp; c5a._execute_player_skill(0,c5a._skill_spec(0),c5a.rules[0]); ck(c5a.state.enemy_hp < b5a, "e2e chip5 damage")
	var c22 = load("res://src/battle/battle_engine.gd").new(); c22.start_battle({"enemy_id":1,"seed":1,"potentials":{22:1},"rules":[{"cond1":0,"skill_id":0}]})
	c22.state.first_attack_pending=false; c22.state.player_crit=0; c22.state.enemy_def=0; var b22=c22.state.enemy_hp; c22._execute_player_skill(0,c22._skill_spec(0),c22.rules[0]); ck(c22.state.enemy_hp < b22, "e2e 22 consumed no bonus")
	# ---- Batch 2 regression: core 3 雷域 field damage + lethal finishing blow
	var ly = load("res://src/battle/battle_engine.gd").new(); ly.start_battle({"enemy_id":1,"seed":1,"potentials":{3:1},"rules":[{"cond1":0,"skill_id":20}]})
	ly.state.player_crit=0; ly.state.player_spd=10; ly.state.enemy_spd=9; ly.state.toughness=999999; ly.state.toughness_remainder=0
	ly._execute_player_skill(1,ly._skill_spec(1),ly.rules[0])
	ck(ly.state.field_turns==2, "core3 leiyu field active")
	ly.state.enemy_hp=1000; ly.state.enemy_max_hp=1000
	var ly_before:int = ly.state.enemy_hp
	ly._resolve_current_turn()
	var ly_field = null
	for ev in ly.state.battle_log:
		if str(ev.type)=="FIELD_DAMAGE": ly_field = ev
	ck(ly_field != null, "core3 leiyu FIELD_DAMAGE event")
	var ly_expect:int = ly.state.player_atk * 150 / 100
	ck(ly_field != null and int((ly_field.data as Dictionary).get("damage",0))==ly_expect, "core3 leiyu field damage = atk*150/100")
	ck(ly_before - ly.state.enemy_hp == ly_expect, "core3 leiyu enemy hp drop")
	var ly2 = load("res://src/battle/battle_engine.gd").new(); ly2.start_battle({"enemy_id":1,"seed":1,"potentials":{3:1},"rules":[{"cond1":0,"skill_id":20}]})
	ly2.state.player_crit=0; ly2.state.player_spd=10; ly2.state.enemy_spd=9; ly2.state.toughness=999999; ly2.state.toughness_remainder=0
	ly2._execute_player_skill(1,ly2._skill_spec(1),ly2.rules[0])
	ly2.state.enemy_hp=10
	ly2._resolve_current_turn()
	ck(ly2.state.enemy_hp==0 and str(ly2.state.phase)=="VICTORY", "core3 leiyu lethal -> VICTORY")
	# ---- Batch 2 regression: gen 23 背水一战 DEF must feed _enemy_damage
	var d23low = load("res://src/battle/battle_engine.gd").new(); d23low.start_battle({"enemy_id":1,"seed":1,"potentials":{23:3},"rules":[{"cond1":0,"skill_id":0}]})
	d23low.state.player_hp=100; d23low.state.player_max_hp=500
	var d23low_raw:int = d23low._enemy_damage(100,0,false)
	var d23full = load("res://src/battle/battle_engine.gd").new(); d23full.start_battle({"enemy_id":1,"seed":1,"potentials":{23:3},"rules":[{"cond1":0,"skill_id":0}]})
	d23full.state.player_hp=500; d23full.state.player_max_hp=500
	var d23full_raw:int = d23full._enemy_damage(100,0,false)
	ck(d23low.modifiers.player_def(10,d23low.state)==16, "gen23 low hp def +60%")
	ck(d23low_raw < d23full_raw, "gen23 low hp takes less damage (def applied)")
	# ---- v0.9.7 targeted regression: retry / cross-battle reset of per-battle effects
	var te_rng := RandomNumberGenerator.new()
	te_rng.seed = 101
	var te := TowerEngine.new(EraDataRegistry.new(), te_rng)
	te.meta = MetaProfile.new()
	te.start_new_run(2, 101, "xiaohe")
	te.current_enemy_id = 1
	te._enter_prep()
	te.run.potentials = {14: 1, 15: 1, 17: 1, 19: 2, 22: 1, 24: 1, 25: 1}
	te.run.favor = 80; te.run.recalc_bond()
	te.run.gambit_rules[0].cond1 = 20; te.run.gambit_rules[0].skill_id = 0; te.run.gambit_rules[0].chip_id = 2
	te.run.gambit_rules[1].cond1 = 0; te.run.gambit_rules[1].skill_id = 1
	te.start_battle()
	var be: BattleEngine = te.battle_engine
	# Trigger all once-per-battle flags during attempt 1
	be.state.player_hp = 200; be.state.player_max_hp = 500; be.state.player_shield = 0; be.state.command_points = 0
	be._damage_player_self(60) # drops to 140 <= 150 (30%) -> triggers 重整旗鼓
	ck(be.modifiers.low_hp_triggered and be.state.command_points == 1 and be.state.player_shield == 60, "retry attempt1 gen19 triggers")
	ck(be.modifiers.try_bond_patch(10), "retry attempt1 bond_patch triggers")
	ck(be.modifiers.try_bond_guard(), "retry attempt1 bond_guard triggers")
	be.modifiers.slot1_used = 1; be.modifiers.last_skill_id = 1; be.modifiers.seize_ready = true; be.modifiers.field_turns = 2
	be.state.player_energy = 50
	ck(be._try_response(0), "retry attempt1 response triggers emp24/emp25/chip2")
	ck(be.state.first_response_done and be.state.bonus_coins == 35 and be.state.chip2_used, "retry attempt1 response state set")
	# Force defeat and retry battle
	be.state.player_hp = 0; be.state.finish("DEFEAT"); te._finish_battle()
	ck(te.run.phase == "BATTLE_DEFEAT", "retry entered BATTLE_DEFEAT")
	te.retry_battle()
	ck(te.run.phase == "BATTLE_PREP", "retry returned to BATTLE_PREP")
	te.start_battle()
	# Every per-battle flag must be freshly reset on retry!
	ck(not be.modifiers.low_hp_triggered, "retry resets gen19 low_hp_triggered")
	ck(not be.modifiers.bond_patch_used and not be.modifiers.bond_guard_used, "retry resets bond_patch & bond_guard")
	ck(be.modifiers.slot1_used == 0 and be.modifiers.last_skill_id == -1, "retry resets slot1_used & last_skill_id")
	ck(not be.modifiers.seize_ready and be.modifiers.field_turns == 0, "retry resets seize_ready & field_turns")
	ck(not be.state.first_response_done and be.state.bonus_coins == 0 and not be.state.chip2_used, "retry resets response/coins/chip2")
	ck(be.state.first_attack_pending, "retry resets gen22 first_attack_pending")
	# Confirm 重整旗鼓 & 羁绊守护 actually fire AGAIN on retry (even when lethal hit triggers 羁绊守护!)
	be.state.player_hp = 200; be.state.player_max_hp = 500; be.state.player_shield = 0; be.state.command_points = 0
	be._damage_player_hp(999, true)
	ck(be.state.player_hp == 1 and be.modifiers.bond_guard_used, "retry bond_guard locks 1 HP again")
	ck(be.modifiers.low_hp_triggered and be.state.command_points == 1 and be.state.player_shield == 60, "retry gen19 triggers again on bond_guard drop")
	be.state.player_energy = 50
	ck(be._try_response(0) and be.state.bonus_coins == 35, "retry emp24/emp25 response fires again cleanly")
	# ---- v0.9.9 Phase A: 【空与花之诗】chip 3 force cast boundaries
	var c3a = load("res://src/battle/battle_engine.gd").new()
	c3a.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":1,"chip_id":3}]})
	c3a.state.player_cd[1] = 1; c3a.state.player_hp = 100; c3a.state.player_max_hp = 300
	c3a.state.enemy_hp = 99999; c3a.state.enemy_max_hp = 99999
	c3a.events.clear(); c3a._player_act()
	var c3a_sid := -1
	for ev in c3a.events:
		if str(ev.type) == "PLAYER_SKILL": c3a_sid = int(ev.data.get("skill_id", -1))
	ck(c3a.state.player_hp == 90 and c3a_sid == 1 and int(c3a.state.player_cd.get(1, 0)) == 3, "chip3 active cd1 pays hp and casts target skill")
	var c3u = load("res://src/battle/battle_engine.gd").new()
	c3u.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":3,"chip_id":3}]})
	c3u.state.player_cd[3] = 1; c3u.state.player_hp = 100; c3u.state.player_energy = 0
	ck(c3u._pick_rule() == null and c3u.state.player_hp == 100 and int(c3u.state.player_cd[3]) == 1, "chip3 ult cd1 low energy no hp cost")
	var c3h = load("res://src/battle/battle_engine.gd").new()
	c3h.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":1,"chip_id":3}]})
	c3h.state.player_cd[1] = 1; c3h.state.player_hp = 1
	ck(c3h._pick_rule() == null and c3h.state.player_hp == 1 and int(c3h.state.player_cd[1]) == 1, "chip3 1 hp no force cast")
	var c3r = load("res://src/battle/battle_engine.gd").new()
	c3r.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":20,"skill_id":1,"chip_id":3}]})
	c3r.state.player_cd[1] = 1; c3r.state.player_hp = 100; c3r.state.player_energy = 0
	var c3r_ok: bool = c3r._try_response(0)
	ck(not c3r_ok and c3r.state.player_hp == 100 and int(c3r.state.player_cd[1]) == 1, "chip3 response cd1 low energy no hp cost")
	var c3r2 = load("res://src/battle/battle_engine.gd").new()
	c3r2.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":20,"skill_id":1,"chip_id":3}]})
	c3r2.state.player_cd[1] = 1; c3r2.state.player_hp = 100; c3r2.state.player_max_hp = 300
	c3r2.state.player_energy = 100; c3r2.state.enemy_hp = 99999; c3r2.state.enemy_max_hp = 99999
	c3r2.events.clear(); var c3r2_ok: bool = c3r2._try_response(0)
	var c3r2_sid := -1
	for ev in c3r2.events:
		if str(ev.type) == "PLAYER_SKILL": c3r2_sid = int(ev.data.get("skill_id", -1))
	ck(c3r2_ok and c3r2.state.player_hp == 90 and c3r2_sid == 1 and int(c3r2.state.player_cd.get(1, 0)) >= 1, "chip3 response cd1 enough energy pays hp and casts")
	print("CHECKS ", n, " FAILURES ", fail.size())
	if fail.is_empty():
		print("MODIFIERS_TESTS_PASS"); quit(0)
	else:
		print("MODIFIERS_TESTS_FAIL"); quit(1)
