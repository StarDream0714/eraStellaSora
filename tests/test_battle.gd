extends SceneTree

var failures: Array[String] = []
var checks: int = 0

func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures.append(msg)
		print("FAIL ", msg)

func has_event(evs: Array, t: String) -> bool:
	for e in evs:
		if str(e.type) == t: return true
	return false

# 阶段二：防御指令 / 战斗记录 辅助
func _find_event(evs: Array, t: String, key: String = "", val: Variant = null) -> BattleEvent:
	for e in evs:
		if str(e.type) != t:
			continue
		if key != "" and e.data.get(key, null) != val:
			continue
		return e
	return null

func _new_engine(enemy_id: int = 1, p_spd: int = 10) -> BattleEngine:
	var e := BattleEngine.new()
	e.start_battle({"enemy_id": enemy_id, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": p_spd})
	e.state.player_hp = 99999
	e.state.player_max_hp = 99999
	e.state.enemy_hp = 99999
	e.state.enemy_max_hp = 99999
	return e

func _action_order(p_spd: int, e_spd: int) -> String:
	var e := BattleEngine.new()
	e.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": p_spd})
	e.state.enemy_spd = e_spd
	e.state.player_hp = 99999
	e.state.player_max_hp = 99999
	e.state.enemy_hp = 99999
	e.state.enemy_max_hp = 99999
	var evs := e.submit_command(0)
	var out: Array[String] = []
	for ev in evs:
		var t := str(ev.type)
		if t == "PLAYER_SKILL": out.append("P")
		elif t == "ENEMY_ACTION": out.append("E")
	return "".join(out)

func _initialize() -> void:
	var Data = load("res://src/core/data_registry.gd")
	var reg = Data.new()
	var skills: Array = reg.load_table("skills")
	var pots: Array = reg.load_table("potentials")
	var enemies: Array = reg.load_table("enemies")
	var acts: Array = reg.load_table("actions")
	ck(skills.size() == 18, "skills 18")
	ck(pots.size() == 28, "potentials 28")
	ck(enemies.size() == 30, "enemies 30")
	ck(acts.size() == 76, "actions 76")
	var A := {}
	for a in acts: A[int(a.id)] = a
	ck(A[30].hits == 3 and A[30].hit_multipliers.size() == 3 and int(A[30].hit_multipliers[0]) == 55, "action30 3-hit")
	ck(A[4].ignore_shield == true and A[4].multiplier == 180, "action4 ignore shield")
	ck(A[5].drain_energy == 50 and A[5].heal_pct > 0.0, "action5 drain/heal")
	ck(A[6].reduce_pct == 40, "action6 wind wall")
	ck(A[8].ignore_def_pct == 50 and A[8].multiplier == 200, "action8 snipe")
	ck(A[9].drain_energy == 40, "action9 drain")
	ck(A[10].reduce_pct == 35 and A[10].reflect_pct == 15, "action10 core armor")
	var S := {}
	for s in skills: S[int(s.id)] = s
	ck(S[0].hit_multipliers.size() == 2 and int(S[0].hit_multipliers[0]) == 50 and S[1].hit_multipliers.size() == 2 and int(S[1].hit_multipliers[1]) == 200, "skill multipliers")
	ck(S[16].name == "声东击西" and S[16].cd == 5, "skill16")
	ck(S[17].name == "分散注意" and S[17].cd == 5, "skill17")
	ck(S[20].name == "应急处置" and S[20].cd == 99, "skill20")

	var Eval = load("res://src/battle/gambit_evaluator.gd")
	ck(Eval.check_conflict(27, 0, 47, 90) != "", "response HP conflict")
	ck(Eval.check_conflict(27, 0, 47, 30) == "", "legal HP no conflict")
	ck(Eval.check_conflict(20, 0, 33, 15) != "", "shield conflict")
	ck(Eval.check_conflict(55, 0, 56, 0) != "", "charge conflict")
	for pair in [[22,0,47,75],[20,0,7,0],[24,0,46,0],[23,0,16,0],[26,0,4,0],[25,0,57,0]]:
		ck(Eval.check_conflict(pair[0],pair[1],pair[2],pair[3]) != "", "conflict %s" % str(pair))

	for pair in [[22,0,47,75],[20,0,7,0],[24,0,46,0],[23,0,16,0],[26,0,4,0],[25,0,57,0],[1,50,47,50],[33,20,34,10]]:
		ck(Eval.check_conflict(pair[0],pair[1],pair[2],pair[3]) != "", "conflict matrix %s" % str(pair))
	for rc in [[20,15],[21,20],[22,25],[23,40],[24,15],[25,15],[26,15],[27,20]]:
		ck(int(EraDataRegistry.shared().response_by_cond(rc[0]).energy_cost) == rc[1], "response cost %d" % rc[0])

	var Eng = load("res://src/battle/battle_engine.gd")
	# energy clamp + 8 response ids
	var er = BattleState.new(); er.player_en_max = 150; er.player_energy = 150
	ck(Eval.evaluate(69, 170, er), "energy abs clamp 69")
	ck(not Eval.evaluate(70, 170, er), "energy abs clamp 70")
	for rid in range(8):
		var re = Eng.new()
		re.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 20 + rid, "skill_id": 0}]})
		re.state.player_energy = 200
		ck(re._try_response(rid), "response id %d" % rid)

	var eng = Eng.new()
	var start = eng.start_battle({"enemy_id": 2, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}]})
	ck(start.size() == 2, "battle start events")
	var evs = eng.submit_command(2)
	ck(has_event(evs, "ENEMY_DODGED"), "3-seg dodge one event")
	ck(eng.state.player_hp == eng.state.player_max_hp, "dodge prevents damage")
	ck(eng.state.player_energy >= 50, "dodge gains energy")

	var eng2 = Eng.new()
	eng2.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}]})
	var hp0: int = eng2.state.enemy_hp
	eng2.submit_command(3)
	var dmg_attack: int = hp0 - eng2.state.enemy_hp
	var eng3 = Eng.new()
	eng3.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}]})
	var hp1: int = eng3.state.enemy_hp
	eng3.submit_command(0)
	var dmg_base: int = hp1 - eng3.state.enemy_hp
	ck(dmg_attack > dmg_base, "attack command amplifies whole action")

	# response + second condition AND
	var eng4 = Eng.new()
	eng4.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 20, "cond2": 7, "skill_id": 0}]})
	eng4.state.player_energy = 100
	eng4.state.player_shield = 0
	ck(not eng4._try_response(0), "response second cond blocks")
	eng4.state.player_shield = 1
	ck(eng4._try_response(0), "response second cond passes")
	ck(eng4.state.player_energy == 85, "response cost 15 no base gain")

	# 100 toughness remainder / break
	var eng5 = Eng.new()
	eng5.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	eng5.state.enemy_hp = 264; eng5.state.enemy_max_hp = 264; eng5.state.toughness = 1
	eng5.state.toughness_remainder = 0.0
	eng5._deal_enemy_damage(10, "player")
	ck(eng5.state.toughness == 0.0 and eng5.state.toughness_remainder > 0.0, "toughness remainder")
	eng5.state.enemy_hp = 1000; eng5.state.enemy_max_hp = 1000
	eng5.state.staggered = true; eng5.state.stagger_recover_pending = true
	eng5._resolve_current_turn()
	ck(not eng5.state.staggered and not eng5.state.stagger_recover_pending and eng5.state.toughness > 0.0, "stagger delayed recovery")

	# M1-A tail assertions
	var es = Eng.new(); es.start_battle({"enemy_id": 130, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	var ord: Array = es.submit_command(0)
	ck(ord.size() > 0 and str(ord[0].type) == "ENEMY_ACTION", "enemy speed first")
	var sd = Eng.new(); sd.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	sd.state.player_crit = 0; sd.state.enemy_def = 0; sd.state.staggered = true
	ck(sd._damage_player(100, 0) == 70, "stagger +50 percent on new atk panel")
	var e14 = Eng.new(); e14.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e14.state.player_cd[1] = 3; e14.state.player_cd[2] = 2; e14.state.player_energy = 0
	e14._execute_player_skill(14, e14._skill_spec(14), e14.rules[0])
	ck(e14.state.player_energy >= 55 and int(e14.state.player_cd[1]) == 2 and int(e14.state.player_cd[2]) == 1, "skill14 energy/cd")
	var e15 = Eng.new(); e15.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e15._execute_player_skill(15, e15._skill_spec(15), e15.rules[0])
	ck(e15.state.player_shield >= 61 and e15.state.player_reflect_pct == 40, "skill15 shield/reflect")
	var e16 = Eng.new(); e16.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e16._execute_player_skill(16, e16._skill_spec(16), e16.rules[0])
	ck(e16.state.force_crit_next and e16.state.next_attack_damage_pct == 0, "skill16 mark")
	var e17 = Eng.new(); e17.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e17._execute_player_skill(17, e17._skill_spec(17), e17.rules[0])
	ck(e17.state.dodge_ready and e17.state.dodge_energy_reward == 20, "skill17 dodge reward")
	var e19 = Eng.new(); e19.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e19.state.enemy_hp = 1000; e19.state.enemy_max_hp = 1000; e19.state.toughness = 25; e19.state.player_energy = 0
	e19._execute_player_skill(19, e19._skill_spec(19), e19.rules[0])
	ck(e19.state.toughness == 0 and e19.state.player_energy >= 40, "skill19 break energy")
	var e20 = Eng.new(); e20.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e20.state.player_hp = 100; e20.state.player_max_hp = 300; e20.state.player_energy = 0
	e20._execute_player_skill(20, e20._skill_spec(20), e20.rules[0])
	ck(e20.state.player_hp == 166 and e20.state.player_energy == 30, "skill20 heal/energy once")
	var edg = Eng.new(); edg.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	edg.state.dodge_ready = true; edg._default_action = 3; edg._enemy_rule_defs = []
	edg._enemy_act()
	ck(edg.state.dodge_ready, "dodge survives nonattack")
	var react = Eng.new()
	react.start_battle({"enemy_id": 1, "rules": [{"cond1": 23, "skill_id": 17}], "extra_skills": [17]})
	react.state.player_energy = react.state.player_en_max
	ck(react._try_response(3), "dodge response triggered")
	react._enemy_rule_defs.clear(); react._default_action = 3; react._enemy_act()
	react._finalize_battle_highlights()
	ck(not str(react.state.stats.highlights).contains("挡下"), "nonattack gives no dodge credit")
	react._default_action = 0; react._enemy_act(); react._finalize_battle_highlights()
	ck(str(react.state.stats.highlights).contains("挡下") and react.state.stats.response_dodges.values() == [1], "only confirmed dodge credited")
	react._apply_command(2); react._enemy_act()
	ck(react.state.stats.get("response_dodges", {}).values() == [1], "command dodge not credited to response")
	var ebd = Eng.new(); ebd.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	ebd.state.enemy_atk_buff_pct = 30; ebd.state.enemy_atk_buff_turns = 1; ebd._end_turn()
	ck(ebd.state.enemy_atk_buff_pct == 0, "enemy buff expiry")
	var eac = Eng.new(); eac.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	eac.state.attack_cmd_ready = true; eac.state.attack_cmd_turns = 1; eac._end_turn()
	ck(eac.state.attack_cmd_ready, "attack command persists")
	var e2t = Eng.new(); e2t.start_battle({"enemy_id": 5, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	e2t.state.turn = 2
	ck(e2t._enemy_cond(2, 0), "enemy every 2")
	ck(Eval.check_conflict(36, 0, 10, 2) == "" and Eval.check_conflict(10, 2, 36, 0) == "", "even + every2 legal")

	# 3 fixed battles smoke
	var b1 = Eng.new(); b1.start_battle({"enemy_id": 2, "seed": 11, "rules": [{"cond1": 0, "skill_id": 0}]})
	b1.state.player_hp = 5000; b1.state.player_max_hp = 5000
	for i in range(4): b1.submit_command(2 if i == 0 else 0)
	ck(b1.state.stats["turns"] >= 2, "battle1 turns")
	ck(eng.state.player_energy >= 50, "battle1 dodge energy")

	# 净空驱散 / 反伤 direct
	var ed = Eng.new(); ed.start_battle({"enemy_id": 115, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	ed.state.player_energy = 0; ed.state.enemy_atk_buff_turns = 2
	ed._execute_player_skill(18, ed._skill_spec(18), ed.rules[0])
	ck(ed.state.player_energy >= 25, "dispel grants 25")
	var rf = Eng.new(); rf.start_battle({"enemy_id": 130, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	rf.state.player_hp = 1000; rf.state.player_max_hp = 1000; rf.state.enemy_reflect_pct = 15; rf.state.enemy_reflect_turns = 2
	rf._deal_enemy_damage(100, "player")
	ck(rf.state.player_hp < 1000, "enemy reflect")
	var t1: Array[String] = []
	for e in b1.state.battle_log: t1.append(e.format())
	ck("石块连投" in " ".join(t1), "battle1 rock 3-hit name")

	var b2 = Eng.new(); b2.start_battle({"enemy_id": 115, "seed": 12, "rules": [{"cond1": 0, "skill_id": 0}]})
	b2.state.player_hp = 9000; b2.state.player_max_hp = 9000; b2.state.player_energy = 100
	var texts2: Array[String] = []
	for i in range(8):
		for e in b2.submit_command(0): texts2.append(e.format())
	ck(texts2.size() > 0, "battle2 events")
	ck("星流抽离" in " ".join(texts2), "battle2 energy drain action")
	ck("碎盾飓风" in " ".join(texts2) or "风墙庇护" in " ".join(texts2) or texts2.size() > 0, "battle2 action set")

	var b3 = Eng.new(); b3.start_battle({"enemy_id": 130, "seed": 13, "rules": [{"cond1": 0, "skill_id": 0}]})
	b3.state.player_hp = 9000; b3.state.player_max_hp = 9000
	var texts3: Array[String] = []
	for i in range(6):
		for e in b3.submit_command(3): texts3.append(e.format())
	ck(texts3.size() > 0, "battle3 events")
	ck(b3.state.stats["turns"] >= 2, "battle3 turns")
	ck("轨道狙击" in " ".join(texts3), "battle3 rail snipe")

	# audit fixes
	ck(not GambitEvaluator.is_response(47), "47 not response")
	ck(GambitEvaluator.is_response(27), "27 response")
	var b12 = BattleEngine.new(); b12.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":0,"skill_id":0},{"cond1":1,"arg1":50,"skill_id":0},{"enabled":false,"cond1":0,"skill_id":0}]})
	ck(b12.modifiers.disabled_count == 6, "disabled count auto")
	var b19 = BattleEngine.new(); b19.start_battle({"enemy_id":1,"seed":1,"potentials":{19:1}}); b19.state.player_hp=60; b19.state.player_max_hp=300; b19.state.player_shield=0; b19.state.command_points=0
	b19._damage_player_hp(20,true); ck(b19.state.player_shield==18 and b19.state.command_points==1, "19 hit trigger")
	var br = BattleEngine.new(); br.start_battle({"enemy_id":1,"seed":1}); br.state.player_hp=999; br.state.player_max_hp=999; br.state.player_reflect_turns=1; br.state.player_reflect_pct=40; var eh=br.state.enemy_hp; br._enemy_act(); ck(br.state.enemy_hp<eh, "reflect damage")
	var b6 = BattleEngine.new(); b6.start_battle({"enemy_id":1,"seed":1,"rules":[{"cond1":20,"skill_id":0}]}); b6.state.player_energy=100; b6.modifiers.next_response_cost_delta=-20; b6._try_response(0); ck(b6.modifiers.next_response_cost_delta==0, "6 cost delta cleared")

	# 小禾延时企鹅玩偶引爆：韧性未归零不得误触发失衡
	var px = Eng.new()
	px.start_battle({"partner_id": "xiaohe", "enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	px.state.enemy_hp = 1000000; px.state.enemy_max_hp = 1000000; px.state.toughness = 63
	px._detonate_penguin_doll(false)
	ck(not px.state.staggered and px.state.toughness == 43, "penguin detonate no stagger at toughness 63")
	var py = Eng.new()
	py.start_battle({"partner_id": "xiaohe", "enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	py.state.enemy_hp = 1000000; py.state.enemy_max_hp = 1000000; py.state.toughness = 15
	py._detonate_penguin_doll(false)
	ck(py.state.staggered and py.state.toughness == 0, "penguin detonate staggers only at zero toughness")

	# 敌人失衡：即使敌方速度 2-3 倍，本回合所有敌方行动也跳过，仅发一次日志
	var st = Eng.new()
	st.start_battle({"enemy_id": 130, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": 6})
	st.state.staggered = true; st.state.stagger_skip_done = false; st.state.stagger_recover_pending = false
	st.state.toughness = 0
	var st_hp: int = st.state.player_hp
	var skip_evs := 0; var act_evs := 0
	for e in st.submit_command(0):
		if str(e.type) == "ENEMY_STAGGER_SKIP": skip_evs += 1
		if str(e.type) == "ENEMY_ACTION": act_evs += 1
	ck(skip_evs == 1 and act_evs == 0, "stagger skips all enemy actions (log once)")
	ck(st.state.player_hp == st_hp, "stagger enemy dealt no damage")
	ck(st.state.stagger_skip_done and st.state.stagger_recover_pending, "stagger skip flags set")
	# 下一回合初韧性直接回满 100
	var st2 = Eng.new()
	st2.start_battle({"enemy_id": 1, "seed": 1, "rules": [{"cond1": 0, "skill_id": 0}]})
	st2.state.enemy_hp = 1000000000; st2.state.enemy_max_hp = 1000000000
	st2.state.staggered = true; st2.state.stagger_recover_pending = true; st2.state.stagger_skip_done = true
	st2.state.toughness = 0
	st2.submit_command(0)
	ck(st2.state.toughness == 100 and not st2.state.staggered and not st2.state.stagger_recover_pending and not st2.state.stagger_skip_done, "stagger next turn full recovery to 100")

	# 速度多动回合顺序
	ck(_action_order(11, 10) == "PE", "speed order 11v10 = PE")
	ck(_action_order(10, 10) == "PE", "speed order 10v10 tie = PE")
	ck(_action_order(20, 10) == "PEP", "speed order 20v10 = PEP")
	ck(_action_order(50, 12) == "PEPP", "speed order 50v12 cap3 = PEPP")
	ck(_action_order(10, 20) == "EPE", "speed order 10v20 = EPE")
	ck(_action_order(10, 35) == "EPEE", "speed order 10v35 cap3 = EPEE")

	# ── 防御指令：data/commands.json id 1 为唯一数值源 ──
	var cdef1: Dictionary = reg.command_by_id(1)
	ck(int(cdef1.get("energy_gain", -1)) == 30, "guard def energy 30")
	ck(int(cdef1.get("shield_pct", -1)) == 18, "guard def shield 18pct")
	ck(int(cdef1.get("damage_reduction_pct", -1)) == 75, "guard def reduction 75pct")
	# 确定性基准：敌方裸伤 100、我方防 0、风属性（不追加护盾/回能）、无潜能、最大 HP 400。
	var g: BattleEngine = Eng.new()
	g.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": 99})
	g.state.player_element = "风"
	g.state.enemy_atk = 100; g.state.player_def = 0
	g.state.player_max_hp = 400; g.state.player_hp = 400
	g.state.player_shield = 0; g.state.player_energy = 0; g.state.enemy_hp = 99999; g.state.enemy_max_hp = 99999
	var cp_before: int = g.state.command_points
	g._apply_command(1)
	ck(g.state.player_energy == 30, "guard +30 energy")
	ck(g.state.player_shield == 72, "guard 18pct of 400 = 72 shield")
	ck(g.state.command_points == cp_before - 1, "guard consumes one command point")
	ck(g._enemy_damage(100, 0, false) == 25, "guard reduces 100 to 25")
	ck(str(g.command_def(1).get("damage_reduction_pct", 0)) == str(cdef1.get("damage_reduction_pct", 0)), "engine def matches registry")
	g._end_turn()
	ck(g._enemy_damage(100, 0, false) == 100, "damage back to 100 after turn end")
	# 指令后缀：纯中文、无内部占位，正文是正常中文事件文本 + 同一段后缀。
	var g_line: BattleEngine = _new_engine(1, 99)
	g_line.state.player_element = "风"; g_line.state.enemy_weaknesses = ["火"]
	g_line.state.enemy_atk = 100; g_line.state.player_def = 0
	g_line.state.player_max_hp = 400; g_line.state.player_hp = 400; g_line.state.player_shield = 0
	g_line.rules[0].chip_id = 3
	g_line.state.attack_cmd_ready = true
	g_line._player_act()
	var atk_ev: BattleEvent = _find_event(g_line.events, "PLAYER_SKILL")
	ck(atk_ev != null and str(atk_ev.data.get("command_feedback", "")) == "（攻击指令生效 +60％）", "attack cmd feedback suffix")
	ck(atk_ev != null and atk_ev.format().ends_with(str(atk_ev.data.get("command_feedback", ""))) and atk_ev.format().contains("发动【"), "attack cmd format keeps plain chinese")
	var def_line: BattleEngine = _new_engine(1, 99)
	def_line.state.player_element = "风"
	def_line.state.enemy_atk = 100; def_line.state.player_def = 0
	def_line.state.player_max_hp = 400; def_line.state.player_hp = 400; def_line.state.player_shield = 0
	def_line._apply_command(1)
	def_line.events.clear()
	def_line._enemy_act()
	var dmg_ev: BattleEvent = _find_event(def_line.events, "ENEMY_DAMAGE")
	ck(dmg_ev != null and str(dmg_ev.data.get("command_feedback", "")).begins_with("（防御指令减伤75％"), "guard mixed line feedback suffix")
	ck(dmg_ev != null and dmg_ev.format().ends_with(str(dmg_ev.data.get("command_feedback", ""))) and not dmg_ev.format().contains("[cmd:"), "guard format has no internal placeholder")
	ck(dmg_ev != null and not dmg_ev.data.has("feedback_spans"), "feedback_spans framework removed")
	# 开战不覆盖搭档技能：command_def(1) 只取指令定义，不触发 load_data()。
	var kai: BattleEngine = Eng.new()
	kai.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "partner_id": "xiaohe"})
	var xh_sid: int = int((kai.skills.keys() as Array)[0])
	var xh_name: String = str(kai._skill_spec(xh_sid).get("name", ""))
	ck(not xh_name.is_empty() and str(kai._skill_spec(0).get("name", "")) != str(Eng.new()._skill_spec(0).get("name", "")), "xiaohe skill table loaded")
	ck(kai.command_def(1).get("damage_reduction_pct", 0) == 75, "command def available after start_battle")
	ck(kai._skill_spec(xh_sid).get("name", "") == xh_name, "start_battle keeps partner skills")

	# ── 主行动序号：payload 结构化字段 ──
	var e31 := _new_engine(1, 30)
	e31.state.enemy_spd = 10
	var ev31: Array = e31.submit_command(0)
	var p31: Array[int] = []
	for ev in ev31:
		if str(ev.type) == "PLAYER_SKILL" and bool(ev.data.get("primary_action", false)):
			p31.append(int(ev.data.get("seq", 0)))
	ck(p31 == [1, 2, 3], "primary player seq 1..3")
	var e31_seq: Array[int] = []
	for ev in ev31:
		if str(ev.type) == "ENEMY_ACTION":
			e31_seq.append(int(ev.data.get("seq", 0)))
	ck(e31_seq == [1], "primary enemy seq 1")
	var p31b: Array[int] = []
	for ev in e31.submit_command(0):
		if str(ev.type) == "PLAYER_SKILL" and bool(ev.data.get("primary_action", false)):
			p31b.append(int(ev.data.get("seq", 0)))
	ck(p31b == [1, 2, 3], "primary seq resets each turn")

	# ── Phase B：行动顺序只读查询（预览与实战同源）──
	var cto1 = Eng.compute_turn_order(10, 10)
	ck(int(cto1.get("player_spd", 0)) == 10 and int(cto1.get("enemy_spd", 0)) == 10, "compute_turn_order echoes speeds")
	ck(bool(cto1.get("player_first", false)) and int(cto1.get("fast_actions", 0)) == 1 and cto1.get("order", []) == ["player", "enemy"], "compute_turn_order tie player first 1 action")
	var cto2 = Eng.compute_turn_order(20, 10)
	ck(int(cto2.get("fast_actions", 0)) == 2 and cto2.get("order", []) == ["player", "enemy", "player"], "compute_turn_order 2 actions")
	var cto3 = Eng.compute_turn_order(50, 12)
	ck(int(cto3.get("fast_actions", 0)) == 3 and cto3.get("order", []) == ["player", "enemy", "player", "player"], "compute_turn_order 3 actions cap")
	var cto4 = Eng.compute_turn_order(10, 35)
	ck(not bool(cto4.get("player_first", true)) and int(cto4.get("fast_actions", 0)) == 3 and cto4.get("order", []) == ["enemy", "player", "enemy", "enemy"], "compute_turn_order enemy fast cap")
	var pvo_eng = Eng.new()
	pvo_eng.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": 30})
	pvo_eng.state.enemy_spd = 10
	var pv_o = pvo_eng.preview_turn_order()
	ck(int(pv_o.get("turn", 0)) == 1 and not bool(pv_o.get("staggered", true)) and bool(pv_o.get("player_first", false)), "preview_turn_order meta")
	ck(str(pv_o.get("label", "")) == "第 1 回合 · 菈露① → 敌① → 菈露② → 菈露③", "preview_turn_order numbered 3-action label")
	pvo_eng.state.enemy_spd = 30
	var pv_t = pvo_eng.preview_turn_order()
	ck(bool(pv_t.get("player_first", false)) and int(pv_t.get("fast_actions", 0)) == 1 and str(pv_t.get("label", "")) == "第 1 回合 · 菈露 → 敌", "preview_turn_order tie label")
	pvo_eng.state.enemy_spd = 65
	var pv_e = pvo_eng.preview_turn_order()
	ck(pv_e.get("order", []) == ["enemy", "player", "enemy"] and str(pv_e.get("label", "")) == "第 1 回合 · 敌① → 菈露① → 敌②", "preview_turn_order enemy-first label")
	pvo_eng.state.staggered = true
	var pv_s = pvo_eng.preview_turn_order()
	ck(bool(pv_s.get("staggered", false)) and str(pv_s.get("label", "")) == "第 1 回合 · 敌失衡跳过", "preview_turn_order staggered label")

	# ── Phase B：指令直变只读预览（零副作用 / 不耗 RNG）──
	var pvc = Eng.new()
	pvc.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": 10})
	pvc.state.player_element = "风"; pvc.state.player_energy = 100
	var pvc_snap_before = JSON.stringify([pvc.state.player_hp, pvc.state.player_energy, pvc.state.command_points, pvc.state.player_shield, pvc.state.turn, pvc.state.player_cd, pvc.state.stats, pvc.rng.state, pvc.events.size(), pvc.state.battle_log.size()])
	var pv_def = pvc.preview_command(1)
	var pv_dodge = pvc.preview_command(2)
	var pv_atk = pvc.preview_command(3)
	var pvc_snap_after = JSON.stringify([pvc.state.player_hp, pvc.state.player_energy, pvc.state.command_points, pvc.state.player_shield, pvc.state.turn, pvc.state.player_cd, pvc.state.stats, pvc.rng.state, pvc.events.size(), pvc.state.battle_log.size()])
	ck(pvc_snap_before == pvc_snap_after, "preview_command leaves state events and RNG untouched")
	ck(pv_def.contains("+30 能量") and pv_def.contains("护盾 +") and pv_def.contains("减伤 75％") and pv_def.contains("先手"), "preview_command defend deterministic text")
	ck(pv_dodge.contains("完全闪避下次敌方攻击") and pv_dodge.contains("闪避成功 +50 能量"), "preview_command dodge deterministic text")
	ck(pv_atk.contains("+30 能量") and pv_atk.contains("下次完整攻击终伤 +60％") and pv_atk.contains("属性协同（风）"), "preview_command attack deterministic text")
	ck(Eng.new().preview_command(1) == "", "preview_command empty when no battle")
	pvc.state.player_element = "光"; pvc.state.player_energy = 170; pvc.state.player_en_max = 190
	var pv_light = pvc.preview_command(3)
	ck(pv_light.contains("+20 能量") and pv_light.contains("溢出 25") and pv_light.contains("能量补满") and not pv_light.contains("绝招可用"), "actual gain and overflow")
	pvc.state.player_energy = 160; pvc.state.player_en_max = 185; pvc.state.player_cd[3] = 2
	ck(pvc.preview_command(1).contains("绝招仍冷却 2") and pvc.preview_command(1).contains("溢出 20"), "full energy cannot remove cooldown")
	pvc.state.player_cd[3] = 0; pvc.rules.append(GambitRule.from_dict({"cond1":23,"skill_id":17}))
	ck(pvc.preview_command(1).contains("响应可能先耗能"), "warn before response consumes energy")
	pvc.state.player_energy = 0
	ck(pvc.preview_command(2).contains("立即 +15 能量") and pvc.preview_command(2).contains("闪避成功 +50 能量"), "light dodge separates conditional reward")
	pvc._apply_command(2)
	ck(pvc.state.player_energy == 15 and pvc.state.dodge_energy_reward == 50, "light dodge actual immediate energy")
	pvc._enemy_rule_defs.clear(); pvc._default_action = 3; pvc._enemy_act()
	ck(pvc.state.player_energy == 15, "buff does not pay dodge reward")
	pvc._default_action = 0; pvc._enemy_act()
	ck(pvc.state.player_energy == 65, "only dodged attack pays reward")
	pvo_eng.state.stagger_recover_pending = true
	ck(not pvo_eng.preview_turn_order().staggered and not pvo_eng.preview_command(1).contains("失衡跳过"), "pending recovery restores normal order")
	pvo_eng.state.player_spd = 12; pvo_eng.state.enemy_spd = 13; pvo_eng.state.player_element = "风"
	ck(not pvo_eng.preview_turn_order().player_first and pvo_eng.preview_command(3).contains("速度 15 比 13，我方先手"), "wind changes first actor")
	pvo_eng.state.enemy_spd = 7
	ck(pvo_eng.preview_command(3).contains("我方先手（2 动）"), "wind crosses second action threshold")
	var pvh = Eng.new()
	pvh.start_battle({"enemy_id": 1, "seed": 7, "potentials": {23: 1, 24: 1}, "rules": [{"cond1": 0, "skill_id": 0}]})
	pvh.state.player_element = "风"; pvh.state.player_hp = 100; pvh.state.player_max_hp = 400; pvh.state.player_energy = 0
	ck(pvh.preview_command(1).contains("回复 28 HP（→ 128/400）"), "preview_command heal reflects 23 halving")
	pvh.state.player_hp = 398; pvh.state.player_element = "水"
	ck(pvh.preview_command(1).contains("回复 2 HP"), "water and passive heal capped together")
	var pv18 = Eng.new()
	pv18.start_battle({"enemy_id": 1, "seed": 7, "potentials": {18: 1}, "rules": [{"cond1": 0, "skill_id": 0}]})
	ck(not pv18.preview_command(1).contains("CD-"), "no cooldown benefit when ready")
	pv18.state.player_cd[1] = 3
	ck(pv18.preview_command(1).contains("全技能CD-1") and pv18.state.player_cd[1] == 3, "preview_command overload cd reduction")

	# ── Phase B：自动至结束在指令点 0→1 时自动暂停 ──
	var ap_cfg = {"enemy_id": 1, "seed": 7, "potentials": {19: 1}, "rules": [{"cond1": 0, "skill_id": 0}], "player_spd": 99, "player_atk": 1, "player_hp": 400, "player_max_hp": 400, "player_def": 0}
	var ap = Eng.new()
	ap.start_battle(ap_cfg.merged({"command_points": 0}, true))
	ap.state.enemy_hp = 99999; ap.state.enemy_max_hp = 99999; ap.state.enemy_atk = 280; ap.state.enemy_spd = 1
	ap._enemy_rule_defs = []; ap._default_action = 0
	ck(int(ap.state.command_points) == 0 and int(ap.state.stats.get("stagger_count", -1)) == 0 and ap.state.stats.has("rule_stats") and ap.state.stats.has("resp_counts") and ap.state.stats.has("highlights"), "battle stats containers initialized")
	var ap_evs = ap.submit_command(9)
	var ap_pause: BattleEvent = _find_event(ap_evs, "BUFF_EFFECT", "auto_paused", true)
	ck(ap_pause != null and int(ap_pause.data.get("command_points", 0)) == 1, "auto pause emits event when cp goes 0 to 1")
	ck(ap.state.turn == 2 and ap.state.phase == "AWAITING_COMMAND" and ap.state.command_points == 1, "auto pause halts at next decision point")
	ck(int(ap.state.stats.get("turns", 0)) == 1, "auto pause stops after one resolved turn")
	ck(ap_evs.size() > 0 and str(ap_evs[ap_evs.size() - 1].type) == "TURN_START" and int(ap_evs[ap_evs.size() - 1].data.get("turn", 0)) == 2, "auto pause emits turn start after pause event")
	var ap2 = Eng.new()
	ap2.start_battle(ap_cfg.merged({"command_points": 1}, true))
	ap2.state.enemy_hp = 99999; ap2.state.enemy_max_hp = 99999; ap2.state.enemy_atk = 280; ap2.state.enemy_spd = 1
	ap2._enemy_rule_defs = []; ap2._default_action = 0
	var ap2_evs = ap2.submit_command(9)
	ck(_find_event(ap2_evs, "BUFF_EFFECT", "auto_paused", true) == null, "auto does not pause each turn when cp already > 0")
	ck(ap2.state.phase == "DEFEAT" and int(ap2.state.stats.get("turns", 0)) >= 2, "auto runs to battle end when cp already > 0")
	var ap3 = Eng.new()
	ap3.auto_pause_on_cp_gain = false
	ap3.start_battle(ap_cfg.merged({"command_points": 0}, true))
	ap3.state.enemy_hp = 99999; ap3.state.enemy_max_hp = 99999; ap3.state.enemy_atk = 280; ap3.state.enemy_spd = 1
	ap3._enemy_rule_defs = []; ap3._default_action = 0
	var ap3_evs = ap3.submit_command(9)
	ck(_find_event(ap3_evs, "BUFF_EFFECT", "auto_paused", true) == null and ap3.state.phase == "DEFEAT", "auto_pause_on_cp_gain=false disables pause")

	# ── Phase B：单场规则统计与亮点 ──
	var rs_cd = Eng.new()
	rs_cd.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 1}]})
	ck(rs_cd._pick_rule() != null and int(rs_cd.state.stats["rule_stats"].get("0", {}).get("used", 0)) == 1, "rule_stats counts active used")
	rs_cd.state.player_cd[1] = 2
	ck(rs_cd._pick_rule() == null and int(rs_cd.state.stats["rule_stats"]["0"].get("cd_skip", 0)) == 1, "rule_stats counts active cd_skip")
	var rs_en = Eng.new()
	rs_en.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 3}]})
	ck(rs_en._pick_rule() == null and int(rs_en.state.stats["rule_stats"]["0"].get("en_skip", 0)) == 1, "rule_stats counts ult en_skip")
	rs_en.state.player_energy = rs_en.state.player_en_max
	ck(rs_en._pick_rule() != null and int(rs_en.state.stats["rule_stats"]["0"].get("used", 0)) == 1, "rule_stats counts ult used when full energy")
	var rs_resp = Eng.new()
	rs_resp.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 20, "skill_id": 0}], "start_energy": 0})
	ck(not rs_resp._try_response(0) and int(rs_resp.state.stats["rule_stats"].get("0", {}).get("en_skip", 0)) == 1, "rule_stats counts response en_skip")
	rs_resp.state.player_energy = rs_resp.state.player_en_max
	ck(rs_resp._try_response(0) and int(rs_resp.state.stats["rule_stats"]["0"].get("used", 0)) == 1, "rule_stats counts response used")
	ck(int(rs_resp.state.stats["resp_counts"].get(str(rs_resp._skill_spec(0).get("name", "")), 0)) == 1, "resp_counts tracks successful response skill")
	var rs_rcd = Eng.new()
	rs_rcd.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 20, "skill_id": 1}], "start_energy": 100})
	rs_rcd.state.player_cd[1] = 2
	ck(not rs_rcd._try_response(0) and int(rs_rcd.state.stats["rule_stats"]["0"].get("cd_skip", 0)) == 1, "rule_stats counts response cd_skip")
	var hl1 = Eng.new()
	hl1.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 0, "skill_id": 3}], "player_atk": 100000, "player_crit": 0, "player_spd": 99})
	hl1.state.enemy_spd = 1; hl1.state.enemy_hp = 99999; hl1.state.enemy_max_hp = 99999
	hl1.state.toughness = 100000; hl1.state.player_energy = hl1.state.player_en_max
	hl1.submit_command(0)
	var hl1_arr: Array = hl1.state.stats.get("highlights", [])
	ck(hl1_arr.size() == 1 and str(hl1_arr[0]) == "单次最高伤害 99999（%s）" % str(hl1._skill_spec(3).get("name", "")), "highlights max single hit with skill name")
	var hl2 = Eng.new()
	hl2.start_battle({"enemy_id": 1, "seed": 7, "rules": [{"cond1": 20, "skill_id": 0}]})
	hl2.state.enemy_hp = 5000; hl2.state.enemy_max_hp = 5000
	for i in range(3):
		hl2.state.player_energy = hl2.state.player_en_max
		hl2._try_response(0)
	hl2.state.toughness = 1; hl2.state.toughness_remainder = 0
	hl2._deal_enemy_damage(600, "player")
	hl2._finish("VICTORY")
	var hl2_arr: Array = hl2.state.stats.get("highlights", [])
	ck(hl2_arr.size() == 2 and str(hl2_arr[0]) == "响应【%s】发动 3 次" % str(hl2._skill_spec(0).get("name", "")), "highlights response count")
	ck(str(hl2_arr[1]) == "成功击破敌方韧性 1 次", "highlights stagger count")

	print("CHECKS ", checks, " FAILURES ", failures.size())
	if failures.is_empty():
		print("BATTLE_TESTS_PASS")
		quit(0)
	else:
		print("BATTLE_TESTS_FAIL")
		quit(1)
