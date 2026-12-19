class_name BattleEngine
extends RefCounted

signal event_emitted(event: BattleEvent)
signal step_resolved(kind: String, side: String)

const _FIXED_ENEMY_RULES := {
	2: [{"slot": 0, "cond_type": 2, "cond_arg": 0, "cd": 3, "action_id": 30}, {"slot": 1, "cond_type": 8, "cond_arg": 80, "cd": 2, "action_id": 31}],
	115: [{"slot": 0, "cond_type": 1, "cond_arg": 0, "cd": 2, "action_id": 4}, {"slot": 1, "cond_type": 8, "cond_arg": 80, "cd": 3, "action_id": 5}, {"slot": 2, "cond_type": 3, "cond_arg": 45, "cd": 4, "action_id": 6}],
	130: [{"slot": 0, "cond_type": 9, "cond_arg": 0, "cd": 2, "action_id": 8}, {"slot": 1, "cond_type": 7, "cond_arg": 0, "cd": 3, "action_id": 9}, {"slot": 2, "cond_type": 5, "cond_arg": 50, "cd": 4, "action_id": 10}],
}

var state: BattleState
var rules: Array[GambitRule] = []
var skills: Dictionary = {}
var actions: Dictionary = {}
var enemy: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var events: Array[BattleEvent] = []
var _auto: bool = false
var auto_pause_on_cp_gain: bool = true
var _responding: bool = false
var modifier_hook: Callable = Callable()
var modifiers: BattleModifiers = BattleModifiers.new()
var _enemy_rule_defs: Array = []
var _default_action: int = 0
var _primary_seq_player: int = 0
var _primary_seq_enemy: int = 0
var _weakness_matched: bool:
	get: return ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses)

func load_data() -> void:
	var reg := EraDataRegistry.shared()
	skills = reg.skills_map_for_partner("laru"); actions = reg.actions_map()

func set_modifier_hook(fn: Callable) -> void: modifier_hook = fn

func _modify(kind: String, value: int, ctx: Dictionary = {}) -> int:
	return int(modifier_hook.call(kind, value, ctx)) if modifier_hook.is_valid() else value

func start_battle(config: Dictionary) -> Array[BattleEvent]:
	events.clear(); _auto = false; _responding = false; _primary_seq_player = 0; _primary_seq_enemy = 0
	var reg := EraDataRegistry.shared()
	var partner_id := str(config.get("partner_id", "laru"))
	skills = reg.skills_map_for_partner(partner_id)
	actions = reg.actions_map()
	var eid := int(config.get("enemy_id", 1))
	enemy = reg.enemy_by_id(eid)
	if enemy.is_empty():
		push_error("Unknown enemy %s" % eid)
		return events
	state = BattleState.new()
	state.stats["rule_stats"] = {}; state.stats["resp_counts"] = {}
	state.stats["stagger_count"] = 0; state.stats["highlights"] = []
	state.partner_id = partner_id
	var pname := str(config.get("player_name", ""))
	if pname == "": pname = reg.partner_name(partner_id)
	state.player_name = pname if pname != "" else "菈露"
	state.enemy_id = eid
	state.enemy_name = str(enemy.get("name", ""))
	state.enemy_hp = int(enemy.get("hp", 1)); state.enemy_max_hp = state.enemy_hp
	state.enemy_atk = int(enemy.get("atk", 0)); state.enemy_def = int(enemy.get("def", 0)); state.enemy_spd = int(enemy.get("spd", 0))
	var rank := int(enemy.get("rank", 1))
	state.enemy_tier = "boss" if rank == 3 else ("elite" if rank == 2 else "normal")
	state.player_element = reg.partner_element(partner_id)
	state.enemy_weaknesses = reg.enemy_weaknesses(eid)
	var p: Dictionary = reg.partner_stats(partner_id)
	if p.is_empty(): p = reg.player()
	state.player_hp = int(p.get("hp", 410)); state.player_max_hp = state.player_hp
	state.player_atk = int(p.get("atk", 40)); state.player_def = int(p.get("def", 10))
	state.player_spd = int(p.get("spd", 10)); state.player_crit = int(p.get("crit", 5))
	state.player_critdmg = int(p.get("critdmg", 150)); state.player_en_max = int(p.get("en_max", 190))
	for k in ["player_hp", "player_max_hp", "player_atk", "player_def", "player_spd", "player_crit", "player_critdmg", "player_en_max"]:
		if config.has(k): state.set(k, int(config[k]))
	state.player_energy = int(config.get("start_energy", 0))
	modifiers.setup(config)
	state.command_points = int(config.get("command_points", 2 if modifiers.bond_lv >= 5 else 1))
	state.player_shield = int(config.get("start_shield", 0))
	var sh0 := state.player_shield; var en0 := state.player_energy
	modifiers.start(state)
	var sh_gain := state.player_shield - sh0; var en_gain := state.player_energy - en0; var cp_gain := 0
	if modifiers.has(27) and bool(config.get("enemy_fully_seen", false)):
		state.command_points += 1; cp_gain = 1
	state.extra_skill_ids.clear()
	for v in config.get("extra_skills", []): state.extra_skill_ids.append(int(v))
	rules.clear()
	for rd in config.get("rules", []): rules.append(GambitRule.from_dict(rd))
	if not config.has("disabled_rules"):
		var en_cnt := 0
		for g in rules:
			if g.enabled: en_cnt += 1
		modifiers.disabled_count = clampi(8 - en_cnt, 0, 8)
	if rules.is_empty(): rules.append(GambitRule.from_dict({"cond1": 0, "skill_id": 0}))
	state.stats["rule_keys"] = rules.map(func(r: GambitRule) -> Array: return r.signature())
	rng.seed = int(config.get("seed", 12345))
	var er: Variant = enemy.get("rules", [])
	_enemy_rule_defs = er if (er is Array and not (er as Array).is_empty()) else _FIXED_ENEMY_RULES.get(eid, [{"slot": 0, "cond_type": 2, "cond_arg": 0, "cd": 3, "action_id": 0}])
	_default_action = int(enemy.get("default_action_id", 0))
	state.enemy_rule_cd.resize(_enemy_rule_defs.size())
	state.enemy_rule_cd.fill(0)

	_emit("BATTLE_START", {"enemy": state.enemy_name, "hp": state.enemy_hp}, "战斗开始：%s" % state.enemy_name)
	if _weakness_matched:
		_emit("ELEMENT_MATCH", {"element": state.player_element, "weaknesses": state.enemy_weaknesses}, "属性克制生效：我方【%s】匹配敌方弱点，削韧效率 +35％！" % state.player_element)
	match modifiers.employee_ult_id:
		1: _emit("POTENTIAL_EFFECT", {"shield": sh_gain}, "【纯白护佑】开战获得 %d 护盾（12％最大HP）" % sh_gain)
		3: _emit("POTENTIAL_EFFECT", {}, "【深红盛宴】全攻击终伤 +25％，战后回复 10％ 最大HP")
		4: _emit("POTENTIAL_EFFECT", {}, "【全知镜域】敌方攻击 -15％，每次[响应]使最长冷却技能 CD -1")
	if modifiers.bond_lv >= 2 and en_gain > 0: _emit("BUFF_EFFECT", {"energy": 20}, "【战前默契】开战获得 20 能量")
	if modifiers.has(22) and en_gain > 0:
		var lv22 := modifiers.lv(22)
		_emit("POTENTIAL_EFFECT", {"energy": lv22 * 30, "damage_bonus": lv22 * 10}, "【先手必胜】开战获得 %d 能量，首次完整攻击终伤 +%d％" % [lv22 * 30, lv22 * 10])
	if cp_gain > 0: _emit("POTENTIAL_EFFECT", {"command_points": cp_gain}, "【镜面解析】洞察敌方全部行动，开战获得 1 魔王指令点")
	if partner_id == "xiaohe": _emit("BUFF_EFFECT", {"flash_stacks": 6}, "【心花弩匣】开战携带 6 发弩箭")
	_emit("TURN_START", {"turn": state.turn}, "第 %d 回合" % state.turn)
	return events

func submit_command(cmd_id: int) -> Array[BattleEvent]:
	if state == null or state.phase != "AWAITING_COMMAND": return events
	events.clear()
	if cmd_id == 9:
		_auto = true
		while state.phase == "AWAITING_COMMAND" and state.turn < 100:
			var cp_before := state.command_points
			_apply_command(0); _resolve_current_turn()
			if auto_pause_on_cp_gain and cp_before == 0 and state.command_points > 0 and state.phase == "AWAITING_COMMAND":
				_emit("BUFF_EFFECT", {"auto_paused": true, "command_points": state.command_points}, "【自动暂停】获得新的魔王指令点（当前 %d 点），已暂停等待下令" % state.command_points)
				_emit_turn_start()
				break
			if state.phase == "AWAITING_COMMAND": _emit_turn_start()
		_auto = false
		return events
	_apply_command(cmd_id); _resolve_current_turn()
	if state.phase == "AWAITING_COMMAND": _emit_turn_start()
	return events

func _emit_turn_start() -> void:
	_primary_seq_player = 0; _primary_seq_enemy = 0
	_emit("TURN_START", {"turn": state.turn}, "第 %d 回合" % state.turn)

func resolve_turn(cmd_id: int = 0) -> Array[BattleEvent]: return submit_command(cmd_id)

# ---- Shared state micro-helpers ----
func _has_enemy_debuff() -> bool:
	return state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0 or state.enemy_def_reduce_turns > 0

func _dispel_enemy() -> bool:
	var had := state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
	state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
	return had

func _reduce_max_cd(keys: Array, exclude_sid: int = -1) -> bool:
	var best := 0; var bk := -1
	for k in keys:
		var ki := int(k)
		if ki == exclude_sid: continue
		var cd := int(state.player_cd.get(k, 0))
		if cd > best: best = cd; bk = ki
	if bk >= 0 and best > 0:
		state.player_cd[bk] = best - 1
		return true
	return false

func _apply_vuln(pct: int, turns: int, keep_max_turns: bool = true) -> void:
	state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, pct)
	state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, turns) if keep_max_turns else turns

func _grant_player_shield(base: int, ctx: Dictionary) -> void:
	var pct := 100
	var passive := bool(ctx.get("from_passive", false)) or str(ctx.get("source", "")) == "command"
	var chip := int(ctx.get("chip", 0))
	if not passive:
		if modifiers.has(12): pct += modifiers.disabled_count * modifiers.lv(12) * 5
		if modifiers.has(14) and int(ctx.get("rule_index", -1)) == 0 and modifiers.slot1_used < modifiers.lv(14): pct += modifiers.lv(14) * 10
		if int(ctx.get("responding", 0)) == 1 and state.response_amp > 0: pct += 25
		if chip == 5: pct += 25
	if chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60): pct += 35
	state.player_shield += base * pct / 100
	_check_low_hp_triggers()

func _heal_player(base: int, ctx: Dictionary) -> void:
	var pct := 100
	var passive := bool(ctx.get("from_passive", false)) or str(ctx.get("source", "")) == "command"
	var chip := int(ctx.get("chip", 0))
	if not passive:
		if int(ctx.get("responding", 0)) == 1 and state.response_amp > 0: pct += 25
		if chip == 5: pct += 25
	if chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60): pct += 35
	var amt := base * pct / 100
	if modifiers.has(23): amt /= 2
	state.player_hp = mini(state.player_max_hp, state.player_hp + amt)

func _damage_player_self(cost: int) -> void:
	state.player_hp = maxi(1, state.player_hp - maxi(0, cost))
	_check_low_hp_triggers()

func _check_low_hp_triggers() -> void:
	if modifiers.has(19) and not modifiers.low_hp_triggered and state.player_hp > 0 and state.player_hp * 100 <= state.player_max_hp * 30:
		modifiers.low_hp_triggered = true
		var sh := state.player_max_hp * modifiers.lv(19) * 6 / 100
		state.player_shield += sh; state.command_points += 1
		_emit("POTENTIAL_EFFECT", {"shield": sh}, "【重整旗鼓】触发！获得 %d 护盾，回复 1 魔王指令点" % sh)

