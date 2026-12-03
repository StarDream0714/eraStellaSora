class_name BattleModifiers
extends RefCounted

## M1-B 构筑修正器。只做数值与状态，不引用 UI。
var potentials: Dictionary = {}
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

func setup(config: Dictionary) -> void:
	potentials = config.get("potentials", {})
	favor = int(config.get("bond_favor", 0))
	if config.has("bond_lv"):
		bond_lv = int(config.get("bond_lv", 0))
	else:
		bond_lv = 5 if favor >= 100 else (4 if favor >= 80 else (3 if favor >= 60 else (2 if favor >= 40 else (1 if favor >= 20 else 0))))
	employee_ult_id = int(config.get("employee_ult_id", -1))
	disabled_count = clampi(int(config.get("disabled_rules", 8 - int(config.get("enabled_rules", 8)))), 0, 8)
	memory_seen = int(config.get("memory_seen_count", 0))
	memory_sealed = bool(config.get("memory_sealed", false))
	temp_dmg_bonus = int(config.get("temp_dmg_bonus_pct", 0))
	temp_dmg_reduce = int(config.get("temp_dmg_reduce_pct", 0))
	heal_half = has(23)
	if bond_lv >= 4:
		bond_patch_separate = true
	if bond_lv >= 5:
		bond_patch_separate = true

func lv(pid: int) -> int:
	return int(potentials.get(pid, potentials.get(str(pid), 0)))

func has(pid: int) -> bool:
	return lv(pid) > 0

func memory_bonus() -> int:
	if memory_sealed or memory_seen <= 0: return 0
	return memory_seen * 5

func memory_reduce() -> int:
	return memory_bonus()

func start(state: BattleState) -> void:
	state.player_en_max = clampi(state.player_en_max - (30 if has(9) else 0) - (40 if has(11) else 0), 1, 9999)
	if bond_lv >= 2:
		state.player_energy = mini(state.player_en_max, state.player_energy + 20)
	if has(22):
		state.player_energy = mini(state.player_en_max, state.player_energy + lv(22) * 30)
		state.first_attack_pending = true
	if has(27) and config_all_seen:
		state.command_points += 1
	if employee_ult_id == 1:
		state.player_shield += state.player_max_hp * 20 / 100
	state.stats["bonus_coins"] = bonus_coins

var config_all_seen: bool = false

func player_atk(base: int, state: BattleState) -> int:
	return base + int(base * (lv(23) * 20 if state.player_hp * 100 < state.player_max_hp * 50 else 0) / 100)
func player_def(base: int, state: BattleState) -> int:
	return base + int(base * (lv(23) * 20 if state.player_hp * 100 < state.player_max_hp * 50 else 0) / 100)
func player_spd(base: int, state: BattleState) -> int:
	return base + int(base * (lv(23) * 20 if state.player_hp * 100 < state.player_max_hp * 50 else 0) / 100)

func modify_skill(sid: int, spec: Dictionary, state: BattleState) -> Dictionary:
	var out := spec.duplicate(true)
	if sid == 0 and has(0):
		out["hits"] = 3; out["hit_multipliers"] = [50,50,50]; out["multiplier"] = 150
	if sid == 0 and has(1):
		out["hits"] = 2; out["hit_multipliers"] = [35,35]; out["multiplier"] = 70
		out["energy_gain"] = int(out.get("energy_gain", 10)) + 30
	if sid == 0 and has(2):
		out["hits"] = 1; out["hit_multipliers"] = [120]; out["multiplier"] = 120; out["ignore_def_pct"] = 50
	if sid == 1 and has(4):
		out["ignore_def_pct"] = 60
	if sid == 1 and has(5):
		out["hits"] = 1; out["hit_multipliers"] = [240]; out["multiplier"] = 240
	if sid == 2 and has(7):
		out["energy_gain"] = 35
	if sid == 2 and has(8):
		out["hits"] = 4; out["hit_multipliers"] = [65,65,65,65]; out["multiplier"] = 260; out["energy_gain"] = 85
	if sid == 3 and has(10):
		out["hit_multipliers"] = [420]; out["multiplier"] = 420
	if sid == 3 and has(11):
		out["hit_multipliers"] = [480]; out["multiplier"] = 480; out["ignore_def_pct"] = 50
	if sid == 3 and has(9) and state.flash_stacks > 0:
		var fm: int = int(out.get("multiplier", 600)) + state.flash_stacks * 90
		out["multiplier"] = fm; out["hit_multipliers"] = [fm]
	return out

func shield_multiplier(ctx: Dictionary) -> int:
	var m: int = 100
	if has(12): m += disabled_count * lv(12) * 5
	if has(14) and int(ctx.get("rule_index", -1)) == 0 and slot1_used < lv(14): m += lv(14) * 10
	if int(ctx.get("responding", 0)) == 1 and state_response_amp > 0: m += 25
	if int(ctx.get("chip", 0)) == 5: m += 25
	return m

func heal_multiplier(ctx: Dictionary) -> int:
	var m: int = 100
	if int(ctx.get("responding", 0)) == 1 and state_response_amp > 0: m += 25
	if int(ctx.get("chip", 0)) == 5: m += 25
	if heal_half: m = m / 2
	return m

var state_response_amp: int = 0

