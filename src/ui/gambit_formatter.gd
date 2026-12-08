class_name GambitFormatter
extends RefCounted

const _KIND_TAGS := {"basic": "（普）", "main": "（主）", "sub": "（辅）", "ultimate": "（绝）", "extra": "（额外）"}
const _COND_FMT := {
	0: "无条件", 1: "自身HP < %d％", 2: "自身HP > %d％", 3: "敌方HP < %d％", 4: "自身能量已满",
	5: "自身能量 < %d％", 6: "自身无护盾", 7: "自身持有护盾", 8: "技能%d冷却中", 9: "第 1 回合",
	10: "每 %d 回合", 11: "敌方HP > %d％", 14: "敌方持有任意增益", 15: "自身能量 ≥ %d％", 16: "敌方处于失衡",
	20: "自身护盾被击破后（耗能15）", 21: "敌方回血或施加增益后（耗能20）", 22: "自身单次受伤 > 25％最大HP后（耗能25）",
	23: "敌方释放特殊行动前（耗能40）", 24: "敌方陷入失衡时（耗能15）", 25: "自身闪避成功时（耗能15）",
	26: "敌方削减我方能量后（耗能15）", 27: "受击后自身HP < 50％时（耗能20）",
	30: "自身HP已满（100％）", 31: "自身能量未满", 32: "自身能量 < %d％", 33: "自身护盾 ≥ %d％",
	34: "自身护盾 < %d％", 35: "奇数回合", 36: "偶数回合", 37: "敌方无增益", 38: "敌方持有减伤或反伤",
	39: "敌方持有攻击提升", 40: "主技能冷却中", 41: "辅技能冷却中", 42: "绝招冷却中", 44: "敌方韧性 ≤ %d",
	45: "敌方韧性 > %d", 46: "敌方未处于失衡", 47: "自身HP ≥ %d％", 48: "敌方HP ≥ %d％", 49: "敌方HP已满（100％）",
	50: "自身HP未满（< 100％）", 51: "第 %d 回合", 52: "第 %d 回合及以后", 53: "敌方持有减伤", 54: "敌方持有反伤",
	55: "自身持有攻击指令增益", 56: "自身无攻击指令增益", 57: "自身持有闪避状态", 58: "主技能已就绪",
	59: "辅技能已就绪", 60: "绝招已就绪", 71: "敌方弱点匹配我方属性", 72: "敌方持有属性异常（易伤/水浸/灼烧）",
}
const _PICKER_FMT := {
	1: "自身HP < X％（输入数值…）", 3: "敌方HP < X％（输入数值…）", 10: "每 N 回合（输入数值…）",
	15: "自身能量 ≥ X％（输入数值…）", 32: "自身能量 < X％（输入数值…）", 33: "自身护盾 ≥ X％（输入数值…）",
	34: "自身护盾 < X％（输入数值…）", 44: "敌方韧性 ≤ N（输入数值…）", 45: "敌方韧性 > N（输入数值…）",
	47: "自身HP ≥ X％（输入数值…）", 48: "敌方HP ≥ X％（输入数值…）", 51: "第 N 回合（输入数值…）",
	52: "第 N 回合及以后（输入数值…）", 69: "自身能量 ≥ N 点（输入数值…）", 70: "自身能量 < N 点（输入数值…）",
}
const _ARG_CONDS := [1, 3, 10, 13, 15, 32, 33, 34, 44, 45, 47, 48, 51, 52, 69, 70]

static func effective_en_max(run: RunState) -> int:
	var pid := run.partner_id if run != null else "laru"
	var p9 := int(run.potentials.get("9", run.potentials.get(9, 0))) > 0
	var p10 := int(run.potentials.get("10", run.potentials.get(10, 0))) > 0
	var p11 := int(run.potentials.get("11", run.potentials.get(11, 0))) > 0
	var red := 0
	match pid:
		"laru": red = (30 if p9 else 0) + (40 if p11 else 0)
		"caramel", "xiaohe": red = (25 if p9 else 0) + (30 if p11 else 0)
		"chitose": red = (30 if p9 else 0) + (35 if p11 else 0)
		"natsuka": red = (25 if p10 else 0) + (20 if p11 else 0)
	return maxi(1, run.en_max - red)

