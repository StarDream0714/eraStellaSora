class_name BattleModifiers
extends RefCounted

const _POT_CAP := 32

var partner_id: String = "laru"
var potentials: Dictionary = {}
var _lv: PackedInt32Array = PackedInt32Array()
var favor: int = 0
var bond_lv: int = 0
var employee_ult_id: int = -1
var memory_seen: int = 0
var memory_sealed: bool = false
var temp_dmg_bonus: int = 0
var temp_dmg_reduce: int = 0
var bonus_coins: int = 0
var bond_patch_used: bool = false
var bond_guard_used: bool = false
var bond_patch_separate: bool = false
var first_attack_bonus: bool = false
var next_attack_crit: bool = false
var next_attack_critdmg: int = 0
var next_attack_pen: int = 0
var next_response_cost_delta: int = 0
var next_response_amp: int = 0
var state_response_amp: int = 0
var flash_stacks: int = 0
var field_turns: int = 0
var self_taken_up_pct: int = 0
var emp24_used: bool = false
var emp25_used: bool = false
var slot1_used: int = 0
var disabled_count: int = 0
var last_skill_id: int = -1
var first_attack_bonus_used: bool = false
var heal_half: bool = false
var low_hp_triggered: bool = false
var seize_ready: bool = false
var config_all_seen: bool = false

func _init() -> void:
	_lv.resize(_POT_CAP)

func setup(config: Dictionary) -> void:
	bonus_coins = 0; bond_patch_used = false; bond_guard_used = false; bond_patch_separate = false
	first_attack_bonus = false; first_attack_bonus_used = false; next_attack_crit = false
	next_attack_critdmg = 0; next_attack_pen = 0; next_response_cost_delta = 0
	next_response_amp = 0; state_response_amp = 0; flash_stacks = 0; field_turns = 0
	self_taken_up_pct = 0; emp24_used = false; emp25_used = false; slot1_used = 0
	last_skill_id = -1; low_hp_triggered = false; seize_ready = false; config_all_seen = false

	partner_id = str(config.get("partner_id", "laru"))
	potentials = config.get("potentials", {})
	_lv.fill(0)
	for k in potentials:
		var idx := int(k)
		if idx >= 0 and idx < _POT_CAP:
			_lv[idx] = int(potentials[k])
	favor = int(config.get("bond_favor", 0))
	bond_lv = int(config["bond_lv"]) if config.has("bond_lv") else mini(5, maxi(0, favor / 20))
	employee_ult_id = int(config.get("employee_ult_id", -1))
	disabled_count = clampi(int(config.get("disabled_rules", 8 - int(config.get("enabled_rules", 8)))), 0, 8)
	memory_seen = int(config.get("memory_seen_count", 0))
	memory_sealed = bool(config.get("memory_sealed", false))
	temp_dmg_bonus = int(config.get("temp_dmg_bonus_pct", 0))
	temp_dmg_reduce = int(config.get("temp_dmg_reduce_pct", 0))
	heal_half = _lv[23] > 0
	bond_patch_separate = bond_lv >= 4

func lv(pid: int) -> int:
	if pid >= 0 and pid < _POT_CAP: return _lv[pid]
	return int(potentials.get(pid, potentials.get(str(pid), 0)))

func has(pid: int) -> bool:
	return _lv[pid] > 0 if pid >= 0 and pid < _POT_CAP else lv(pid) > 0

func memory_bonus() -> int: return 0 if memory_sealed or memory_seen <= 0 else memory_seen * 5
func memory_reduce() -> int: return memory_bonus()

func start(state: BattleState) -> void:
	var en_reduce := 0
	match partner_id:
		"laru": en_reduce = (30 if _lv[9] > 0 else 0) + (40 if _lv[11] > 0 else 0)
		"caramel", "xiaohe": en_reduce = (25 if _lv[9] > 0 else 0) + (30 if _lv[11] > 0 else 0)
		"chitose": en_reduce = (30 if _lv[9] > 0 else 0) + (35 if _lv[11] > 0 else 0)
		"natsuka": en_reduce = (25 if _lv[10] > 0 else 0) + (20 if _lv[11] > 0 else 0)
	state.player_en_max = clampi(state.player_en_max - en_reduce, 1, 9999)
	if bond_lv >= 2: _gain(state, 20)
	if _lv[22] > 0:
		_gain(state, _lv[22] * 30)
		state.first_attack_pending = true
	if _lv[27] > 0 and config_all_seen: state.command_points += 1
	if employee_ult_id == 1: state.player_shield += state.player_max_hp * 12 / 100
	if partner_id == "xiaohe": state.flash_stacks = 6; flash_stacks = 6
	state.stats["bonus_coins"] = bonus_coins

