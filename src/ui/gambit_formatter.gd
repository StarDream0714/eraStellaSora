class_name GambitFormatter
extends RefCounted

static func effective_en_max(run: RunState) -> int:
	var m := run.en_max
	var pid: String = run.partner_id if run != null else "laru"
	var pot9: int = int(run.potentials.get("9", run.potentials.get(9, 0)))
	var pot10: int = int(run.potentials.get("10", run.potentials.get(10, 0)))
	var pot11: int = int(run.potentials.get("11", run.potentials.get(11, 0)))
	var reduce: int = 0
	match pid:
		"laru": reduce = (30 if pot9 > 0 else 0) + (40 if pot11 > 0 else 0)
		"caramel": reduce = (25 if pot9 > 0 else 0) + (30 if pot11 > 0 else 0)
		"chitose": reduce = (30 if pot9 > 0 else 0) + (35 if pot11 > 0 else 0)
		"natsuka": reduce = (25 if pot10 > 0 else 0) + (20 if pot11 > 0 else 0)
		"xiaohe": reduce = (25 if pot9 > 0 else 0) + (30 if pot11 > 0 else 0)
	return maxi(1, m - reduce)

static func skill_name(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	for s in data.skills_for_partner(partner_id):
		if int(s.get("id", -1)) == sid: return str(s.get("name", ""))
	return "技能%d" % sid

static func skill_kind_tag(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	for s in data.skills_for_partner(partner_id):
		if int(s.get("id", -1)) == sid:
			match str(s.get("kind", "")):
				"basic": return "（普）"
				"main": return "（主）"
				"sub": return "（辅）"
				"ultimate": return "（绝）"
				"extra": return "（额外）"
			return ""
	return ""

static func skill_label(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	return "%s%s" % [skill_name(data, sid, partner_id), skill_kind_tag(data, sid, partner_id)]

static func extra_slot_name(data: EraDataRegistry, run: RunState, slot: int) -> String:
	var sid := int(run.equipped_extra_skills[slot]) if slot < run.equipped_extra_skills.size() else 0
	return "额外技能%d（%s）" % [slot+1, skill_name(data,sid) if sid > 0 else "空位"]

static func _mechanic_text(data: EraDataRegistry, run: RunState, key: String, fallback: String) -> String:
	var pid: String = run.partner_id if run != null else "laru"
	var mech: Dictionary = data.partner_by_id(pid).get("mechanic", {}) as Dictionary
	var v: String = str(mech.get(key, ""))
	if v == "":
		v = str((data.partner_by_id("laru").get("mechanic", {}) as Dictionary).get(key, fallback))
	return v

static func condition_text(data: EraDataRegistry, run: RunState, cid: int, arg: int) -> String:
	match cid:
		0: return "无条件"
		1: return "自身HP < %d％" % arg
		2: return "自身HP > %d％" % arg
		3: return "敌方HP < %d％" % arg
		4: return "自身能量已满"
		5: return "自身能量 < %d％" % arg
		6: return "自身无护盾"
		7: return "自身持有护盾"
		8: return "技能%d冷却中" % arg
		9: return "第 1 回合"
		10: return "每 %d 回合" % arg
		11: return "敌方HP > %d％" % arg
		12: return _mechanic_text(data, run, "field_absent_text", "雷域未展开")
		13: return (_mechanic_text(data, run, "stack_cond_text", "闪点层数 ≥ %d")) % arg
		14: return "敌方持有任意增益"
		15: return "自身能量 ≥ %d％" % arg
		16: return "敌方处于失衡"
		30: return "自身HP已满（100％）"
		31: return "自身能量未满"
		32: return "自身能量 < %d％" % arg
		33: return "自身护盾 ≥ %d％" % arg
		34: return "自身护盾 < %d％" % arg
		35: return "奇数回合"
		36: return "偶数回合"
		37: return "敌方无增益"
		38: return "敌方持有减伤或反伤"
		39: return "敌方持有攻击提升"
		40: return "主技能冷却中"
		41: return "辅技能冷却中"
		42: return "绝招冷却中"
		43: return _mechanic_text(data, run, "field_active_text", "雷域展开中")
		44: return "敌方韧性 ≤ %d" % arg
		45: return "敌方韧性 > %d" % arg
		46: return "敌方未处于失衡"
		47: return "自身HP ≥ %d％" % arg
		48: return "敌方HP ≥ %d％" % arg
		49: return "敌方HP已满（100％）"
		50: return "自身HP未满（< 100％）"
		51: return "第 %d 回合" % arg
		52: return "第 %d 回合及以后" % arg
		53: return "敌方持有减伤"
		54: return "敌方持有反伤"
		55: return "自身持有攻击指令增益"
		56: return "自身无攻击指令增益"
		57: return "自身持有闪避状态"
		58: return "主技能已就绪"
		59: return "辅技能已就绪"
		60: return "绝招已就绪"
		61,62,63,64,65,66,67,68:
			var slot := (cid-61)/2; var ready := (cid-61)%2
			return extra_slot_name(data,run,slot)+("已就绪" if ready==1 else "冷却中")
		69:
			var e := effective_en_max(run)
			return "自身能量 ≥ %d" % arg if arg <= e else "自身能量 ≥ %d（按当前上限%d生效）" % [arg,e]
		70:
			var e2 := effective_en_max(run)
			return "自身能量 < %d" % arg if arg <= e2 else "自身能量 < %d（按当前上限%d生效）" % [arg,e2]
		71: return "敌方弱点匹配我方属性"
		72: return "敌方持有属性异常（易伤/水浸/灼烧）"
		20: return "自身护盾被击破后（耗能15）"
		21: return "敌方回血或施加增益后（耗能20）"
		22: return "自身单次受伤 > 25％最大HP后（耗能25）"
		23: return "敌方释放特殊行动前（耗能40）"
		24: return "敌方陷入失衡时（耗能15）"
		25: return "自身闪避成功时（耗能15）"
		26: return "敌方削减我方能量后（耗能15）"
		27: return "受击后自身HP < 50％时（耗能20）"
	return "条件%d" % cid

static func needs_arg(cid: int) -> bool:
	return cid in [1, 3, 10, 13, 15, 32, 33, 34, 44, 45, 47, 48, 51, 52, 69, 70]

static func condition_picker_text(data: EraDataRegistry, run: RunState, cid: int) -> String:
	match cid:
		1: return "自身HP < X％（输入数值…）"
		3: return "敌方HP < X％（输入数值…）"
		10: return "每 N 回合（输入数值…）"
		13: return _mechanic_text(data, run, "stack_picker_text", "闪点层数 ≥ N（输入数值…）")
		15: return "自身能量 ≥ X％（输入数值…）"
		32: return "自身能量 < X％（输入数值…）"
		33: return "自身护盾 ≥ X％（输入数值…）"
		34: return "自身护盾 < X％（输入数值…）"
		44: return "敌方韧性 ≤ N（输入数值…）"
		45: return "敌方韧性 > N（输入数值…）"
		47: return "自身HP ≥ X％（输入数值…）"
		48: return "敌方HP ≥ X％（输入数值…）"
		51: return "第 N 回合（输入数值…）"
		52: return "第 N 回合及以后（输入数值…）"
		69: return "自身能量 ≥ N 点（输入数值…）"
		70: return "自身能量 < N 点（输入数值…）"
		71: return "敌方弱点匹配我方属性"
		72: return "敌方持有属性异常（易伤/水浸/灼烧）"
	return condition_text(data, run, cid, 0)

static func rule_line(data: EraDataRegistry, run: RunState, idx: int, rule: GambitRule) -> String:
	var pid: String = run.partner_id if run != null else "laru"
	var t := "[响应]" if GambitEvaluator.is_response(rule.cond1) else "[行动]"
	if not rule.enabled: t = "〔停用〕"
	var s := "%d %s 若 %s" % [idx+1,t,condition_text(data,run,rule.cond1,rule.arg1)]
	if rule.cond2 > 0: s += " 且 " + condition_text(data,run,rule.cond2,rule.arg2)
	s += " → " + skill_label(data,rule.skill_id,pid)
	if rule.chip_id > 0:
		for ch in data.load_table("chips"):
			if int(ch.id)==rule.chip_id: s += " ｜" + str(ch.short_desc)
	return s

static func enemy_tier_label(tier: int) -> String:
	if tier >= 3:
		return "BOSS"
	if tier == 2:
		return "精英"
	return "普通"

static func enemy_cond_text(cond_type: int, cond_arg: int, enemy_id: int = 0) -> String:
	match cond_type:
		0:
			return "我方HP < %d％" % cond_arg
		1:
			return "我方持有护盾"
		2:
			var period := cond_arg if cond_arg >= 2 else (2 if enemy_id in [5, 25, 44] else 3)
			return "每 %d 回合" % maxi(period, 2)
		3:
			return "敌方HP < %d％" % cond_arg
		5:
			return "敌方HP < %d％且无减伤" % cond_arg
		6:
			return "特殊触发"
		7:
			return "我方能量已满"
		8:
			return "我方能量 ≥ %d％" % cond_arg
		9:
			return "我方持有护盾或攻击指令"
	return "条件%d" % cond_type

static func enemy_action_dict(data: EraDataRegistry, action_id: int) -> Dictionary:
	for a in data.load_table("actions"):
		if int(a.id) == action_id:
			return a
	return {}

static func enemy_action_name(data: EraDataRegistry, action_id: int) -> String:
	var a := enemy_action_dict(data, action_id)
	return str(a.get("name", "行动")) if not a.is_empty() else "行动"

static func enemy_action_summary(data: EraDataRegistry, action_id: int) -> String:
	var a := enemy_action_dict(data, action_id)
	if a.is_empty():
		return ""
	var parts: Array[String] = []
	var hits := int(a.get("hits", 0))
	if hits > 0:
		var mults: Array = a.get("hit_multipliers", [])
		if mults.size() > 1:
			var all_same := true
			for mv in mults:
				if int(mv) != int(mults[0]):
					all_same = false
					break
			if all_same:
				parts.append("%d％×%d段伤害" % [int(mults[0]), mults.size()])
			else:
				var ms: Array[String] = []
				for mv in mults:
					ms.append("%d％" % int(mv))
				parts.append("+".join(ms) + "伤害")
		else:
			var m := int(mults[0]) if mults.size() == 1 else int(a.get("multiplier", 100))
			parts.append("%d％伤害" % m)
	var ig_def := int(a.get("ignore_def_pct", 0))
	if ig_def > 0:
		parts.append("无视%d％防" % ig_def)
	if bool(a.get("ignore_shield", false)):
		parts.append("无视护盾")
	if bool(a.get("break_shield", false)):
		parts.append("击破护盾")
	var drain := int(a.get("drain_energy", 0))
	if drain > 0:
		parts.append("削能%d" % drain)
	var heal_pct := float(a.get("heal_pct", 0.0))
	if heal_pct > 0.0:
		parts.append("回复%d％HP" % int(round(heal_pct * 100.0)))
	var buff_atk := int(a.get("buff_attack_pct", 0))
	if buff_atk > 0:
		parts.append("增攻+%d％(2回合)" % buff_atk)
	var red_pct := int(a.get("reduce_pct", 0))
	if red_pct > 0:
		parts.append("减伤%d％(2回合)" % red_pct)
	var ref_pct := int(a.get("reflect_pct", 0))
	if ref_pct > 0:
		parts.append("反伤%d％(2回合)" % ref_pct)
	return " · ".join(parts)

static func enemy_rule_text(data: EraDataRegistry, enemy_id: int, rule: Dictionary) -> String:
	var cond := enemy_cond_text(int(rule.get("cond_type", 0)), int(rule.get("cond_arg", 0)), enemy_id)
	var aid := int(rule.get("action_id", -1))
	var aname := enemy_action_name(data, aid)
	var cd := int(rule.get("cd", 0))
	var cd_txt := "（CD %d）" % cd if cd > 0 else ""
	return "%s → 【%s】%s" % [cond, aname, cd_txt]