func _apply_command(cmd: int) -> void:
	if cmd < 1 or cmd > 3: return
	var def := command_def(cmd)
	var cost := int(def.point_cost)
	if state.command_points < cost:
		_emit("COMMAND_BLOCKED", {"cmd": cmd}, "指令点不足"); return
	state.command_points -= cost
	var had_cd := false
	if modifiers.has(18):
		for k in state.player_cd:
			if int(state.player_cd[k]) > 0: had_cd = true; break
	modifiers.on_command(state)
	if had_cd:
		_emit("POTENTIAL_EFFECT", {"cd_reduced": modifiers.lv(18), "command_related": true}, "【指令超载】全部技能冷却 -%d" % modifiers.lv(18))
	if modifiers.has(24):
		var hp0 := state.player_hp
		_heal_player(state.player_max_hp * 14 / 100, {"from_passive": true})
		if state.player_hp > hp0: _emit("COMMAND_EFFECT", {"heal": state.player_hp - hp0}, "【魔王指令】触发潜能回复 %d HP" % (state.player_hp - hp0))
	match cmd:
		1:
			var g_en := int(def.energy_gain)
			var g_sh := int(def.shield_pct)
			var g_red := clampi(int(def.damage_reduction_pct), 0, 100)
			var en0 := state.player_energy
			state.player_energy = mini(state.player_en_max, state.player_energy + g_en)
			var sh0 := state.player_shield
			_grant_player_shield(state.player_max_hp * g_sh / 100, {"source": "command"})
			state.guard_active = true; state.guard_reduction_pct = g_red
			var en_g := state.player_energy - en0; var sh_g := state.player_shield - sh0
			_emit("COMMAND_USED", {"cmd": "defend", "energy": en_g, "energy_def": g_en, "shield": sh_g, "shield_pct": g_sh, "damage_reduction": g_red},
				"【魔王指令】防御指令：+%d 能量，获得 %d 护盾（%d％），本回合受击减伤 %d％" % [en_g, sh_g, g_sh, g_red])
		2:
			state.dodge_ready = true; state.dodge_energy_reward = int(def.energy_on_dodge_success); state.dodge_source = "command"
			_emit("COMMAND_USED", {"cmd": "dodge"}, "【魔王指令】闪避指令：准备完全闪避下一次敌方攻击（成功时 +%d 能量）" % state.dodge_energy_reward)
		3:
			var before := state.player_energy
			state.player_energy = mini(state.player_en_max, before + int(def.energy_gain))
			state.attack_cmd_ready = true; state.attack_cmd_turns = int(def.duration_turns); state.attack_cmd_this_turn = true
			_emit("COMMAND_USED", {"cmd": "attack", "energy": state.player_energy - before}, "【魔王指令】攻击指令：+%d 能量，下次完整攻击伤害 +%d％" % [state.player_energy - before, int(def.damage_bonus_pct)])
	_apply_command_element_synergy()

func _apply_command_element_synergy() -> void:
	match ElementSystem.normalize(state.player_element):
		"光":
			_gain_player_energy(15); state.next_attack_crit_bonus += 25
			_emit("ELEMENT_SYNERGY", {"element": "光", "energy": 15, "crit_bonus": 25}, "【魔王指令协同 · 光】回复 15 能量，下一次攻击暴击率 +25％")
		"暗":
			_apply_vuln(15, 2)
			_emit("ELEMENT_SYNERGY", {"element": "暗", "vuln": 15}, "【魔王指令协同 · 暗】施加 2 回合 15％ 易伤")
		"水":
			state.enemy_soak_turns = maxi(state.enemy_soak_turns, 1)
			var hp0 := state.player_hp
			_heal_player(state.player_max_hp * 6 / 100, {"from_passive": true})
			_emit("ELEMENT_SYNERGY", {"element": "水", "heal": state.player_hp - hp0}, "【魔王指令协同 · 水】施加 1 回合【水浸】，回复 6％ 最大HP")
		"火":
			state.enemy_burn_dmg = _calc_burn_dmg(); state.enemy_burn_turns = maxi(state.enemy_burn_turns, 2); state.next_attack_bonus_dmg_pct += 20
			_emit("ELEMENT_SYNERGY", {"element": "火", "burn": state.enemy_burn_dmg, "bonus_dmg": 20}, "【魔王指令协同 · 火】施加 2 回合【灼烧】，下一次攻击终伤 +20％")
		"地":
			var sh := state.player_max_hp * 6 / 100
			state.player_shield += sh; state.next_attack_extra_toughness += 15
			_emit("ELEMENT_SYNERGY", {"element": "地", "shield": sh, "extra_toughness": 15}, "【魔王指令协同 · 地】获得 %d 护盾，下一次攻击额外削韧 15" % sh)
		"风":
			var reduced := _reduce_max_cd(state.player_cd.keys())
			state.next_attack_bonus_dmg_pct += 15
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 3); state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			_emit("ELEMENT_SYNERGY", {"element": "风", "bonus_dmg": 15, "spd": 3, "reduced": reduced}, "【魔王指令协同 · 风】" + ("最长冷却技能 CD -1，" if reduced else "") + "下一次攻击终伤 +15％，2 回合速度 +3")

func _calc_burn_dmg() -> int:
	var atk := float(modifiers.player_atk(state.player_atk, state))
	return maxi(1, mini(maxi(int(round(float(state.enemy_max_hp) * 0.04)), int(round(atk * 0.90))), int(round(atk * 1.80))))

func _apply_toughness_damage(base_amount: int, chip_id: int = 0) -> bool:
	if state.staggered or base_amount <= 0: return false
	var td := base_amount
	if _weakness_matched: td = maxi(1, int(round(float(td) * 1.35)))
	if state.enemy_soak_turns > 0: td = td * 140 / 100
	if chip_id == 8: td = td * 140 / 100
	state.toughness = maxi(0, state.toughness - td)
	if state.toughness <= 0:
		_trigger_stagger(chip_id)
		return true
	return false

func _trigger_stagger(chip_id: int = 0) -> void:
	if state.staggered: return
	state.staggered = true; state.stagger_skip_done = false; state.stagger_recover_pending = false
	state.stats["stagger_count"] = int(state.stats.get("stagger_count", 0)) + 1
	_emit("STAGGER_TRIGGERED", {}, "敌方失衡：受伤+50％")
	if chip_id == 8:
		_gain_player_energy(20)
		_emit("CHIP_EFFECT", {"energy": 20}, "【闪光之时】破韧触发失衡，额外回复 20 能量")
	_trigger_element_break_resonance()
	_try_response(4)

func _trigger_element_break_resonance() -> void:
	var eff_atk := modifiers.player_atk(state.player_atk, state)
	match ElementSystem.normalize(state.player_element):
		"光":
			_gain_player_energy(25); state.resonance_next_crit = true; state.resonance_next_pierce = maxi(state.resonance_next_pierce, 30)
			_emit("ELEMENT_BREAK", {"element": "光", "energy": 25, "crit": true, "pierce": 30}, "【破韧效果 · 光】回复 25 能量，下一次攻击必定暴击并无视 30％ 防御")
		"暗":
			_apply_vuln(20, 2)
			var td := clampi(int(round(float(state.enemy_max_hp) * 0.06)), 1, int(round(float(eff_atk) * 2.20)))
			state.enemy_hp = maxi(0, state.enemy_hp - td)
			_emit("ELEMENT_BREAK", {"element": "暗", "vuln": 20, "true_damage": td}, "【破韧效果 · 暗】施加 2 回合 20％ 易伤，并造成 %d 真实伤害" % td)
		"水":
			state.enemy_soak_turns = maxi(state.enemy_soak_turns, 2)
			state.enemy_def_reduce_pct = maxi(state.enemy_def_reduce_pct, 25); state.enemy_def_reduce_turns = maxi(state.enemy_def_reduce_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "水", "soak": 2, "def_reduce": 25}, "【破韧效果 · 水】施加 2 回合【水浸】，2 回合敌方防御 -25％")
		"火":
			state.enemy_burn_dmg = _calc_burn_dmg(); state.enemy_burn_turns = maxi(state.enemy_burn_turns, 3); _apply_vuln(15, 2)
			_emit("ELEMENT_BREAK", {"element": "火", "burn": state.enemy_burn_dmg, "vuln": 15}, "【破韧效果 · 火】施加 3 回合【灼烧】（%d）与 2 回合 15％ 易伤" % state.enemy_burn_dmg)
		"地":
			var sh := state.player_max_hp * 8 / 100
			state.player_shield += sh; state.player_def_buff_pct = maxi(state.player_def_buff_pct, 25); state.player_def_buff_turns = maxi(state.player_def_buff_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "地", "shield": sh, "def_buff": 25}, "【破韧效果 · 地】获得 %d 护盾，2 回合自身防御 +25％" % sh)
		"风":
			for k in state.player_cd:
				if int(state.player_cd[k]) > 0: state.player_cd[k] = int(state.player_cd[k]) - 1
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 4); state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			state.element_dmg_buff_pct = maxi(state.element_dmg_buff_pct, 15); state.element_dmg_buff_turns = maxi(state.element_dmg_buff_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "风", "spd": 4, "dmg_buff": 15}, "【破韧效果 · 风】全部冷却技能 CD -1，2 回合【迅风】（速度 +4、终伤 +15％）")

func _flush_resonance_next_attack() -> void:
	if state.resonance_next_crit: state.force_crit_next = true; state.resonance_next_crit = false
	if state.resonance_next_pierce > 0: state.next_attack_pen = maxi(state.next_attack_pen, state.resonance_next_pierce); state.resonance_next_pierce = 0

func _settle_skill_post_effects(sid: int, is_attack: bool, chip: int) -> void:
	if is_attack:
		if sid == 21 and _weakness_matched:
			_apply_toughness_damage(20, chip); _emit("BUFF_EFFECT", {"toughness": 20}, "【弱点狙击】弱点匹配，额外削减 20 韧性")
		if state.next_attack_extra_toughness > 0: _apply_toughness_damage(state.next_attack_extra_toughness, chip)
		if chip == 12:
			_apply_vuln(15, 2)
			state.enemy_def_reduce_pct = maxi(state.enemy_def_reduce_pct, 15); state.enemy_def_reduce_turns = maxi(state.enemy_def_reduce_turns, 2)
			_emit("CHIP_EFFECT", {"vuln": 15, "def_reduce": 15}, "【潋滟故池水】命中施加 2 回合 15％ 易伤与 15％ 破防")
		if chip == 13 and _has_enemy_debuff():
			var hp0 := state.player_hp; _heal_player(state.player_max_hp * 4 / 100, {"chip": chip})
			if state.player_hp > hp0: _emit("CHIP_EFFECT", {"heal": state.player_hp - hp0}, "【午夜，堕天使】敌方持有减益，回复 4％ 最大HP")
		if sid == 22: _apply_vuln(15, 2); _emit("BUFF_EFFECT", {"vuln": 15}, "【蚀痕连刺】命中施加 2 回合 15％ 易伤")
		if sid == 24:
			state.enemy_burn_dmg = _calc_burn_dmg(); state.enemy_burn_turns = maxi(state.enemy_burn_turns, 3); _apply_vuln(15, 2)
			_emit("BUFF_EFFECT", {"burn": state.enemy_burn_dmg, "vuln": 15}, "【炽焰烙印】命中施加 3 回合【灼烧】与 2 回合 15％ 易伤")
		if sid == 26 and (state.staggered or state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0):
			var hp0 := state.player_hp; _heal_player(state.player_max_hp * 6 / 100, {"chip": chip})
			if state.player_hp > hp0: _emit("BUFF_EFFECT", {"heal": state.player_hp - hp0}, "【破势终结】敌方失衡或持有异常，回复 6％ 最大HP")
	if chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60):
		var sh := state.player_max_hp * 7 / 100; state.player_shield += sh
		_emit("CHIP_EFFECT", {"shield": sh}, "【紧急救援】获得 7％ 最大HP护盾")
	if chip == 11 and _reduce_max_cd(state.player_cd.keys(), sid):
		_emit("CHIP_EFFECT", {"cd_reduced": 1}, "【信笺乘风而去】除本技能外最长冷却技能 CD -1")

