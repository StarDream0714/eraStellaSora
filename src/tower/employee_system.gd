class_name EmployeeSystem
extends RefCounted

const NAMES: Array[String] = ["贝缇丽", "波西亚", "珀尔娜", "维嘉尔"]
const ULT_NAMES: Array[String] = ["纯白护佑", "后门全开", "深红盛宴", "全知镜域"]
const ULT_TIPS: Array[String] = [
	"纯白护佑：开战获得 12％ 最大HP 护盾；战后回复 12％ 最大HP。",
	"后门全开：立即获得 260 辉光币 + 1 枚随机未满秘纹；商店永久 75 折。",
	"深红盛宴：全攻击终伤 +25％；战后回复 10％ 最大HP。",
	"全知镜域：敌方攻击 -15％；每次[响应]使最长冷却技能 CD -1。",
]

var data: EraDataRegistry
var rng: RandomNumberGenerator
var draft: RewardDraft

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r; draft = RewardDraft.new(registry, rng)

static func emp_name(id: int) -> String: return NAMES[id - 1] if id >= 1 and id <= 4 else "同行员工"
static func ult_name(id: int) -> String: return ULT_NAMES[id - 1] if id >= 1 and id <= 4 else "绝技"
static func ult_tip(id: int) -> String: return ULT_TIPS[id - 1] if id >= 1 and id <= 4 else ""

func init_run(run: RunState, employee_id: int) -> void:
	run.selected_employee_id = clampi(employee_id, 1, 4)
	run.potentials[str(23 + run.selected_employee_id)] = 1

func enter(run: RunState, meta: MetaProfile) -> int:
	if run.employee_step < 3: run.employee_step += 1
	if run.employee_step <= 3: meta.employee_chapters_seen["emp%d_ch%d" % [run.selected_employee_id, run.employee_step]] = true
	return run.employee_step

func apply(run: RunState, opt: int, _tower: TowerEngine) -> Dictionary:
	var res := {"ok": true, "error": "", "coins_gained": 0, "heal_amount": 0, "temp_dmg_reduce_pct": 0, "chip_id": 0}
	var coins0 := run.coins; var hp0 := run.hp
	match run.selected_employee_id:
		1:
			if opt == 1: run.hp = mini(run.max_hp, run.hp + run.max_hp * 25 / 100)
			elif opt == 2: run.temp_dmg_reduce_pct = 25; res["temp_dmg_reduce_pct"] = 25; run.coins += 150
		2:
			if opt == 1:
				var cid1 := _grant_chip(run)
				if cid1 > 0: res["chip_id"] = cid1
			elif opt == 2: run.coins += 260
		3:
			if opt == 1:
				run.hp = maxi(1, run.hp - run.hp * 15 / 100); run.coins += 260
				var cid3 := _grant_chip(run)
				if cid3 > 0: res["chip_id"] = cid3
			elif opt == 2: run.coins += 150
		4:
			if opt == 1: res["mirror"] = true
			elif opt == 2: res["draft"] = "general"
	if run.employee_step == 3 and run.employee_ult_id == 0:
		run.employee_ult_id = run.selected_employee_id
		res["ult_unlocked"] = run.employee_ult_id
		if run.employee_ult_id == 2:
			run.coins += 260; res["ult_bonus_coins"] = 260
			var cid2 := _grant_chip(run)
			if cid2 > 0:
				res["ult_bonus_chip_id"] = cid2
				if int(res["chip_id"]) == 0: res["chip_id"] = cid2
	res["coins_gained"] = run.coins - coins0
	res["heal_amount"] = maxi(0, run.hp - hp0)
	return res

func _grant_chip(run: RunState) -> int:
	var opts := draft.draft_chips(run)
	if opts.is_empty(): return 0
	draft.take_chip(run, opts[0])
	return int(opts[0])
