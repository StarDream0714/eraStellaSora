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
	_auto = false
	_responding = false
	enemy = {}
	var reg := EraDataRegistry.new()
	var partner_id: String = str(config.get("partner_id", "laru"))
	# 每次开战都用当前搭档刷新技能表：0..3 为搭档技能，13..20 为共享额外技能。
	skills.clear()
	for s in reg.skills_for_partner(partner_id):
		skills[int(s.get("id", -1))] = s
	if actions.is_empty():
		for a in (reg.load_table("actions") as Array):
			actions[int(a.get("id", -1))] = a
	var eid: int = int(config.get("enemy_id", 1))
	for e in (reg.load_table("enemies") as Array):
		if int(e.get("id", -1)) == eid:
			enemy = e
			break
	if enemy.is_empty():
		push_error("Unknown enemy %s" % eid)
		return events
	state = BattleState.new()
	state.partner_id = partner_id
	var pname: String = str(config.get("player_name", ""))
	if pname == "":
		pname = str(reg.partner_name(partner_id))
	if pname == "":
		pname = "菈露"
	state.player_name = pname
	state.enemy_id = eid
	state.enemy_name = str(enemy.get("name", ""))
	state.enemy_hp = int(enemy.get("hp", 1))
	state.enemy_max_hp = state.enemy_hp
	state.enemy_atk = int(enemy.get("atk", 0))
	state.enemy_def = int(enemy.get("def", 0))
	state.enemy_spd = int(enemy.get("spd", 0))
	state.enemy_tier = "boss" if int(enemy.get("rank", 1)) == 3 else ("elite" if int(enemy.get("rank", 1)) == 2 else "normal")
	state.player_element = reg.partner_element(state.partner_id)
	state.enemy_weaknesses = reg.enemy_weaknesses(eid)
	var p: Dictionary = reg.partner_stats(partner_id)
	if p.is_empty():
		p = reg.load_table("player")
	state.player_hp = int(p.get("hp", 410)); state.player_max_hp = state.player_hp
	state.player_atk = int(p.get("atk", 40)); state.player_def = int(p.get("def", 10))
	state.player_spd = int(p.get("spd", 10)); state.player_crit = int(p.get("crit", 5))
	state.player_critdmg = int(p.get("critdmg", 150)); state.player_en_max = int(p.get("en_max", 190))
	for k in ["player_hp","player_max_hp","player_atk","player_def","player_spd","player_crit","player_critdmg","player_en_max"]:
		if config.has(k): state.set(k, int(config[k]))
	state.player_energy = int(config.get("start_energy", 0))
	modifiers = BattleModifiers.new()
	modifiers.setup(config)
	state.command_points = int(config.get("command_points", 2 if modifiers.bond_lv >= 5 else 1))
	state.player_shield = int(config.get("start_shield", 0))
	var shield_before_start: int = state.player_shield
	var energy_before_start: int = state.player_energy
	modifiers.start(state)
	var start_shield_gain: int = state.player_shield - shield_before_start
	var start_energy_gain: int = state.player_energy - energy_before_start
	var start_cp_gain: int = 0
	if modifiers.has(27) and bool(config.get("enemy_fully_seen", false)):
		state.command_points += 1
		start_cp_gain = 1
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
	if ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses):
		_emit("ELEMENT_MATCH", {"element": state.player_element, "weaknesses": state.enemy_weaknesses}, "属性克制生效：我方【%s】匹配敌方弱点，削韧效率 +35％！" % state.player_element)
	if modifiers.employee_ult_id == 1:
		_emit("POTENTIAL_EFFECT", {"shield": start_shield_gain}, "【纯白护佑】开战获得 %d 护盾（12％最大HP）" % start_shield_gain)
	if modifiers.employee_ult_id == 3:
		_emit("POTENTIAL_EFFECT", {}, "【深红盛宴】全攻击终伤 +25％，战后回复 10％ 最大HP")
	if modifiers.employee_ult_id == 4:
		_emit("POTENTIAL_EFFECT", {}, "【全知镜域】敌方攻击 -15％，每次[响应]使最长冷却技能 CD -1")
	if modifiers.bond_lv >= 2 and start_energy_gain > 0:
		_emit("BUFF_EFFECT", {"energy": 20}, "【战前默契】开战获得 20 能量")
	if modifiers.has(22) and start_energy_gain > 0:
		_emit("POTENTIAL_EFFECT", {"energy": modifiers.lv(22) * 30, "damage_bonus": modifiers.lv(22) * 10}, "【先手必胜】开战获得 %d 能量，首次完整攻击终伤 +%d％" % [modifiers.lv(22) * 30, modifiers.lv(22) * 10])
	if start_cp_gain > 0:
		_emit("POTENTIAL_EFFECT", {"command_points": start_cp_gain}, "【镜面解析】洞察敌方全部行动，开战获得 1 魔王指令点")
	if partner_id == "xiaohe":
		_emit("BUFF_EFFECT", {"flash_stacks": 6}, "【心花弩匣】开战携带 6 发弩箭")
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
	if int(ctx.get("chip", 0)) == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60): pct += 35
	state.player_shield += base * pct / 100
	_check_low_hp_triggers()

func _heal_player(base: int, ctx: Dictionary) -> void:
	var pct: int = 100
	var passive: bool = bool(ctx.get("from_passive", false)) or str(ctx.get("source", "")) == "command"
	if not passive and int(ctx.get("responding", 0)) == 1 and state.response_amp > 0: pct += 25
	if not passive and int(ctx.get("chip", 0)) == 5: pct += 25
	if int(ctx.get("chip", 0)) == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60): pct += 35
	var amt: int = base * pct / 100
	if modifiers.has(23): amt = amt / 2
	state.player_hp = mini(state.player_max_hp, state.player_hp + amt)

func _damage_player_self(cost: int) -> void:
	state.player_hp = maxi(1, state.player_hp - maxi(0, cost))
	_check_low_hp_triggers()

func _check_low_hp_triggers() -> void:
	if modifiers.has(19) and not modifiers.low_hp_triggered and state.player_hp > 0 and state.player_hp * 100 <= state.player_max_hp * 30:
		modifiers.low_hp_triggered = true
		var sh_gain: int = state.player_max_hp * modifiers.lv(19) * 6 / 100
		state.player_shield += sh_gain
		state.command_points += 1
		_emit("POTENTIAL_EFFECT", {"shield": sh_gain}, "【重整旗鼓】触发！获得 %d 护盾，回复 1 魔王指令点" % sh_gain)

func _apply_command(cmd: int) -> void:
	if cmd < 1 or cmd > 3:
		return
	if state.command_points <= 0:
		_emit("COMMAND_BLOCKED", {"cmd": cmd}, "指令点不足")
		return
	state.command_points -= 1
	var cds_before_command: Dictionary = state.player_cd.duplicate()
	modifiers.on_command(state)
	if modifiers.has(18):
		for k in state.player_cd.keys():
			if int(state.player_cd[k]) < int(cds_before_command.get(k, state.player_cd[k])):
				_emit("POTENTIAL_EFFECT", {"cd_reduced": modifiers.lv(18)}, "【指令超载】全部技能冷却 -%d" % modifiers.lv(18))
				break
	if modifiers.has(24):
		var before_hp := state.player_hp
		_heal_player(state.player_max_hp * 14 / 100, {"from_passive": true})
		if state.player_hp > before_hp:
			_emit("COMMAND_EFFECT", {"heal": state.player_hp - before_hp}, "【魔王指令】触发潜能回复 %d HP" % [state.player_hp - before_hp])
	match cmd:
		1:
			state.player_energy = mini(state.player_en_max, state.player_energy + 15)
			var sh_before := state.player_shield
			_grant_player_shield(state.player_max_hp * 9 / 100, {"source":"command"})
			var sh_gain := state.player_shield - sh_before
			state.guard_active = true
			_emit("COMMAND_USED", {"cmd": "defend", "energy": 15, "shield": sh_gain}, "【魔王指令】防御指令：+15 能量，获得 %d 护盾（9％），本回合受击减伤 50％" % sh_gain)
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
	_apply_command_element_synergy()

# ===================== 六属性：魔王指令协同 / 破韧效果 / 削韧统一 =====================

func _apply_command_element_synergy() -> void:
	var elem: String = ElementSystem.normalize(state.player_element)
	match elem:
		"光":
			_gain_player_energy(15)
			state.next_attack_crit_bonus += 25
			_emit("ELEMENT_SYNERGY", {"element": "光", "energy": 15, "crit_bonus": 25}, "【魔王指令协同 · 光】回复 15 能量，下一次攻击暴击率 +25％")
		"暗":
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
			state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
			_emit("ELEMENT_SYNERGY", {"element": "暗", "vuln": 15}, "【魔王指令协同 · 暗】施加 2 回合 15％ 易伤")
		"水":
			state.enemy_soak_turns = maxi(state.enemy_soak_turns, 1)
			var hp_before_water: int = state.player_hp
			_heal_player(state.player_max_hp * 6 / 100, {"from_passive": true})
			_emit("ELEMENT_SYNERGY", {"element": "水", "heal": state.player_hp - hp_before_water}, "【魔王指令协同 · 水】施加 1 回合【水浸】，回复 6％ 最大HP")
		"火":
			state.enemy_burn_dmg = _calc_burn_dmg()
			state.enemy_burn_turns = maxi(state.enemy_burn_turns, 2)
			state.next_attack_bonus_dmg_pct += 20
			_emit("ELEMENT_SYNERGY", {"element": "火", "burn": state.enemy_burn_dmg, "bonus_dmg": 20}, "【魔王指令协同 · 火】施加 2 回合【灼烧】，下一次攻击终伤 +20％")
		"地":
			var sh_earth: int = state.player_max_hp * 6 / 100
			state.player_shield += sh_earth
			state.next_attack_extra_toughness += 15
			_emit("ELEMENT_SYNERGY", {"element": "地", "shield": sh_earth, "extra_toughness": 15}, "【魔王指令协同 · 地】获得 %d 护盾，下一次攻击额外削韧 15" % sh_earth)
		"风":
			var best_cd: int = 0
			var bk: int = -1
			for k in state.player_cd.keys():
				if int(state.player_cd[k]) > best_cd:
					best_cd = int(state.player_cd[k]); bk = int(k)
			if bk >= 0 and best_cd > 0:
				state.player_cd[bk] = best_cd - 1
			state.next_attack_bonus_dmg_pct += 15
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 3)
			state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			_emit("ELEMENT_SYNERGY", {"element": "风", "bonus_dmg": 15, "spd": 3}, "【魔王指令协同 · 风】最长冷却技能 CD -1，下一次攻击终伤 +15％，2 回合速度 +3")

