class_name BattleEngine
extends RefCounted

signal event_emitted(event: BattleEvent)

var state: BattleState
var rules: Array[GambitRule] = []
var skills: Dictionary = {}
var actions: Dictionary = {}
var enemy: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var events: Array[BattleEvent] = []
var _auto: bool = false
var _responding: bool = false
var modifier_hook: Callable = Callable()
var modifiers: BattleModifiers = BattleModifiers.new()
var _enemy_rule_defs: Array = []
var _default_action: int = 0

func load_data() -> void:
	var reg := EraDataRegistry.new()
	for s in (reg.load_table("skills") as Array):
		skills[int(s.get("id", -1))] = s
	for a in (reg.load_table("actions") as Array):
		actions[int(a.get("id", -1))] = a

func set_modifier_hook(fn: Callable) -> void:
	modifier_hook = fn

func _modify(kind: String, value: int, ctx: Dictionary = {}) -> int:
	if modifier_hook.is_valid():
		return int(modifier_hook.call(kind, value, ctx))
	return value

func start_battle(config: Dictionary) -> Array[BattleEvent]:
	events.clear()
	if skills.is_empty() or actions.is_empty():
		load_data()
	var eid: int = int(config.get("enemy_id", 1))
	var reg := EraDataRegistry.new()
	for e in (reg.load_table("enemies") as Array):
		if int(e.get("id", -1)) == eid:
			enemy = e
			break
	if enemy.is_empty():
		push_error("Unknown enemy %s" % eid)
		return events
	state = BattleState.new()
	state.enemy_id = eid
	state.enemy_name = str(enemy.get("name", ""))
	state.enemy_hp = int(enemy.get("hp", 1))
	state.enemy_max_hp = state.enemy_hp
	state.enemy_atk = int(enemy.get("atk", 0))
	state.enemy_def = int(enemy.get("def", 0))
	state.enemy_spd = int(enemy.get("spd", 0))
	state.enemy_tier = "boss" if int(enemy.get("rank", 1)) == 3 else ("elite" if int(enemy.get("rank", 1)) == 2 else "normal")
	var p: Dictionary = reg.load_table("player")
	state.player_hp = int(p.get("hp", 300)); state.player_max_hp = state.player_hp
	state.player_atk = int(p.get("atk", 40)); state.player_def = int(p.get("def", 10))
	state.player_spd = int(p.get("spd", 10)); state.player_crit = int(p.get("crit", 5))
	state.player_critdmg = int(p.get("critdmg", 150)); state.player_en_max = int(p.get("en_max", 190))
	for k in ["player_hp","player_max_hp","player_atk","player_def","player_spd","player_crit","player_critdmg","player_en_max"]:
		if config.has(k): state.set(k, int(config[k]))
	state.player_energy = int(config.get("start_energy", 0))
	modifiers.setup(config)
	state.command_points = int(config.get("command_points", 2 if modifiers.bond_lv >= 5 else 1))
	state.player_shield = int(config.get("start_shield", 0))
	modifiers.start(state)
	if modifiers.has(27) and bool(config.get("enemy_fully_seen", false)):
		state.command_points += 1
	state.extra_skill_ids.clear()
	for v in config.get("extra_skills", []): state.extra_skill_ids.append(int(v))
	rules.clear()
	for rd in config.get("rules", []): rules.append(GambitRule.from_dict(rd))
	if not config.has("disabled_rules"):
		var enabled_count := 0
		for g in rules: if g.enabled: enabled_count += 1
		modifiers.disabled_count = clampi(8 - enabled_count, 0, 8)
	if rules.is_empty(): rules.append(GambitRule.from_dict({"cond1": 0, "skill_id": 0}))
	rng.seed = int(config.get("seed", 12345))
	_enemy_rule_defs = _build_enemy_rules(eid)
	_default_action = int(enemy.get("default_action_id", 0))
	_enemy_rule_cd_reset()
	_emit("BATTLE_START", {"enemy": state.enemy_name, "hp": state.enemy_hp}, "战斗开始：%s" % state.enemy_name)
	_emit("TURN_START", {"turn": state.turn}, "第 %d 回合" % state.turn)
	return events

func submit_command(cmd_id: int) -> Array[BattleEvent]:
	if state == null or state.phase != "AWAITING_COMMAND":
		return events
	events.clear()
	if cmd_id == 9:
		_auto = true
		while state.phase == "AWAITING_COMMAND" and state.turn < 100:
			_apply_command(0)
			_resolve_current_turn()
			if state.phase == "AWAITING_COMMAND":
				_emit("TURN_START", {"turn": state.turn}, "第 %d 回合" % state.turn)
		_auto = false
		return events
	_apply_command(cmd_id)
	_resolve_current_turn()
	if state.phase == "AWAITING_COMMAND":
		_emit("TURN_START", {"turn": state.turn}, "第 %d 回合" % state.turn)
	return events