func apply_turn_start_modifiers() -> void:
	if modifiers.has(26):
		var hp0 := state.player_hp
		_damage_player_self(maxi(1, state.player_hp * 5 / 100))
		_gain_player_energy(15)
		_emit("POTENTIAL_EFFECT", {"hp_cost": hp0 - state.player_hp, "energy": 15}, "【猩红契约】回合初扣 %d HP，回复 15 能量（全攻击终伤 +35％）" % (hp0 - state.player_hp))
	if state.partner_id == "natsuka" and state.wind_fury_turns > 0:
		_gain_player_energy(15); _emit("BUFF_EFFECT", {"energy": 15}, "【风怒】回合初回复 15 能量")
	modifiers.turn_start(state)

func _resolve_current_turn() -> void:
	state.stats["turns"] = int(state.stats["turns"]) + 1
	if state.staggered and state.stagger_recover_pending:
		state.staggered = false; state.stagger_recover_pending = false; state.stagger_skip_done = false
		state.toughness = 100; state.toughness_remainder = 0
		_emit("STAGGER_RECOVERED", {}, "敌方从失衡中恢复，韧性回满")
	if state.player_hp <= 0: _finish("DEFEAT"); return
	apply_turn_start_modifiers()
	step_resolved.emit("turn_start", "")
	var order: Array = compute_turn_order(maxi(1, modifiers.player_spd(state.player_spd, state)), maxi(1, state.enemy_spd))["order"]
	for who in order:
		if who == "player":
			_player_act(); step_resolved.emit("player", "player")
		else:
			_enemy_act(); step_resolved.emit("enemy", "enemy")
		if state.player_hp <= 0: _finish("DEFEAT"); return
		if state.enemy_hp <= 0: _finish("VICTORY"); return
	if state.partner_id == "laru":
		var fraw := modifiers.turn_end(state)
		if fraw > 0 and state.enemy_hp > 0:
			if state.staggered: fraw = fraw * 150 / 100
			var fd := _deal_enemy_damage(fraw, "field")
			_emit("FIELD_DAMAGE", {"damage": fd, "turns_left": state.field_turns}, "【雷域】回合末追加伤害 %d（剩余 %d 回合）" % [fd, state.field_turns])
			if state.enemy_hp <= 0: _finish("VICTORY"); return
	elif _partner_turn_end():
		return
	_end_turn()

static func compute_turn_order(p_spd: int, e_spd: int) -> Dictionary:
	var player_first := p_spd >= e_spd
	var fast_actions := clampi(maxi(p_spd, e_spd) / maxi(1, mini(p_spd, e_spd)), 1, 3)
	var seq: Array = [true, false] if fast_actions == 1 else ([true, false, true] if fast_actions == 2 else [true, false, true, true])
	var order: Array[String] = []
	for is_fast in seq: order.append("player" if is_fast == player_first else "enemy")
	return {"player_spd": p_spd, "enemy_spd": e_spd, "player_first": player_first, "fast_actions": fast_actions, "order": order}

# 仅在独立状态上执行下令与回合初效果，不选招、不推进战斗、不触发外部监听。
func _preview(cmd: int) -> BattleEngine:
	var sim := BattleEngine.new()
	sim.state = BattleState.new()
	for pair in [[state, sim.state], [modifiers, sim.modifiers]]:
		for prop in pair[0].get_property_list():
			if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or prop.name in ["battle_log", "stats"]: continue
			var value: Variant = pair[0].get(prop.name)
			pair[1].set(prop.name, value.duplicate(true) if value is Array or value is Dictionary else value)
	if cmd > 0:
		sim.state.command_points = maxi(sim.state.command_points, int(command_def(cmd).point_cost))
		sim._apply_command(cmd)
	return sim

func _project_order() -> Dictionary:
	apply_turn_start_modifiers()
	var d := compute_turn_order(maxi(1, modifiers.player_spd(state.player_spd, state)), maxi(1, state.enemy_spd))
	d["turn"] = state.turn; d["staggered"] = state.staggered and not state.stagger_recover_pending
	return d

func preview_turn_order() -> Dictionary:
	if state == null: return {}
	var d := _preview(0)._project_order()
	if d.staggered:
		d["label"] = "第 %d 回合 · 敌失衡跳过" % state.turn
		return d
	var marks := "①②③"; var numbered := int(d["fast_actions"]) > 1
	var pname := state.player_name if state.player_name != "" else "菈露"
	var pn := 0; var en := 0; var parts: PackedStringArray = []
	for side in d["order"]:
		if side == "player":
			parts.append(pname + (marks[pn] if numbered else "")); pn += 1
		else:
			parts.append("敌" + (marks[en] if numbered else "")); en += 1
	d["label"] = "第 %d 回合 · %s" % [state.turn, " → ".join(parts)]
	return d

func preview_command(cmd_id: int) -> String:
	if state == null or cmd_id not in [1, 2, 3]: return ""
	var d := command_def(cmd_id)
	var sim := _preview(cmd_id)
	var after := sim.state
	var parts: PackedStringArray = []
	var synergy: Dictionary = {}
	for ev in sim.events:
		if ev.type == "ELEMENT_SYNERGY": synergy = ev.data
		if ev.data.has("cd_reduced"): parts.append("全技能CD-%d" % int(ev.data.cd_reduced))
	var elem := ElementSystem.spec(state.player_element)
	var gain := after.player_energy - state.player_energy
	var overflow := int(d.energy_gain) + int(synergy.get("energy", 0)) - gain
	if gain > 0: parts.append("立即 +%d 能量" % gain)
	if overflow > 0: parts.append("溢出 %d" % overflow)
	if after.player_shield > state.player_shield: parts.append("护盾 +%d" % (after.player_shield - state.player_shield))
	var heal := after.player_hp - state.player_hp
	if heal > 0: parts.append("回复 %d HP（→ %d/%d）" % [heal, after.player_hp, after.player_max_hp])
	match cmd_id:
		1: parts.append("本回合减伤 %d％" % after.guard_reduction_pct)
		2: parts.append("完全闪避下次敌方攻击，闪避成功 +%d 能量" % after.dodge_energy_reward)
		3: parts.append("下次完整攻击终伤 +%d％" % int(d.damage_bonus_pct))
	if after.player_energy == after.player_en_max:
		parts.append("能量补满" if gain > 0 else "能量已满")
		var cd := int(after.player_cd.get(3, 0))
		if cd > 0: parts.append("绝招仍冷却 %d 回合" % cd)
		elif rules.any(func(r: GambitRule) -> bool: return r.enabled and GambitEvaluator.is_response(r.cond1)):
			parts.append("响应可能先耗能")
	var order := sim._project_order()
	var first := "我方先手" if order.player_first else "敌方先手"
	if order.staggered: first = "敌失衡跳过"
	elif order.fast_actions > 1: first += "（%d 动）" % order.fast_actions
	parts.append("速度 %d 比 %d，%s" % [order.player_spd, order.enemy_spd, first])
	var bonus := str(elem.cmd_short)
	if elem.name == "风" and not synergy.get("reduced", false): bonus = "加速·增伤"
	parts.append("属性协同（%s）：%s" % [elem.name, bonus])
	return "；".join(parts)

func _bump_rule_stat(idx: int, field: String) -> void:
	if field != "used" and not state.stats.has("first_skip") and not GambitEvaluator.is_response(rules[idx].cond1):
		state.stats["first_skip"] = {"slot": idx + 1, "turn": state.turn, "missing": state.player_en_max - state.player_energy if field == "en_skip" else 0}
	var rs: Dictionary = state.stats["rule_stats"]
	var key := str(idx)
	var e: Dictionary = rs.get(key, {"used": 0, "cd_skip": 0, "en_skip": 0})
	e[field] = int(e.get(field, 0)) + 1
	rs[key] = e

func _finalize_battle_highlights() -> void:
	var out: Array[String] = []
	var rc: Dictionary = state.stats.get("resp_counts", {})
	var best_name := ""; var best := 0
	for k in rc:
		if int(rc[k]) > best: best = int(rc[k]); best_name = str(k)
	if best > 0:
		var line := "响应【%s】发动 %d 次" % [best_name, best]
		var dodges: Dictionary = state.stats.get("response_dodges", {})
		if not dodges.is_empty() and best_name == str(_skill_spec(17).name):
			var action: String = dodges.keys()[0]
			line += "，挡下【%s】%d 次" % [action, dodges[action]]
		out.append(line)
	var stg := int(state.stats.get("stagger_count", 0))
	if stg > 0 and out.size() < 2: out.append("成功击破敌方韧性 %d 次" % stg)
	var mh := int(state.stats.get("max_hit", 0))
	if mh > 0 and out.size() < 2:
		var mn := str(state.stats.get("max_hit_name", ""))
		out.append("单次最高伤害 %d%s" % [mh, "（%s）" % mn if mn != "" else ""])
	state.stats["highlights"] = out

func _finish(p: String) -> void:
	if not state.battle_end_payload.is_empty(): return
	_finalize_battle_highlights()
	state.finish(p)
	var payload: Dictionary = {"result": p, "stats": state.stats.duplicate(true)}
	if modifiers.employee_ult_id == 1: payload["post_battle_heal_pct"] = 12
	elif modifiers.employee_ult_id == 3: payload["post_battle_heal_pct"] = 10
	if modifiers.has(25): payload["bonus_coins"] = state.bonus_coins
	state.battle_end_payload = payload
	_emit("BATTLE_END", payload, "战斗结束：%s" % p)
	step_resolved.emit("end", "")

func _end_turn() -> void:
	if state.enemy_burn_turns > 0 and state.enemy_hp > 0:
		var b0 := state.enemy_hp
		state.enemy_hp = maxi(0, state.enemy_hp - maxi(1, state.enemy_burn_dmg))
		_emit("BURN_TICK", {"damage": b0 - state.enemy_hp}, "【灼烧】回合末结算 %d 点火焰伤害" % (b0 - state.enemy_hp))
		if state.enemy_hp <= 0: _finish("VICTORY"); return
	state.guard_active = false; state.guard_reduction_pct = 0; state.bond_guard_active_this_turn = false
	state.self_taken_up_turn = 0; modifiers.next_response_cost_delta = 0; modifiers.next_response_amp = 0
	state.player_reflect_turns = maxi(0, state.player_reflect_turns - 1)
	state.attack_cmd_this_turn = false
	if state.attack_cmd_ready: state.attack_cmd_turns = maxi(1, state.attack_cmd_turns)
	for k in state.player_cd: state.player_cd[k] = maxi(0, int(state.player_cd[k]) - 1)
	for i in range(state.enemy_rule_cd.size()): state.enemy_rule_cd[i] = maxi(0, state.enemy_rule_cd[i] - 1)
	state.enemy_charge_turns = maxi(0, state.enemy_charge_turns - 1)
	state.enemy_soak_turns = maxi(0, state.enemy_soak_turns - 1)
	state.wind_fury_turns = maxi(0, state.wind_fury_turns - 1)
	state.enemy_burn_turns = maxi(0, state.enemy_burn_turns - 1)
	state.enemy_atk_buff_turns = maxi(0, state.enemy_atk_buff_turns - 1)
	if state.enemy_atk_buff_turns == 0: state.enemy_atk_buff_pct = 0
	state.enemy_reduce_turns = maxi(0, state.enemy_reduce_turns - 1)
	if state.enemy_reduce_turns == 0: state.enemy_reduce_pct = 0
	state.enemy_reflect_turns = maxi(0, state.enemy_reflect_turns - 1)
	if state.enemy_reflect_turns == 0: state.enemy_reflect_pct = 0
	state.enemy_vuln_turns = maxi(0, state.enemy_vuln_turns - 1)
	if state.enemy_vuln_turns == 0: state.enemy_vuln_pct = 0
	state.player_atk_buff_turns = maxi(0, state.player_atk_buff_turns - 1)
	if state.player_atk_buff_turns == 0: state.player_atk_buff_pct = 0
	state.enemy_def_reduce_turns = maxi(0, state.enemy_def_reduce_turns - 1)
	if state.enemy_def_reduce_turns == 0: state.enemy_def_reduce_pct = 0
	state.player_def_buff_turns = maxi(0, state.player_def_buff_turns - 1)
	if state.player_def_buff_turns == 0: state.player_def_buff_pct = 0
	state.player_spd_buff_turns = maxi(0, state.player_spd_buff_turns - 1)
	if state.player_spd_buff_turns == 0: state.player_spd_buff_val = 0
	state.element_dmg_buff_turns = maxi(0, state.element_dmg_buff_turns - 1)
	if state.element_dmg_buff_turns == 0: state.element_dmg_buff_pct = 0
	state.turn += 1; state.phase = "AWAITING_COMMAND"
	step_resolved.emit("turn_end", "")