func _calc_burn_dmg() -> int:
	var eff_atk: int = modifiers.player_atk(state.player_atk, state)
	var dmg: int = maxi(int(round(float(state.enemy_max_hp) * 0.04)), int(round(float(eff_atk) * 0.90)))
	dmg = mini(dmg, int(round(float(eff_atk) * 1.80)))
	return maxi(1, dmg)

func _apply_toughness_damage(base_amount: int, chip_id: int = 0) -> bool:
	if state.staggered or base_amount <= 0:
		return false
	var final_td: int = base_amount
	if ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses):
		final_td = maxi(1, int(round(float(final_td) * 1.35)))
	if state.enemy_soak_turns > 0:
		final_td = final_td * 140 / 100
	if chip_id == 8:
		final_td = final_td * 140 / 100
	state.toughness = maxi(0, state.toughness - final_td)
	if state.toughness <= 0:
		_trigger_stagger(chip_id)
		return true
	return false

func _trigger_stagger(chip_id: int = 0) -> void:
	if state.staggered:
		return
	state.staggered = true
	state.stagger_skip_done = false
	state.stagger_recover_pending = false
	_emit("STAGGER_TRIGGERED", {}, "敌方失衡：受伤+50％")
	if chip_id == 8:
		_gain_player_energy(20)
		_emit("CHIP_EFFECT", {"energy": 20}, "【闪光之时】破韧触发失衡，额外回复 20 能量")
	_trigger_element_break_resonance()
	_try_response(4)

func _trigger_element_break_resonance() -> void:
	var elem: String = ElementSystem.normalize(state.player_element)
	var eff_atk: int = modifiers.player_atk(state.player_atk, state)
	match elem:
		"光":
			_gain_player_energy(25)
			state.resonance_next_crit = true
			state.resonance_next_pierce = maxi(state.resonance_next_pierce, 30)
			_emit("ELEMENT_BREAK", {"element": "光", "energy": 25, "crit": true, "pierce": 30}, "【破韧效果 · 光】回复 25 能量，下一次攻击必定暴击并无视 30％ 防御")
		"暗":
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 20)
			state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
			var true_dmg: int = clampi(int(round(float(state.enemy_max_hp) * 0.06)), 1, int(round(float(eff_atk) * 2.20)))
			state.enemy_hp = maxi(0, state.enemy_hp - true_dmg)
			_emit("ELEMENT_BREAK", {"element": "暗", "vuln": 20, "true_damage": true_dmg}, "【破韧效果 · 暗】施加 2 回合 20％ 易伤，并造成 %d 真实伤害" % true_dmg)
		"水":
			state.enemy_soak_turns = maxi(state.enemy_soak_turns, 2)
			state.enemy_def_reduce_pct = maxi(state.enemy_def_reduce_pct, 25)
			state.enemy_def_reduce_turns = maxi(state.enemy_def_reduce_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "水", "soak": 2, "def_reduce": 25}, "【破韧效果 · 水】施加 2 回合【水浸】，2 回合敌方防御 -25％")
		"火":
			state.enemy_burn_dmg = _calc_burn_dmg()
			state.enemy_burn_turns = maxi(state.enemy_burn_turns, 3)
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
			state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "火", "burn": state.enemy_burn_dmg, "vuln": 15}, "【破韧效果 · 火】施加 3 回合【灼烧】（%d）与 2 回合 15％ 易伤" % state.enemy_burn_dmg)
		"地":
			var sh_earth: int = state.player_max_hp * 8 / 100
			state.player_shield += sh_earth
			state.player_def_buff_pct = maxi(state.player_def_buff_pct, 25)
			state.player_def_buff_turns = maxi(state.player_def_buff_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "地", "shield": sh_earth, "def_buff": 25}, "【破韧效果 · 地】获得 %d 护盾，2 回合自身防御 +25％" % sh_earth)
		"风":
			for k in state.player_cd.keys():
				if int(state.player_cd[k]) > 0:
					state.player_cd[k] = int(state.player_cd[k]) - 1
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 4)
			state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			state.element_dmg_buff_pct = maxi(state.element_dmg_buff_pct, 15)
			state.element_dmg_buff_turns = maxi(state.element_dmg_buff_turns, 2)
			_emit("ELEMENT_BREAK", {"element": "风", "spd": 4, "dmg_buff": 15}, "【破韧效果 · 风】全部冷却技能 CD -1，2 回合【迅风】（速度 +4、终伤 +15％）")

## 把「破韧效果 · 光」的“下一次攻击”buff 落地到真正的 next-attack 字段，
## 放在技能/领域结算末尾调用，避免被本次攻击末尾的 next-attack 清零逻辑误清。
func _flush_resonance_next_attack() -> void:
	if state.resonance_next_crit:
		state.force_crit_next = true
		state.resonance_next_crit = false
	if state.resonance_next_pierce > 0:
		state.next_attack_pen = maxi(state.next_attack_pen, state.resonance_next_pierce)
		state.resonance_next_pierce = 0

func _settle_skill_post_effects(sid: int, spec: Dictionary, is_attack: bool, chip: int) -> void:
	if is_attack and sid == 21 and ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses):
		_apply_toughness_damage(20, chip)
		_emit("BUFF_EFFECT", {"toughness": 20}, "【弱点狙击】弱点匹配，额外削减 20 韧性")
	if is_attack and state.next_attack_extra_toughness > 0:
		_apply_toughness_damage(state.next_attack_extra_toughness, chip)
	if is_attack and chip == 12:
		state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
		state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
		state.enemy_def_reduce_pct = maxi(state.enemy_def_reduce_pct, 15)
		state.enemy_def_reduce_turns = maxi(state.enemy_def_reduce_turns, 2)
		_emit("CHIP_EFFECT", {"vuln": 15, "def_reduce": 15}, "【潋滟故池水】命中施加 2 回合 15％ 易伤与 15％ 破防")
	if is_attack and chip == 13 and (state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0 or state.enemy_def_reduce_turns > 0):
		var hp_before13: int = state.player_hp
		_heal_player(state.player_max_hp * 4 / 100, {"chip": chip})
		if state.player_hp > hp_before13:
			_emit("CHIP_EFFECT", {"heal": state.player_hp - hp_before13}, "【午夜，堕天使】敌方持有减益，回复 4％ 最大HP")
	if is_attack and sid == 22:
		state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
		state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
		_emit("BUFF_EFFECT", {"vuln": 15}, "【蚀痕连刺】命中施加 2 回合 15％ 易伤")
	if is_attack and sid == 24:
		state.enemy_burn_dmg = _calc_burn_dmg()
		state.enemy_burn_turns = maxi(state.enemy_burn_turns, 3)
		state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
		state.enemy_vuln_turns = maxi(state.enemy_vuln_turns, 2)
		_emit("BUFF_EFFECT", {"burn": state.enemy_burn_dmg, "vuln": 15}, "【炽焰烙印】命中施加 3 回合【灼烧】与 2 回合 15％ 易伤")
	if is_attack and sid == 26 and (state.staggered or state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0):
		var hp_before26: int = state.player_hp
		_heal_player(state.player_max_hp * 6 / 100, {"chip": chip})
		if state.player_hp > hp_before26:
			_emit("BUFF_EFFECT", {"heal": state.player_hp - hp_before26}, "【破势终结】敌方失衡或持有异常，回复 6％ 最大HP")
	if chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60):
		var sh14: int = state.player_max_hp * 7 / 100
		state.player_shield += sh14
		_emit("CHIP_EFFECT", {"shield": sh14}, "【紧急救援】获得 7％ 最大HP护盾")
	if chip == 11:
		var best_cd: int = 0
		var bk: int = -1
		for k in state.player_cd.keys():
			if int(k) != sid and int(state.player_cd[k]) > best_cd:
				best_cd = int(state.player_cd[k]); bk = int(k)
		if bk >= 0 and best_cd > 0:
			state.player_cd[bk] = best_cd - 1
			_emit("CHIP_EFFECT", {"cd_reduced": 1}, "【信笺乘风而去】除本技能外最长冷却技能 CD -1")

