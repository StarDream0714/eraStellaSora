extends SceneTree
var n: int=0
var fail: Array[String]=[]
func ck(ok: bool,msg: String)->void:
	n+=1
	if not ok: fail.append(msg); print("FAIL ",msg)

func _initialize()->void:
	var reg:=EraDataRegistry.new()
	var rng:=RandomNumberGenerator.new(); rng.seed=42
	var run:=RunState.create(42,1); run.temp_start_energy=40; run.evt_seen_ids=[3]; run.last_event_id=9; run.coins=99999
	var rt:=RunState.from_dict(run.to_dict())
	ck(rt.temp_start_energy==40,"temp energy roundtrip")
	ck(rt.last_event_id==9 and rt.evt_seen_ids.has(3),"event state roundtrip")
	ck(rt.current_event_id==-1,"event current default")
	# event pool 12 unique
	var es:=EventSystem.new(reg,rng); var erun:=RunState.create(1,1); var seen:Array[int]=[]
	for i in range(12):
		var eid:=es.draw_event(erun); seen.append(eid)
	ck(seen.size()==12 and _unique(seen)==12,"event 12 unique")
	var last12:int=seen[11]; var e13:=es.draw_event(erun)
	ck(e13!=last12,"event reset excludes last")
	# 36 branches
	var tower:=TowerEngine.new(reg,rng); tower.start_new_run(1,7)
	for eid in range(12):
		for opt in range(1,4):
			var tr:=TowerEngine.new(reg,rng); tr.start_new_run(1,7); tr.run.coins=99999; tr.run.hp=100; tr.run.max_hp=300
			var res:=tr.event_system.apply(tr.run,eid,opt,tr)
			ck(bool(res.get("ok",false)),"event %d opt %d" % [eid,opt])
	# insufficient cost
	var tr2:=TowerEngine.new(reg,rng); tr2.start_new_run(1,7); tr2.run.coins=0
	ck(not bool(tr2.event_system.apply(tr2.run,0,1,tr2).get("ok",true)),"event insufficient coins")
	ck(tr2.run.current_event_id==-1,"event no current on direct")
	# one event via tower
	var tr3:=TowerEngine.new(reg,rng); tr3.start_new_run(1,7); tr3.run.coins=500; tr3.run.current_floor=2; tr3.begin_floor(); tr3.route_options=[{"kind":"event"}]; tr3.choose_route(0)
	ck(tr3.run.phase=="EVENT_ACTIVE","event phase")
	var opt0:int=0; var er:=tr3.choose_event_option(1); ck(bool(er.get("ok",false)),"event option flow")
	# employees init
	for eid in range(1,5):
		var tr:=TowerEngine.new(reg,rng); tr.start_new_run(eid,7)
		ck(int(tr.run.potentials.get(str(23+eid),0))==1,"employee %d potential" % eid)
		tr.meta.employee_chapters_seen.clear()
		var steps:=0
		for k in range(3): steps=tr.employee_system.enter(tr.run,tr.meta)
		tr.employee_system.apply(tr.run,2,tr)
		ck(steps==3 and tr.run.employee_ult_id==eid,"employee %d ult" % eid)
		tr.employee_system.enter(tr.run,tr.meta); ck(tr.run.employee_step==3,"employee repeat cap %d" % eid)
	# options
	for eid in range(1,5):
		for opt in range(1,3):
			var tr:=TowerEngine.new(reg,rng); tr.start_new_run(eid,7); tr.run.hp=50; tr.run.max_hp=300
			var r:=tr.employee_system.apply(tr.run,opt,tr)
			ck(bool(r.get("ok",false)),"employee %d opt %d" % [eid,opt])
	# mirror fail
	var trm:=TowerEngine.new(reg,rng); trm.start_new_run(4,7); trm.run.hp=50; trm.run.is_mirror_battle=true; trm.pre_battle_hp=50; trm.run.phase="BATTLE_PREP"; trm.current_enemy_id=1; trm.start_battle(); trm.battle_engine.state.phase="DEFEAT"; trm._finish_battle()
	ck(trm.run.hp==50 and not trm.run.had_defeat_or_retry and trm.run.phase!="RUN_FAILED","mirror safe fail")
	# save temp
	var tmp:="user://m2b1_%d" % Time.get_ticks_usec(); var sm:=SaveManager.new(tmp); sm.save_run(1,run); var lr:=sm.load_run(1); ck(lr.temp_start_energy==40,"save temp energy")
	# temp energy to battle
	var trb:=TowerEngine.new(reg,rng); trb.start_new_run(1,7); trb.run.temp_start_energy=33; trb.run.phase="BATTLE_PREP"; trb.current_enemy_id=2; trb.start_battle(); ck(trb.battle_engine.state.player_energy>=33,"temp energy battle")
	trb.run.phase="BATTLE_DEFEAT"; trb.run.temp_start_energy=33; trb.retry_battle(); ck(trb.run.temp_start_energy==33,"retry keeps temp")
	# 20 floor E2E
	var te:=TowerEngine.new(reg,rng); te.start_new_run(1,123); te.run.atk=9999; te.run.hp=99999; te.run.max_hp=99999; te.run.def=9999; te.run.spd=9999
	for f in range(1,21):
		te.run.current_floor=f; te.begin_floor()
		if te.run.phase=="CAMPFIRE": te.campfire(1)
		elif te.run.phase=="BATTLE_PREP":
			te.start_battle(); te.battle_engine.state.enemy_hp=1; te.submit_battle(0)
			if te.run.phase=="LOOT_DRAFT": te.advance_floor()
		elif te.run.phase=="ROUTE_SELECT":
			te.choose_route(0); te.start_battle(); te.battle_engine.state.enemy_hp=1; te.submit_battle(0)
			if te.run.phase=="LOOT_DRAFT": te.advance_floor()
		if te.run.phase=="RUN_VICTORY": break
	print("E2E_END floor",te.run.current_floor," phase",te.run.phase," cur",te.current_enemy_id)
	ck(te.run.current_floor>=20 and te.run.phase=="RUN_VICTORY","20f victory")
	# cleanup
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("TOWER_EVENTS_PASS"); quit(0)
	else: print("TOWER_EVENTS_FAIL"); quit(1)

func _unique(a:Array[int])->int:
	var s:={}
	for x in a:
		s[x]=1
	return s.size()
func _delete(path:String)->void:
	var d:=DirAccess.open(path); if d==null: return
	d.list_dir_begin(); var f:=d.get_next()
	while f!="":
		if d.current_is_dir(): _delete(path.path_join(f))
		else: d.remove(f)
		f=d.get_next()
	d.list_dir_end(); DirAccess.remove_absolute(path)