func damage_player(value: int, state: BattleState, _sid: int) -> int:
	var v: int = value
	if state.skill_damage_bonus > 0:
		v = v * (100 + state.skill_damage_bonus) / 100
	if state.response_amp > 0:
		v = v * (100 + state.response_amp) / 100
	if has(12):
		v = v * (100 + disabled_count * lv(12) * 5) / 100
	if has(13):
		if state.current_rule_conditional:
			v = v * (100 + lv(13) * 5) / 100
		else:
			v = v * 85 / 100
	if has(14) and state.current_rule_index == 0 and slot1_used < lv(14):
		v = v * (100 + lv(14) * 10) / 100
	if has(26):
		v = v * 135 / 100
	if employee_ult_id == 3:
		v = v * 125 / 100
	if has(22) and state.first_attack_pending:
		v = v * (100 + lv(22) * 10) / 100
	v = v * (100 + memory_bonus() + temp_dmg_bonus) / 100
	if has(23) and state.player_hp * 100 < state.player_max_hp * 50:
		v = v * 100 / 100
	if next_attack_pen > 0:
		v = v * 100 / 100
	return maxi(1, v)

func damage_taken(value: int, state: BattleState) -> int:
	var v: int = value
	if state.enemy_next_attack_reduce > 0:
		v = v * (100 - state.enemy_next_attack_reduce) / 100
	if state.self_taken_up_turn > 0:
		v = v * 115 / 100
	v = v * (100 - memory_reduce() - temp_dmg_reduce) / 100
	return maxi(1, v)

func response_cost(base: int) -> int:
	var v: int = base
	if has(16): v -= lv(16) * 5
	v += next_response_cost_delta
	return maxi(0, v)

func after_skill(sid: int, state: BattleState, active: bool) -> void:
	if has(15) and last_skill_id >= 0 and sid != last_skill_id:
		_gain(state, lv(15) * 5)
	last_skill_id = sid
	if sid == 0 and has(2):
		state.skill_damage_bonus = 0
	if state.current_rule_index == 0 and has(14) and slot1_used < lv(14):
		slot1_used += 1
	if sid == 0 and has(0):
		# 默认技能最长 CD -1
		var best := -1; var bi := -1
		for k in [1,2,3]:
			if int(state.player_cd.get(k, 0)) > best:
				best = int(state.player_cd.get(k, 0)); bi = k
		if bi > 0 and best > 0: state.player_cd[bi] = best - 1
	if sid == 1 and has(3):
		field_turns = 2; state.field_turns = 2
	if sid == 1 and has(5):
		if state.player_shield <= 0:
			state.player_shield += state.player_max_hp * 18 / 100
		else:
			var sh: int = state.player_shield; state.player_shield = 0
			state.enemy_hp = maxi(0, state.enemy_hp - sh * 140 / 100)
	if sid == 2 and has(6):
		next_response_cost_delta = -20; next_response_amp = 25
	if sid == 2 and has(8):
		self_taken_up_pct = 15
	if sid == 3 and has(10):
		state.player_energy = mini(state.player_en_max, 60)
		state.player_cd[1] = 0; state.player_cd[2] = 0
	if sid == 3:
		flash_stacks = 0; state.flash_stacks = 0
	if has(15) and active:
		pass

func on_command(state: BattleState) -> void:
	if has(18):
		for k in state.player_cd.keys():
			state.player_cd[k] = maxi(0, int(state.player_cd[k]) - lv(18))

func on_shield_absorb(absorbed: int, state: BattleState) -> void:
	if has(21):
		_gain(state, absorbed * lv(21) * 20 / 100)

func on_energy_overflow(state: BattleState, overflow: int) -> int:
	if has(20) and overflow > 0:
		var sg: int = overflow * lv(20) * 50 / 100
		state.player_shield += sg
		return maxi(0, overflow - sg)
	return overflow

func on_enemy_hit(state: BattleState) -> void:
	if has(9) and state.player_crit > 0:
		flash_stacks = mini(5, flash_stacks + 1); state.flash_stacks = flash_stacks

func turn_start(state: BattleState) -> void:
	if has(22) and state.turn == 1:
		first_attack_bonus = true

func turn_end(state: BattleState) -> void:
	if field_turns > 0:
		state.field_turns = field_turns - 1
		state.enemy_hp = maxi(0, state.enemy_hp - int(state.player_atk * 150 / 100))
		field_turns -= 1
	if has(25) and false:
		pass
	if next_response_amp > 0:
		next_response_amp = 0

func try_bond_patch(deficit: int) -> bool:
	if bond_lv < 1 or deficit <= 0: return false
	if not bond_patch_separate and bond_guard_used: return false
	if bond_patch_used and not bond_patch_separate: return false
	if bond_patch_used and bond_patch_separate: return false
	if deficit > mini(40, favor / 2): return false
	bond_patch_used = true
	return true

func try_bond_guard() -> bool:
	if bond_lv < 3: return false
	if bond_guard_used and not bond_patch_separate: return false
	if bond_guard_used and bond_patch_separate: return false
	if not bond_patch_separate and bond_patch_used: return false
	bond_guard_used = true
	return true

func after_response(state: BattleState) -> void:
	if state.first_response_done: return
	state.first_response_done = true
	if has(25): state.bonus_coins += 35

func _gain(state: BattleState, n: int) -> void:
	state.player_energy = mini(state.player_en_max, state.player_energy + n)