func apply_turn_start_modifiers() -> void:
	if modifiers.has(26):
		var hp_before_contract: int = state.player_hp
		_damage_player_self(maxi(1, state.player_hp * 5 / 100))
		var hp_lost_contract: int = hp_before_contract - state.player_hp
		_gain_player_energy(15)
		_emit("POTENTIAL_EFFECT", {"hp_cost": hp_lost_contract, "energy": 15}, "【猩红契约】回合初扣 %d HP，回复 15 能量（全攻击终伤 +35％）" % hp_lost_contract)
	if state.partner_id == "natsuka" and state.wind_fury_turns > 0:
		_gain_player_energy(15)
		_emit("BUFF_EFFECT", {"energy": 15}, "【风怒】回合初回复 15 能量")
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
	# 速度比多动回合顺序：双方每回合至少各动 1 次，较快者按整数倍速比最多行动 3 次，
	# 较慢者的 1 次行动插入到前两次较快者行动之间。
	var p_spd: int = maxi(1, modifiers.player_spd(state.player_spd, state))
	var e_spd: int = maxi(1, state.enemy_spd)
	var player_first: bool = p_spd >= e_spd
	var fast_spd: int = p_spd if player_first else e_spd
	var slow_spd: int = e_spd if player_first else p_spd
	var fast_actions: int = clampi(fast_spd / slow_spd, 1, 3)
	var order: Array[bool] = []
	if fast_actions == 1:
		order = [true, false]
	elif fast_actions == 2:
		order = [true, false, true]
	else:
		order = [true, false, true, true]
	for is_fast in order:
		var actor_is_player: bool = (is_fast and player_first) or (not is_fast and not player_first)
		if actor_is_player:
			_player_act()
		else:
			_enemy_act()
		if state.player_hp <= 0:
			_finish("DEFEAT"); return
		if state.enemy_hp <= 0:
			_finish("VICTORY"); return
	if state.partner_id == "laru":
		var field_raw: int = modifiers.turn_end(state)
		if field_raw > 0 and state.enemy_hp > 0:
			if state.staggered:
				field_raw = field_raw * 150 / 100
			var field_dealt: int = _deal_enemy_damage(field_raw, "field")
			_emit("FIELD_DAMAGE", {"damage": field_dealt, "turns_left": state.field_turns}, "【雷域】回合末追加伤害 %d（剩余 %d 回合）" % [field_dealt, state.field_turns])
			if state.enemy_hp <= 0:
				_finish("VICTORY"); return
	else:
		if _partner_turn_end():
			return
	_end_turn()

func _finish(p: String) -> void:
	if not state.battle_end_payload.is_empty():
		return
	state.finish(p)
	state.stats["turns"] = int(state.stats["turns"])
	var payload: Dictionary = {"result": p, "stats": state.stats.duplicate(true)}
	if modifiers.employee_ult_id == 1: payload["post_battle_heal_pct"] = 12
	if modifiers.employee_ult_id == 3: payload["post_battle_heal_pct"] = 10
	if modifiers.has(25): payload["bonus_coins"] = state.bonus_coins
	state.battle_end_payload = payload
	_emit("BATTLE_END", payload, "战斗结束：%s" % p)