func _low_hp_bonus(base: int, state: BattleState) -> int:
	return base * (_lv[23] * 20) / 100 if _lv[23] > 0 and state.player_hp * 100 < state.player_max_hp * 50 else 0

func player_atk(base: int, state: BattleState) -> int:
	var atk := base + _low_hp_bonus(base, state)
	if partner_id == "caramel" and state.flash_stacks > 0: atk += base * state.flash_stacks * 4 / 100
	if state.player_atk_buff_turns > 0: atk += base * state.player_atk_buff_pct / 100
	return atk

func player_def(base: int, state: BattleState) -> int:
	var d := base + _low_hp_bonus(base, state)
	if state.player_def_buff_turns > 0: d += base * state.player_def_buff_pct / 100
	return d

func player_spd(base: int, state: BattleState) -> int:
	var spd := base + _low_hp_bonus(base, state)
	if partner_id == "natsuka" and state.wind_fury_turns > 0: spd += 4
	if state.player_spd_buff_turns > 0: spd += state.player_spd_buff_val
	return spd

func enemy_effective_def(state: BattleState) -> int:
	var d := state.enemy_def
	if state.enemy_def_reduce_turns > 0 and state.enemy_def_reduce_pct > 0:
		d = int(round(float(d) * (100 - state.enemy_def_reduce_pct) / 100.0))
	return d

static func _set_hits(out: Dictionary, n: int, each: int) -> void:
	var arr: Array = []
	for _i in range(n): arr.append(each)
	out["hits"] = n; out["hit_multipliers"] = arr; out["multiplier"] = n * each

func modify_skill(sid: int, spec: Dictionary, state: BattleState) -> Dictionary:
	if sid < 0 or sid > 3: return spec
	var out := spec.duplicate()
	match partner_id:
		"laru":
			match sid:
				0:
					if _lv[0] > 0: _set_hits(out, 3, 50)
					if _lv[1] > 0: _set_hits(out, 2, 35); out["energy_gain"] = int(out.get("energy_gain", 10)) + 30
					if _lv[2] > 0: _set_hits(out, 1, 120); out["ignore_def_pct"] = 50
				1:
					if _lv[4] > 0: out["ignore_def_pct"] = 60
					if _lv[5] > 0: _set_hits(out, 1, 240)
				2:
					if _lv[7] > 0: out["energy_gain"] = 35
					if _lv[8] > 0: _set_hits(out, 4, 65); out["energy_gain"] = 85
				3:
					if _lv[10] > 0: _set_hits(out, 1, 420)
					if _lv[11] > 0: _set_hits(out, 1, 480); out["ignore_def_pct"] = 50
					if _lv[9] > 0 and state.flash_stacks > 0: _set_hits(out, 1, int(out.get("multiplier", 600)) + state.flash_stacks * 90)
		"caramel":
			match sid:
				0:
					if _lv[0] > 0: _set_hits(out, 3, 50)
					if _lv[1] > 0: out["energy_gain"] = 25
					if _lv[2] > 0: out["ignore_def_pct"] = 45
				1:
					if _lv[3] > 0: _set_hits(out, 1, 220)
					if _lv[4] > 0: _set_hits(out, 1, 140)
					if _lv[5] > 0: out["cd"] = maxi(0, int(out.get("cd", 3)) - 1)
				2:
					if _lv[7] > 0: _set_hits(out, 4, 65)
					if _lv[8] > 0: out["energy_gain"] = 75
				3:
					var bb := state.flash_stacks * (80 if _lv[9] > 0 else 45)
					if _lv[11] > 0:
						var per := 220 + bb / 3
						out["hits"] = 3; out["hit_multipliers"] = [per + bb % 3, per, per]; out["multiplier"] = 660 + bb
					else:
						_set_hits(out, 1, 520 + bb)
					if _lv[9] > 0: out["ignore_def_pct"] = 40
		"chitose":
			match sid:
				0:
					if _lv[0] > 0: _set_hits(out, 4, 45)
					if _lv[1] > 0: _set_hits(out, 2, 60); out["energy_gain"] = 24
				1:
					if _lv[4] > 0: out["ignore_def_pct"] = 60
					if _lv[5] > 0: out["cd"] = int(out.get("cd", 2)) + 1
				2:
					if _lv[7] > 0: out["energy_gain"] = 65
				3:
					if _lv[10] > 0: _set_hits(out, 4, 180)
					if _lv[11] > 0: _set_hits(out, 1, 580); out["ignore_def_pct"] = 65
		"natsuka":
			match sid:
				0:
					if _lv[0] > 0: _set_hits(out, 3, 50)
					if _lv[1] > 0: out["energy_gain"] = 22
				1:
					if _lv[3] > 0:
						_set_hits(out, 5, 75)
						if state.wind_fury_turns > 0: out["cd"] = maxi(0, int(out.get("cd", 3)) - 1)
					if _lv[4] > 0: out["ignore_def_pct"] = 55
					if state.wind_fury_turns > 0: out["ignore_def_pct"] = maxi(int(out.get("ignore_def_pct", 0)), 45)
				2:
					if _lv[7] > 0: _set_hits(out, 6, 45)
		"xiaohe":
			match sid:
				0:
					if _lv[0] > 0: _set_hits(out, 3, 55)
					if _lv[1] > 0: out["ignore_def_pct"] = 40
					if _lv[2] > 0: out["energy_gain"] = int(out.get("energy_gain", 12)) + 12
				1:
					if _lv[4] > 0: out["cd"] = maxi(0, int(out.get("cd", 3)) - 1)
				2:
					if _lv[8] > 0: out["energy_gain"] = 70
				3:
					if _lv[11] > 0: _set_hits(out, 4, 130)
	return out