func _player_act() -> void:
	var rule := _pick_rule()
	var sid := rule.skill_id if rule != null else 0
	if rule == null: state.stats["no_rule"] = int(state.stats["no_rule"]) + 1
	if sid < 0 or not skills.has(sid) or int(state.player_cd.get(sid, 0)) > 0: sid = 0
	var spec := _skill_spec(sid)
	if spec.is_empty(): sid = 0; spec = _skill_spec(0)
	if state.stats.has("first_skip"): state.stats.first_skip.get_or_add("action", spec.name)
	_execute_player_skill(sid, spec, rule, true)

func _player_skill_data(sid: int, hits: int, primary_action: bool = false) -> Dictionary:
	var d: Dictionary = {"skill_id": sid, "hits": hits}
	if primary_action: d["primary_action"] = true; d["seq"] = maxi(1, _primary_seq_player)
	return d

func _try_chip3_force_cast(r: GambitRule, sid: int) -> bool:
	if r.chip_id == 3 and int(state.player_cd.get(sid, 0)) == 1 and state.player_hp > 1:
		var hp0 := state.player_hp
		_damage_player_self(maxi(1, state.player_hp * 10 / 100))
		state.player_cd[sid] = 0
		_emit("CHIP_EFFECT", {"hp_cost": hp0 - state.player_hp}, "【空与花之诗】消耗 %d HP（10％）强行释放冷却中技能！" % (hp0 - state.player_hp))
		return true
	return false

func _pick_rule() -> GambitRule:
	for idx in range(rules.size()):
		var r := rules[idx]
		if not r.enabled or not GambitEvaluator.evaluate(r.cond1, r.arg1, state): continue
		if r.cond2 > 0 and not GambitEvaluator.evaluate(r.cond2, r.arg2, state): continue
		var sid := r.skill_id
		if sid < 0 or not skills.has(sid): continue
		if sid == 3 and state.player_energy < state.player_en_max:
			_bump_rule_stat(idx, "en_skip"); continue
		if int(state.player_cd.get(sid, 0)) > 0 and not _try_chip3_force_cast(r, sid):
			_bump_rule_stat(idx, "cd_skip"); continue
		_bump_rule_stat(idx, "used")
		return r
	return null

func _execute_player_skill(sid: int, spec: Dictionary, rule: GambitRule, primary_action: bool = false) -> void:
	if primary_action: _primary_seq_player += 1
	spec = modifiers.modify_skill(sid, spec, state)
	state.current_sid = sid
	state.current_rule_index = rules.find(rule)
	state.current_rule_conditional = rule != null and (rule.cond1 > 0 or rule.cond2 > 0)
	var flash0 := state.flash_stacks; var last_sid0 := modifiers.last_skill_id; var field0 := state.field_turns > 0
	var need_cd_snap := state.partner_id == "laru" and sid == 0 and modifiers.has(0)
	var cd1 := int(state.player_cd.get(1, 0)) if need_cd_snap else 0
	var cd2 := int(state.player_cd.get(2, 0)) if need_cd_snap else 0
	var cd3 := int(state.player_cd.get(3, 0)) if need_cd_snap else 0

	# Pre-cast partner hooks
	var chitose_enh := false; var chitose_ult_c := 0; var xiaohe_reload := false
	match state.partner_id:
		"laru":
			if sid == 1 and modifiers.has(4) and _dispel_enemy():
				state.skill_damage_bonus = 45
				_emit("POTENTIAL_EFFECT", {"dispel": true, "damage_bonus": 45}, "【净蚀突刺】驱散敌方全部增益，本次终伤 +45％！")
			if sid == 3 and _responding and modifiers.has(11):
				var hp0 := state.player_hp; state.skill_damage_bonus += 35
				_heal_player(state.player_max_hp * 10 / 100, {"chip": state.current_chip, "responding": 1})
				_emit("POTENTIAL_EFFECT", {"heal": state.player_hp - hp0, "damage_bonus": 35}, "【瞬雷截击】响应释放：终伤 +35％，回复 %d HP" % (state.player_hp - hp0))
		"chitose":
			if sid == 1 and not _responding:
				var need := 2 if modifiers.has(3) else 3
				if state.flash_stacks >= need:
					state.flash_stacks -= need; chitose_enh = true; spec = spec.duplicate()
					var nm := int(spec.get("multiplier", 180)) + (220 if modifiers.has(3) else 160)
					spec["multiplier"] = nm; spec["hits"] = 1; spec["hit_multipliers"] = [nm]
					spec["ignore_def_pct"] = maxi(int(spec.get("ignore_def_pct", 0)), 50)
					_emit("POTENTIAL_EFFECT", {"stacks": need, "multiplier": nm}, "【强化泷闪】消耗 %d 层水刃势，倍率提升至 %d％、无视 50％ 防御、额外削韧 20！" % [need, nm])
			elif sid == 3:
				if modifiers.has(9): chitose_ult_c = state.flash_stacks; state.flash_stacks = 0; modifiers.flash_stacks = 0
				if modifiers.has(11): state.force_crit_next = true
		"xiaohe":
			if sid == 0:
				state.flash_stacks = maxi(0, state.flash_stacks - (3 if modifiers.has(0) else 2))
				xiaohe_reload = state.flash_stacks <= 0

	var hits := int(spec.get("hits", 1))
	if sid == 18 and _dispel_enemy():
		_gain_player_energy(25); _emit("BUFF_EFFECT", {"dispel": true, "energy": 25}, "【净空驱散】驱散敌方全部增益，回复 25 能量")
	var mults: Array = spec.get("hit_multipliers", [int(spec.get("multiplier", 100))])
	var is_attack := bool(spec.get("is_attack", hits > 0))
	var pen := int(spec.get("ignore_def_pct", 0))
	var chip := rule.chip_id if rule != null else 0
	state.current_chip = chip
	if chip == 4: pen += 25
	if modifiers.has(14) and state.current_rule_index == 0 and modifiers.slot1_used < modifiers.lv(14): pen += 30
	if state.next_attack_pen > 0: pen = mini(100, pen + state.next_attack_pen)
	var used_atk_cmd := state.attack_cmd_ready

	if is_attack:
		var total := 0; var chip7_sh := 0; var xiaohe_ls := 0
		if state.partner_id == "xiaohe" and sid == 2:
			total = _execute_xiaohe_bingo(pen, chip)
		else:
			var n_hits := maxi(hits, 1)
			for i in range(n_hits):
				var m := int(mults[i] if i < mults.size() else mults[mults.size() - 1]) + (50 if chip == 6 else 0)
				var fcn := state.force_crit_next
				if state.partner_id == "chitose" and sid == 0 and modifiers.has(0) and i == n_hits - 1: state.force_crit_next = true
				var dmg := _damage_player(m, pen)
				state.force_crit_next = fcn
				if state.partner_id == "xiaohe" and sid == 0:
					if xiaohe_reload: dmg = dmg * 140 / 100
					if state.empowered_basic_hits > 0: dmg = dmg * 150 / 100; state.empowered_basic_hits -= 1
				if state.partner_id == "chitose" and sid == 3 and chitose_ult_c > 0: dmg = dmg * (100 + chitose_ult_c * 18) / 100
				var dealt := _deal_enemy_damage(dmg, "player")
				total += dealt
				if state.partner_id == "chitose" and sid == 0 and modifiers.has(2) and state.enemy_hp > 0:
					var td := mini(maxi(1, maxi(0, state.enemy_max_hp - state.enemy_hp) * 3 / 100), maxi(1, modifiers.player_atk(state.player_atk, state) * 80 / 100))
					state.enemy_hp = maxi(0, state.enemy_hp - td); total += td
				if state.partner_id == "xiaohe" and sid == 0 and modifiers.has(1) and state.enemy_vuln_turns > 0:
					_apply_toughness_damage(5, chip)
				if state.partner_id == "xiaohe" and sid == 3 and modifiers.has(11):
					var stolen := mini(dealt * 10 / 100, maxi(0, state.player_max_hp * 20 / 100 - xiaohe_ls))
					if stolen > 0: xiaohe_ls += stolen; state.player_hp = mini(state.player_max_hp, state.player_hp + stolen)
				if chip == 7:
					var sh7 := state.player_max_hp * 3 / 100; state.player_shield += sh7; chip7_sh += sh7
		if chip7_sh > 0: _emit("CHIP_EFFECT", {"shield": chip7_sh}, "【与骨共舞】命中叠加 %d 护盾" % chip7_sh)
		if xiaohe_ls > 0: _emit("POTENTIAL_EFFECT", {"heal": xiaohe_ls}, "【躺赢计划】吸血回复 %d HP" % xiaohe_ls)
		if sid == 3 and state.player_energy >= state.player_en_max: state.player_energy = 0
		if state.attack_cmd_ready: state.attack_cmd_ready = false; state.attack_cmd_turns = 0
		var pdata := _player_skill_data(sid, hits, primary_action)
		pdata["name"] = str(spec.get("name", "技能")); pdata["damage"] = total
		if used_atk_cmd:
			pdata["attack_cmd_used"] = true; pdata["command_feedback"] = "（攻击指令生效 +%d％）" % int(command_def(3).damage_bonus_pct)
			_emit("PLAYER_SKILL", pdata, "%s发动【%s】，造成 %d 伤害（攻击指令生效 +60％）" % [state.player_name, spec.get("name", ""), total])
		else:
			_emit("PLAYER_SKILL", pdata, "%s发动【%s】，造成 %d 伤害" % [state.player_name, spec.get("name", ""), total])
	else:
		var hp0 := state.player_hp; var sh0 := state.player_shield
		_apply_player_utility(sid)
		var utxt := "%s发动【%s】" % [state.player_name, spec.get("name", "")]
		match sid:
			14: utxt = "%s发动【过载充能】：回复 55 能量，主/辅技冷却 -1" % state.player_name
			15: utxt = "%s发动【铁壁反击】：获得 %d 护盾，本回合受击反伤 40％" % [state.player_name, state.player_shield - sh0]
			16: utxt = "%s发动【声东击西】：下次攻击无视 60％ 防御且必定暴击" % state.player_name
			17: utxt = "%s发动【分散注意】：准备完全闪避下次敌方攻击（成功 +20 能量）" % state.player_name
			20: utxt = "%s发动【应急处置】：回复 %d HP，回复 30 能量" % [state.player_name, state.player_hp - hp0]
			23: utxt = "%s发动【律动回响】：回复 30 能量，获得 %d 护盾" % [state.player_name, state.player_shield - sh0]
			25: utxt = "%s发动【迅捷步法】：2 回合速度 +5、攻击 +20％，其他冷却技能 CD -1" % state.player_name
		var udata := _player_skill_data(sid, 0, primary_action)
		udata["name"] = str(spec.get("name", "技能")); udata["utility"] = true
		_emit("PLAYER_SKILL", udata, utxt)

	var gain := int(spec.get("energy_gain", spec.get("energy", 0)))
	if gain > 0 and not _responding: _gain_player_energy(gain)
	if chip == 1: _gain_player_energy(15); _emit("CHIP_EFFECT", {"energy": 15}, "【刀与斧的铮鸣】释后回复 15 能量")
	var c5 := state.partner_id == "laru" and sid == 1 and modifiers.has(5)
	var c5_sh0 := state.player_shield; var c5_ehp0 := state.enemy_hp; var en0 := state.player_energy
	modifiers.after_skill(sid, state, not _responding)
	var sw_en := state.player_energy - en0
	if state.partner_id == "laru":
		if sid == 1 and modifiers.has(3): _emit("POTENTIAL_EFFECT", {"field_turns": state.field_turns}, "【雷域展开】展开 2 回合雷域（每回合末追加攻击力 150％ 伤害）")
		if need_cd_snap and (int(state.player_cd.get(1, 0)) < cd1 or int(state.player_cd.get(2, 0)) < cd2 or int(state.player_cd.get(3, 0)) < cd3):
			_emit("POTENTIAL_EFFECT", {"cd_reduced": 1}, "【连缀枪舞】最长默认技能冷却 -1")
		if sid == 2 and modifiers.has(6): _emit("POTENTIAL_EFFECT", {"response_cost_delta": -20, "response_amp": 25}, "【超导引流】本回合下次[响应]耗能 -20、终效 +25％")
		if sid == 3 and modifiers.has(9) and flash0 > 0: _emit("POTENTIAL_EFFECT", {"flash_stacks": flash0, "multiplier_bonus": flash0 * 90}, "【闪点核爆】引爆 %d 层闪点（倍率 +%d％）" % [flash0, flash0 * 90])
		if sid == 3 and modifiers.has(10): _emit("POTENTIAL_EFFECT", {"energy": 60}, "【余震循环】保留 60 能量，立即重置主技能与辅技能冷却！")
	if modifiers.has(15) and last_sid0 >= 0 and sid != last_sid0 and sw_en > 0:
		_emit("POTENTIAL_EFFECT", {"energy": sw_en}, "【行云流水】切换技能回复 %d 能量" % sw_en)
	if c5:
		if c5_sh0 > 0:
			var bd := c5_ehp0 - state.enemy_hp
			_emit("POTENTIAL_EFFECT", {"shield_burst": c5_sh0, "damage": bd}, "【爆盾雷枪】引爆 %d 护盾，造成 %d 真实伤害！" % [c5_sh0, bd])
			if state.enemy_hp <= 0: _finish("VICTORY"); return
		else:
			var sg := state.player_shield - c5_sh0
			_emit("POTENTIAL_EFFECT", {"shield": sg}, "【爆盾雷枪】获得 %d 护盾（11％最大HP）" % sg)
	if state.partner_id == "laru":
		if sid == 0 and modifiers.has(1) and state.player_shield <= 0:
			var s0 := state.player_shield
			_grant_player_shield(state.player_max_hp * 5 / 100, {"rule_index": state.current_rule_index, "chip": chip})
			if state.player_shield > s0: _emit("POTENTIAL_EFFECT", {"shield": state.player_shield - s0}, "【蓄电枪舞】无护盾触发，获得 %d 护盾" % (state.player_shield - s0))
		if sid == 2 and modifiers.has(7):
			var s0 := state.player_shield
			_grant_player_shield(state.player_max_hp * 12 / 100, {"rule_index": state.current_rule_index, "chip": chip})
			state.enemy_next_attack_reduce = 25
			_emit("POTENTIAL_EFFECT", {"shield": state.player_shield - s0, "enemy_reduce": 25}, "【雷幕护壁】获得 %d 护盾，敌方下次攻击终伤 -25％" % (state.player_shield - s0))
		if sid == 2 and modifiers.has(8):
			state.self_taken_up_turn = 15; var hp0 := state.player_hp
			_damage_player_self(state.player_hp * 8 / 100)
			_emit("POTENTIAL_EFFECT", {"hp_cost": hp0 - state.player_hp, "self_taken_up": 15}, "【过载雷暴】反噬扣 %d HP，本回合自身受伤 +15％" % (hp0 - state.player_hp))
		if sid == 0 and modifiers.has(2):
			state.skill_damage_bonus = 30; _emit("POTENTIAL_EFFECT", {"damage_bonus": 30}, "【引雷点刺】下次主动或[响应]攻击终伤 +30％")
	if chip == 2 and not state.chip2_used and state.enemy_hp > 0:
		state.chip2_used = true; state.chip2_second = true
		_emit("CHIP_EFFECT", {"second_cast": true}, "【星光的印记】连发触发！连续执行第 2 次！")
		var r2 := GambitRule.new(); r2.skill_id = sid
		_execute_player_skill(sid, _skill_spec(sid), r2)
	if int(spec.get("cd", 0)) > 0: state.player_cd[sid] = int(spec.get("cd", 0))
	if sid == 19:
		var broke := _apply_toughness_damage(25, chip)
		if broke: _gain_player_energy(25)
		_emit("BUFF_EFFECT", {"toughness": 25, "broke": broke}, "【震荡破韧】额外削减 25 韧性" + ("，击破失衡回复 25 能量！" if broke else ""))
	_settle_skill_post_effects(sid, is_attack, chip)
	if state.partner_id == "laru" and is_attack and state.skill_damage_bonus > 0 and not (sid == 0 and modifiers.has(2)):
		state.skill_damage_bonus = 0
	if is_attack:
		state.force_crit_next = false; state.next_attack_pen = 0; state.next_attack_critdmg_bonus = 0
		state.next_attack_crit_bonus = 0; state.next_attack_bonus_dmg_pct = 0; state.next_attack_extra_toughness = 0
		modifiers.seize_ready = false
		if state.first_attack_pending: state.first_attack_pending = false
	_partner_skill_post(sid, is_attack, field0, chitose_enh, chitose_ult_c, xiaohe_reload)
	_flush_resonance_next_attack()