func _end_turn() -> void:
	if state.enemy_burn_turns > 0 and state.enemy_hp > 0:
		var burn_dmg: int = maxi(1, state.enemy_burn_dmg)
		var before_burn: int = state.enemy_hp
		state.enemy_hp = maxi(0, state.enemy_hp - burn_dmg)
		var dealt_burn: int = before_burn - state.enemy_hp
		_emit("BURN_TICK", {"damage": dealt_burn}, "【灼烧】回合末结算 %d 点火焰伤害" % dealt_burn)
		if state.enemy_hp <= 0:
			_finish("VICTORY")
			return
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
	if state.enemy_reduce_turns == 0: state.enemy_reduce_pct = 0
	state.enemy_reflect_turns = maxi(0, state.enemy_reflect_turns - 1)
	if state.enemy_reflect_turns == 0: state.enemy_reflect_pct = 0
	state.enemy_vuln_turns = maxi(0, state.enemy_vuln_turns - 1)
	if state.enemy_vuln_turns == 0: state.enemy_vuln_pct = 0
	state.enemy_soak_turns = maxi(0, state.enemy_soak_turns - 1)
	state.player_atk_buff_turns = maxi(0, state.player_atk_buff_turns - 1)
	if state.player_atk_buff_turns == 0: state.player_atk_buff_pct = 0
	state.wind_fury_turns = maxi(0, state.wind_fury_turns - 1)
	state.enemy_burn_turns = maxi(0, state.enemy_burn_turns - 1)
	state.enemy_def_reduce_turns = maxi(0, state.enemy_def_reduce_turns - 1)
	if state.enemy_def_reduce_turns == 0: state.enemy_def_reduce_pct = 0
	state.player_def_buff_turns = maxi(0, state.player_def_buff_turns - 1)
	if state.player_def_buff_turns == 0: state.player_def_buff_pct = 0
	state.player_spd_buff_turns = maxi(0, state.player_spd_buff_turns - 1)
	if state.player_spd_buff_turns == 0: state.player_spd_buff_val = 0
	state.element_dmg_buff_turns = maxi(0, state.element_dmg_buff_turns - 1)
	if state.element_dmg_buff_turns == 0: state.element_dmg_buff_pct = 0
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
	if sid < 0 or not skills.has(sid):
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
		if sid < 0 or not skills.has(sid): continue
		if int(state.player_cd.get(sid, 0)) > 0:
			if r.chip_id == 3 and int(state.player_cd.get(sid,0)) == 1 and state.player_hp > 1:
				var hp_before_force: int = state.player_hp
				_damage_player_self(maxi(1, state.player_hp * 10 / 100))
				_emit("CHIP_EFFECT", {"hp_cost": hp_before_force - state.player_hp}, "【空与花之诗】消耗 %d HP（10％）强行释放冷却中技能！" % (hp_before_force - state.player_hp))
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
	var flash_before: int = state.flash_stacks
	var last_skill_before: int = modifiers.last_skill_id
	var cds_before_skill: Dictionary = state.player_cd.duplicate()
	var field_was_active: bool = state.field_turns > 0
	# ---- 菈露专属施放前处理 ----
	if state.partner_id == "laru":
		if sid == 1 and modifiers.has(4):
			var had_b: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
			if had_b:
				state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
				state.skill_damage_bonus = 45
				_emit("POTENTIAL_EFFECT", {"dispel": true, "damage_bonus": 45}, "【净蚀突刺】驱散敌方全部增益，本次终伤 +45％！")
		if sid == 3 and _responding and modifiers.has(11):
			var hp_before_core11: int = state.player_hp
			state.skill_damage_bonus += 35
			_heal_player(state.player_max_hp * 10 / 100, {"chip": state.current_chip, "responding": 1})
			var healed_core11: int = state.player_hp - hp_before_core11
			_emit("POTENTIAL_EFFECT", {"heal": healed_core11, "damage_bonus": 35}, "【瞬雷截击】响应释放：终伤 +35％，回复 %d HP" % healed_core11)
	# ---- 搭档专属施放前处理（改写 spec / state，作用于本次攻击） ----
	var chitose_enhanced: bool = false
	var chitose_ult_consumed: int = 0
	var xiaohe_empty_reload: bool = false
	if state.partner_id == "chitose" and sid == 1 and not _responding:
		var need: int = 2 if modifiers.has(3) else 3
		if state.flash_stacks >= need:
			state.flash_stacks -= need
			chitose_enhanced = true
			var add_m: int = 220 if modifiers.has(3) else 160
			var new_m: int = int(spec.get("multiplier", 180)) + add_m
			spec["multiplier"] = new_m
			spec["hits"] = 1
			spec["hit_multipliers"] = [new_m]
			spec["ignore_def_pct"] = maxi(int(spec.get("ignore_def_pct", 0)), 50)
			_emit("POTENTIAL_EFFECT", {"stacks": need, "multiplier": new_m}, "【强化泷闪】消耗 %d 层水刃势，倍率提升至 %d％、无视 50％ 防御、额外削韧 20！" % [need, new_m])
	if state.partner_id == "chitose" and sid == 3 and modifiers.has(9):
		chitose_ult_consumed = state.flash_stacks
		state.flash_stacks = 0
		modifiers.flash_stacks = 0
	if state.partner_id == "chitose" and sid == 3 and modifiers.has(11):
		state.force_crit_next = true
	if state.partner_id == "xiaohe" and sid == 0:
		var ammo_cost: int = 3 if modifiers.has(0) else 2
		state.flash_stacks = maxi(0, state.flash_stacks - ammo_cost)
		if state.flash_stacks <= 0:
			xiaohe_empty_reload = true
	var hits: int = int(spec.get("hits", 1))
	if sid == 18:
		var had_dis: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
		state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
		if had_dis:
			_gain_player_energy(25)
			_emit("BUFF_EFFECT", {"dispel": true, "energy": 25}, "【净空驱散】驱散敌方全部增益，回复 25 能量")
	var mults: Array = spec.get("hit_multipliers", [int(spec.get("multiplier", 100))])
	var total: int = 0
	var is_attack: bool = bool(spec.get("is_attack", hits > 0))
	var pen: int = int(spec.get("ignore_def_pct", 0))
	var chip: int = rule.chip_id if rule != null else 0
	state.current_chip = chip
	if chip == 4: pen += 25
	if modifiers.has(14) and state.current_rule_index == 0 and modifiers.slot1_used < modifiers.lv(14): pen += 30
	if state.next_attack_pen > 0: pen = mini(100, pen + state.next_attack_pen)
	var used_attack_cmd: bool = state.attack_cmd_ready
	var chip7_shield_gain: int = 0
	var xiaohe_lifesteal: int = 0
	if is_attack:
		if state.partner_id == "xiaohe" and sid == 2:
			total = _execute_xiaohe_bingo(pen, chip)
		else:
			for i in range(maxi(hits, 1)):
				var m: int = int(mults[i] if i < mults.size() else mults[mults.size()-1])
				if chip == 6: m += 50
				var fcn_saved: bool = state.force_crit_next
				if state.partner_id == "chitose" and sid == 0 and modifiers.has(0) and i == maxi(hits, 1) - 1:
					state.force_crit_next = true
				var dmg := _damage_player(m, pen)
				state.force_crit_next = fcn_saved
				if state.partner_id == "xiaohe" and sid == 0:
					if xiaohe_empty_reload:
						dmg = dmg * 140 / 100
					if state.empowered_basic_hits > 0:
						dmg = dmg * 150 / 100
						state.empowered_basic_hits -= 1
				if state.partner_id == "chitose" and sid == 3 and chitose_ult_consumed > 0:
					dmg = dmg * (100 + chitose_ult_consumed * 18) / 100
				if sid == 3 and state.player_energy >= state.player_en_max:
					dmg = dmg * 100 / 100
				var dealt := _deal_enemy_damage(dmg, "player")
				total += dealt
				if state.partner_id == "chitose" and sid == 0 and modifiers.has(2) and state.enemy_hp > 0:
					var lost: int = maxi(0, state.enemy_max_hp - state.enemy_hp)
					var true_dmg: int = maxi(1, lost * 3 / 100)
					true_dmg = mini(true_dmg, maxi(1, modifiers.player_atk(state.player_atk, state) * 80 / 100))
					state.enemy_hp = maxi(0, state.enemy_hp - true_dmg)
					total += true_dmg
				if state.partner_id == "xiaohe" and sid == 0 and modifiers.has(1) and state.enemy_vuln_turns > 0:
					_apply_extra_toughness(5)
				if state.partner_id == "xiaohe" and sid == 3 and modifiers.has(11):
					var stolen: int = dealt * 10 / 100
					var cap: int = state.player_max_hp * 20 / 100
					var room: int = maxi(0, cap - xiaohe_lifesteal)
					stolen = mini(stolen, room)
					if stolen > 0:
						xiaohe_lifesteal += stolen
						state.player_hp = mini(state.player_max_hp, state.player_hp + stolen)
				if chip == 7:
					var sh7: int = state.player_max_hp * 3 / 100
					state.player_shield += sh7
					chip7_shield_gain += sh7
		if chip7_shield_gain > 0:
			_emit("CHIP_EFFECT", {"shield": chip7_shield_gain}, "【与骨共舞】命中叠加 %d 护盾" % chip7_shield_gain)
		if xiaohe_lifesteal > 0:
			_emit("POTENTIAL_EFFECT", {"heal": xiaohe_lifesteal}, "【躺赢计划】吸血回复 %d HP" % xiaohe_lifesteal)
		if sid == 3 and state.player_energy >= state.player_en_max:
			state.player_energy = 0
		if state.attack_cmd_ready:
			state.attack_cmd_ready = false
			state.attack_cmd_turns = 0
		if used_attack_cmd:
			_emit("PLAYER_SKILL", {"skill_id": sid, "hits": hits, "damage": total, "attack_cmd_used": true}, "%s发动【%s】，造成 %d 伤害（攻击指令生效 +60％）" % [state.player_name, spec.get("name", ""), total])
		else:
			_emit("PLAYER_SKILL", {"skill_id": sid, "hits": hits, "damage": total}, "%s发动【%s】，造成 %d 伤害" % [state.player_name, spec.get("name", ""), total])
	else:
		var hp_before_utility: int = state.player_hp
		var shield_before_utility: int = state.player_shield
		_apply_player_utility(sid, spec)
		var utility_heal: int = state.player_hp - hp_before_utility
		var utility_shield: int = state.player_shield - shield_before_utility
		var utility_text: String = "%s发动【%s】" % [state.player_name, spec.get("name", "")]
		match sid:
			14: utility_text = "%s发动【过载充能】：回复 55 能量，主/辅技冷却 -1" % state.player_name
			15: utility_text = "%s发动【铁壁反击】：获得 %d 护盾，本回合受击反伤 40％" % [state.player_name, utility_shield]
			16: utility_text = "%s发动【声东击西】：下次攻击无视 60％ 防御且必定暴击" % state.player_name
			17: utility_text = "%s发动【分散注意】：准备完全闪避下次敌方攻击（成功 +20 能量）" % state.player_name
			20: utility_text = "%s发动【应急处置】：回复 %d HP，回复 30 能量" % [state.player_name, utility_heal]
			23: utility_text = "%s发动【律动回响】：回复 30 能量，获得 %d 护盾" % [state.player_name, utility_shield]
			25: utility_text = "%s发动【迅捷步法】：2 回合速度 +5、攻击 +20％，其他冷却技能 CD -1" % state.player_name
		_emit("PLAYER_SKILL", {"skill_id": sid, "utility": true}, utility_text)
	var gain: int = int(spec.get("energy_gain", spec.get("energy", 0)))
	if gain > 0 and not _responding:
		_gain_player_energy(gain)
	if chip == 1:
		_gain_player_energy(15)
		_emit("CHIP_EFFECT", {"energy": 15}, "【刀与斧的铮鸣】释后回复 15 能量")
	var core5_active: bool = state.partner_id == "laru" and sid == 1 and modifiers.has(5)
	var core5_shield_before: int = state.player_shield
	var core5_enemy_before: int = state.enemy_hp
	var energy_before_after_skill: int = state.player_energy
	modifiers.after_skill(sid, state, not _responding)
	var switch_energy_gain: int = state.player_energy - energy_before_after_skill
	if state.partner_id == "laru":
		if sid == 1 and modifiers.has(3):
			_emit("POTENTIAL_EFFECT", {"field_turns": state.field_turns}, "【雷域展开】展开 2 回合雷域（每回合末追加攻击力 150％ 伤害）")
		if sid == 0 and modifiers.has(0):
			for k in [1,2,3]:
				if int(state.player_cd.get(k, 0)) < int(cds_before_skill.get(k, 0)):
					_emit("POTENTIAL_EFFECT", {"cd_reduced": 1}, "【连缀枪舞】最长默认技能冷却 -1")
					break
		if sid == 2 and modifiers.has(6):
			_emit("POTENTIAL_EFFECT", {"response_cost_delta": -20, "response_amp": 25}, "【超导引流】本回合下次[响应]耗能 -20、终效 +25％")
		if sid == 3 and modifiers.has(9) and flash_before > 0:
			_emit("POTENTIAL_EFFECT", {"flash_stacks": flash_before, "multiplier_bonus": flash_before * 90}, "【闪点核爆】引爆 %d 层闪点（倍率 +%d％）" % [flash_before, flash_before * 90])
		if sid == 3 and modifiers.has(10):
			_emit("POTENTIAL_EFFECT", {"energy": 60}, "【余震循环】保留 60 能量，立即重置主技能与辅技能冷却！")
	if modifiers.has(15) and last_skill_before >= 0 and sid != last_skill_before and switch_energy_gain > 0:
		_emit("POTENTIAL_EFFECT", {"energy": switch_energy_gain}, "【行云流水】切换技能回复 %d 能量" % switch_energy_gain)
	if core5_active:
		if core5_shield_before > 0:
			var burst_dmg: int = core5_enemy_before - state.enemy_hp
			_emit("POTENTIAL_EFFECT", {"shield_burst": core5_shield_before, "damage": burst_dmg}, "【爆盾雷枪】引爆 %d 护盾，造成 %d 真实伤害！" % [core5_shield_before, burst_dmg])
			if state.enemy_hp <= 0:
				_finish("VICTORY")
				return
		else:
			var core5_shield_gain: int = state.player_shield - core5_shield_before
			_emit("POTENTIAL_EFFECT", {"shield": core5_shield_gain}, "【爆盾雷枪】获得 %d 护盾（11％最大HP）" % core5_shield_gain)
	if state.partner_id == "laru":
		if sid == 0 and modifiers.has(1) and state.player_shield <= 0:
			var shield_before_core1: int = state.player_shield
			_grant_player_shield(state.player_max_hp * 5 / 100, {"rule_index": state.current_rule_index, "chip": state.current_chip})
			var core1_shield_gain: int = state.player_shield - shield_before_core1
			if core1_shield_gain > 0:
				_emit("POTENTIAL_EFFECT", {"shield": core1_shield_gain}, "【蓄电枪舞】无护盾触发，获得 %d 护盾" % core1_shield_gain)
		if sid == 2 and modifiers.has(7):
			var shield_before_core7: int = state.player_shield
			_grant_player_shield(state.player_max_hp * 12 / 100, {"rule_index": state.current_rule_index, "chip": state.current_chip})
			state.enemy_next_attack_reduce = 25
			var core7_shield_gain: int = state.player_shield - shield_before_core7
			_emit("POTENTIAL_EFFECT", {"shield": core7_shield_gain, "enemy_reduce": 25}, "【雷幕护壁】获得 %d 护盾，敌方下次攻击终伤 -25％" % core7_shield_gain)
		if sid == 2 and modifiers.has(8):
			state.self_taken_up_turn = 15
			var hp_before_core8: int = state.player_hp
			_damage_player_self(state.player_hp * 8 / 100)
			_emit("POTENTIAL_EFFECT", {"hp_cost": hp_before_core8 - state.player_hp, "self_taken_up": 15}, "【过载雷暴】反噬扣 %d HP，本回合自身受伤 +15％" % (hp_before_core8 - state.player_hp))
		if sid == 0 and modifiers.has(2):
			state.skill_damage_bonus = 30
			_emit("POTENTIAL_EFFECT", {"damage_bonus": 30}, "【引雷点刺】下次主动或[响应]攻击终伤 +30％")
	if chip == 2 and not state.chip2_used and state.enemy_hp > 0:
		state.chip2_used = true
		state.chip2_second = true
		_emit("CHIP_EFFECT", {"second_cast": true}, "【星光的印记】连发触发！连续执行第 2 次！")
		var r2 := GambitRule.new(); r2.chip_id = 0; r2.skill_id = sid
		_execute_player_skill(sid, _skill_spec(sid), r2)
	if int(spec.get("cd", 0)) > 0:
		state.player_cd[sid] = int(spec.get("cd", 0))
	if sid == 19:
		var broke: bool = _apply_toughness_damage(25, chip)
		if broke: _gain_player_energy(25)
		_emit("BUFF_EFFECT", {"toughness": 25, "broke": broke}, "【震荡破韧】额外削减 25 韧性" + ("，击破失衡回复 25 能量！" if broke else ""))
	# ---- 额外技能与秘纹的施放后效果（通用） ----
	_settle_skill_post_effects(sid, spec, is_attack, chip)
	if state.partner_id == "laru" and is_attack and state.skill_damage_bonus > 0 and not (sid == 0 and modifiers.has(2)):
		state.skill_damage_bonus = 0
	if is_attack:
		state.force_crit_next = false
		state.next_attack_pen = 0
		state.next_attack_critdmg_bonus = 0
		state.next_attack_crit_bonus = 0
		state.next_attack_bonus_dmg_pct = 0
		state.next_attack_extra_toughness = 0
		modifiers.seize_ready = false
	if is_attack and state.first_attack_pending:
		state.first_attack_pending = false
	# ---- 搭档专属施放后处理 ----
	_partner_skill_post(sid, spec, is_attack, field_was_active, chitose_enhanced, chitose_ult_consumed, xiaohe_empty_reload)
	_flush_resonance_next_attack()
	# 低血响应由敌方行动结束统一处理