func resolve_turn(cmd_id: int = 0) -> Array[BattleEvent]:
	return submit_command(cmd_id)

func _grant_player_shield(base: int, ctx: Dictionary) -> void:
	var pct: int = 100
	var passive: bool = bool(ctx.get("from_passive", false)) or str(ctx.get("source", "")) == "command"
	if not passive and modifiers.has(12): pct += modifiers.disabled_count * modifiers.lv(12) * 5
	if not passive and modifiers.has(14) and int(ctx.get("rule_index", -1)) == 0 and modifiers.slot1_used < modifiers.lv(14):
		pct += modifiers.lv(14) * 10
	if not passive and int(ctx.get("responding", 0)) == 1 and state.response_amp > 0: pct += 25
	if not passive and int(ctx.get("chip", 0)) == 5: pct += 25
	state.player_shield += base * pct / 100
	_check_low_hp_triggers()

func _heal_player(base: int, ctx: Dictionary) -> void:
	var pct: int = 100
	var passive: bool = bool(ctx.get("from_passive", false)) or str(ctx.get("source", "")) == "command"
	if not passive and int(ctx.get("responding", 0)) == 1 and state.response_amp > 0: pct += 25
	if not passive and int(ctx.get("chip", 0)) == 5: pct += 25
	var amt: int = base * pct / 100
	if modifiers.has(23): amt = amt / 2
	state.player_hp = mini(state.player_max_hp, state.player_hp + amt)

func _damage_player_self(cost: int) -> void:
	state.player_hp = maxi(1, state.player_hp - maxi(0, cost))
	_check_low_hp_triggers()

func _check_low_hp_triggers() -> void:
	if modifiers.has(19) and not modifiers.low_hp_triggered and state.player_hp > 0 and state.player_hp * 100 <= state.player_max_hp * 30:
		modifiers.low_hp_triggered = true
		state.player_shield += state.player_max_hp * modifiers.lv(19) * 10 / 100
		state.command_points += 1

func _apply_command(cmd: int) -> void:
	if cmd < 1 or cmd > 3:
		return
	if state.command_points <= 0:
		_emit("COMMAND_BLOCKED", {"cmd": cmd}, "指令点不足")
		return
	state.command_points -= 1
	modifiers.on_command(state)
	if modifiers.has(24):
		var before_hp := state.player_hp
		_heal_player(state.player_max_hp * 25 / 100, {"from_passive": true})
		if state.player_hp > before_hp:
			_emit("COMMAND_EFFECT", {"heal": state.player_hp - before_hp}, "【魔王指令】触发潜能回复 %d HP" % [state.player_hp - before_hp])
	match cmd:
		1:
			state.player_energy = mini(state.player_en_max, state.player_energy + 15)
			var sh_before := state.player_shield
			_grant_player_shield(state.player_max_hp * 15 / 100, {"source":"command"})
			var sh_gain := state.player_shield - sh_before
			state.guard_active = true
			_emit("COMMAND_USED", {"cmd": "defend", "energy": 15, "shield": sh_gain}, "【魔王指令】防御指令：+15 能量，获得 %d 护盾（15％），本回合受击减伤 50％" % sh_gain)
		2:
			state.dodge_ready = true
			state.dodge_energy_reward = 50
			state.dodge_source = "command"
			_emit("COMMAND_USED", {"cmd": "dodge"}, "【魔王指令】闪避指令：准备完全闪避下一次敌方攻击（成功时 +50 能量）")
		3:
			state.player_energy = mini(state.player_en_max, state.player_energy + 30)
			state.attack_cmd_ready = true
			state.attack_cmd_turns = 1
			state.attack_cmd_this_turn = true
			_emit("COMMAND_USED", {"cmd": "attack", "energy": 30}, "【魔王指令】攻击指令：+30 能量，下次完整攻击伤害 +60％")

func apply_turn_start_modifiers() -> void:
	if modifiers.has(26):
		_damage_player_self(maxi(1, state.player_hp * 5 / 100))
		_gain_player_energy(15)
	modifiers.turn_start(state)