func _apply_player_utility(sid: int, _spec: Dictionary = {}) -> void:
	match sid:
		14:
			_gain_player_energy(55)
			state.player_cd[1] = maxi(0, int(state.player_cd.get(1, 0)) - 1)
			state.player_cd[2] = maxi(0, int(state.player_cd.get(2, 0)) - 1)
		15:
			_grant_player_shield(state.player_max_hp * 15 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			state.player_reflect_pct = 40; state.player_reflect_turns = 1
		16: state.force_crit_next = true; state.next_attack_pen = 60
		17:
			state.dodge_source = "response_17" if _responding and not state.dodge_ready else "skill"
			state.dodge_ready = true; state.dodge_energy_reward = 20
		18:
			if _dispel_enemy(): _gain_player_energy(25)
		20: _heal_player(state.player_max_hp * 22 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})
		23:
			_grant_player_shield(state.player_max_hp * 9 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			if state.field_turns > 0:
				state.field_turns = mini(5, state.field_turns + 1); modifiers.field_turns = state.field_turns
				_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【律动回响】领域持续回合 +1（上限 5）")
		25:
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 5); state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 20); state.player_atk_buff_turns = maxi(state.player_atk_buff_turns, 2)
			for k in state.player_cd:
				if int(k) != sid and int(state.player_cd[k]) > 0: state.player_cd[k] = maxi(0, int(state.player_cd[k]) - 1)
			_emit("BUFF_EFFECT", {"spd": 5, "atk": 20}, "【迅捷步法】2 回合速度 +5、攻击 +20％，全部其他冷却技能 CD -1")

func _damage_player(mult: int, pen: int) -> int:
	var raw := maxi(1, modifiers.player_atk(state.player_atk, state) * mult / 100 - modifiers.enemy_effective_def(state) * (100 - pen) / 100)
	var seize := modifiers.seize_ready
	var laru_flash := state.partner_id == "laru" and modifiers.has(9)
	var crit_chance := state.player_crit + state.next_attack_crit_bonus + (state.flash_stacks * 5 if laru_flash else 0) + (30 if state.current_chip == 9 else 0)
	if state.force_crit_next or seize or rng.randi_range(1, 100) <= crit_chance:
		var cd := state.player_critdmg + state.next_attack_critdmg_bonus + (state.flash_stacks * 15 if laru_flash else 0) + (modifiers.lv(17) * 20 if seize else 0) + (35 if state.current_chip == 9 else 0)
		raw = raw * cd / 100
		if laru_flash: state.flash_stacks = mini(5, state.flash_stacks + 1); modifiers.flash_stacks = state.flash_stacks
	if state.attack_cmd_ready: raw = raw * (100 + int(command_def(3).damage_bonus_pct)) / 100
	if state.staggered: raw = raw * 150 / 100
	if state.current_chip == 5: raw = raw * 125 / 100
	if state.next_attack_bonus_dmg_pct > 0: raw = raw * (100 + state.next_attack_bonus_dmg_pct) / 100
	if state.current_chip == 10 and (state.staggered or _weakness_matched): raw = raw * 135 / 100
	if state.current_chip == 13 and _has_enemy_debuff(): raw = raw * 130 / 100
	if state.current_chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60): raw = raw * 135 / 100
	if state.current_sid == 21 and _weakness_matched: raw = raw * 135 / 100
	if state.current_sid == 26 and (state.staggered or state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0): raw = raw * 145 / 100
	return _modify("player_damage", modifiers.damage_player(raw, state, state.current_sid), {"skill_id": 0})

func _deal_enemy_damage(dmg: int, src: String) -> int:
	if state.enemy_reduce_turns > 0: dmg = dmg * (100 - state.enemy_reduce_pct) / 100
	if src == "field":
		if state.enemy_vuln_turns > 0 and state.enemy_vuln_pct > 0: dmg = dmg * (100 + state.enemy_vuln_pct) / 100
		if state.enemy_soak_turns > 0: dmg = dmg * 115 / 100
	var before := state.enemy_hp
	state.enemy_hp = maxi(0, state.enemy_hp - maxi(1, dmg))
	var actual := before - state.enemy_hp
	if src == "player":
		if actual > int(state.stats.get("max_hit", 0)):
			state.stats["max_hit"] = actual; state.stats["max_hit_name"] = str(_skill_spec(state.current_sid).get("name", ""))
		var tot := actual * 200 + state.toughness_remainder
		var emax := maxi(1, state.enemy_max_hp)
		state.toughness_remainder = tot % emax
		_apply_toughness_damage(tot / emax, state.current_chip)
		if state.enemy_reflect_turns > 0:
			var rf := maxi(1, maxi(1, dmg) * state.enemy_reflect_pct / 100)
			var hp0 := state.player_hp
			_damage_player_hp(rf, true)
			_emit("REFLECT_DAMAGE", {"damage": rf, "hp_lost": hp0 - state.player_hp, "hp_after": state.player_hp, "name": "反伤"}, "反伤 %d" % rf)
	return actual