func _apply_player_utility(sid: int, _spec: Dictionary) -> void:
	match sid:
		14:
			_gain_player_energy(55)
			state.player_cd[1] = maxi(0, int(state.player_cd.get(1,0)) - 1)
			state.player_cd[2] = maxi(0, int(state.player_cd.get(2,0)) - 1)
		15:
			_grant_player_shield(state.player_max_hp * 15 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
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
			_heal_player(state.player_max_hp * 22 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})
		23:
			_grant_player_shield(state.player_max_hp * 9 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			if state.field_turns > 0:
				state.field_turns = mini(5, state.field_turns + 1)
				modifiers.field_turns = state.field_turns
				_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【律动回响】领域持续回合 +1（上限 5）")
		25:
			state.player_spd_buff_val = maxi(state.player_spd_buff_val, 5)
			state.player_spd_buff_turns = maxi(state.player_spd_buff_turns, 2)
			state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 20)
			state.player_atk_buff_turns = maxi(state.player_atk_buff_turns, 2)
			for k in state.player_cd.keys():
				if int(k) != sid and int(state.player_cd[k]) > 0:
					state.player_cd[k] = maxi(0, int(state.player_cd[k]) - 1)
			_emit("BUFF_EFFECT", {"spd": 5, "atk": 20}, "【迅捷步法】2 回合速度 +5、攻击 +20％，全部其他冷却技能 CD -1")

func _damage_player(mult: int, pen: int) -> int:
	var atk: int = modifiers.player_atk(state.player_atk, state)
	var eff_def: int = modifiers.enemy_effective_def(state)
	var raw: int = atk * mult / 100 - eff_def * (100 - pen) / 100
	raw = maxi(1, raw)
	var seize: bool = modifiers.seize_ready
	var laru_flash: bool = state.partner_id == "laru" and modifiers.has(9)
	var crit_chance: int = state.player_crit + state.next_attack_crit_bonus
	if laru_flash: crit_chance += state.flash_stacks * 5
	if state.current_chip == 9: crit_chance += 30
	var crit: bool = state.force_crit_next or seize or rng.randi_range(1, 100) <= crit_chance
	if seize and modifiers.has(17):
		pass
	if crit:
		var cd: int = state.player_critdmg + state.next_attack_critdmg_bonus
		if laru_flash: cd += state.flash_stacks * 15
		if seize: cd += modifiers.lv(17) * 20
		if state.current_chip == 9: cd += 35
		raw = raw * cd / 100
		if laru_flash:
			state.flash_stacks = mini(5, state.flash_stacks + 1)
			modifiers.flash_stacks = state.flash_stacks
	if state.attack_cmd_ready: raw = raw * 160 / 100
	if state.staggered: raw = raw * 150 / 100
	if state.current_chip == 5: raw = raw * 125 / 100
	if state.next_attack_bonus_dmg_pct > 0:
		raw = raw * (100 + state.next_attack_bonus_dmg_pct) / 100
	if state.current_chip == 10 and (state.staggered or ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses)):
		raw = raw * 135 / 100
	if state.current_chip == 13 and (state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0 or state.enemy_def_reduce_turns > 0):
		raw = raw * 130 / 100
	if state.current_chip == 14 and (_responding or state.player_hp * 100 < state.player_max_hp * 60):
		raw = raw * 135 / 100
	if state.current_sid == 21 and ElementSystem.matches_weakness(state.player_element, state.enemy_weaknesses):
		raw = raw * 135 / 100
	if state.current_sid == 26 and (state.staggered or state.enemy_vuln_turns > 0 or state.enemy_soak_turns > 0 or state.enemy_burn_turns > 0):
		raw = raw * 145 / 100
	raw = modifiers.damage_player(raw, state, state.current_sid)
	return _modify("player_damage", raw, {"skill_id": 0})

func _deal_enemy_damage(dmg: int, src: String) -> int:
	if state.enemy_reduce_turns > 0:
		dmg = dmg * (100 - state.enemy_reduce_pct) / 100
	if src == "field":
		if state.enemy_vuln_turns > 0 and state.enemy_vuln_pct > 0:
			dmg = dmg * (100 + state.enemy_vuln_pct) / 100
		if state.enemy_soak_turns > 0:
			dmg = dmg * 115 / 100
	if dmg < 1: dmg = 1
	var before: int = state.enemy_hp
	state.enemy_hp = maxi(0, state.enemy_hp - dmg)
	var actual: int = before - state.enemy_hp
	if src == "player":
		var total: int = actual * 200 + state.toughness_remainder
		var drop: int = total / maxi(1, state.enemy_max_hp)
		state.toughness_remainder = total % maxi(1, state.enemy_max_hp)
		_apply_toughness_damage(drop, state.current_chip)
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
		if state.partner_id == "chitose":
			_gain_water_blade(2)
			_emit("POTENTIAL_EFFECT", {"stacks": 2}, "【水刃势】闪避成功 +2 层")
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
	if hits > 0 and state.partner_id == "xiaohe" and modifiers.has(5) and state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1
		modifiers.field_turns = state.field_turns
		_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【软绵绵守护】玩偶倒计时加速 1 回合")
		if state.field_turns <= 0:
			_detonate_penguin_doll(false)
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
		if hits > 0 and state.enemy_next_attack_reduce > 0:
			if state.partner_id == "natsuka" and modifiers.has(2):
				detail += "（风向观测减伤 -%d％）" % state.enemy_next_attack_reduce
			else:
				detail += "（护壁减伤 -%d％）" % state.enemy_next_attack_reduce
			edata["next_attack_reduce"] = state.enemy_next_attack_reduce
		if state.self_taken_up_turn > 0:
			detail += "（过载易伤 +15％）"
			edata["self_taken_up"] = state.self_taken_up_turn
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
	if state.partner_id == "natsuka" and state.field_turns > 0:
		atk = atk * (100 - (25 if modifiers.has(6) else 15)) / 100
	var pdef: int = modifiers.player_def(state.player_def, state)
	var raw: int = atk * mult / 100 - pdef * (100 - pen) / 100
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
		var energy_before_absorb: int = state.player_energy
		modifiers.on_shield_absorb(absorbed, state)
		var energy_gained_absorb: int = state.player_energy - energy_before_absorb
		if energy_gained_absorb > 0:
			_emit("POTENTIAL_EFFECT", {"energy": energy_gained_absorb}, "【护盾吸收】吸收伤害转化为 +%d 能量" % energy_gained_absorb)
		if state.player_shield <= 0 and absorbed > 0:
			_try_response(0)
	if rem <= 0: return 0
	if state.bond_guard_active_this_turn and state.player_hp - rem <= 0:
		state.player_hp = 1
		_check_low_hp_triggers()
		return 1
	if state.player_hp - rem <= 0 and modifiers.bond_lv >= 3 and modifiers.try_bond_guard():
		state.player_hp = 1
		state.bond_guard_active_this_turn = true
		_emit("BOND_GUARD_TRIGGERED", {}, "羁绊守护：锁1HP")
		_check_low_hp_triggers()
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
		if modifiers.has(27):
			var energy_before_rule: int = state.player_energy
			_gain_player_energy(20)
			_emit("POTENTIAL_EFFECT", {"energy": state.player_energy - energy_before_rule}, "【镜面解析】洞察敌方条件行动，回复 20 能量")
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
		if sid < 0 or not skills.has(sid): continue
		var cost: int = modifiers.response_cost(int(GambitEvaluator.RESPONSE_COST.get(cid, 999)), state)
		if int(state.player_cd.get(sid, 0)) > 0:
			if r.chip_id == 3 and int(state.player_cd.get(sid,0)) == 1 and state.player_hp > 1:
				var hp_before_force: int = state.player_hp
				_damage_player_self(maxi(1, state.player_hp * 10 / 100))
				_emit("CHIP_EFFECT", {"hp_cost": hp_before_force - state.player_hp}, "【空与花之诗】消耗 %d HP（10％）强行释放冷却中技能！" % (hp_before_force - state.player_hp))
			else:
				state.stats["resp_cd"] = int(state.stats["resp_cd"]) + 1; continue
		if sid == 3:
			if state.player_energy < state.player_en_max:
				state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; continue
		else:
			if state.player_energy < cost:
				if modifiers.try_bond_patch(cost - state.player_energy):
					state.player_energy = 0
					_emit("BUFF_EFFECT", {"response": cid}, "【默契补拍】耗尽残余能量强行响应！")
				else:
					state.stats["resp_noen"] = int(state.stats["resp_noen"]) + 1; continue
			else:
				state.player_energy -= cost
		state.response_amp = modifiers.next_response_amp
		var spec := _skill_spec(sid)
		_responding = true
		_execute_player_skill(sid, spec, r)
		_responding = false
		if modifiers.has(17):
			modifiers.seize_ready = true
			_emit("POTENTIAL_EFFECT", {"critdmg": modifiers.lv(17) * 20}, "【抓住时机】下次攻击必定暴击且暴伤 +%d％" % (modifiers.lv(17) * 20))
		var first_resp: bool = not state.first_response_done
		if modifiers.has(24) and first_resp:
			var hp_before_24: int = state.player_hp
			_heal_player(state.player_max_hp * 9 / 100, {"from_passive": true})
			_emit("POTENTIAL_EFFECT", {"heal": state.player_hp - hp_before_24}, "【贝缇丽的急救手法】首次响应回复 %d HP" % (state.player_hp - hp_before_24))
		if modifiers.has(25) and first_resp:
			state.bonus_coins += 35; _gain_player_energy(20)
			_emit("POTENTIAL_EFFECT", {"coins": 35, "energy": 20}, "【波西亚的摸鱼诀窍】首次响应获得 +35 辉光币、+20 能量")
		state.first_response_done = true
		if modifiers.employee_ult_id == 4:
			var best: int = 0
			for k in state.player_cd.keys(): best = maxi(best, int(state.player_cd[k]))
			if best > 0:
				for k in state.player_cd.keys():
					if int(state.player_cd[k]) == best:
						state.player_cd[k] = best - 1
						_emit("BUFF_EFFECT", {"cd_reduced": 1}, "【全知镜域】响应触发，最长技能冷却 -1")
						break
		state.response_amp = 0
		modifiers.next_response_amp = 0
		modifiers.next_response_cost_delta = 0
		if state.partner_id == "chitose":
			_gain_water_blade(2)
			if modifiers.has(8) and state.field_turns > 0:
				var cm: int = 150
				var cdmg := _damage_player(cm, 0)
				var cdealt := _deal_enemy_damage(cdmg, "player")
				var heal_amt: int = state.player_max_hp * 6 / 100
				_heal_player(heal_amt, {"chip": state.current_chip, "responding": 1})
				_emit("POTENTIAL_EFFECT", {"damage": cdealt, "heal": heal_amt, "stacks": 2}, "【潮汐反切】[响应] +2 水刃势，镜影反斩 150％ 并回复 6％ 最大HP")
			else:
				_emit("POTENTIAL_EFFECT", {"stacks": 2}, "【水刃势】[响应] +2 层")
		_emit("RESPONSE_TRIGGERED", {"response": cid, "skill_id": sid, "cost": cost}, "响应【%s】" % spec.get("name", ""))
		return true
	return false