func _resolve_current_turn() -> void:
	state.stats["turns"] = int(state.stats["turns"]) + 1
	# 大回合开始：若上回合失衡跳过，则现在回满
	if state.staggered and state.stagger_recover_pending:
		state.staggered = false
		state.stagger_recover_pending = false
		state.stagger_skip_done = false
		state.toughness = 100
		state.toughness_remainder = 0
		_emit("STAGGER_RECOVERED", {}, "敌方从失衡中恢复，韧性回满")
	if state.player_hp <= 0:
		_finish("DEFEAT"); return
	apply_turn_start_modifiers()
	var player_first: bool = modifiers.player_spd(state.player_spd, state) >= state.enemy_spd
	if player_first:
		_player_act()
		if state.enemy_hp <= 0:
			_finish("VICTORY"); return
		_enemy_act()
	else:
		_enemy_act()
		if state.player_hp <= 0:
			_finish("DEFEAT"); return
		_player_act()
	if state.player_hp <= 0:
		_finish("DEFEAT"); return
	if state.enemy_hp <= 0:
		_finish("VICTORY"); return
	modifiers.turn_end(state)
	_end_turn()

func _finish(p: String) -> void:
	state.finish(p)
	state.stats["turns"] = int(state.stats["turns"])
	var payload: Dictionary = {"result": p, "stats": state.stats.duplicate(true)}
	if modifiers.employee_ult_id == 1: payload["post_battle_heal_pct"] = 20
	if modifiers.employee_ult_id == 3: payload["post_battle_heal_pct"] = 15
	if modifiers.has(25): payload["bonus_coins"] = state.bonus_coins
	state.battle_end_payload = payload
	_emit("BATTLE_END", payload, "战斗结束：%s" % p)

func _end_turn() -> void:
	state.guard_active = false
	state.bond_guard_active_this_turn = false
	state.self_taken_up_turn = 0
	modifiers.next_response_cost_delta = 0
	modifiers.next_response_amp = 0
	state.player_reflect_turns = maxi(0, state.player_reflect_turns - 1)
	state.attack_cmd_this_turn = false
	if state.attack_cmd_ready:
		state.attack_cmd_turns = maxi(1, state.attack_cmd_turns)
	for k in state.player_cd.keys():
		state.player_cd[k] = maxi(0, int(state.player_cd[k]) - 1)
	for i in range(state.enemy_rule_cd.size()):
		state.enemy_rule_cd[i] = maxi(0, state.enemy_rule_cd[i] - 1)
	state.enemy_atk_buff_turns = maxi(0, state.enemy_atk_buff_turns - 1)
	if state.enemy_atk_buff_turns == 0: state.enemy_atk_buff_pct = 0
	state.enemy_charge_turns = maxi(0, state.enemy_charge_turns - 1)
	state.enemy_reduce_turns = maxi(0, state.enemy_reduce_turns - 1)
	state.enemy_reflect_turns = maxi(0, state.enemy_reflect_turns - 1)
	state.turn += 1
	state.phase = "AWAITING_COMMAND"

func _player_act() -> void:
	var rule := _pick_rule()
	var sid: int = 0
	if rule != null:
		sid = rule.skill_id
	else:
		state.stats["no_rule"] = int(state.stats["no_rule"]) + 1
		sid = 0
	if sid < 0 or sid > 20:
		sid = 0
	if int(state.player_cd.get(sid, 0)) > 0:
		sid = 0
	var spec := _skill_spec(sid)
	if spec.is_empty():
		sid = 0; spec = _skill_spec(0)
	_execute_player_skill(sid, spec, rule)

func _pick_rule() -> GambitRule:
	for r in rules:
		if not r.enabled: continue
		if not GambitEvaluator.evaluate(r.cond1, r.arg1, state): continue
		if r.cond2 > 0 and not GambitEvaluator.evaluate(r.cond2, r.arg2, state): continue
		var sid: int = r.skill_id
		if sid < 0 or sid > 20: continue
		if int(state.player_cd.get(sid, 0)) > 0:
			if r.chip_id == 3 and int(state.player_cd.get(sid,0)) == 1 and state.player_hp > 1:
				_damage_player_self(maxi(1, state.player_hp * 10 / 100))
			else:
				continue
		if sid == 3 and state.player_energy < state.player_en_max: continue
		return r
	return null