func _enemy_act() -> void:
	if state.staggered:
		if not state.stagger_skip_done:
			state.stagger_skip_done = true; state.stagger_recover_pending = true
			_emit("ENEMY_STAGGER_SKIP", {}, "敌方失衡，跳过行动")
		return
	var rid := _pick_enemy_rule()
	if rid >= 0: state.newly_seen_enemy_rules[str(rid)] = true
	var aid := int(_enemy_rule_defs[rid].get("action_id", 0)) if rid >= 0 else _default_action
	var p := _action_spec(aid)
	var nm := str(p.get("name", "行动"))
	_primary_seq_enemy += 1
	_emit("ENEMY_ACTION", {"action_id": aid, "name": nm, "rule": rid, "seq": _primary_seq_enemy}, "敌方【%s】" % nm)
	if aid != 0 and rid >= 0 and _try_response(3) and state.enemy_hp <= 0: return
	var phits := int(p.get("hits", 0))
	if phits > 0 and state.dodge_ready:
		state.dodge_ready = false; state.last_dodged = true
		if state.dodge_source == "response_17":
			var dodges: Dictionary = state.stats.get_or_add("response_dodges", {})
			dodges[nm] = int(dodges.get(nm, 0)) + 1
		var from_cmd := state.dodge_source == "command"; state.dodge_source = ""
		var dg := state.dodge_energy_reward; _gain_player_energy(dg)
		_emit("ENEMY_DODGED", {"action_id": aid, "hits": phits, "energy": dg, "from_command": from_cmd},
			"【%s】完全闪避敌方【%s】｜能量 +%d" % ["闪避指令生效" if from_cmd else "闪避生效", nm, dg])
		if state.partner_id == "chitose":
			_gain_water_blade(2); _emit("POTENTIAL_EFFECT", {"stacks": 2}, "【水刃势】闪避成功 +2 层")
		_try_response(5); _after_enemy_action(); return
	var hits := int(p.get("hits", 1))
	var mults: Array = p.get("hit_multipliers", [int(p.get("multiplier", 100))])
	var total := 0; var max_hit := 0; var shield_total := 0; var guard_red := 0; var hp0 := state.player_hp
	var ig_def := int(p.get("ignore_def_pct", 0)); var ig_sh := bool(p.get("ignore_shield", false))
	for i in range(hits):
		var raw := _enemy_damage(int(mults[i] if i < mults.size() else mults[mults.size() - 1]), ig_def, ig_sh)
		guard_red += state.last_guard_reduced
		if state.player_reflect_turns > 0 and state.player_reflect_pct > 0:
			var rfd := maxi(1, raw * state.player_reflect_pct / 100)
			state.enemy_hp = maxi(0, state.enemy_hp - rfd)
			_emit("PLAYER_REFLECT_DAMAGE", {"damage": rfd}, "铁壁反击反伤 %d" % rfd)
			if state.enemy_hp <= 0: break
		var dealt := _damage_player_hp(raw, ig_sh)
		shield_total += state.last_shield_absorbed; total += dealt; max_hit = maxi(max_hit, dealt)
		if state.player_hp <= 0: break
	state.damage_taken_this_turn = total
	if hits > 0 and state.partner_id == "xiaohe" and modifiers.has(5) and state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1; modifiers.field_turns = state.field_turns
		_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【软绵绵守护】玩偶倒计时加速 1 回合")
		if state.field_turns <= 0: _detonate_penguin_doll(false)
	if total > 0 or shield_total > 0:
		var detail := ("护盾完全吸收（护盾 -%d）" % shield_total) if total == 0 else (("造成 %d 伤害（护盾吸收 %d，HP -%d）" % [total, shield_total, total]) if shield_total > 0 else "造成 %d 伤害" % total)
		var edata: Dictionary = {"damage": total, "shield": shield_total, "hp_lost": total, "hp_before": hp0, "hp_after": state.player_hp, "name": nm, "turn": state.turn}
		if state.guard_active and hits > 0 and guard_red > 0:
			var suf := "（防御指令减伤%d％，减免 %d）" % [state.guard_reduction_pct, guard_red]
			detail += suf; edata["guard_reduced"] = guard_red; edata["guard_reduction_pct"] = state.guard_reduction_pct; edata["command_feedback"] = suf
		if hits > 0 and state.enemy_next_attack_reduce > 0:
			detail += "（%s -%d％）" % ["风向观测减伤" if state.partner_id == "natsuka" and modifiers.has(2) else "护壁减伤", state.enemy_next_attack_reduce]
			edata["next_attack_reduce"] = state.enemy_next_attack_reduce
		if state.self_taken_up_turn > 0: detail += "（过载易伤 +15％）"; edata["self_taken_up"] = state.self_taken_up_turn
		_emit("ENEMY_DAMAGE", edata, detail)
	if hits > 0: state.enemy_next_attack_reduce = 0
	if total > int(state.stats["max_dmg"]): state.stats["max_dmg"] = total; state.stats["max_src"] = nm
	if bool(p.get("break_shield", false)):
		var had_sh := state.player_shield > 0; state.player_shield = 0
		if had_sh: _try_response(0)
	if int(p.get("drain_energy", 0)) > 0:
		var e0 := state.player_energy
		state.player_energy = maxi(0, state.player_energy - int(p.get("drain_energy", 0)))
		if e0 > state.player_energy:
			_emit("ENEMY_DRAIN", {"amount": e0 - state.player_energy}, "敌方【%s】削减 %d 能量" % [nm, e0 - state.player_energy])
			_try_response(6)
	if float(p.get("heal_pct", 0.0)) > 0.0:
		var eh0 := state.enemy_hp
		state.enemy_hp = mini(state.enemy_max_hp, state.enemy_hp + int(state.enemy_max_hp * float(p.get("heal_pct", 0.0))))
		_emit("ENEMY_HEAL", {"amount": state.enemy_hp - eh0}, "敌方【%s】回复 %d HP" % [nm, state.enemy_hp - eh0]); _try_response(1)
	if int(p.get("buff_attack_pct", 0)) > 0:
		state.enemy_atk_buff_pct = int(p.get("buff_attack_pct", 0)); state.enemy_atk_buff_turns = 2
		_emit("ENEMY_BUFF", {"attack_pct": state.enemy_atk_buff_pct}, "敌方【%s】攻击+%d％，持续2回合" % [nm, state.enemy_atk_buff_pct]); _try_response(1)
	if int(p.get("reduce_pct", 0)) > 0:
		state.enemy_reduce_pct = int(p.get("reduce_pct", 0)); state.enemy_reduce_turns = 2
		_emit("ENEMY_BUFF", {"reduce_pct": state.enemy_reduce_pct}, "敌方【%s】受伤-%d％，持续2回合" % [nm, state.enemy_reduce_pct]); _try_response(1)
	if int(p.get("reflect_pct", 0)) > 0:
		state.enemy_reflect_pct = int(p.get("reflect_pct", 0)); state.enemy_reflect_turns = 2
		_emit("ENEMY_BUFF", {"reflect_pct": state.enemy_reflect_pct}, "敌方【%s】反伤+%d％" % [nm, state.enemy_reflect_pct]); _try_response(1)
	if max_hit * 100 >= state.player_max_hp * 25: _try_response(2)
	_after_enemy_action()

func _after_enemy_action() -> void:
	if state.player_hp > 0 and state.player_hp * 100 < state.player_max_hp * 50: _try_response(7)
	if state.player_hp <= 0: _finish("DEFEAT")

func _enemy_damage(mult: int, pen: int, ignore_shield: bool) -> int:
	state.last_guard_reduced = 0
	var atk := state.enemy_atk + (state.enemy_atk_buff_pct * state.enemy_atk / 100 if state.enemy_atk_buff_turns > 0 else 0)
	if modifiers.employee_ult_id == 4: atk = atk * 85 / 100
	if state.partner_id == "natsuka" and state.field_turns > 0: atk = atk * (75 if modifiers.has(6) else 85) / 100
	var raw := maxi(1, atk * mult / 100 - modifiers.player_def(state.player_def, state) * (100 - pen) / 100)
	if state.guard_active:
		var g0 := raw; raw = maxi(1, raw * (100 - state.guard_reduction_pct) / 100)
		state.last_guard_reduced = maxi(0, g0 - raw)
	raw = modifiers.damage_taken(raw, state)
	return maxi(1, raw) if ignore_shield else raw

func _damage_player_hp(raw: int, ignore_shield: bool) -> int:
	var rem := raw; state.last_shield_absorbed = 0
	if not ignore_shield and state.player_shield > 0:
		var ab := mini(state.player_shield, rem)
		state.last_shield_absorbed = ab; state.player_shield -= ab; rem -= ab
		var en0 := state.player_energy; modifiers.on_shield_absorb(ab, state)
		if state.player_energy > en0: _emit("POTENTIAL_EFFECT", {"energy": state.player_energy - en0}, "【护盾吸收】吸收伤害转化为 +%d 能量" % (state.player_energy - en0))
		if state.player_shield <= 0 and ab > 0: _try_response(0)
	if rem <= 0: return 0
	if state.player_hp - rem <= 0 and (state.bond_guard_active_this_turn or (modifiers.bond_lv >= 3 and modifiers.try_bond_guard())):
		if not state.bond_guard_active_this_turn:
			state.bond_guard_active_this_turn = true
			_emit("BOND_GUARD_TRIGGERED", {}, "羁绊守护：锁1HP")
		state.player_hp = 1; _check_low_hp_triggers(); return 1
	var before := state.player_hp
	state.player_hp = maxi(0, state.player_hp - rem)
	state.last_hp_loss = before - state.player_hp
	if state.last_hp_loss > 0: _check_low_hp_triggers()
	return state.last_hp_loss

func _pick_enemy_rule() -> int:
	for i in range(_enemy_rule_defs.size()):
		if state.enemy_rule_cd[i] > 0: continue
		var r: Dictionary = _enemy_rule_defs[i]
		if _enemy_cond(int(r.get("cond_type", 0)), int(r.get("cond_arg", 0))):
			state.enemy_rule_cd[i] = int(r.get("cd", 0))
			if modifiers.has(27):
				var en0 := state.player_energy; _gain_player_energy(20)
				_emit("POTENTIAL_EFFECT", {"energy": state.player_energy - en0}, "【镜面解析】洞察敌方条件行动，回复 20 能量")
			return i
	return -1

func _enemy_cond(c: int, a: int) -> bool:
	match c:
		0: return state.player_hp * 100 < state.player_max_hp * a
		1: return state.player_shield > 0
		2: return state.turn % maxi(a if a >= 2 else (2 if state.enemy_id in [5, 25, 44] else 3), 2) == 0
		3: return state.enemy_hp * 100 < state.enemy_max_hp * a
		5: return state.enemy_hp * 100 < state.enemy_max_hp * a and state.enemy_reduce_turns <= 0
		7: return state.player_energy >= state.player_en_max
		8: return state.player_energy * 100 >= state.player_en_max * a
		9: return state.player_shield > 0 or state.attack_cmd_ready or state.attack_cmd_this_turn
	return false

func _can_bond_patch(deficit: int) -> bool:
	var m := modifiers
	return m.bond_lv >= 1 and deficit > 0 and not m.bond_patch_used and (m.bond_patch_separate or not m.bond_guard_used) and deficit <= mini(40, m.favor / 2)