func _gain_player_energy(n: int) -> void:
	var before: int = state.player_energy
	state.player_energy = mini(state.player_en_max, state.player_energy + n)
	var ovf: int = maxi(0, before + n - state.player_en_max)
	if ovf > 0:
		var shield_before_ovf: int = state.player_shield
		var waste: int = modifiers.on_energy_overflow(state, ovf)
		var converted_shield: int = state.player_shield - shield_before_ovf
		if converted_shield > 0:
			_emit("POTENTIAL_EFFECT", {"shield": converted_shield}, "【能量转换】溢出能量转化为 %d 护盾" % converted_shield)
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

# ===================== 搭档扩展辅助函数 =====================

func _beat_cap() -> int:
	return 8 if modifiers.has(1) else 6

func _gain_beat(n: int) -> void:
	state.flash_stacks = mini(_beat_cap(), state.flash_stacks + n)
	modifiers.flash_stacks = state.flash_stacks

func _gain_water_blade(n: int) -> void:
	state.flash_stacks = mini(5, state.flash_stacks + n)
	modifiers.flash_stacks = state.flash_stacks

func _gain_wind_chant(n: int) -> void:
	state.flash_stacks = mini(4, state.flash_stacks + n)
	modifiers.flash_stacks = state.flash_stacks
	if state.flash_stacks >= 4:
		state.flash_stacks = 0
		modifiers.flash_stacks = 0
		state.wind_fury_turns = 2
		_emit("BUFF_EFFECT", {"wind_fury_turns": 2}, "【风怒】风吟叠满！2 回合内技能终伤 +30％、速度 +4、回合初 +15 能量！")

func _check_stagger() -> void:
	if state.toughness <= 0 and not state.staggered:
		_trigger_stagger(0)

func _apply_extra_toughness(amount: int) -> void:
	_apply_toughness_damage(amount, state.current_chip)

func _detonate_penguin_doll(early: bool = false) -> int:
	state.field_turns = 0
	modifiers.field_turns = 0
	# 玩偶自爆是独立领域效果，不继承本次技能的秘纹/技能上下文（避免回合末残留 chip 造成误判）。
	var saved_chip: int = state.current_chip
	var saved_sid: int = state.current_sid
	state.current_chip = 0
	state.current_sid = 0
	var mult: int = 270 if modifiers.has(3) else 175
	var pen: int = 45 if modifiers.has(3) else 0
	var dmg := _damage_player(mult, pen)
	var dealt := _deal_enemy_damage(dmg, "player")
	_apply_toughness_damage(20, 0)
	var vuln: int = 30 if modifiers.has(3) else 20
	state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, vuln)
	state.enemy_vuln_turns = 2
	if early and modifiers.has(4):
		_gain_player_energy(30)
		state.force_crit_next = true
	_emit("FIELD_DAMAGE", {"damage": dealt, "vuln": vuln}, "【延时企鹅玩偶】%s引爆造成 %d 伤害，削韧 20 并施加 %d％ 易伤！" % ["提前" if early else "倒计时归零", dealt, vuln])
	_flush_resonance_next_attack()
	state.current_chip = saved_chip
	state.current_sid = saved_sid
	return dealt

func _execute_xiaohe_bingo(pen: int, chip: int) -> int:
	var total: int = 0
	var rolls: int = 2 if modifiers.has(8) else 1
	for r in range(rolls):
		var roll: int
		if modifiers.has(6):
			roll = 1
		elif modifiers.has(7):
			roll = 2
		else:
			roll = rng.randi_range(1, 3)
		match roll:
			1:
				if modifiers.has(6):
					state.last_bingo_result = "pure_penguin"
					for i in range(4):
						var dmg := _damage_player(110, pen)
						total += _deal_enemy_damage(dmg, "player")
					state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 35)
					state.player_atk_buff_turns = 2
					if state.field_turns > 0 and state.enemy_hp > 0:
						_detonate_penguin_doll(true)
					state.field_turns = 2
					modifiers.field_turns = 2
					_emit("POTENTIAL_EFFECT", {"roll": "纯企鹅(强化)", "atk_buff": 35}, "【缤果奇缘】摇出强化纯企鹅：110％×4 + 攻击+35％(2回合) + 部署企鹅玩偶")
				else:
					state.last_bingo_result = "pure_penguin"
					for i in range(3):
						var dmg := _damage_player(90, pen)
						total += _deal_enemy_damage(dmg, "player")
					state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 25)
					state.player_atk_buff_turns = 2
					_emit("POTENTIAL_EFFECT", {"roll": "纯企鹅", "atk_buff": 25}, "【缤果奇缘】摇出纯企鹅：90％×3 + 攻击+25％(2回合)")
			2:
				if modifiers.has(7):
					state.last_bingo_result = "pure_heart"
					_heal_player(state.player_max_hp * 18 / 100, {"chip": chip, "responding": 1 if _responding else 0})
					_grant_player_shield(state.player_max_hp * 8 / 100, {"chip": chip, "rule_index": state.current_rule_index})
					var dmg := _damage_player(180, pen)
					total += _deal_enemy_damage(dmg, "player")
					modifiers.next_response_cost_delta = -999
					_emit("POTENTIAL_EFFECT", {"roll": "纯爱心(强化)", "heal": 18, "shield": 8}, "【缤果奇缘】摇出强化纯爱心：回复18％+8％护盾+180％攻击，本回合[响应]耗能归零")
				else:
					state.last_bingo_result = "pure_heart"
					_heal_player(state.player_max_hp * 14 / 100, {"chip": chip, "responding": 1 if _responding else 0})
					_grant_player_shield(state.player_max_hp * 7 / 100, {"chip": chip, "rule_index": state.current_rule_index})
					var dmg := _damage_player(130, pen)
					total += _deal_enemy_damage(dmg, "player")
					_emit("POTENTIAL_EFFECT", {"roll": "纯爱心", "heal": 14, "shield": 7}, "【缤果奇缘】摇出纯爱心：回复14％+7％护盾+130％攻击")
			3:
				state.last_bingo_result = "mixed"
				for i in range(3):
					var dmg := _damage_player(75, pen)
					total += _deal_enemy_damage(dmg, "player")
				_heal_player(state.player_max_hp * 6 / 100, {"chip": chip, "responding": 1 if _responding else 0})
				state.player_atk_buff_pct = maxi(state.player_atk_buff_pct, 15)
				state.player_atk_buff_turns = 2
				_emit("POTENTIAL_EFFECT", {"roll": "企鹅爱心", "heal": 6, "atk_buff": 15}, "【缤果奇缘】摇出企鹅爱心：75％×3 + 回复6％ + 攻击+15％(2回合)")
		if state.enemy_vuln_turns <= 0 or state.enemy_vuln_pct < 15:
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
			state.enemy_vuln_turns = 2
	if modifiers.has(8):
		state.next_attack_critdmg_bonus = 40
		_emit("POTENTIAL_EFFECT", {"critdmg": 40}, "【幸运加倍】下次攻击暴伤 +40％")
	return total