func _execute_player_skill(sid: int, spec: Dictionary, rule: GambitRule) -> void:
	spec = modifiers.modify_skill(sid, spec, state)
	state.current_sid = sid
	state.current_rule_index = rules.find(rule)
	state.current_rule_conditional = rule != null and (rule.cond1 > 0 or rule.cond2 > 0)
	if sid == 1 and modifiers.has(4):
		var had_b: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
		if had_b:
			state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
			state.skill_damage_bonus = 45
	if sid == 3 and _responding and modifiers.has(11):
		state.skill_damage_bonus += 35
		_heal_player(state.player_max_hp * 15 / 100, {"chip": state.current_chip, "responding": 1})
	var hits: int = int(spec.get("hits", 1))
	if sid == 18:
		var had_dis: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
		state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
		if had_dis: _gain_player_energy(25)
	var mults: Array = spec.get("hit_multipliers", [int(spec.get("multiplier", 100))])
	var total: int = 0
	var is_attack: bool = bool(spec.get("is_attack", hits > 0))
	var pen: int = int(spec.get("ignore_def_pct", 0))
	var chip: int = rule.chip_id if rule != null else 0
	state.current_chip = chip
	if chip == 4: pen += 20
	if modifiers.has(14) and state.current_rule_index == 0 and modifiers.slot1_used < modifiers.lv(14): pen += 30
	if state.next_attack_pen > 0: pen = mini(100, pen + state.next_attack_pen)
	var used_attack_cmd: bool = state.attack_cmd_ready
	if is_attack:
		for i in range(maxi(hits, 1)):
			var m: int = int(mults[i] if i < mults.size() else mults[mults.size()-1])
			if chip == 6: m += 50
			var dmg := _damage_player(m, pen)
			if sid == 3 and state.player_energy >= state.player_en_max:
				dmg = dmg * 100 / 100
			var dealt := _deal_enemy_damage(dmg, "player")
			total += dealt
			if chip == 7: state.player_shield += state.player_max_hp * 5 / 100
		if sid == 3 and state.player_energy >= state.player_en_max:
			state.player_energy = 0
		if state.attack_cmd_ready:
			state.attack_cmd_ready = false
			state.attack_cmd_turns = 0
		if used_attack_cmd:
			_emit("PLAYER_SKILL", {"skill_id": sid, "hits": hits, "damage": total, "attack_cmd_used": true}, "菈露发动【%s】，造成 %d 伤害（攻击指令生效 +60％）" % [spec.get("name", ""), total])
		else:
			_emit("PLAYER_SKILL", {"skill_id": sid, "hits": hits, "damage": total}, "菈露发动【%s】，造成 %d 伤害" % [spec.get("name", ""), total])
	else:
		_apply_player_utility(sid, spec)
		_emit("PLAYER_SKILL", {"skill_id": sid, "utility": true}, "菈露发动【%s】" % spec.get("name", ""))
	var gain: int = int(spec.get("energy_gain", spec.get("energy", 0)))
	if gain > 0 and not _responding:
		_gain_player_energy(gain)
	if chip == 1:
		_gain_player_energy(10)
	modifiers.after_skill(sid, state, not _responding)
	if sid == 0 and modifiers.has(1) and state.player_shield <= 0:
		_grant_player_shield(state.player_max_hp * 8 / 100, {"rule_index": state.current_rule_index, "chip": state.current_chip})
	if sid == 2 and modifiers.has(7):
		_grant_player_shield(state.player_max_hp * 20 / 100, {"rule_index": state.current_rule_index, "chip": state.current_chip})
		state.enemy_next_attack_reduce = 25
	if sid == 2 and modifiers.has(8):
		state.self_taken_up_turn = 15
		_damage_player_self(state.player_hp * 8 / 100)
	if sid == 0 and modifiers.has(2):
		state.skill_damage_bonus = 30
	if chip == 2 and not state.chip2_used and state.enemy_hp > 0:
		state.chip2_used = true
		state.chip2_second = true
		var r2 := GambitRule.new(); r2.chip_id = 0; r2.skill_id = sid
		_execute_player_skill(sid, _skill_spec(sid), r2)
	if int(spec.get("cd", 0)) > 0:
		state.player_cd[sid] = int(spec.get("cd", 0))
	if sid == 19:
		var t0: int = state.toughness
		state.toughness = maxi(0, state.toughness - 25)
		if t0 > 0 and state.toughness == 0: _gain_player_energy(25)
	if is_attack and state.skill_damage_bonus > 0 and not (sid == 0 and modifiers.has(2)):
		state.skill_damage_bonus = 0
	if is_attack:
		state.force_crit_next = false
		state.next_attack_pen = 0
		modifiers.seize_ready = false
	if is_attack and state.first_attack_pending:
		state.first_attack_pending = false
	if is_attack:
		# 攻击后若敌方韧性归零，触发失衡
		if state.toughness <= 0 and not state.staggered:
			state.staggered = true
			state.stagger_skip_done = false
			state.stagger_recover_pending = false
			_emit("STAGGER_TRIGGERED", {}, "敌方失衡：受伤+50％")
			_try_response(4)
	# 低血响应由敌方行动结束统一处理