func damage_player(value: int, state: BattleState, sid: int = 0) -> int:
	var v := value
	if state.skill_damage_bonus > 0: v = v * (100 + state.skill_damage_bonus) / 100
	if state.response_amp > 0: v = v * (100 + state.response_amp) / 100
	if _lv[12] > 0: v = v * (100 + disabled_count * _lv[12] * 5) / 100
	if _lv[13] > 0: v = v * (100 + _lv[13] * 5 if state.current_rule_conditional else 85) / 100
	if _lv[14] > 0 and state.current_rule_index == 0 and slot1_used < _lv[14]: v = v * (100 + _lv[14] * 10) / 100
	if _lv[26] > 0: v = v * 135 / 100
	if employee_ult_id == 3: v = v * 125 / 100
	if _lv[22] > 0 and state.first_attack_pending: v = v * (100 + _lv[22] * 10) / 100
	var mem_tmp := memory_bonus() + temp_dmg_bonus
	if mem_tmp != 0: v = v * (100 + mem_tmp) / 100
	match partner_id:
		"caramel":
			if sid == 3 and state.next_ult_bonus_pct > 0: v = v * (100 + state.next_ult_bonus_pct) / 100
		"chitose":
			if sid == 3 and _lv[10] > 0 and state.staggered: v = v * 145 / 100
		"natsuka":
			if state.wind_fury_turns > 0:
				v = v * 130 / 100
				if sid == 0 and _lv[0] > 0: v = v * 125 / 100
			if state.tornado_turns > 0: v = v * (155 if _lv[9] > 0 else 130) / 100
		"xiaohe":
			if sid == 0 and _lv[1] > 0 and state.enemy_vuln_turns > 0: v = v * 125 / 100
	if state.enemy_vuln_turns > 0 and state.enemy_vuln_pct > 0: v = v * (100 + state.enemy_vuln_pct) / 100
	if state.enemy_soak_turns > 0: v = v * 115 / 100
	if state.element_dmg_buff_turns > 0 and state.element_dmg_buff_pct > 0: v = v * (100 + state.element_dmg_buff_pct) / 100
	return maxi(1, v)