func _partner_skill_post(sid: int, spec: Dictionary, is_attack: bool, field_was_active: bool, chitose_enhanced: bool, chitose_ult_consumed: int, xiaohe_empty_reload: bool) -> void:
	match state.partner_id:
		"caramel":
			_caramel_skill_post(sid, spec)
		"chitose":
			_chitose_skill_post(sid, spec, is_attack, field_was_active, chitose_enhanced, chitose_ult_consumed)
		"natsuka":
			_natsuka_skill_post(sid, spec)
		"xiaohe":
			_xiaohe_skill_post(sid, spec, xiaohe_empty_reload)

func _caramel_skill_post(sid: int, spec: Dictionary) -> void:
	if sid == 0:
		_gain_beat(1)
		if modifiers.has(1):
			_gain_beat(1)
		if modifiers.has(2) and state.field_turns > 0:
			state.field_turns = mini(4, state.field_turns + 1)
			modifiers.field_turns = state.field_turns
			var sh: int = state.player_max_hp * 5 / 100
			state.player_shield += sh
			_emit("POTENTIAL_EFFECT", {"shield": sh, "field_turns": state.field_turns}, "【回声拨弦】恶魔音响延长至 %d 回合，获得 %d 护盾" % [state.field_turns, sh])
		if state.field_turns > 0 and state.enemy_hp > 0:
			var m: int = 110 if modifiers.has(0) else 65
			var dmg := _damage_player(m, 0)
			var dealt := _deal_enemy_damage(dmg, "player")
			if modifiers.has(0):
				_apply_extra_toughness(8)
			_gain_beat(1)
			_emit("POTENTIAL_EFFECT", {"damage": dealt}, "【恶魔音响】音波追击造成 %d 伤害（+1 律动节拍）" % dealt)
	elif sid == 1:
		state.field_turns = 4 if modifiers.has(3) else 3
		modifiers.field_turns = state.field_turns
		_gain_beat(1)
		if modifiers.has(5):
			_gain_beat(1)
			state.force_crit_next = true
			state.next_attack_critdmg_bonus = 35
		if modifiers.has(4):
			var sh: int = state.player_max_hp * 13 / 100
			state.player_shield += sh
			_emit("POTENTIAL_EFFECT", {"shield": sh}, "【噪音护罩】获得 %d 护盾（13％最大HP）" % sh)
		_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【恶魔音响】架设 %d 回合" % state.field_turns)
	elif sid == 2:
		var vuln: int = 30 if modifiers.has(6) else 15
		state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, vuln)
		state.enemy_vuln_turns = 2
		if modifiers.has(6):
			var had: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
			state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
			if had:
				_emit("POTENTIAL_EFFECT", {"dispel": true}, "【暗影印记】驱散敌方全部增益")
		if modifiers.has(7):
			_apply_extra_toughness(22)
			if state.field_turns > 0:
				_gain_player_energy(25)
		if modifiers.has(8):
			state.next_ult_bonus_pct = 40
			_emit("POTENTIAL_EFFECT", {"ult_bonus": 40}, "【聚光舞台】下次绝招终伤 +40％")
		_emit("BUFF_EFFECT", {"vuln": vuln}, "【暗影震颤】施加 %d％ 易伤（2回合）" % vuln)
	elif sid == 3:
		if state.next_ult_bonus_pct > 0:
			_emit("POTENTIAL_EFFECT", {"ult_bonus": state.next_ult_bonus_pct}, "【聚光舞台】绝招终伤 +%d％ 已消耗" % state.next_ult_bonus_pct)
			state.next_ult_bonus_pct = 0
		_heal_player(state.player_max_hp * 6 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})
		var beats_before: int = state.flash_stacks
		if modifiers.has(10):
			var keep: int = (beats_before + 1) / 2
			state.flash_stacks = keep
			modifiers.flash_stacks = keep
			state.player_energy = mini(state.player_en_max, 55)
			state.player_cd[1] = 0
			_emit("POTENTIAL_EFFECT", {"beats": keep, "energy": 55}, "【安可返场】保留 %d 层律动节拍与 55 能量，重置主技能冷却" % keep)
		else:
			state.flash_stacks = 0
			modifiers.flash_stacks = 0
		if modifiers.has(11):
			state.field_turns = 3
			modifiers.field_turns = 3
			var sh: int = state.player_max_hp * 12 / 100
			state.player_shield += sh
			_emit("POTENTIAL_EFFECT", {"field_turns": 3, "shield": sh}, "【地下回响】自动架设 3 回合恶魔音响，获得 %d 护盾" % sh)

func _chitose_skill_post(sid: int, spec: Dictionary, is_attack: bool, field_was_active: bool, chitose_enhanced: bool, chitose_ult_consumed: int) -> void:
	if is_attack and not _responding:
		if sid == 0:
			_gain_water_blade(1)
			if modifiers.has(0):
				_gain_water_blade(1)
		elif sid == 1:
			if not chitose_enhanced:
				_gain_water_blade(1)
		elif sid == 2 or sid >= 13:
			_gain_water_blade(1)
	if is_attack and field_was_active and state.enemy_hp > 0:
		var m: int = 115 if modifiers.has(6) else 75
		var dmg := _damage_player(m, 0)
		var dealt := _deal_enemy_damage(dmg, "player")
		_emit("POTENTIAL_EFFECT", {"damage": dealt}, "【镜影分身】镜影追击造成 %d 伤害" % dealt)
	if sid == 0:
		if modifiers.has(1) and state.field_turns > 0:
			var heal_amt: int = state.player_max_hp * 4 / 100
			_heal_player(heal_amt, {"chip": state.current_chip, "responding": 1 if _responding else 0})
			_emit("POTENTIAL_EFFECT", {"heal": heal_amt}, "【听雨明镜】镜影分身期间回复 4％ 最大HP")
		if modifiers.has(2) and int(state.player_cd.get(1, 0)) > 0:
			state.player_cd[1] = maxi(0, int(state.player_cd.get(1, 0)) - 1)
	elif sid == 1:
		if modifiers.has(4):
			state.enemy_soak_turns = 2
			_emit("POTENTIAL_EFFECT", {"soak": 2}, "【水蛇断浪】施加 2 回合【水浸】")
		if chitose_enhanced:
			_apply_extra_toughness(20)
			if modifiers.has(3):
				_gain_player_energy(25)
				_emit("POTENTIAL_EFFECT", {"energy": 25}, "【瀑斩叠刃】强化泷闪命中回复 25 能量")
		if modifiers.has(5):
			state.dodge_ready = true
			state.dodge_source = "chitose_pot5"
			state.dodge_energy_reward = 25
			_emit("BUFF_EFFECT", {"dodge": true}, "【游鱼身法】获得 1 次完全闪避（成功 +25 能量并 +2 水刃势）")
	elif sid == 2:
		state.field_turns = 3 if modifiers.has(6) else 2
		modifiers.field_turns = state.field_turns
		if modifiers.has(7):
			_gain_water_blade(2)
			var sh: int = state.player_max_hp * 10 / 100
			state.player_shield += sh
			_emit("POTENTIAL_EFFECT", {"shield": sh, "stacks": 2}, "【镜花水月】获得 2 层水刃势与 %d 护盾" % sh)
		_emit("BUFF_EFFECT", {"field_turns": state.field_turns}, "【镜影分身】展开 %d 回合" % state.field_turns)
	elif sid == 3:
		state.player_atk_buff_pct = 45 if modifiers.has(9) else 25
		state.player_atk_buff_turns = 3
		if modifiers.has(10):
			_apply_extra_toughness(35)
		if modifiers.has(11):
			state.player_cd[1] = 0
			_gain_water_blade(3)
		if chitose_ult_consumed > 0:
			_emit("POTENTIAL_EFFECT", {"stacks": chitose_ult_consumed}, "【人刀合一】消耗 %d 层水刃势，绝招终伤 +%d％" % [chitose_ult_consumed, chitose_ult_consumed * 18])
		_emit("BUFF_EFFECT", {"atk_buff": state.player_atk_buff_pct}, "【织浪成衣】攻击 +%d％（3回合）" % state.player_atk_buff_pct)