func _apply_player_utility(sid: int, _spec: Dictionary) -> void:
	match sid:
		14:
			_gain_player_energy(55)
			state.player_cd[1] = maxi(0, int(state.player_cd.get(1,0)) - 1)
			state.player_cd[2] = maxi(0, int(state.player_cd.get(2,0)) - 1)
		15:
			_grant_player_shield(state.player_max_hp * 25 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			state.player_reflect_pct = 40
			state.player_reflect_turns = 1
		16:
			state.force_crit_next = true
			state.next_attack_pen = 60
		17:
			state.dodge_ready = true
			state.dodge_source = "skill"
			state.dodge_energy_reward = 20
		18:
			# 驱散敌方增益；成功则回25
			var had: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
			state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
			if had: _gain_player_energy(25)
		20:
			_heal_player(state.player_max_hp * 30 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})

func _damage_player(mult: int, pen: int) -> int:
	var atk: int = modifiers.player_atk(state.player_atk, state)
	var raw: int = atk * mult / 100 - state.enemy_def * (100 - pen) / 100
	raw = maxi(1, raw)
	var seize: bool = modifiers.seize_ready
	var crit_chance: int = state.player_crit
	if modifiers.has(9): crit_chance += state.flash_stacks * 5
	var crit: bool = state.force_crit_next or seize or rng.randi_range(1, 100) <= crit_chance
	if seize and modifiers.has(17):
		pass
	if crit:
		var cd: int = state.player_critdmg
		if modifiers.has(9): cd += state.flash_stacks * 15
		if seize: cd += modifiers.lv(17) * 20
		raw = raw * cd / 100
		if modifiers.has(9):
			state.flash_stacks = mini(5, state.flash_stacks + 1)
	if state.attack_cmd_ready: raw = raw * 160 / 100
	if state.staggered: raw = raw * 150 / 100
	if state.current_chip == 5: raw = raw * 125 / 100
	raw = modifiers.damage_player(raw, state, 0)
	return _modify("player_damage", raw, {"skill_id": 0})

func _deal_enemy_damage(dmg: int, src: String) -> int:
	if state.enemy_reduce_turns > 0:
		dmg = dmg * (100 - state.enemy_reduce_pct) / 100
	if dmg < 1: dmg = 1
	var before: int = state.enemy_hp
	state.enemy_hp = maxi(0, state.enemy_hp - dmg)
	var actual: int = before - state.enemy_hp
	if src == "player":
		var total: int = actual * 200 + state.toughness_remainder
		var drop: int = total / maxi(1, state.enemy_max_hp)
		state.toughness_remainder = total % maxi(1, state.enemy_max_hp)
		state.toughness = maxi(0, state.toughness - drop)
	if state.enemy_reflect_turns > 0 and src == "player":
		var rf: int = maxi(1, dmg * state.enemy_reflect_pct / 100)
		_damage_player_hp(rf, true)
		_emit("REFLECT_DAMAGE", {"damage": rf}, "反伤 %d" % rf)
	return actual