func damage_taken(value: int, state: BattleState) -> int:
	var v := value
	if state.enemy_next_attack_reduce > 0: v = v * (100 - state.enemy_next_attack_reduce) / 100
	if state.self_taken_up_turn > 0: v = v * 115 / 100
	var red := memory_reduce() + temp_dmg_reduce
	if red != 0: v = v * (100 - red) / 100
	if state.field_turns > 0 and ((partner_id == "caramel" and _lv[4] > 0) or (partner_id == "xiaohe" and _lv[5] > 0)):
		v = v * 80 / 100
	return maxi(1, v)

func response_cost(base: int, state: BattleState = null) -> int:
	var v := base - _lv[16] * 5 + next_response_cost_delta
	if partner_id == "chitose" and _lv[8] > 0 and state != null and state.field_turns > 0: v -= 15
	return maxi(0, v)

func after_skill(sid: int, state: BattleState, _active: bool) -> void:
	if _lv[15] > 0 and last_skill_id >= 0 and sid != last_skill_id: _gain(state, _lv[15] * 5)
	last_skill_id = sid
	if state.current_rule_index == 0 and _lv[14] > 0 and slot1_used < _lv[14]: slot1_used += 1
	if partner_id != "laru": return
	match sid:
		0:
			if _lv[2] > 0: state.skill_damage_bonus = 0
			if _lv[0] > 0:
				var best := 0; var bi := -1
				for k in [1, 2, 3]:
					var cd := int(state.player_cd.get(k, 0))
					if cd > best: best = cd; bi = k
				if bi > 0: state.player_cd[bi] = best - 1
		1:
			if _lv[3] > 0: field_turns = 2; state.field_turns = 2
			if _lv[5] > 0:
				if state.player_shield <= 0: state.player_shield += state.player_max_hp * 11 / 100
				else:
					var sh := state.player_shield; state.player_shield = 0
					state.enemy_hp = maxi(0, state.enemy_hp - sh * 140 / 100)
		2:
			if _lv[6] > 0: next_response_cost_delta = -20; next_response_amp = 25
			if _lv[8] > 0: self_taken_up_pct = 15
		3:
			if _lv[10] > 0: state.player_energy = mini(state.player_en_max, 60); state.player_cd[1] = 0; state.player_cd[2] = 0
			flash_stacks = 0; state.flash_stacks = 0

func on_command(state: BattleState) -> void:
	if _lv[18] > 0:
		for k in state.player_cd: state.player_cd[k] = maxi(0, int(state.player_cd[k]) - _lv[18])

func on_shield_absorb(absorbed: int, state: BattleState) -> void:
	if _lv[21] > 0: _gain(state, absorbed * _lv[21] * 20 / 100)

func on_energy_overflow(state: BattleState, overflow: int) -> int:
	if _lv[20] > 0 and overflow > 0:
		var sg := overflow * _lv[20] * 30 / 100
		state.player_shield += sg
		return maxi(0, overflow - sg)
	return overflow

func on_enemy_hit(state: BattleState) -> void:
	if partner_id == "laru" and _lv[9] > 0 and state.player_crit > 0:
		flash_stacks = mini(5, flash_stacks + 1); state.flash_stacks = flash_stacks

func turn_start(state: BattleState) -> void:
	if _lv[22] > 0 and state.turn == 1: first_attack_bonus = true

func turn_end(state: BattleState) -> int:
	next_response_amp = 0
	if partner_id != "laru" or field_turns <= 0: return 0
	field_turns -= 1; state.field_turns = field_turns
	return maxi(1, player_atk(state.player_atk, state) * 150 / 100)

func try_bond_patch(deficit: int) -> bool:
	if bond_lv < 1 or deficit <= 0 or bond_patch_used or (not bond_patch_separate and bond_guard_used) or deficit > mini(40, favor / 2):
		return false
	bond_patch_used = true
	return true

func try_bond_guard() -> bool:
	if bond_lv < 3 or bond_guard_used or (not bond_patch_separate and bond_patch_used): return false
	bond_guard_used = true
	return true

func _gain(state: BattleState, n: int) -> void:
	state.player_energy = mini(state.player_en_max, state.player_energy + n)