static func skill_name(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	var s := data.skill_for_partner(partner_id, sid)
	return str(s.get("name", "技能%d" % sid)) if not s.is_empty() else "技能%d" % sid

static func skill_kind_tag(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	return str(_KIND_TAGS.get(str(data.skill_for_partner(partner_id, sid).get("kind", "")), ""))

static func skill_label(data: EraDataRegistry, sid: int, partner_id: String = "laru") -> String:
	return "%s%s" % [skill_name(data, sid, partner_id), skill_kind_tag(data, sid, partner_id)]

static func extra_slot_name(data: EraDataRegistry, run: RunState, slot: int) -> String:
	var sid := int(run.equipped_extra_skills[slot]) if slot < run.equipped_extra_skills.size() else 0
	return "额外技能%d（%s）" % [slot + 1, skill_name(data, sid) if sid > 0 else "空位"]

static func _mechanic_text(data: EraDataRegistry, run: RunState, key: String, fallback: String) -> String:
	var pid := run.partner_id if run != null else "laru"
	var v := str((data.partner_by_id(pid).get("mechanic", {}) as Dictionary).get(key, ""))
	return v if v != "" else str((data.partner_by_id("laru").get("mechanic", {}) as Dictionary).get(key, fallback))

static func condition_text(data: EraDataRegistry, run: RunState, cid: int, arg: int) -> String:
	if cid == 12: return _mechanic_text(data, run, "field_absent_text", "雷域未展开")
	if cid == 13: return _mechanic_text(data, run, "stack_cond_text", "闪点层数 ≥ %d") % arg
	if cid == 43: return _mechanic_text(data, run, "field_active_text", "雷域展开中")
	if cid >= 61 and cid <= 68:
		return extra_slot_name(data, run, (cid - 61) / 2) + ("已就绪" if (cid - 61) % 2 == 1 else "冷却中")
	if cid == 69 or cid == 70:
		var e := effective_en_max(run); var op := "≥" if cid == 69 else "<"
		return "自身能量 %s %d" % [op, arg] if arg <= e else "自身能量 %s %d（按当前上限%d生效）" % [op, arg, e]
	if _COND_FMT.has(cid):
		var tmpl: String = _COND_FMT[cid]
		return (tmpl % arg) if tmpl.contains("%d") else tmpl
	return "条件%d" % cid

static func needs_arg(cid: int) -> bool: return _ARG_CONDS.has(cid)

static func condition_picker_text(data: EraDataRegistry, run: RunState, cid: int) -> String:
	if cid == 13: return _mechanic_text(data, run, "stack_picker_text", "闪点层数 ≥ N（输入数值…）")
	return str(_PICKER_FMT[cid]) if _PICKER_FMT.has(cid) else condition_text(data, run, cid, 0)

static func rule_line(data: EraDataRegistry, run: RunState, idx: int, rule: GambitRule) -> String:
	var pid := run.partner_id if run != null else "laru"
	var tag := "〔停用〕" if not rule.enabled else ("[响应]" if GambitEvaluator.is_response(rule.cond1) else "[行动]")
	var s := "%d %s 若 %s" % [idx + 1, tag, condition_text(data, run, rule.cond1, rule.arg1)]
	if rule.cond2 > 0: s += " 且 " + condition_text(data, run, rule.cond2, rule.arg2)
	s += " → " + skill_label(data, rule.skill_id, pid)
	if rule.chip_id > 0:
		var ch := data.chip_by_id(rule.chip_id)
		if not ch.is_empty(): s += " ｜" + str(ch.get("short_desc", ""))
	return s

static func enemy_tier_label(tier: int) -> String:
	return "BOSS" if tier >= 3 else ("精英" if tier == 2 else "普通")

static func enemy_cond_text(cond_type: int, cond_arg: int, enemy_id: int = 0) -> String:
	match cond_type:
		0: return "我方HP < %d％" % cond_arg
		1: return "我方持有护盾"
		2: return "每 %d 回合" % maxi(cond_arg if cond_arg >= 2 else (2 if enemy_id in [5, 25, 44] else 3), 2)
		3: return "敌方HP < %d％" % cond_arg
		5: return "敌方HP < %d％且无减伤" % cond_arg
		6: return "特殊触发"
		7: return "我方能量已满"
		8: return "我方能量 ≥ %d％" % cond_arg
		9: return "我方持有护盾或攻击指令"
	return "条件%d" % cond_type

static func enemy_action_dict(data: EraDataRegistry, action_id: int) -> Dictionary:
	return data.action_by_id(action_id)

static func enemy_action_name(data: EraDataRegistry, action_id: int) -> String:
	return str(data.action_by_id(action_id).get("name", "行动"))

static func enemy_action_summary(data: EraDataRegistry, action_id: int) -> String:
	var a := data.action_by_id(action_id)
	if a.is_empty(): return ""
	var parts: Array[String] = []
	if int(a.get("hits", 0)) > 0:
		var mults: Array = a.get("hit_multipliers", [])
		if mults.size() > 1:
			var same := true
			for mv in mults:
				if int(mv) != int(mults[0]): same = false; break
			if same: parts.append("%d％×%d段伤害" % [int(mults[0]), mults.size()])
			else:
				var ms: Array[String] = []
				for mv in mults: ms.append("%d％" % int(mv))
				parts.append("+".join(ms) + "伤害")
		else:
			parts.append("%d％伤害" % (int(mults[0]) if mults.size() == 1 else int(a.get("multiplier", 100))))
	if int(a.get("ignore_def_pct", 0)) > 0: parts.append("无视%d％防" % int(a["ignore_def_pct"]))
	if bool(a.get("ignore_shield", false)): parts.append("无视护盾")
	if bool(a.get("break_shield", false)): parts.append("击破护盾")
	if int(a.get("drain_energy", 0)) > 0: parts.append("削能%d" % int(a["drain_energy"]))
	if float(a.get("heal_pct", 0.0)) > 0.0: parts.append("回复%d％HP" % int(round(float(a["heal_pct"]) * 100.0)))
	if int(a.get("buff_attack_pct", 0)) > 0: parts.append("增攻+%d％(2回合)" % int(a["buff_attack_pct"]))
	if int(a.get("reduce_pct", 0)) > 0: parts.append("减伤%d％(2回合)" % int(a["reduce_pct"]))
	if int(a.get("reflect_pct", 0)) > 0: parts.append("反伤%d％(2回合)" % int(a["reflect_pct"]))
	return " · ".join(parts)

static func enemy_rule_text(data: EraDataRegistry, enemy_id: int, rule: Dictionary) -> String:
	var cd := int(rule.get("cd", 0))
	return "%s → 【%s】%s" % [enemy_cond_text(int(rule.get("cond_type", 0)), int(rule.get("cond_arg", 0)), enemy_id),
		enemy_action_name(data, int(rule.get("action_id", -1))), "（CD %d）" % cd if cd > 0 else ""]