func _enemy_act() -> void:
	if state.staggered:
		if not state.stagger_skip_done:
			state.stagger_skip_done = true
			state.stagger_recover_pending = true
			_emit("ENEMY_STAGGER_SKIP", {}, "敌方失衡，跳过行动")
		return
	var rid := _pick_enemy_rule()
	if rid >= 0:
		state.newly_seen_enemy_rules[str(rid)] = true
	var aid: int = _default_action
	if rid >= 0:
		aid = int(_enemy_rule_defs[rid].get("action_id", 0))
	var spec: Dictionary = actions.get(aid, {})
	var nm: String = str(spec.get("name", "行动"))
	_emit("ENEMY_ACTION", {"action_id": aid, "name": nm, "rule": rid}, "敌方【%s】" % nm)
	# 特殊行动前响应
	if aid != 0 and rid >= 0:
		if _try_response(3):
			if state.enemy_hp <= 0: return
	# 先读结构化动作参数，缺省回退到已知源码表
	var p := _action_spec(aid)
	var phits: int = int(p.get("hits", 0))
	if phits > 0 and state.dodge_ready:
		state.dodge_ready = false
		state.last_dodged = true
		var from_cmd: bool = state.dodge_source == "command"
		state.dodge_source = ""
		var dg: int = state.dodge_energy_reward
		_gain_player_energy(dg)
		if from_cmd:
			_emit("ENEMY_DODGED", {"action_id": aid, "hits": phits, "energy": dg, "from_command": from_cmd}, "【闪避指令生效】完全闪避敌方【%s】｜能量 +%d" % [nm, dg])
		else:
			_emit("ENEMY_DODGED", {"action_id": aid, "hits": phits, "energy": dg, "from_command": from_cmd}, "【闪避生效】完全闪避敌方【%s】｜能量 +%d" % [nm, dg])
		_try_response(5)
		_after_enemy_action()
		return
	var hits: int = int(p.get("hits", 1))
	var mults: Array = p.get("hit_multipliers", [int(p.get("multiplier", 100))])
	var total: int = 0
	var max_hit: int = 0
	var shield_total: int = 0
	var guard_reduced_total: int = 0
	if hits > 0:
		for i in range(hits):
			var m: int = int(mults[i] if i < mults.size() else mults[mults.size()-1])
			var raw: int = _enemy_damage(m, int(p.get("ignore_def_pct", 0)), bool(p.get("ignore_shield", false)))
			guard_reduced_total += state.last_guard_reduced
			if state.player_reflect_turns > 0 and state.player_reflect_pct > 0:
				var rfd: int = maxi(1, raw * state.player_reflect_pct / 100)
				state.enemy_hp = maxi(0, state.enemy_hp - rfd)
				_emit("PLAYER_REFLECT_DAMAGE", {"damage":rfd}, "铁壁反击反伤 %d" % rfd)
				if state.enemy_hp <= 0: break
			var dealt := _damage_player_hp(raw, bool(p.get("ignore_shield", false)))
			shield_total += state.last_shield_absorbed
			total += dealt
			max_hit = maxi(max_hit, dealt)
			if state.player_hp <= 0: break
	state.damage_taken_this_turn = total
	if total > 0 or shield_total > 0:
		var detail: String
		if total == 0:
			detail = "护盾完全吸收（护盾 -%d）" % shield_total
		elif shield_total > 0:
			detail = "造成 %d 伤害（护盾吸收 %d，HP -%d）" % [total,shield_total,total]
		else:
			detail = "造成 %d 伤害" % total
		var edata: Dictionary = {"damage":total,"shield":shield_total}
		if state.guard_active and hits > 0 and guard_reduced_total > 0:
			detail += "（防御指令减伤50％，减免 %d）" % guard_reduced_total
			edata["guard_reduced"] = guard_reduced_total
		_emit("ENEMY_DAMAGE", edata, detail)
	if hits > 0: state.enemy_next_attack_reduce = 0
	if total > int(state.stats["max_dmg"]):
		state.stats["max_dmg"] = total
		state.stats["max_src"] = nm
	if bool(p.get("break_shield", false)):
		var had_sh: bool = state.player_shield > 0
		state.player_shield = 0
		if had_sh: _try_response(0)
	if int(p.get("drain_energy", 0)) > 0:
		var e0: int = state.player_energy
		state.player_energy = maxi(0, state.player_energy - int(p.get("drain_energy", 0)))
		if e0 > state.player_energy:
			_emit("ENEMY_DRAIN", {"amount":e0-state.player_energy}, "敌方【%s】削减 %d 能量" % [nm,e0-state.player_energy])
			_try_response(6)
	if float(p.get("heal_pct", 0.0)) > 0.0:
		var before_hp:=state.enemy_hp
		state.enemy_hp = mini(state.enemy_max_hp, state.enemy_hp + int(state.enemy_max_hp * float(p.get("heal_pct", 0.0))))
		_emit("ENEMY_HEAL", {"amount":state.enemy_hp-before_hp}, "敌方【%s】回复 %d HP" % [nm,state.enemy_hp-before_hp])
		_try_response(1)
	if int(p.get("buff_attack_pct", 0)) > 0:
		state.enemy_atk_buff_pct = int(p.get("buff_attack_pct", 0))
		state.enemy_atk_buff_turns = 2
		_emit("ENEMY_BUFF", {"attack_pct":int(p.get("buff_attack_pct",0))}, "敌方【%s】攻击+%d％，持续2回合" % [nm,int(p.get("buff_attack_pct",0))])
		_try_response(1)
	if int(p.get("reduce_pct", 0)) > 0:
		state.enemy_reduce_pct = int(p.get("reduce_pct", 0)); state.enemy_reduce_turns = 2
		_emit("ENEMY_BUFF", {"reduce_pct":state.enemy_reduce_pct}, "敌方【%s】受伤-%d％，持续2回合" % [nm,state.enemy_reduce_pct])
		_try_response(1)
	if int(p.get("reflect_pct", 0)) > 0:
		state.enemy_reflect_pct = int(p.get("reflect_pct", 0)); state.enemy_reflect_turns = 2
		_emit("ENEMY_BUFF", {"reflect_pct":state.enemy_reflect_pct}, "敌方【%s】反伤+%d％" % [nm,state.enemy_reflect_pct])
		_try_response(1)
	# 单次重伤 / 低血响应
	if max_hit * 100 >= state.player_max_hp * 25:
		_try_response(2)
	_after_enemy_action()

