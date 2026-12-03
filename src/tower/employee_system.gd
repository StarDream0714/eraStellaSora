class_name EmployeeSystem
extends RefCounted

var data: EraDataRegistry
var rng: RandomNumberGenerator
var draft: RewardDraft

func _init(registry: EraDataRegistry, r: RandomNumberGenerator) -> void:
	data = registry; rng = r; draft = RewardDraft.new(registry, rng)

func init_run(run: RunState, employee_id: int) -> void:
	run.selected_employee_id = clampi(employee_id, 1, 4)
	run.potentials[str(23 + run.selected_employee_id)] = 1

func enter(run: RunState, meta: MetaProfile) -> int:
	if run.employee_step < 3: run.employee_step += 1
	var key := "emp%d_ch%d" % [run.selected_employee_id, run.employee_step]
	if run.employee_step <= 3: meta.employee_chapters_seen[key] = true
	return run.employee_step

func apply(run: RunState, opt: int, _tower: TowerEngine) -> Dictionary:
	var eid := run.selected_employee_id
	match eid:
		1:
			if opt==1: run.hp = mini(run.max_hp, run.hp + run.max_hp * 40 / 100)
			elif opt==2: run.temp_dmg_reduce_pct = 25; run.coins += 200
		2:
			if opt==1:
				var opts := draft.draft_chips(run)
				if opts.size()>0: draft.take_chip(run, opts[0])
			elif opt==2: run.coins += 350
		3:
			if opt==1:
				run.hp = maxi(1, run.hp - run.hp * 15 / 100)
				var opts := draft.draft_chips(run)
				if opts.size()>0: draft.take_chip(run, opts[0])
				run.coins += 350
			elif opt==2: run.coins += 200
		4:
			if opt==1:
				return _with_ult(run, {"ok":true,"error":"","mirror":true})
			elif opt==2:
				return _with_ult(run, {"ok":true,"error":"","draft":"general"})
	return _with_ult(run, {"ok":true,"error":""})

func _with_ult(run: RunState, res: Dictionary) -> Dictionary:
	if run.employee_step == 3 and run.employee_ult_id == 0:
		run.employee_ult_id = run.selected_employee_id
		_unlock_ult(run); res["ult_unlocked"] = run.employee_ult_id
	return res

func _unlock_ult(run: RunState) -> void:
	match run.employee_ult_id:
		2:
			run.coins += 350
			var opts := draft.draft_chips(run)
			if opts.size()>0: draft.take_chip(run, opts[0])
