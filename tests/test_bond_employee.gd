extends SceneTree

var n: int = 0
var fail: Array[String] = []
func ck(ok: bool, msg: String) -> void:
	n += 1
	if not ok: fail.append(msg); print("FAIL ", msg)

func _initialize() -> void:
	# favor 19 no patch
	var a = _eng({"bond_favor":19, "rules":[{"cond1":20,"skill_id":0}]})
	a.state.player_energy = 0
	ck(not a._try_response(0), "favor19 no patch")
	# favor20 deficit10 patch, deficit11 no
	var b = _eng({"bond_favor":20, "rules":[{"cond1":20,"skill_id":0}]})
	b.state.player_energy = 5; ck(b._try_response(0), "favor20 patch 10"); ck(b.state.player_energy==0, "patch clears")
	var c = _eng({"bond_favor":20, "rules":[{"cond1":20,"skill_id":0}]})
	c.state.player_energy = 4; ck(not c._try_response(0), "favor20 deficit11 no")
	# cap40 favor100
	var d = _eng({"bond_favor":100, "rules":[{"cond1":23,"skill_id":0}]})
	d.state.player_energy = 0; ck(d._try_response(3), "favor100 cap40")
	# ult cannot patch
	var e = _eng({"bond_favor":100, "rules":[{"cond1":20,"skill_id":3}]})
	e.state.player_energy = 0; ck(not e._try_response(0), "ult no patch")
	# #16 discounted cost
	var f = _eng({"bond_favor":20, "potentials":{16:3}, "rules":[{"cond1":23,"skill_id":0}]})
	f.state.player_energy = 15; ck(f._try_response(3), "cost discount then patch")
	# LV2 energy
	var g = _eng({"bond_favor":40}); ck(g.state.player_energy >= 20, "lv2 start +20")
	# LV3 guard and multi hit lock
	var h = _eng({"bond_favor":60})
	h.state.player_hp = 10; h.state.bond_guard_active_this_turn = false
	h._damage_player_hp(100, false); ck(h.state.player_hp == 1 and h.state.bond_guard_active_this_turn, "lv3 guard lethal")
	h._damage_player_hp(100, false); ck(h.state.player_hp == 1, "guard multi hit lock")
	# LV3 patch then guard shares
	var i = _eng({"bond_favor":60, "rules":[{"cond1":20,"skill_id":0}]})
	i.state.player_energy = 10; ck(i._try_response(0), "lv3 patch")
	i.state.player_hp = 10; i._damage_player_hp(100, false); ck(i.state.player_hp == 0, "lv3 share guard blocked")
	# LV4 separate both
	var j = _eng({"bond_favor":80, "rules":[{"cond1":20,"skill_id":0}]})
	j.state.player_energy = 10; ck(j._try_response(0), "lv4 patch")
	j.state.player_hp = 10; j._damage_player_hp(100, false); ck(j.state.player_hp == 1, "lv4 guard after patch")
	# LV5 command 2
	var k = _eng({"bond_favor":100}); ck(k.state.command_points == 2, "lv5 command2")
	# employee 24 command heal / response heal / #23 half
	var l = _eng({"potentials":{24:1}, "bond_favor":0, "rules":[{"cond1":20,"skill_id":0}]})
	l.state.player_hp = 100; l._apply_command(1); ck(l.state.player_hp == 157, "24 command heal14")
	var l2 = _eng({"potentials":{24:1}, "rules":[{"cond1":20,"skill_id":0}]})
	l2.state.player_hp=100; l2.state.player_energy=20; l2._try_response(0); ck(l2.state.player_hp == 136, "24 first response heal9")
	var l3 = _eng({"potentials":{24:1,23:1}, "rules":[{"cond1":20,"skill_id":0}]})
	l3.state.player_hp=100; l3.state.player_energy=20; l3._try_response(0); ck(l3.state.player_hp < 136, "24 heal half with 23")
	# ult1 shield + payload
	var m = _eng({"employee_ult_id":1}); ck(m.state.player_shield == 49, "ult1 shield12")
	var m2 = _eng({"employee_ult_id":1}); m2.state.enemy_hp=1; m2._finish("VICTORY"); ck(int(m2.state.battle_end_payload.get("post_battle_heal_pct",0))==12, "ult1 payload")
	# 25 response
	var p25 = _eng({"potentials":{25:1}, "rules":[{"cond1":20,"skill_id":0}]})
	p25.state.player_energy=20; p25._try_response(0); ck(p25.state.bonus_coins==35, "25 coins")
	p25.state.player_energy=100; var c0=p25.state.bonus_coins; p25._try_response(0); ck(p25.state.bonus_coins==c0, "25 coins once")
	# 26 turn loss/energy and ult payload
	var p26 = _eng({"potentials":{26:1}})
	p26.state.player_hp=100; p26.state.player_energy=0; p26.apply_turn_start_modifiers(); ck(p26.state.player_hp==95 and p26.state.player_energy==15, "26 turn cost/gain")
	var p26b = _eng({"potentials":{26:1,19:1}}); p26b.state.player_hp=60; p26b.state.player_max_hp=300; p26b.state.player_shield=0; p26b.state.command_points=0; p26b.apply_turn_start_modifiers(); ck(p26b.state.player_shield==18, "26 self triggers 19")
	var p26c = _eng({"employee_ult_id":3}); p26c.state.enemy_hp=1; p26c._finish("VICTORY"); ck(int(p26c.state.battle_end_payload.get("post_battle_heal_pct",0))==10, "ult3 payload")
	# 27 fully seen command / enemy rule energy / ult atk reduce
	var p27 = _eng({"potentials":{27:1}, "enemy_fully_seen":true}); ck(p27.state.command_points==2, "27 seen +1")
	var p27b = _eng({"potentials":{27:1}}); ck(p27b.state.command_points==1, "27 unseen no +1")
	var p27c = _eng({"potentials":{27:1}}); p27c.state.player_energy=0; p27c.state.turn=3; p27c._enemy_rule_defs=[{"cond_type":2,"action_id":0,"cd":0}]; p27c.state.enemy_rule_cd.clear(); p27c.state.enemy_rule_cd.append(0); p27c._pick_enemy_rule(); ck(p27c.state.player_energy>=20, "27 rule energy")
	# memory / temp
	var mem = _eng({"memory_seen_count":4}); ck(mem.modifiers.memory_bonus()==20, "memory 20")
	ck(mem.modifiers.damage_player(100,mem.state,0) >= 120, "memory damage")
	var ms = _eng({"memory_seen_count":4,"memory_sealed":true}); ck(ms.modifiers.memory_bonus()==0, "memory sealed")
	var tmp = _eng({"temp_dmg_bonus_pct":15}); ck(tmp.modifiers.damage_player(100,tmp.state,0)==115, "temp +15")
	# extra simple passives
	var ultra = _eng({"employee_ult_id":4}); ultra.state.enemy_atk=100; var raw=ultra._enemy_damage(100,0,false); ck(raw < 100, "ult4 atk down")
	var bonds = _eng({"bond_favor":80}); ck(bonds.modifiers.bond_lv==4, "favor derive lv4")
	var lv55 = _eng({"bond_favor":100, "bond_lv":5}); ck(lv55.state.command_points==2, "explicit bond lv5")

	for pair in [[19,0],[20,1],[40,2],[60,3],[80,4],[100,5]]:
		var bd = _eng({"bond_favor":pair[0]}); ck(bd.modifiers.bond_lv==pair[1], "favor derive %d" % pair[0])
	var r24 = _eng({"potentials":{24:1}, "rules":[{"cond1":20,"skill_id":0}]})
	r24.state.player_hp=100; r24.state.player_energy=100; r24._try_response(0); var h1=r24.state.player_hp; r24._try_response(0); ck(r24.state.player_hp==h1, "24 heal once")
	var r25e = _eng({"potentials":{25:1}, "rules":[{"cond1":20,"skill_id":0}]})
	r25e.state.player_energy=100; var e25=r25e.state.player_energy; r25e._try_response(0); ck(r25e.state.player_energy>=e25-15+20, "25 +20 energy")
	var u4 = _eng({"employee_ult_id":4, "rules":[{"cond1":20,"skill_id":0}]})
	u4.state.player_cd[1]=5; u4.state.player_energy=100; u4._try_response(0); ck(int(u4.state.player_cd[1])==4, "ult4 response cd")
	var ms2 = _eng({"memory_seen_count":4,"memory_sealed":true}); ck(ms2.modifiers.damage_player(100,ms2.state,0)==100, "sealed damage baseline")
	var ov = _eng({"player_hp":180,"player_max_hp":360,"player_atk":52}); ck(ov.state.player_hp==180 and ov.state.player_max_hp==360 and ov.state.player_atk==52, "panel override")
	var per2 = _eng({"enemy_id":5}); per2.state.turn=2; ck(per2._enemy_cond(2,0), "enemy5 every2")
	var per3 = _eng({"enemy_id":2}); per3.state.turn=2; ck(not per3._enemy_cond(2,0), "enemy2 not turn2")
	per3.state.turn=3; ck(per3._enemy_cond(2,0), "enemy2 turn3")

	# 员工第 3 章绝技链路：4 位员工 ult_unlocked 正确返回
	var emp_reg := EraDataRegistry.new()
	for _eid in range(1, 5):
		var _etw := TowerEngine.new(emp_reg, RandomNumberGenerator.new())
		_etw.start_new_run(_eid, 7)
		for _k in range(3): _etw.employee_system.enter(_etw.run, _etw.meta)
		var _eres := _etw.employee_system.apply(_etw.run, 1, _etw)
		ck(int(_eres.get("ult_unlocked", 0)) == _eid and _etw.run.employee_ult_id == _eid, "emp%d ult_unlocked == %d" % [_eid, _eid])
	# 波西亚：即时奖励详情返回（260 辉光币 + 1 枚随机未满秘纹）+ 商店 75 折
	var emp2_tw := TowerEngine.new(emp_reg, RandomNumberGenerator.new())
	emp2_tw.start_new_run(2, 7)
	for _k in range(3): emp2_tw.employee_system.enter(emp2_tw.run, emp2_tw.meta)
	var emp2_res := emp2_tw.employee_system.apply(emp2_tw.run, 2, emp2_tw)
	ck(int(emp2_res.get("ult_unlocked", 0)) == 2 and emp2_tw.run.employee_ult_id == 2, "emp2 ult_unlocked == 2")
	ck(int(emp2_res.get("ult_bonus_coins", 0)) == 260, "emp2 ult_bonus_coins == 260")
	ck(int(emp2_res.get("ult_bonus_chip_id", 0)) > 0, "emp2 ult_bonus_chip_id present")
	ck(emp2_tw.run.coins == 520, "emp2 chapter3 coins 520 (option + ult)")
	var shop2 := ShopSystem.new(emp_reg)
	var shop2_run := RunState.create(1, 2); shop2_run.employee_ult_id = 2
	shop2.begin_session(shop2_run)
	ck(shop2.discount_pct == 75, "emp2 shop 75 discount")
	# 珀尔娜：全攻击终伤 +25%（战后回血 10% 已在上面 ult3 payload 覆盖）
	var emp3_dmg := _eng({"employee_ult_id": 3})
	ck(emp3_dmg.modifiers.damage_player(100, emp3_dmg.state, 0) == 125, "emp3 +25% final damage")

	print("CHECKS ", n, " FAILURES ", fail.size())
	if fail.is_empty(): print("BOND_EMPLOYEE_PASS"); quit(0)
	else: print("BOND_EMPLOYEE_FAIL"); quit(1)

func _eng(extra: Dictionary) -> BattleEngine:
	var e := BattleEngine.new()
	var cfg: Dictionary = {"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0}]}
	for k in extra: cfg[k]=extra[k]
	e.start_battle(cfg)
	return e