func _try_response(resp_id: int) -> bool:
	if _responding or state.player_hp <= 0 or state.enemy_hp <= 0: return false
	var cid := 20 + resp_id
	for idx in range(rules.size()):
		var r := rules[idx]
		if not r.enabled or r.cond1 != cid: continue
		if r.cond2 > 0 and not GambitEvaluator.evaluate(r.cond2, r.arg2, state): continue
		var sid := r.skill_id
		if sid < 0 or not skills.has(sid): continue
		var cost := modifiers.response_cost(int(EraDataRegistry.shared().response_by_cond(cid).energy_cost), state)
		if sid == 3:
			if state.player_energy < state.player_en_max:
				state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; _bump_rule_stat(idx, "en_skip"); continue
		elif state.player_energy < cost and not _can_bond_patch(cost - state.player_energy):
			state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; _bump_rule_stat(idx, "en_skip"); continue
		var cd := int(state.player_cd.get(sid, 0))
		if cd > 0 and not (r.chip_id == 3 and cd == 1 and state.player_hp > 1):
			state.stats["resp_cd"] = int(state.stats["resp_cd"]) + 1; _bump_rule_stat(idx, "cd_skip"); continue
		if sid != 3:
			if state.player_energy < cost:
				if modifiers.try_bond_patch(cost - state.player_energy):
					state.player_energy = 0; _emit("BUFF_EFFECT", {"response": cid}, "【默契补拍】耗尽残余能量强行响应！")
				else:
					state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; _bump_rule_stat(idx, "en_skip"); continue
			else:
				state.player_energy -= cost
		if cd > 0 and not _try_chip3_force_cast(r, sid):
			state.stats["resp_cd"] = int(state.stats["resp_cd"]) + 1; _bump_rule_stat(idx, "cd_skip"); continue
		state.response_amp = modifiers.next_response_amp
		var spec := _skill_spec(sid)
		_bump_rule_stat(idx, "used")
		var sname := str(spec.get("name", ""))
		if sname != "": state.stats["resp_counts"][sname] = int(state.stats["resp_counts"].get(sname, 0)) + 1
		_responding = true; _execute_player_skill(sid, spec, r); _responding = false
		if modifiers.has(17):
			modifiers.seize_ready = true
			_emit("POTENTIAL_EFFECT", {"critdmg": modifiers.lv(17) * 20}, "【抓住时机】下次攻击必定暴击且暴伤 +%d％" % (modifiers.lv(17) * 20))
		if not state.first_response_done:
			if modifiers.has(24):
				var hp0 := state.player_hp; _heal_player(state.player_max_hp * 9 / 100, {"from_passive": true})
				_emit("POTENTIAL_EFFECT", {"heal": state.player_hp - hp0}, "【贝缇丽的急救手法】首次响应回复 %d HP" % (state.player_hp - hp0))
			if modifiers.has(25):
				state.bonus_coins += 35; _gain_player_energy(20)
				_emit("POTENTIAL_EFFECT", {"coins": 35, "energy": 20}, "【波西亚的摸鱼诀窍】首次响应获得 +35 辉光币、+20 能量")
			state.first_response_done = true
		if modifiers.employee_ult_id == 4 and _reduce_max_cd(state.player_cd.keys()):
			_emit("BUFF_EFFECT", {"cd_reduced": 1}, "【全知镜域】响应触发，最长技能冷却 -1")
		state.response_amp = 0; modifiers.next_response_amp = 0; modifiers.next_response_cost_delta = 0
		if state.partner_id == "chitose":
			_gain_water_blade(2)
			if modifiers.has(8) and state.field_turns > 0:
				var cdealt := _deal_enemy_damage(_damage_player(150, 0), "player")
				var heal_amt := state.player_max_hp * 6 / 100
				_heal_player(heal_amt, {"chip": state.current_chip, "responding": 1})
				_emit("POTENTIAL_EFFECT", {"damage": cdealt, "heal": heal_amt, "stacks": 2}, "【潮汐反切】[响应] +2 水刃势，镜影反斩 150％ 并回复 6％ 最大HP")
			else:
				_emit("POTENTIAL_EFFECT", {"stacks": 2}, "【水刃势】[响应] +2 层")
		_emit("RESPONSE_TRIGGERED", {"response": cid, "skill_id": sid, "cost": cost}, "响应【%s】" % spec.get("name", ""))
		return true
	return false

func _gain_player_energy(n: int) -> void:
	var before := state.player_energy
	state.player_energy = mini(state.player_en_max, before + n)
	var ovf := maxi(0, before + n - state.player_en_max)
	if ovf > 0:
		var sh0 := state.player_shield
		var waste := modifiers.on_energy_overflow(state, ovf)
		if state.player_shield > sh0: _emit("POTENTIAL_EFFECT", {"shield": state.player_shield - sh0}, "【能量转换】溢出能量转化为 %d 护盾" % (state.player_shield - sh0))
		state.stats["en_ovf"] = int(state.stats["en_ovf"]) + waste

func command_def(cmd_id: int) -> Dictionary:
	return EraDataRegistry.shared().command_by_id(cmd_id)

func _skill_spec(sid: int) -> Dictionary:
	return skills[sid] if skills.has(sid) else {"id": sid, "name": "技能%d" % sid, "hits": 0, "hit_multipliers": [], "is_attack": false, "cd": 0, "energy_gain": 0}

func _action_spec(aid: int) -> Dictionary:
	if actions.has(aid): return actions[aid]
	push_error("actions.json missing action %d" % aid)
	return {"id": aid, "name": "未知行动", "hits": 0, "hit_multipliers": [], "is_attack": false}

func _emit(t: String, d: Dictionary = {}, txt: String = "") -> void:
	var ev := BattleEvent.make(t, d, txt)
	events.append(ev); state.battle_log.append(ev); event_emitted.emit(ev)

# ---- Partner mechanics ----
func _gain_beat(n: int) -> void:
	state.flash_stacks = mini(8 if modifiers.has(1) else 6, state.flash_stacks + n); modifiers.flash_stacks = state.flash_stacks

func _gain_water_blade(n: int) -> void:
	state.flash_stacks = mini(5, state.flash_stacks + n); modifiers.flash_stacks = state.flash_stacks

func _gain_wind_chant(n: int) -> void:
	state.flash_stacks = mini(4, state.flash_stacks + n); modifiers.flash_stacks = state.flash_stacks
	if state.flash_stacks >= 4:
		state.flash_stacks = 0; modifiers.flash_stacks = 0; state.wind_fury_turns = 2
		_emit("BUFF_EFFECT", {"wind_fury_turns": 2}, "【风怒】风吟叠满！2 回合内技能终伤 +30％、速度 +4、回合初 +15 能量！")

func _detonate_penguin_doll(early: bool = false) -> int:
	state.field_turns = 0; modifiers.field_turns = 0
	var sc := state.current_chip; var ss := state.current_sid
	state.current_chip = 0; state.current_sid = 0
	var dealt := _deal_enemy_damage(_damage_player(270 if modifiers.has(3) else 175, 45 if modifiers.has(3) else 0), "player")
	_apply_toughness_damage(20, 0)
	var vuln := 30 if modifiers.has(3) else 20
	_apply_vuln(vuln, 2, false)
	if early and modifiers.has(4): _gain_player_energy(30); state.force_crit_next = true
	_emit("FIELD_DAMAGE", {"damage": dealt, "vuln": vuln}, "【延时企鹅玩偶】%s引爆造成 %d 伤害，削韧 20 并施加 %d％ 易伤！" % ["提前" if early else "倒计时归零", dealt, vuln])
	_flush_resonance_next_attack()
	state.current_chip = sc; state.current_sid = ss
	return dealt

func _execute_xiaohe_bingo(pen: int, chip: int) -> int:
	var total := 0
	for _r in range(2 if modifiers.has(8) else 1):
		var roll := 1 if modifiers.has(6) else (2 if modifiers.has(7) else rng.randi_range(1, 3))
		match roll:
			1:
				var enh := modifiers.has(6)
				state.last_bingo_result = "pure_penguin"
				for _i in range(4 if enh else 3): total += _deal_enemy_damage(_damage_player(110 if enh else 90, pen), "player")
				var ab := 35 if enh else 25
				state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, ab); state.player_atk_buff_turns = 2
				if enh:
					if state.field_turns > 0 and state.enemy_hp > 0: _detonate_penguin_doll(true)
					state.field_turns = 2; modifiers.field_turns = 2
					_emit("POTENTIAL_EFFECT", {"roll": "纯企鹅(强化)", "atk_buff": 35}, "【缤果奇缘】摇出强化纯企鹅：110％×4 + 攻击+35％(2回合) + 部署企鹅玩偶")
				else:
					_emit("POTENTIAL_EFFECT", {"roll": "纯企鹅", "atk_buff": 25}, "【缤果奇缘】摇出纯企鹅：90％×3 + 攻击+25％(2回合)")
			2:
				var enh := modifiers.has(7)
				state.last_bingo_result = "pure_heart"
				var hp_p := 18 if enh else 14; var sh_p := 8 if enh else 7
				_heal_player(state.player_max_hp * hp_p / 100, {"chip": chip, "responding": 1 if _responding else 0})
				_grant_player_shield(state.player_max_hp * sh_p / 100, {"chip": chip, "rule_index": state.current_rule_index})
				total += _deal_enemy_damage(_damage_player(180 if enh else 130, pen), "player")
				if enh:
					modifiers.next_response_cost_delta = -999
					_emit("POTENTIAL_EFFECT", {"roll": "纯爱心(强化)", "heal": 18, "shield": 8}, "【缤果奇缘】摇出强化纯爱心：回复18％+8％护盾+180％攻击，本回合[响应]耗能归零")
				else:
					_emit("POTENTIAL_EFFECT", {"roll": "纯爱心", "heal": 14, "shield": 7}, "【缤果奇缘】摇出纯爱心：回复14％+7％护盾+130％攻击")
			3:
				state.last_bingo_result = "mixed"
				for _i in range(3): total += _deal_enemy_damage(_damage_player(75, pen), "player")
				_heal_player(state.player_max_hp * 6 / 100, {"chip": chip, "responding": 1 if _responding else 0})
				state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 15); state.player_atk_buff_turns = 2
				_emit("POTENTIAL_EFFECT", {"roll": "企鹅爱心", "heal": 6, "atk_buff": 15}, "【缤果奇缘】摇出企鹅爱心：75％×3 + 回复6％ + 攻击+15％(2回合)")
		if state.enemy_vuln_turns <= 0 or state.enemy_vuln_pct < 15: _apply_vuln(15, 2, false)
	if modifiers.has(8):
		state.next_attack_critdmg_bonus = 40; _emit("POTENTIAL_EFFECT", {"critdmg": 40}, "【幸运加倍】下次攻击暴伤 +40％")
	return total