func _natsuka_skill_post(sid: int, spec: Dictionary) -> void:
	if sid == 0:
		_gain_wind_chant(2 if modifiers.has(0) else 1)
		if modifiers.has(1):
			var sh: int = state.player_max_hp * 6 / 100
			_grant_player_shield(sh, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			if state.field_turns > 0:
				var heal_amt: int = state.player_max_hp * 4 / 100
				_heal_player(heal_amt, {"chip": state.current_chip, "responding": 1 if _responding else 0})
				_emit("POTENTIAL_EFFECT", {"shield": sh, "heal": heal_amt}, "【林间庇护】获得 6％ 护盾，花海期间回复 4％ 最大HP")
			else:
				_emit("POTENTIAL_EFFECT", {"shield": sh}, "【林间庇护】获得 6％ 最大HP护盾")
		if modifiers.has(2):
			state.enemy_next_attack_reduce = maxi(state.enemy_next_attack_reduce, 20)
			var best := -1; var bi := -1
			for k in [1,2,3]:
				if int(state.player_cd.get(k, 0)) > best:
					best = int(state.player_cd.get(k, 0)); bi = k
			if bi > 0 and best > 0:
				state.player_cd[bi] = best - 1
			_emit("POTENTIAL_EFFECT", {"enemy_reduce": 20}, "【风向观测】敌方下次攻击 -20％，最长技能冷却 -1")
	elif sid == 1:
		_gain_wind_chant(1)
		if modifiers.has(4):
			var had: bool = state.enemy_atk_buff_turns > 0 or state.enemy_reduce_turns > 0 or state.enemy_reflect_turns > 0
			state.enemy_atk_buff_turns = 0; state.enemy_reduce_turns = 0; state.enemy_reflect_turns = 0
			if had:
				_emit("POTENTIAL_EFFECT", {"dispel": true}, "【破风之策】驱散敌方全部增益")
			_apply_extra_toughness(20)
		if modifiers.has(5) and (state.field_turns > 0 or state.tornado_turns > 0) and state.enemy_hp > 0:
			var dmg := _damage_player(120, 0)
			var dealt := _deal_enemy_damage(dmg, "player")
			_gain_player_energy(25)
			_emit("POTENTIAL_EFFECT", {"damage": dealt, "energy": 25}, "【飞花传令】风暴连击造成 %d 伤害并回复 25 能量" % dealt)
	elif sid == 2:
		state.field_turns = 3
		modifiers.field_turns = 3
		if modifiers.has(7):
			_gain_wind_chant(2)
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 15)
			state.enemy_vuln_turns = 2
			_emit("POTENTIAL_EFFECT", {"vuln": 15}, "【六瓣齐鸣】施加 2 回合 15％ 易伤")
		else:
			_gain_wind_chant(1)
		if modifiers.has(8):
			_heal_player(state.player_max_hp * 12 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})
			_grant_player_shield(state.player_max_hp * 7 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			modifiers.next_response_cost_delta -= 20
			_emit("POTENTIAL_EFFECT", {"heal": 12, "shield": 7, "response_cost_delta": -20}, "【清风拂面】回复 12％ 最大HP + 7％ 护盾，下次[响应]耗能 -20")
		_emit("BUFF_EFFECT", {"field_turns": 3}, "【花海领域】展开 3 回合")
	elif sid == 3:
		state.tornado_turns = 4 if modifiers.has(9) else 3
		if modifiers.has(10):
			state.wind_fury_turns = 2
			state.field_turns = 3
			modifiers.field_turns = 3
			_emit("POTENTIAL_EFFECT", {"wind_fury_turns": 2, "field_turns": 3}, "【飓风眼】激活风怒并展开 3 回合花海领域")
		if modifiers.has(11):
			state.player_energy = mini(state.player_en_max, 50)
			_emit("POTENTIAL_EFFECT", {"energy": 50}, "【风车循环】释后保留 50 能量")
		_emit("BUFF_EFFECT", {"tornado_turns": state.tornado_turns}, "【青岚龙卷】展开 %d 回合" % state.tornado_turns)

func _xiaohe_skill_post(sid: int, spec: Dictionary, xiaohe_empty_reload: bool) -> void:
	if sid == 0:
		if xiaohe_empty_reload:
			state.flash_stacks = 6
			modifiers.flash_stacks = 6
			var en: int = 30 if modifiers.has(0) else 20
			_gain_player_energy(en)
			if modifiers.has(2):
				_grant_player_shield(state.player_max_hp * 7 / 100, {"chip": state.current_chip, "rule_index": state.current_rule_index})
				_heal_player(state.player_max_hp * 5 / 100, {"chip": state.current_chip, "responding": 1 if _responding else 0})
			_emit("POTENTIAL_EFFECT", {"flash_stacks": 6, "energy": en}, "【空匣巧装】装填 6 发弩箭，回复 %d 能量" % en)
	elif sid == 1:
		if state.field_turns > 0 and state.enemy_hp > 0:
			_detonate_penguin_doll(true)
		state.field_turns = 2
		modifiers.field_turns = 2
		if modifiers.has(5):
			var sh: int = state.player_max_hp * 12 / 100
			_grant_player_shield(sh, {"chip": state.current_chip, "rule_index": state.current_rule_index})
			_emit("POTENTIAL_EFFECT", {"shield": sh}, "【软绵绵守护】获得 12％ 最大HP护盾")
		_emit("BUFF_EFFECT", {"field_turns": 2}, "【延时企鹅玩偶】部署 2 回合倒计时")
	elif sid == 3:
		if state.field_turns > 0 and state.enemy_hp > 0:
			_detonate_penguin_doll(true)
		state.player_atk_buff_pct = 45 if modifiers.has(9) else 30
		state.player_atk_buff_turns = 3
		if modifiers.has(9):
			state.enemy_vuln_pct = maxi(state.enemy_vuln_pct, 35)
			state.enemy_vuln_turns = 3
			_emit("POTENTIAL_EFFECT", {"vuln": 35}, "【零食召唤阵】施加 3 回合 35％ 易伤")
		if modifiers.has(10):
			state.flash_stacks = 6
			modifiers.flash_stacks = 6
			state.empowered_basic_hits = 6
			state.player_energy = mini(state.player_en_max, 45)
			state.player_cd[1] = 0
			_emit("POTENTIAL_EFFECT", {"flash_stacks": 6, "energy": 45}, "【娃衣收藏家】装填 6 发强化弩箭，保留 45 能量")
		if modifiers.has(11) and state.enemy_hp > 0:
			_execute_xiaohe_bingo(0, state.current_chip)
		_emit("BUFF_EFFECT", {"atk_buff": state.player_atk_buff_pct}, "【零食召唤阵】攻击 +%d％（3回合）" % state.player_atk_buff_pct)

func _partner_turn_end() -> bool:
	match state.partner_id:
		"caramel":
			return _caramel_turn_end()
		"chitose":
			if state.field_turns > 0:
				state.field_turns -= 1
				modifiers.field_turns = state.field_turns
			return false
		"natsuka":
			return _natsuka_turn_end()
		"xiaohe":
			return _xiaohe_turn_end()
	return false

func _caramel_turn_end() -> bool:
	if state.field_turns <= 0:
		return false
	state.field_turns -= 1
	modifiers.field_turns = state.field_turns
	if modifiers.has(3) and state.enemy_hp > 0:
		var raw: int = modifiers.player_atk(state.player_atk, state) * 120 / 100
		if state.staggered:
			raw = raw * 150 / 100
		var dealt := _deal_enemy_damage(raw, "field")
		_emit("FIELD_DAMAGE", {"damage": dealt, "turns_left": state.field_turns}, "【恶魔音响】回合末暗影音波造成 %d 伤害（剩余 %d 回合）" % [dealt, state.field_turns])
		if state.enemy_hp <= 0:
			_finish("VICTORY")
			return true
	return false

func _natsuka_turn_end() -> bool:
	var reduced_cd := false
	if state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1
		modifiers.field_turns = state.field_turns
		var mult: int = 175 if modifiers.has(6) else 110
		var raw: int = modifiers.player_atk(state.player_atk, state) * mult / 100
		if state.staggered:
			raw = raw * 150 / 100
		var dealt := _deal_enemy_damage(raw, "field")
		_emit("FIELD_DAMAGE", {"damage": dealt, "turns_left": state.field_turns}, "【花海领域】回合末绽放伤害 %d（剩余 %d 回合）" % [dealt, state.field_turns])
		reduced_cd = true
		if modifiers.has(6):
			_gain_player_energy(12)
			_emit("POTENTIAL_EFFECT", {"energy": 12}, "【繁花织网】花海绽放回复 12 能量")
		if state.enemy_hp <= 0:
			_finish("VICTORY")
			return true
	if state.tornado_turns > 0 and state.enemy_hp > 0:
		state.tornado_turns -= 1
		var mult: int = 200 if modifiers.has(9) else 140
		var raw: int = modifiers.player_atk(state.player_atk, state) * mult / 100
		if state.staggered:
			raw = raw * 150 / 100
		var dealt := _deal_enemy_damage(raw, "field")
		_emit("FIELD_DAMAGE", {"damage": dealt, "turns_left": state.tornado_turns}, "【青岚龙卷】回合末风暴伤害 %d（剩余 %d 回合）" % [dealt, state.tornado_turns])
		reduced_cd = true
		if state.enemy_hp <= 0:
			_finish("VICTORY")
			return true
	if reduced_cd and modifiers.has(11) and state.extra_field_cd_reduced_turn != state.turn:
		state.extra_field_cd_reduced_turn = state.turn
		state.player_cd[1] = maxi(0, int(state.player_cd.get(1, 0)) - 1)
		state.player_cd[3] = maxi(0, int(state.player_cd.get(3, 0)) - 1)
		_emit("POTENTIAL_EFFECT", {"cd_reduced": 1}, "【风车循环】主技与绝招冷却 -1")
	return false

func _xiaohe_turn_end() -> bool:
	if state.field_turns > 0 and state.enemy_hp > 0:
		state.field_turns -= 1
		modifiers.field_turns = state.field_turns
		if state.field_turns <= 0:
			_detonate_penguin_doll(false)
			if state.enemy_hp <= 0:
				_finish("VICTORY")
				return true
	return false
