extends SceneTree

## 5 搭档扩展批次回归：数据/资源完整性、四位新搭档特色机制与核心潜能、
## 多搭档局内/局外序列化与抽卡、零 "菈露" 残留。
## 自包含无头断言风格，与 test_battle.gd / test_meta_story.gd 一致。

var failures: Array[String] = []
var checks: int = 0

const NEW_PARTNERS := ["caramel", "chitose", "natsuka", "xiaohe"]
const ALL_PARTNERS := ["laru", "caramel", "chitose", "natsuka", "xiaohe"]
const TIMELINE_KEYS := [
	"intro", "bond_lv1", "bond_lv2", "bond_lv3", "bond_lv4", "bond_lv5",
	"truth_deja_vu", "ending_01_normal", "ending_02_true", "ending_03_special",
]


func ck(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures.append(msg)
		print("FAIL ", msg)


func _initialize() -> void:
	var reg := EraDataRegistry.new()
	_test_data_integrity(reg)
	_test_caramel(reg)
	_test_chitose(reg)
	_test_natsuka(reg)
	_test_xiaohe(reg)
	_test_serialization_and_draft(reg)
	_test_zero_laru_residue(reg)
	print("CHECKS ", checks, " FAILURES ", failures.size())
	if failures.is_empty():
		print("PARTNERS_MECHANICS_PASS")
		quit(0)
	else:
		print("PARTNERS_MECHANICS_FAIL")
		quit(1)


# ===================== 通用辅助 =====================

func _make_engine(pid: String, pots: Dictionary = {}) -> BattleEngine:
	var eng := BattleEngine.new()
	eng.start_battle({
		"partner_id": pid,
		"enemy_id": 1,
		"seed": 424242,
		"potentials": pots,
		"rules": [{"cond1": 0, "skill_id": 0}],
	})
	# 拉高双方血量与韧性，避免测试中被终结或提前失衡。
	eng.state.enemy_hp = 1000000
	eng.state.enemy_max_hp = 1000000
	eng.state.player_hp = 1000000
	eng.state.player_max_hp = 1000000
	eng.state.player_energy = 0
	eng.state.player_crit = 0
	eng.state.toughness = 1000000
	return eng


func _exec(eng: BattleEngine, sid: int) -> void:
	eng._execute_player_skill(sid, eng._skill_spec(sid), eng.rules[0])


func _log_text(eng: BattleEngine) -> String:
	var out: Array[String] = []
	for ev in eng.state.battle_log:
		out.append(str(ev.format()))
	return " ".join(out)


func _ev_text(eng: BattleEngine, idx: int) -> String:
	return str(eng.state.battle_log[idx].format())


func _seeded_rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


func _core_pot_names(reg: EraDataRegistry, pid: String) -> Array[String]:
	var out: Array[String] = []
	for p in (reg.partner_by_id(pid).get("core_potentials", []) as Array):
		out.append(str((p as Dictionary).get("name", "")))
	return out


# ===================== 1. 数据与资源完整性 =====================

func _test_data_integrity(reg: EraDataRegistry) -> void:
	var errs: Array = reg.validate_counts()
	ck(errs.is_empty(), "validate_counts returns empty (got %s)" % str(errs))
	ck(reg.partner_ids().size() == 5, "partner_ids has 5 partners")

	var expected_elements := {"laru": "光", "caramel": "暗", "chitose": "水", "natsuka": "风", "xiaohe": "地"}
	for pid in ALL_PARTNERS:
		var p: Dictionary = reg.partner_by_id(pid)
		ck(not p.is_empty(), "partner %s exists" % pid)
		var skills: Array = p.get("skills", [])
		ck(skills.size() == 4, "%s has 4 skills" % pid)
		for i in range(4):
			ck(int((skills[i] as Dictionary).get("id", -1)) == i, "%s skill id %d" % [pid, i])
		var pots: Array = p.get("core_potentials", [])
		ck(pots.size() == 12, "%s has 12 core potentials" % pid)
		for i in range(12):
			ck(int((pots[i] as Dictionary).get("id", -1)) == i, "%s core potential id %d" % [pid, i])

		# 立绘 / 头像 / 技能与潜能图标
		ck(FileAccess.file_exists("res://assets/portraits/%s.png" % pid), "%s portrait exists" % pid)
		ck(FileAccess.file_exists("res://assets/icons/partners/%s/avatar.png" % pid), "%s avatar exists" % pid)
		for i in range(4):
			ck(FileAccess.file_exists("res://assets/icons/partners/%s/skill_%d.png" % [pid, i]), "%s skill_%d icon exists" % [pid, i])
		for i in range(12):
			ck(FileAccess.file_exists("res://assets/icons/partners/%s/pot_%d.png" % [pid, i]), "%s pot_%d icon exists" % [pid, i])

		# BGM 映射与文件
		var bgm := str(p.get("bgm", ""))
		ck(BgmManager.TRACKS.has(bgm), "%s bgm key registered in BgmManager" % pid)
		var bgm_path := str(BgmManager.TRACKS.get(bgm, ""))
		ck(bgm_path != "" and FileAccess.file_exists(bgm_path), "%s bgm file exists: %s" % [pid, bgm_path])

		ck(str(p.get("element", "")) == str(expected_elements[pid]), "%s element = %s" % [pid, expected_elements[pid]])

	for pid in NEW_PARTNERS:
		var blob := JSON.stringify(reg.partner_by_id(str(pid)))
		ck(not blob.contains("菈露"), "%s partner data has no 菈露 residue" % pid)
		for key in TIMELINE_KEYS:
			var path := "res://story/partners/%s/%s.dtl" % [pid, key]
			ck(FileAccess.file_exists(path), "%s timeline exists: %s.dtl" % [pid, key])


# ===================== 2. 焦糖 caramel =====================

func _test_caramel(_reg: EraDataRegistry) -> void:
	# 合奏舞台（技能 id 1）架设恶魔音响
	var e := _make_engine("caramel")
	_exec(e, 1)
	ck(e.state.field_turns >= 2, "caramel 合奏舞台 deploys 恶魔音响 field_turns>=2 (got %d)" % e.state.field_turns)
	ck(e.state.flash_stacks >= 1, "caramel 合奏舞台 gains 律动节拍")

	# 音响在场时攻击触发暗影音波追击并叠节拍
	var e2 := _make_engine("caramel")
	e2.state.field_turns = 2
	e2.modifiers.field_turns = 2
	e2.state.flash_stacks = 0
	e2.modifiers.flash_stacks = 0
	_exec(e2, 0)
	ck(e2.state.flash_stacks == 2, "caramel 音波追击叠 2 层节拍 (got %d)" % e2.state.flash_stacks)
	ck(_log_text(e2).contains("【恶魔音响】"), "caramel 音波追击写入日志")

	# 每层节拍 +4% ATK
	var e3 := _make_engine("caramel")
	e3.state.flash_stacks = 0
	var atk0: int = e3.modifiers.player_atk(e3.state.player_atk, e3.state)
	e3.state.flash_stacks = 5
	var atk5: int = e3.modifiers.player_atk(e3.state.player_atk, e3.state)
	ck(atk5 == atk0 + int(e3.state.player_atk * 5 * 4 / 100), "caramel 每层节拍 +4%% ATK (%d -> %d)" % [atk0, atk5])
	ck(atk5 > atk0, "caramel 节拍提升面板攻击")

	# 旋律清扫（技能 id 2）施加易伤
	var e4 := _make_engine("caramel")
	_exec(e4, 2)
	ck(e4.state.enemy_vuln_pct > 0 and e4.state.enemy_vuln_turns > 0, "caramel 旋律清扫施加易伤")
	ck(e4.state.enemy_vuln_pct == 15 and e4.state.enemy_vuln_turns == 2, "caramel 基础易伤 15% / 2 回合")

	# 核心潜能 3：双倍低音
	var p3 := _make_engine("caramel", {3: 1})
	_exec(p3, 1)
	ck(p3.state.field_turns == 4, "caramel pot3 恶魔音响延长至 4 回合")
	var hp3: int = p3.state.enemy_hp
	p3._caramel_turn_end()
	ck(p3.state.field_turns == 3, "caramel pot3 回合末递减")
	ck(p3.state.enemy_hp < hp3, "caramel pot3 回合末暗影音波造成伤害")
	ck(_log_text(p3).contains("暗影音波"), "caramel pot3 回合末日志")

	# 核心潜能 10：安可返场
	var p10 := _make_engine("caramel", {10: 1})
	p10.state.flash_stacks = 5
	p10.modifiers.flash_stacks = 5
	p10.state.player_cd[1] = 3
	_exec(p10, 3)
	ck(p10.state.flash_stacks == 3, "caramel pot10 保留一半节拍（向上取整）")
	ck(int(p10.state.player_cd.get(1, 0)) == 0, "caramel pot10 重置主技能冷却")
	ck(p10.state.player_energy == 55, "caramel pot10 保留 55 能量")

	# 核心潜能 11：地下回响
	var p11 := _make_engine("caramel", {11: 1})
	_exec(p11, 3)
	ck(p11.state.field_turns == 3, "caramel pot11 绝招后自动架设 3 回合音响")
	ck(p11.state.player_shield >= p11.state.player_max_hp * 20 / 100, "caramel pot11 获得 20% 最大HP护盾")
	var sp11: Dictionary = p11.modifiers.modify_skill(3, p11._skill_spec(3), p11.state)
	ck(int(sp11.get("hits", 0)) == 3, "caramel pot11 绝招改为 220%×3 连斩")


# ===================== 3. 千都世 chitose =====================

func _test_chitose(_reg: EraDataRegistry) -> void:
	# 普攻积攒水刃势；pot0 额外 +1
	var e := _make_engine("chitose")
	_exec(e, 0)
	ck(e.state.flash_stacks >= 1, "chitose 普攻积攒水刃势 (got %d)" % e.state.flash_stacks)
	var e0 := _make_engine("chitose", {0: 1})
	_exec(e0, 0)
	ck(e0.state.flash_stacks == 2, "chitose pot0 普攻额外 +1 水刃势")

	# 水刃势 >=3：强化泷闪 + 湿润（pot4）
	var e1 := _make_engine("chitose", {4: 1})
	e1.state.flash_stacks = 3
	e1.modifiers.flash_stacks = 3
	_exec(e1, 1)
	ck(e1.state.flash_stacks == 0, "chitose 强化泷闪消耗 3 层水刃势")
	ck(e1.state.enemy_soak_turns > 0, "chitose 泷闪施加湿润 enemy_soak_turns>0")
	ck(_log_text(e1).contains("强化泷闪"), "chitose 强化泷闪日志")
	ck(_log_text(e1).contains("倍率提升至 340"), "chitose 基础强化倍率 340%")

	# pot3：仅需 2 层、加成 220
	var e3 := _make_engine("chitose", {3: 1})
	e3.state.flash_stacks = 2
	e3.modifiers.flash_stacks = 2
	_exec(e3, 1)
	ck(e3.state.flash_stacks == 0, "chitose pot3 强化泷闪仅需 2 层")
	ck(_log_text(e3).contains("倍率提升至 400"), "chitose pot3 强化倍率 400%")

	# 瞬瀑（技能 id 2）召唤镜影
	var e2 := _make_engine("chitose")
	_exec(e2, 2)
	ck(e2.state.field_turns >= 2, "chitose 瞬瀑召唤镜影 field_turns>=2")

	# 镜影在技能后追击
	var e2b := _make_engine("chitose")
	e2b.state.field_turns = 2
	e2b.modifiers.field_turns = 2
	_exec(e2b, 0)
	ck(_log_text(e2b).contains("镜影追击"), "chitose 镜影追击造成追加伤害")

	# pot5：泷闪后进入闪避准备
	var e5 := _make_engine("chitose", {5: 1})
	_exec(e5, 1)
	ck(e5.state.dodge_ready, "chitose pot5 泷闪后进入闪避准备")
	ck(e5.state.dodge_source == "chitose_pot5", "chitose pot5 闪避来源正确")
	var e5b := _make_engine("chitose", {5: 1})
	e5b.state.dodge_ready = true
	e5b.state.dodge_source = "chitose_pot5"
	e5b.state.dodge_energy_reward = 25
	e5b._enemy_act()
	ck(e5b.state.last_dodged, "chitose 闪避成功")
	ck(e5b.state.flash_stacks >= 2, "chitose 闪避成功 +2 水刃势")

	# pot9：绝招消耗全部水刃势，织浪成衣攻击 +45%
	var e9 := _make_engine("chitose", {9: 1})
	e9.state.flash_stacks = 4
	e9.modifiers.flash_stacks = 4
	_exec(e9, 3)
	ck(e9.state.flash_stacks == 0, "chitose pot9 绝招消耗全部水刃势")
	ck(e9.state.player_atk_buff_pct == 45 and e9.state.player_atk_buff_turns > 0, "chitose pot9 织浪成衣攻击 +45%")

	# pot11：一闪断罪
	var e11 := _make_engine("chitose", {11: 1})
	_exec(e11, 3)
	ck(e11.state.flash_stacks == 3, "chitose pot11 绝招后 +3 层水刃势")
	ck(int(e11.state.player_cd.get(1, 0)) == 0, "chitose pot11 重置主技能冷却")
	var sp11: Dictionary = e11.modifiers.modify_skill(3, e11._skill_spec(3), e11.state)
	ck(int(sp11.get("hits", 0)) == 1 and int(sp11.get("multiplier", 0)) == 580 and int(sp11.get("ignore_def_pct", 0)) == 65,
		"chitose pot11 单段 580% 无视 65% 防御")


# ===================== 4. 夏花 natsuka =====================

func _test_natsuka(_reg: EraDataRegistry) -> void:
	# 普攻叠加风吟；叠满进入风怒
	var e := _make_engine("natsuka")
	_exec(e, 0)
	ck(e.state.flash_stacks >= 1, "natsuka 普攻叠加风吟")
	var ef := _make_engine("natsuka")
	ef.state.flash_stacks = 3
	ef.modifiers.flash_stacks = 3
	_exec(ef, 0)
	ck(ef.state.wind_fury_turns > 0, "natsuka 风吟叠满触发风怒 wind_fury_turns>0")
	ck(ef.state.flash_stacks == 0, "natsuka 风怒触发后风吟清零")
	ef.state.wind_fury_turns = 0
	var spd_no: int = ef.modifiers.player_spd(10, ef.state)
	ef.state.wind_fury_turns = 2
	var spd_fury: int = ef.modifiers.player_spd(10, ef.state)
	ck(spd_fury == spd_no + 4, "natsuka 风怒速度 +4")

	# 花海 + 龙卷双领域回合末结算
	var e2 := _make_engine("natsuka")
	_exec(e2, 2)
	ck(e2.state.field_turns > 0, "natsuka 翠风花海部署花海 field_turns>0")
	_exec(e2, 3)
	ck(e2.state.tornado_turns > 0, "natsuka 青岚龙卷部署龙卷 tornado_turns>0")
	var idx: int = e2.state.battle_log.size()
	var hp0: int = e2.state.enemy_hp
	e2._natsuka_turn_end()
	var fd := 0
	for i in range(idx, e2.state.battle_log.size()):
		if str(e2.state.battle_log[i].type) == "FIELD_DAMAGE":
			fd += 1
	ck(fd == 2, "natsuka 回合末花海+龙卷双重结算 (got %d)" % fd)
	ck(e2.state.enemy_hp < hp0, "natsuka 双领域造成伤害")
	ck(e2.state.field_turns == 2 and e2.state.tornado_turns == 2, "natsuka 双领域回合数递减")

	# pot6：繁花织网
	var p6 := _make_engine("natsuka", {6: 1})
	p6.state.field_turns = 3
	p6.modifiers.field_turns = 3
	var hp6: int = p6.state.enemy_hp
	var en6: int = p6.state.player_energy
	p6._natsuka_turn_end()
	ck(p6.state.enemy_hp < hp6, "natsuka pot6 花海 175% 伤害")
	ck(p6.state.player_energy > en6, "natsuka pot6 花海绽放回复 12 能量")

	# pot9：以旅人之名
	var p9 := _make_engine("natsuka", {9: 1})
	_exec(p9, 3)
	ck(p9.state.tornado_turns == 4, "natsuka pot9 龙卷持续 4 回合")

	# pot10：飓风眼
	var p10 := _make_engine("natsuka", {10: 1})
	_exec(p10, 3)
	ck(p10.state.wind_fury_turns == 2, "natsuka pot10 绝招激活风怒")
	ck(p10.state.field_turns == 3, "natsuka pot10 自动展开 3 回合花海")

	# pot11：风车循环
	var p11 := _make_engine("natsuka", {11: 1})
	p11.state.field_turns = 2
	p11.modifiers.field_turns = 2
	p11.state.player_cd[1] = 3
	p11.state.player_cd[3] = 3
	p11._natsuka_turn_end()
	ck(int(p11.state.player_cd.get(1, 0)) == 2 and int(p11.state.player_cd.get(3, 0)) == 2,
		"natsuka pot11 花海/龙卷结算使主技与绝招冷却 -1")


# ===================== 5. 小禾 xiaohe =====================

func _test_xiaohe(_reg: EraDataRegistry) -> void:
	# 开战满载 6 发弹药
	var e := _make_engine("xiaohe")
	ck(e.state.flash_stacks == 6, "xiaohe 开战满载 6 发弹药 (got %d)" % e.state.flash_stacks)
	ck(_log_text(e).contains("心花弩匣"), "xiaohe 开战心花弩匣日志")

	# 普攻消耗弹药，打空触发空匣巧装重装 6 发
	_exec(e, 0)
	ck(e.state.flash_stacks == 4, "xiaohe 普攻消耗 2 发弹药")
	_exec(e, 0)
	ck(e.state.flash_stacks == 2, "xiaohe 第二次普攻后剩 2 发")
	_exec(e, 0)
	ck(e.state.flash_stacks == 6, "xiaohe 打空后空匣巧装重装 6 发")
	ck(_log_text(e).contains("空匣巧装"), "xiaohe 空匣巧装日志")

	# pot0：一次消耗 3 发
	var e0 := _make_engine("xiaohe", {0: 1})
	_exec(e0, 0)
	ck(e0.state.flash_stacks == 3, "xiaohe pot0 普攻消耗 3 发")

	# 缤果摇奖
	var e2 := _make_engine("xiaohe")
	_exec(e2, 2)
	ck(e2.state.last_bingo_result != "", "xiaohe 缤果奇缘记录摇奖结果")
	ck(e2.state.enemy_vuln_pct > 0 and e2.state.enemy_vuln_turns > 0, "xiaohe 缤果奇缘施加易伤")

	# 企鹅玩偶部署与倒计时引爆
	var e1 := _make_engine("xiaohe")
	_exec(e1, 1)
	ck(e1.state.field_turns == 2, "xiaohe 企鹅出击部署玩偶 field_turns==2")
	var ecd := _make_engine("xiaohe")
	_exec(ecd, 1)
	var hp_cd: int = ecd.state.enemy_hp
	ecd._xiaohe_turn_end()
	ck(ecd.state.field_turns == 1, "xiaohe 玩偶倒计时 1")
	ecd._xiaohe_turn_end()
	ck(ecd.state.field_turns == 0, "xiaohe 玩偶倒计时归零")
	ck(ecd.state.enemy_hp < hp_cd, "xiaohe 倒计时归零自动引爆造成伤害")
	ck(_log_text(ecd).contains("倒计时归零"), "xiaohe 倒计时引爆日志")

	# 玩偶在场时绝招立即引爆
	var eu := _make_engine("xiaohe")
	_exec(eu, 1)
	ck(eu.state.field_turns == 2, "xiaohe 绝招前玩偶在场")
	var hp_u: int = eu.state.enemy_hp
	var idxu: int = eu.state.battle_log.size()
	_exec(eu, 3)
	ck(eu.state.field_turns == 0, "xiaohe 绝招立即引爆玩偶 field_turns==0")
	ck(eu.state.enemy_hp < hp_u, "xiaohe 绝招引爆产生额外伤害")
	var early := false
	for i in range(idxu, eu.state.battle_log.size()):
		if _ev_text(eu, i).contains("提前引爆"):
			early = true
	ck(early, "xiaohe 绝招提前引爆日志")

	# pot3：鲨鲨咬咬弹
	var p3 := _make_engine("xiaohe", {3: 1})
	p3.state.field_turns = 1
	p3.modifiers.field_turns = 1
	var hp3: int = p3.state.enemy_hp
	var dealt3: int = p3._detonate_penguin_doll(false)
	ck(dealt3 > 0 and p3.state.enemy_hp < hp3, "xiaohe pot3 引爆造成伤害")
	ck(p3.state.enemy_vuln_pct == 30, "xiaohe pot3 易伤提升至 30%")

	# pot6：企鹅全垒打
	var p6 := _make_engine("xiaohe", {6: 1})
	_exec(p6, 2)
	ck(p6.state.last_bingo_result == "pure_penguin", "xiaohe pot6 必定摇出纯企鹅")
	ck(p6.state.field_turns == 2, "xiaohe pot6 额外部署企鹅玩偶")
	ck(p6.state.player_atk_buff_pct >= 35, "xiaohe pot6 攻击 +35%")

	# pot10：娃衣收藏家
	var p10 := _make_engine("xiaohe", {10: 1})
	_exec(p10, 3)
	ck(p10.state.empowered_basic_hits == 6, "xiaohe pot10 装填 6 发强化弩箭")
	ck(p10.state.flash_stacks == 6, "xiaohe pot10 弹药 6 发")
	ck(p10.state.player_energy == 45, "xiaohe pot10 保留 45 能量")

	# pot11：躺赢计划
	var p11 := _make_engine("xiaohe", {11: 1})
	p11.state.player_hp = p11.state.player_max_hp / 2
	var hp_before_ult: int = p11.state.player_hp
	_exec(p11, 3)
	ck(p11.state.last_bingo_result != "", "xiaohe pot11 绝招免费施放缤果奇缘")
	ck(p11.state.player_hp > hp_before_ult, "xiaohe pot11 绝招吸血回复 HP")
	var sp11: Dictionary = p11.modifiers.modify_skill(3, p11._skill_spec(3), p11.state)
	ck(int(sp11.get("hits", 0)) == 4 and int(sp11.get("multiplier", 0)) == 520, "xiaohe pot11 绝招 130%×4")


# ===================== 6. 序列化 / 抽卡 =====================

func _test_serialization_and_draft(reg: EraDataRegistry) -> void:
	for pid_v in NEW_PARTNERS:
		var pid := str(pid_v)
		var run := RunState.create(123, 2, pid)
		var run2 := RunState.from_dict(run.to_dict())
		ck(run2.partner_id == pid, "RunState roundtrip partner_id %s" % pid)

		var meta := MetaProfile.new()
		meta.record_partner_bond(pid, 5)
		meta.mark_partner_truth_seen(pid)
		meta.record_partner_ending(pid, "star_track")
		var meta2 := MetaProfile.from_dict(meta.to_dict())
		ck(meta2.get_partner_bond_max(pid) == 5, "MetaProfile roundtrip partner_bond_max %s" % pid)
		ck(meta2.has_partner_truth_seen(pid), "MetaProfile roundtrip partner_truth_seen %s" % pid)
		ck(meta2.get_partner_endings(pid).has("star_track"), "MetaProfile roundtrip partner_endings_unlocked %s" % pid)

		# 抽卡：核心潜能只来自该搭档，绝不混入菈露
		var partner_names := _core_pot_names(reg, pid)
		var laru_names := _core_pot_names(reg, "laru")
		ck(partner_names.size() == 12, "%s core potential names count 12" % pid)
		var draft := RewardDraft.new(reg, _seeded_rng(pid.length() * 31 + 7))
		var run_d := RunState.create(1, 1, pid)
		for i in range(12):
			var items: Array[int] = draft.draft_core_potentials(run_d)
			ck(not items.is_empty(), "%s draft_core_potentials returns items" % pid)
			for id_v in items:
				var id := int(id_v)
				var pot := reg.potential_for_partner(pid, id)
				var nm := str(pot.get("name", ""))
				ck(partner_names.has(nm), "%s draft id %d belongs to partner (%s)" % [pid, id, nm])
				ck(not laru_names.has(nm), "%s draft id %d is not a laru core potential" % [pid, id])


# ===================== 7. 零 "菈露" 残留 =====================

func _test_zero_laru_residue(reg: EraDataRegistry) -> void:
	for pid_v in NEW_PARTNERS:
		var pid := str(pid_v)

		# 完整多回合战斗 + 四个技能实放
		var e := _make_engine(pid)
		for sid_v in [0, 1, 2, 3]:
			e.state.player_energy = e.state.player_en_max
			_exec(e, int(sid_v))
		for i in range(4):
			e.submit_command(0)
		var battle_text := _log_text(e)
		ck(not battle_text.contains("菈露"), "%s battle_log has zero 菈露" % pid)
		ck(not battle_text.contains("laru"), "%s battle_log has zero laru" % pid)

		# GambitFormatter 全量文本
		var run := RunState.create(7, 2, pid)
		var texts: Array[String] = []
		for cid_v in [0, 1, 3, 10, 12, 13, 15, 20, 27, 43, 44, 47, 51, 69, 70]:
			var cid := int(cid_v)
			texts.append(GambitFormatter.condition_text(reg, run, cid, 2))
			if GambitFormatter.needs_arg(cid):
				texts.append(GambitFormatter.condition_picker_text(reg, run, cid))
		for rule in run.gambit_rules:
			texts.append(GambitFormatter.rule_line(reg, run, 0, rule))
		for aid_v in [0, 1, 3, 4, 5, 8, 30]:
			var aid := int(aid_v)
			texts.append(GambitFormatter.enemy_action_summary(reg, aid))
			texts.append(GambitFormatter.enemy_action_name(reg, aid))
		var fmt_text := " ".join(texts)
		ck(not fmt_text.contains("菈露"), "%s GambitFormatter has zero 菈露" % pid)
		ck(not fmt_text.contains("laru"), "%s GambitFormatter has zero laru" % pid)

		var mech: Dictionary = reg.partner_by_id(pid).get("mechanic", {})
		var field_text := str(mech.get("field_absent_text", ""))
		ck(field_text != "" and fmt_text.contains(field_text), "%s formatter uses partner mechanic text" % pid)