func _partner_skill_post(sid: int, is_attack: bool, field0: bool, chitose_enh: bool, chitose_ult_c: int, xiaohe_reload: bool) -> void:
	var ctx_sh := {"chip": state.current_chip, "rule_index": state.current_rule_index}
	var ctx_hl := {"chip": state.current_chip, "responding": 1 if _responding else 0}
	match state.partner_id:
		"caramel":
			match sid:
				0:
					_gain_beat(2 if modifiers.has(1) else 1)
					if modifiers.has(2) and state.field_turns > 0:
						state.field_turns = mini(4, state.field_turns + 1); modifiers.field_turns = state.field_turns
						var sh := state.player_max_hp * 5 / 100; state.player_shield += sh
						_emit("POTENTIAL_EFFECT", {"shield": sh, "field_turns": state.field_turns}, "【回声拨弦】恶魔音响延长至 %d 回合，获得 %d 护盾" % [state.field_turns, sh])
					if state.field_turns > 0 and state.enemy_hp > 0:
						var dealt := _deal_enemy_damage(_damage_player(110 if modifiers.has(0) else 65, 0), "player")
						if modifiers.has(0): _apply_toughness_damage(8, state.current_chip)
						_gain_beat(1); _emit("POTENTIAL_EFFECT", {"damage": dealt}, "【恶魔音响】音波追击造成 %d 伤害（+1 律动节拍）" % dealt)
				1:
					state.field_turns = 4 if modifiers.has(3) else 3; modifiers.field_turns = state.field_turns
					_gain_beat(2 if modifiers.has(5) else 1)
					if modifiers.has(5): state.force_crit_next = true; state.next_attack_critdmg_bonus = 35
					if modifiers.has(4):
						var sh := state.player_max_hp * 13 / 100; state.player_shield += sh
						_emit("POTENTIAL_EFFECT", {"shield": sh}, "【噪音护罩】获得 %d 护盾（13％最大HP）" % sh)
					_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【恶魔音响】架设 %d 回合" % state.field_turns)
				2:
					var vuln := 30 if modifiers.has(6) else 15
					_apply_vuln(vuln, 2, false)
					if modifiers.has(6) and _dispel_enemy(): _emit("POTENTIAL_EFFECT", {"dispel": true}, "【暗影印记】驱散敌方全部增益")
					if modifiers.has(7):
						_apply_toughness_damage(22, state.current_chip)
						if state.field_turns > 0: _gain_player_energy(25)
					if modifiers.has(8): state.next_ult_bonus_pct = 40; _emit("POTENTIAL_EFFECT", {"ult_bonus": 40}, "【聚光舞台】下次绝招终伤 +40％")
					_emit("BUFF_EFFECT", {"vuln": vuln}, "【暗影震颤】施加 %d％ 易伤（2回合）" % vuln)
				3:
					if state.next_ult_bonus_pct > 0:
						_emit("POTENTIAL_EFFECT", {"ult_bonus": state.next_ult_bonus_pct}, "【聚光舞台】绝招终伤 +%d％ 已消耗" % state.next_ult_bonus_pct)
						state.next_ult_bonus_pct = 0
					_heal_player(state.player_max_hp * 6 / 100, ctx_hl)
					if modifiers.has(10):
						var keep := (state.flash_stacks + 1) / 2
						state.flash_stacks = keep; modifiers.flash_stacks = keep; state.player_energy = mini(state.player_en_max, 55); state.player_cd[1] = 0
						_emit("POTENTIAL_EFFECT", {"beats": keep, "energy": 55}, "【安可返场】保留 %d 层律动节拍与 55 能量，重置主技能冷却" % keep)
					else:
						state.flash_stacks = 0; modifiers.flash_stacks = 0
					if modifiers.has(11):
						state.field_turns = 3; modifiers.field_turns = 3
						var sh := state.player_max_hp * 12 / 100; state.player_shield += sh
						_emit("POTENTIAL_EFFECT", {"field_turns": 3, "shield": sh}, "【地下回响】自动架设 3 回合恶魔音响，获得 %d 护盾" % sh)
		"chitose":
			if is_attack and not _responding:
				if sid == 0: _gain_water_blade(2 if modifiers.has(0) else 1)
				elif (sid == 1 and not chitose_enh) or sid == 2 or sid >= 13: _gain_water_blade(1)
			if is_attack and field0 and state.enemy_hp > 0:
				var dealt := _deal_enemy_damage(_damage_player(115 if modifiers.has(6) else 75, 0), "player")
				_emit("POTENTIAL_EFFECT", {"damage": dealt}, "【镜影分身】镜影追击造成 %d 伤害" % dealt)
			match sid:
				0:
					if modifiers.has(1) and state.field_turns > 0:
						var hl := state.player_max_hp * 4 / 100; _heal_player(hl, ctx_hl)
						_emit("POTENTIAL_EFFECT", {"heal": hl}, "【听雨明镜】镜影分身期间回复 4％ 最大HP")
					if modifiers.has(2) and int(state.player_cd.get(1, 0)) > 0: state.player_cd[1] = int(state.player_cd[1]) - 1
				1:
					if modifiers.has(4): state.enemy_soak_turns = 2; _emit("POTENTIAL_EFFECT", {"soak": 2}, "【水蛇断浪】施加 2 回合【水浸】")
					if chitose_enh:
						_apply_toughness_damage(20, state.current_chip)
						if modifiers.has(3): _gain_player_energy(25); _emit("POTENTIAL_EFFECT", {"energy": 25}, "【瀑斩叠刃】强化泷闪命中回复 25 能量")
					if modifiers.has(5):
						state.dodge_ready = true; state.dodge_source = "chitose_pot5"; state.dodge_energy_reward = 25
						_emit("BUFF_EFFECT", {"dodge": true}, "【游鱼身法】获得 1 次完全闪避（成功 +25 能量并 +2 水刃势）")
				2:
					state.field_turns = 3 if modifiers.has(6) else 2; modifiers.field_turns = state.field_turns
					if modifiers.has(7):
						_gain_water_blade(2); var sh := state.player_max_hp * 10 / 100; state.player_shield += sh
						_emit("POTENTIAL_EFFECT", {"shield": sh, "stacks": 2}, "【镜花水月】获得 2 层水刃势与 %d 护盾" % sh)
					_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【镜影分身】展开 %d 回合" % state.field_turns)
				3:
					state.player_atk_buff_pct = 45 if modifiers.has(9) else 25; state.player_atk_buff_turns = 3
					if modifiers.has(10): _apply_toughness_damage(35, state.current_chip)
					if modifiers.has(11): state.player_cd[1] = 0; _gain_water_blade(3)
					if chitose_ult_c > 0: _emit("POTENTIAL_EFFECT", {"stacks": chitose_ult_c}, "【人刀合一】消耗 %d 层水刃势，绝招终伤 +%d％" % [chitose_ult_c, chitose_ult_c * 18])
					_emit("BUFF_EFFECT", {"atk_buff": state.player_atk_buff_pct}, "【织浪成衣】攻击 +%d％（3回合）" % state.player_atk_buff_pct)
		"natsuka":
			match sid:
				0:
					_gain_wind_chant(2 if modifiers.has(0) else 1)
					if modifiers.has(1):
						var sh := state.player_max_hp * 6 / 100; _grant_player_shield(sh, ctx_sh)
						if state.field_turns > 0:
							var hl := state.player_max_hp * 4 / 100; _heal_player(hl, ctx_hl)
							_emit("POTENTIAL_EFFECT", {"shield": sh, "heal": hl}, "【林间庇护】获得 6％ 护盾，花海期间回复 4％ 最大HP")
						else: _emit("POTENTIAL_EFFECT", {"shield": sh}, "【林间庇护】获得 6％ 最大HP护盾")
					if modifiers.has(2):
						state.enemy_next_attack_reduce = maxi(state.enemy_next_attack_reduce, 20)
						_reduce_max_cd([1, 2, 3])
						_emit("POTENTIAL_EFFECT", {"enemy_reduce": 20}, "【风向观测】敌方下次攻击 -20％，最长技能冷却 -1")
				1:
					_gain_wind_chant(1)
					if modifiers.has(4):
						if _dispel_enemy(): _emit("POTENTIAL_EFFECT", {"dispel": true}, "【破风之策】驱散敌方全部增益")
						_apply_toughness_damage(20, state.current_chip)
					if modifiers.has(5) and (state.field_turns > 0 or state.tornado_turns > 0) and state.enemy_hp > 0:
						var dealt := _deal_enemy_damage(_damage_player(120, 0), "player"); _gain_player_energy(25)
						_emit("POTENTIAL_EFFECT", {"damage": dealt, "energy": 25}, "【飞花传令】风暴连击造成 %d 伤害并回复 25 能量" % dealt)
				2:
					state.field_turns = 3; modifiers.field_turns = 3
					if modifiers.has(7):
						_gain_wind_chant(2); _apply_vuln(15, 2, false)
						_emit("POTENTIAL_EFFECT", {"vuln": 15}, "【六瓣齐鸣】施加 2 回合 15％ 易伤")
					else: _gain_wind_chant(1)
					if modifiers.has(8):
						_heal_player(state.player_max_hp * 12 / 100, ctx_hl); _grant_player_shield(state.player_max_hp * 7 / 100, ctx_sh)
						modifiers.next_response_cost_delta -= 20
						_emit("POTENTIAL_EFFECT", {"heal": 12, "shield": 7, "response_cost_delta": -20}, "【清风拂面】回复 12％ 最大HP + 7％ 护盾，下次[响应]耗能 -20")
					_emit("BUFF_EFFECT", {"field_turns": 3}, "【花海领域】展开 3 回合")
				3:
					state.tornado_turns = 4 if modifiers.has(9) else 3
					if modifiers.has(10):
						state.wind_fury_turns = 2; state.field_turns = 3; modifiers.field_turns = 3
						_emit("POTENTIAL_EFFECT", {"wind_fury_turns": 2, "field_turns": 3}, "【飓风眼】激活风怒并展开 3 回合花海领域")
					if modifiers.has(11):
						state.player_energy = mini(state.player_en_max, 50); _emit("POTENTIAL_EFFECT", {"energy": 50}, "【风车循环】释后保留 50 能量")
					_emit("BUFF_EFFECT", {"tornado_turns": state.tornado_turns}, "【青岚龙卷】展开 %d 回合" % state.tornado_turns)
		"xiaohe":
			match sid:
				0:
					if xiaohe_reload:
						state.flash_stacks = 6; modifiers.flash_stacks = 6
						var en := 30 if modifiers.has(0) else 20; _gain_player_energy(en)
						if modifiers.has(2): _grant_player_shield(state.player_max_hp * 7 / 100, ctx_sh); _heal_player(state.player_max_hp * 5 / 100, ctx_hl)
						_emit("POTENTIAL_EFFECT", {"flash_stacks": 6, "energy": en}, "【空匣巧装】装填 6 发弩箭，回复 %d 能量" % en)
				1:
					if state.field_turns > 0 and state.enemy_hp > 0: _detonate_penguin_doll(true)
					state.field_turns = 2; modifiers.field_turns = 2
					if modifiers.has(5):
						var sh := state.player_max_hp * 12 / 100; _grant_player_shield(sh, ctx_sh)
						_emit("POTENTIAL_EFFECT", {"shield": sh}, "【软绵绵守护】获得 12％ 最大HP护盾")
					_emit("BUFF_EFFECT", {"field_turns": 2}, "【延时企鹅玩偶】部署 2 回合倒计时")
				3:
					if state.field_turns > 0 and state.enemy_hp > 0: _detonate_penguin_doll(true)
					state.player_atk_buff_pct = 45 if modifiers.has(9) else 30; state.player_atk_buff_turns = 3
					if modifiers.has(9): _apply_vuln(35, 3, false); _emit("POTENTIAL_EFFECT", {"vuln": 35}, "【零食召唤阵】施加 3 回合 35％ 易伤")
					if modifiers.has(10):
						state.flash_stacks = 6; modifiers.flash_stacks = 6; state.empowered_basic_hits = 6
						state.player_energy = mini(state.player_en_max, 45); state.player_cd[1] = 0
						_emit("POTENTIAL_EFFECT", {"flash_stacks": 6, "energy": 45}, "【娃衣收藏家】装填 6 发强化弩箭，保留 45 能量")
					if modifiers.has(11) and state.enemy_hp > 0: _execute_xiaohe_bingo(0, state.current_chip)
					_emit("BUFF_EFFECT", {"atk_buff": state.player_atk_buff_pct}, "【零食召唤阵】攻击 +%d％（3回合）" % state.player_atk_buff_pct)

func _field_tick(mult: int, turns_left: int, fmt: String) -> bool:
	var raw := modifiers.player_atk(state.player_atk, state) * mult / 100
	if state.staggered: raw = raw * 150 / 100
	var dealt := _deal_enemy_damage(raw, "field")
	_emit("FIELD_DAMAGE", {"damage": dealt, "turns_left": turns_left}, fmt % [dealt, turns_left])
	if state.enemy_hp <= 0: _finish("VICTORY"); return true
	return false

func _partner_turn_end() -> bool:
	match state.partner_id:
		"caramel": return _caramel_turn_end()
		"chitose":
			if state.field_turns > 0: state.field_turns -= 1; modifiers.field_turns = state.field_turns
		"natsuka": return _natsuka_turn_end()
		"xiaohe": return _xiaohe_turn_end()
	return false

func _caramel_turn_end() -> bool:
	if state.field_turns <= 0: return false
	state.field_turns -= 1; modifiers.field_turns = state.field_turns
	return modifiers.has(3) and state.enemy_hp > 0 and _field_tick(120, state.field_turns, "【恶魔音响】回合末暗影音波造成 %d 伤害（剩余 %d 回合）")

func _natsuka_turn_end() -> bool:
	var ticked := false
	if state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1; modifiers.field_turns = state.field_turns; ticked = true
		var won := _field_tick(175 if modifiers.has(6) else 110, state.field_turns, "【花海领域】回合末绽放伤害 %d（剩余 %d 回合）")
		if modifiers.has(6) and not won: _gain_player_energy(12); _emit("POTENTIAL_EFFECT", {"energy": 12}, "【繁花织网】花海绽放回复 12 能量")
		if won: return true
	if state.tornado_turns > 0 and state.enemy_hp > 0:
		state.tornado_turns -= 1; ticked = true
		if _field_tick(200 if modifiers.has(9) else 140, state.tornado_turns, "【青岚龙卷】回合末风暴伤害 %d（剩余 %d 回合）"): return true
	if ticked and modifiers.has(11) and state.extra_field_cd_reduced_turn != state.turn:
		state.extra_field_cd_reduced_turn = state.turn
		state.player_cd[1] = maxi(0, int(state.player_cd.get(1, 0)) - 1)
		state.player_cd[3] = maxi(0, int(state.player_cd.get(3, 0)) - 1)
		_emit("POTENTIAL_EFFECT", {"cd_reduced": 1}, "【风车循环】主技与绝招冷却 -1")
	return false

func _xiaohe_turn_end() -> bool:
	if state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1; modifiers.field_turns = state.field_turns
		if state.field_turns <= 0:
			_detonate_penguin_doll(false)
			if state.enemy_hp <= 0: _finish("VICTORY"); return true
	return false