func _after_enemy_action() -> void:
	if state.player_hp > 0 and state.player_hp * 100 < state.player_max_hp * 50:
		_try_response(7)
	if state.player_hp <= 0:
		_finish("DEFEAT")

func _enemy_damage(mult: int, pen: int, ignore_shield: bool) -> int:
	state.last_guard_reduced = 0
	var atk: int = state.enemy_atk
	if state.enemy_atk_buff_turns > 0:
		atk += state.enemy_atk_buff_pct * state.enemy_atk / 100
	if modifiers.employee_ult_id == 4:
		atk = atk * 85 / 100
	var raw: int = atk * mult / 100 - state.player_def * (100 - pen) / 100
	raw = maxi(1, raw)
	if state.guard_active:
		var before_guard := raw
		raw = raw * 50 / 100
		state.last_guard_reduced = before_guard - raw
	raw = modifiers.damage_taken(raw, state)
	if ignore_shield: raw = maxi(1, raw)
	return raw

func _damage_player_hp(raw: int, ignore_shield: bool) -> int:
	var rem: int = raw
	state.last_shield_absorbed = 0
	if not ignore_shield and state.player_shield > 0:
		var absorbed: int = mini(state.player_shield, rem)
		state.last_shield_absorbed = absorbed
		state.player_shield -= absorbed
		rem -= absorbed
		modifiers.on_shield_absorb(absorbed, state)
		if state.player_shield <= 0 and absorbed > 0:
			_try_response(0)
	if rem <= 0: return 0
	if state.bond_guard_active_this_turn and state.player_hp - rem <= 0:
		state.player_hp = 1
		return 1
	if state.player_hp - rem <= 0 and modifiers.bond_lv >= 3 and modifiers.try_bond_guard():
		state.player_hp = 1
		state.bond_guard_active_this_turn = true
		_emit("BOND_GUARD_TRIGGERED", {}, "羁绊守护：锁1HP")
		return 1
	var before: int = state.player_hp
	state.player_hp = maxi(0, state.player_hp - rem)
	var actual: int = before - state.player_hp
	state.last_hp_loss = actual
	if actual > 0: _check_low_hp_triggers()
	return actual

func _pick_enemy_rule() -> int:
	var best: int = -1
	for i in range(_enemy_rule_defs.size()):
		if int(state.enemy_rule_cd[i]) > 0: continue
		var r: Dictionary = _enemy_rule_defs[i]
		if _enemy_cond(int(r.get("cond_type", 0)), int(r.get("cond_arg", 0))):
			best = i; break
	if best >= 0:
		state.enemy_rule_cd[best] = int(_enemy_rule_defs[best].get("cd", 0))
		if modifiers.has(27): _gain_player_energy(20)
	return best

func _enemy_cond(c: int, a: int) -> bool:
	match c:
		0: return state.player_hp * 100 < state.player_max_hp * a
		1: return state.player_shield > 0
		2:
			var period: int = a if a >= 2 else _enemy_period()
			return state.turn % maxi(period, 2) == 0
		3: return state.enemy_hp * 100 < state.enemy_max_hp * a
		5: return state.enemy_hp * 100 < state.enemy_max_hp * a and state.enemy_reduce_turns <= 0
		6: return false # 旧版攻击指令条件，源码已废弃
		7: return state.player_energy >= state.player_en_max
		8: return state.player_energy * 100 >= state.player_en_max * a
		9: return state.player_shield > 0 or state.attack_cmd_ready or state.attack_cmd_this_turn
	return false

func _enemy_period() -> int:
	match state.enemy_id:
		5, 25, 44: return 2
	return 3

