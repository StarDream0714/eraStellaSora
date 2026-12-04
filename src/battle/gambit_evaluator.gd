class_name GambitEvaluator
extends RefCounted

const RESPONSE_COST := {20: 15, 21: 20, 22: 25, 23: 40, 24: 15, 25: 15, 26: 15, 27: 20}

static func evaluate(cond: int, arg: int, s: BattleState) -> bool:
	if cond <= 0:
		return cond == 0
	match cond:
		1: return s.player_hp * 100 < s.player_max_hp * clampi(arg, 1, 99)
		2: return s.player_hp * 100 > s.player_max_hp * clampi(arg, 1, 99)
		3: return s.enemy_hp * 100 < s.enemy_max_hp * clampi(arg, 1, 99)
		4: return s.player_energy >= s.player_en_max
		5: return s.player_energy * 100 < s.player_en_max * clampi(arg, 1, 99)
		6: return s.player_shield <= 0
		7: return s.player_shield > 0
		8: return int(s.player_cd.get(arg, 0)) > 0
		9: return s.turn == 1
		10: return s.turn % maxi(arg, 2) == 0
		11: return s.enemy_hp * 100 > s.enemy_max_hp * clampi(arg, 1, 99)
		12: return s.field_turns <= 0
		13: return s.flash_stacks >= arg
		14: return s.enemy_atk_buff_turns > 0 or s.enemy_reduce_turns > 0 or s.enemy_reflect_turns > 0
		15: return s.player_energy * 100 >= s.player_en_max * clampi(arg, 1, 99)
		16: return s.staggered
		30: return s.player_hp >= s.player_max_hp
		31: return s.player_energy < s.player_en_max
		32: return s.player_energy * 100 < s.player_en_max * clampi(arg, 1, 99)
		33: return s.player_shield * 100 >= s.player_max_hp * clampi(arg, 1, 100)
		34: return s.player_shield * 100 < s.player_max_hp * clampi(arg, 1, 100)
		35: return s.turn % 2 == 1
		36: return s.turn % 2 == 0
		37: return s.enemy_atk_buff_turns <= 0 and s.enemy_reduce_turns <= 0 and s.enemy_reflect_turns <= 0
		38: return s.enemy_reduce_turns > 0 or s.enemy_reflect_turns > 0
		39: return s.enemy_atk_buff_turns > 0
		40: return int(s.player_cd.get(1, 0)) > 0
		41: return int(s.player_cd.get(2, 0)) > 0
		42: return int(s.player_cd.get(3, 0)) > 0
		43: return s.field_turns > 0
		44: return s.toughness <= arg
		45: return s.toughness > arg
		46: return not s.staggered
		47: return s.player_hp * 100 >= s.player_max_hp * clampi(arg, 1, 99)
		48: return s.enemy_hp * 100 >= s.enemy_max_hp * clampi(arg, 1, 99)
		49: return s.enemy_hp >= s.enemy_max_hp
		50: return s.player_hp < s.player_max_hp
		51: return s.turn == arg
		52: return s.turn >= arg
		53: return s.enemy_reduce_turns > 0
		54: return s.enemy_reflect_turns > 0
		55: return s.attack_cmd_ready
		56: return not s.attack_cmd_ready
		57: return s.dodge_ready
		58: return int(s.player_cd.get(1, 0)) == 0
		59: return int(s.player_cd.get(2, 0)) == 0
		60: return int(s.player_cd.get(3, 0)) == 0
		61, 62, 63, 64, 65, 66, 67, 68:
			var eidx: int = (cond - 61) / 2
			var ready: int = (cond - 61) % 2
			if eidx >= s.extra_skill_ids.size():
				return false
			var sid: int = s.extra_skill_ids[eidx]
			if sid <= 0:
				return false
			return int(s.player_cd.get(sid, 0)) == 0 if ready == 1 else int(s.player_cd.get(sid, 0)) > 0
		69: return s.player_energy >= mini(arg, s.player_en_max)
		70: return s.player_energy < mini(arg, s.player_en_max)
		71: return ElementSystem.matches_weakness(s.player_element, s.enemy_weaknesses)
		72: return s.enemy_vuln_turns > 0 or s.enemy_soak_turns > 0 or s.enemy_burn_turns > 0
	return false

static func rule_matches(r: GambitRule, s: BattleState) -> bool:
	if not r.enabled:
		return false
	if not evaluate(r.cond1, r.arg1, s):
		return false
	if r.cond2 > 0 and not evaluate(r.cond2, r.arg2, s):
		return false
	return true

static func is_response(cid: int) -> bool:
	return cid >= 20 and cid <= 27

static func check_conflict(c1: int, a1: int, c2: int, a2: int) -> String:
	if c1 <= 0 or c2 <= 0:
		return ""
	# 响应 vs 主动第二条件
	if c1 == 27 and (c2 == 30 or (c2 == 47 and a2 >= 50)):
		return "受击后HP<50％与当前HP较高互斥"
	if c1 == 22 and (c2 == 30 or (c2 == 47 and a2 >= 75)):
		return "单次重伤后与当前HP较高互斥"
	if c1 == 20 and (c2 == 7 or c2 == 33):
		return "护盾被击破后与持有护盾互斥"
	if c1 == 24 and (c2 == 46 or c2 == 45):
		return "敌方失衡时与未失衡/高韧性互斥"
	if c1 == 23 and c2 == 16:
		return "敌方特殊行动前与已失衡互斥"
	if c1 == 26 and c2 == 4:
		return "刚被抽能与能量已满互斥"
	if c1 == 25 and c2 == 57:
		return "闪避成功与仍持有闪避互斥"
	# 主动互斥（双向）
	if c1 == 1 and c2 == 47 and a2 >= a1: return "自身HP区间互斥"
	if c1 == 47 and c2 == 1 and a2 <= a1: return "自身HP区间互斥"
	if (c1 == 30 and c2 == 50) or (c1 == 50 and c2 == 30): return "自身HP满/未满互斥"
	if c1 == 3 and c2 == 48 and a2 >= a1: return "敌方HP区间互斥"
	if c1 == 48 and c2 == 3 and a2 <= a1: return "敌方HP区间互斥"
	if (c1 == 49 and c2 == 3) or (c1 == 3 and c2 == 49): return "敌方HP满/未满互斥"
	if (c1 == 16 and c2 == 46) or (c1 == 46 and c2 == 16): return "敌方失衡状态互斥"
	if c1 == 16 and c2 == 45: return "失衡与高韧性互斥"
	if c1 == 44 and c2 == 45 and a2 >= a1: return "敌方韧性区间互斥"
	if c1 == 45 and c2 == 44 and a2 <= a1: return "敌方韧性区间互斥"
	if c1 == 4 and c2 in [31, 32, 70]: return "能量满与能量不足互斥"
	if c1 == 15 and c2 in [32, 70] and a2 <= a1: return "能量百分比区间互斥"
	if c1 == 32 and c2 == 15 and a2 <= a1: return "能量百分比区间互斥"
	if c1 == 69 and c2 == 70 and a2 <= a1: return "能量具体值区间互斥"
	if c1 == 70 and c2 == 69 and a2 <= a1: return "能量具体值区间互斥"
	if c1 == 6 and c2 in [7, 33]: return "无盾与有盾互斥"
	if c1 == 7 and c2 == 6: return "无盾与有盾互斥"
	if c1 == 33 and c2 == 34 and a2 <= a1: return "护盾区间互斥"
	if c1 == 34 and c2 == 33 and a2 <= a1: return "护盾区间互斥"
	if c1 == 35 and (c2 == 36 or (c2 == 10 and a2 % 2 == 0)): return "奇数/偶数回合互斥"
	if c1 == 36 and c2 == 35: return "偶数回合与奇数回合互斥"
	if c1 == 9 and (c2 == 36 or (c2 == 51 and a2 != 1) or (c2 == 52 and a2 >= 2) or c2 == 10): return "第1回合与后续回合互斥"
	if c1 == 51 and c2 == 51 and a1 != a2: return "不同具体回合互斥"
	if c1 == 51 and c2 == 52 and a2 > a1: return "具体回合与更晚区间互斥"
	if c1 == 51 and c2 == 10 and a1 % a2 != 0: return "具体回合与每N回合不同步"
	if c1 == 37 and c2 in [14, 39, 53, 54]: return "敌方无增益与持有增益互斥"
	if c1 == 55 and c2 == 56: return "攻击指令状态互斥"
	if c1 == 56 and c2 == 55: return "攻击指令状态互斥"
	if (c1 == 12 and c2 == 43) or (c1 == 43 and c2 == 12): return "领域/召唤状态互斥"
	if c1 == 40 and c2 == 58: return "主技能CD互斥"
	if c1 == 41 and c2 == 59: return "辅技能CD互斥"
	if c1 == 42 and c2 == 60: return "绝招CD互斥"
	if c1 >= 61 and c1 <= 68 and c2 >= 61 and c2 <= 68:
		if (c1 - 61) / 2 == (c2 - 61) / 2 and (c1 - 61) % 2 != (c2 - 61) % 2:
			return "额外技能CD互斥"
	return ""