func _try_response(resp_id: int) -> bool:
	if _responding or state.player_hp <= 0 or state.enemy_hp <= 0: return false
	var cid: int = 20 + resp_id
	for r in rules:
		if not r.enabled or r.cond1 != cid: continue
		if r.cond2 > 0 and not GambitEvaluator.evaluate(r.cond2, r.arg2, state): continue
		var sid: int = r.skill_id
		if sid < 0 or sid > 20: continue
		var cost: int = modifiers.response_cost(int(GambitEvaluator.RESPONSE_COST.get(cid, 999)))
		if int(state.player_cd.get(sid, 0)) > 0:
			if r.chip_id == 3 and int(state.player_cd.get(sid,0)) == 1 and state.player_hp > 1:
				_damage_player_self(maxi(1, state.player_hp * 10 / 100))
			else:
				state.stats["resp_cd"] = int(state.stats["resp_cd"]) + 1; continue
		if sid == 3:
			if state.player_energy < state.player_en_max:
				state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; continue
		else:
			if state.player_energy < cost:
				if modifiers.try_bond_patch(cost - state.player_energy):
					state.player_energy = 0
				else:
					state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; continue
			else:
				state.player_energy -= cost
		state.response_amp = modifiers.next_response_amp
		var spec := _skill_spec(sid)
		_responding = true
		_execute_player_skill(sid, spec, r)
		_responding = false
		if modifiers.has(17): modifiers.seize_ready = true
		if modifiers.has(24) and not state.first_response_done: _heal_player(state.player_max_hp * 15 / 100, {"from_passive": true})
		if modifiers.has(25) and not state.first_response_done:
			state.bonus_coins += 35; _gain_player_energy(20)
		state.first_response_done = true
		if modifiers.has(24) and false: pass
		if modifiers.employee_ult_id == 4:
			var best: int = 0
			for k in state.player_cd.keys(): best = maxi(best, int(state.player_cd[k]))
			if best > 0:
				for k in state.player_cd.keys():
					if int(state.player_cd[k]) == best: state.player_cd[k] = best - 1; break
		state.response_amp = 0
		modifiers.next_response_amp = 0
		modifiers.next_response_cost_delta = 0
		_emit("RESPONSE_TRIGGERED", {"response": cid, "skill_id": sid, "cost": cost}, "响应【%s】" % spec.get("name", ""))
		return true
	return false

func _gain_player_energy(n: int) -> void:
	var before: int = state.player_energy
	state.player_energy = mini(state.player_en_max, state.player_energy + n)
	var ovf: int = maxi(0, before + n - state.player_en_max)
	if ovf > 0:
		var waste: int = modifiers.on_energy_overflow(state, ovf)
		state.stats["en_ovf"] = int(state.stats["en_ovf"]) + waste

func _skill_spec(sid: int) -> Dictionary:
	if skills.has(sid): return skills[sid]
	return {"id": sid, "name": "技能%d" % sid, "hits": 0, "hit_multipliers": [], "is_attack": false,
		"cd": 0, "energy_gain": 0}

func _action_spec(aid: int) -> Dictionary:
	var base: Dictionary = actions.get(aid, {})
	if not base.is_empty():
		return base
	push_error("actions.json missing action %d" % aid)
	return {"id": aid, "name": "未知行动", "hits": 0, "hit_multipliers": [], "is_attack": false}

func _build_enemy_rules(eid: int) -> Array:
	var fixed := {
		2: [{"slot":0,"cond_type":2,"cond_arg":0,"cd":3,"action_id":30},{"slot":1,"cond_type":8,"cond_arg":80,"cd":2,"action_id":31}],
		115: [{"slot":0,"cond_type":1,"cond_arg":0,"cd":2,"action_id":4},{"slot":1,"cond_type":8,"cond_arg":80,"cd":3,"action_id":5},{"slot":2,"cond_type":3,"cond_arg":45,"cd":4,"action_id":6}],
		130: [{"slot":0,"cond_type":9,"cond_arg":0,"cd":2,"action_id":8},{"slot":1,"cond_type":7,"cond_arg":0,"cd":3,"action_id":9},{"slot":2,"cond_type":5,"cond_arg":50,"cd":4,"action_id":10}]
	}
	if enemy.has("rules") and enemy["rules"] is Array and not enemy["rules"].is_empty():
		return enemy["rules"]
	return fixed.get(eid, [{"slot":0,"cond_type":2,"cond_arg":0,"cd":3,"action_id":0}])

func _enemy_rule_cd_reset() -> void:
	state.enemy_rule_cd.clear()
	for r in _enemy_rule_defs: state.enemy_rule_cd.append(0)

func _emit(t: String, d: Dictionary = {}, txt: String = "") -> void:
	var ev := BattleEvent.make(t, d, txt)
	events.append(ev)
	state.battle_log.append(ev)
	event_emitted.emit(ev)
