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
	ck(_first_act(reg), "first act checks completed")
	# cleanup
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("TOWER_EVENTS_PASS"); quit(0)
	else: print("TOWER_EVENTS_FAIL"); quit(1)

func _first_act(reg: EraDataRegistry) -> bool:
	for eid in [105,106,107,115,130]:
		var t := TowerEngine.new(reg, RandomNumberGenerator.new())
		var r := t.start_new_run(1, 29)
		r.current_floor = 5 if eid < 110 else (12 if eid < 120 else 19)
		t.begin_floor(); r.act_bosses[str(r.act)] = eid
		r.hp = 168; r.max_hp = 530; r.favor = 88; r.recalc_bond()
		r.spd = int(reg.enemy_by_id(eid).spd)
		var before := t.rng.state
		var preview := t.camp_preview()
		ck(preview.boss == eid and preview.order.player_first and preview.heal == 185, "boss speed tie and healing %d" % eid)
		ck(t.rng.state == before and t.meta.enemy_met_ids.is_empty() and preview.known.is_empty(), "preview read-only %d" % eid)
		t.meta.record_enemy_rule(eid, 1)
		t.meta = MetaProfile.from_dict(JSON.parse_string(JSON.stringify(t.meta.to_dict())))
		ck(t.camp_preview().known == [1] and t.meta.enemy_met_ids.is_empty(), "only saved intelligence")
		t.campfire(3); t.advance_floor(); t.start_battle()
		ck(r.favor == preview.talk.favor and r.bond_lv == 5 and t.current_enemy_id == eid and t.battle_engine.state.command_points == 2, "camp forecast matches entry")
	var tw := TowerEngine.new(reg, RandomNumberGenerator.new())
	var run := tw.start_new_run(2, 47)
	run.current_floor = 5; tw.begin_floor()
	ck(not tw.campfire(1).ok and run.phase == "CAMPFIRE", "full HP cannot waste camp")
	run.favor=12; run.recalc_bond()
	ck(tw.camp_preview().talk.level == 1 and tw.camp_preview().talk.remaining == 13, "12 to 27")
	ck(tw.shop.storefront(run).affordable.is_empty() and tw.shop_session == null, "no money window shopping does not create stock")
	run.coins = 600; run.spirit_buy_counts["3"] = 1
	var s := tw.shop.begin_session(run)
	var offer := tw.shop.spirit_offer(run,reg.economy().spirits[3])
	ck(s.buy_spirit(3).price == offer.price and run.spd == offer.after and s.buy_spirit(3).price == offer.next, "discounted next price and stat")
	for mode in ["shop","event","story_v1"]:
		tw.second_floor = mode
		run.current_floor = 2; tw.begin_floor()
		var ctx := tw.export_context()
		tw.second_floor = "shop" if mode != "shop" else "story_v1"
		tw.import_context(ctx)
		tw.choose_route(2)
		ck(run.phase == ("SHOP" if mode == "shop" else "EVENT_ACTIVE"), "saved floor wins over build setting")
		if mode == "story_v1": ck(tw.current_event_id in [1,5,9], "story pool")
	var story := tw.export_context()
	tw.current_event_id=5; run.coins=149
	ck(not tw.choose_event_option(3).ok and run.coins==149, "cost rejected")
	run.coins=150
	ck(not tw.choose_event_option(0).ok and not tw.choose_event_option(2, "reboot").ok and run.coins==150, "invalid and stale choice")
	for id in range(12,24): run.potentials[str(id)] = 3
	ck(not tw.choose_event_option(3).ok and run.coins==150, "no pool no charge")
	run.potentials.clear()
	ck(tw.choose_event_option(3, "reboot").ok and run.coins==0 and tw.current_draft_kind in ["general","chip"] and not tw.choose_event_option(3).ok, "valid payment once")
	story.erase("event_version"); story.current_event_id=5; tw.import_context(story)
	run.phase="EVENT_ACTIVE"; run.coins=150
	ck(tw.choose_event_option(1).ok and run.coins==0, "v0.9.9 vending price remains on old option 1")
	for id in [1,5,9]:
		for opt in reg.event_by_id(id).story_v1.options:
			var test := TowerEngine.new(reg, RandomNumberGenerator.new())
			var r := test.start_new_run(1, 42)
			r.current_floor=2; r.phase="EVENT_ACTIVE"; r.coins=150; r.hp=100; r.favor=10
			test.event_version="story_v1"; test.current_event_id=id
			var data: Array = reg.event_by_id(id).story_v1.options
			var result := test.choose_event_option(data.find(opt)+1,opt.key)
			ck(result.ok and r.hp == 100 + r.max_hp * int(opt.get("heal_pct",0))/100 - int(opt.get("loss_pct",0)) and r.favor == 10 + int(opt.get("favor",0)) and r.coins == 150 + int(opt.get("coins",0)) - int(opt.get("cost",0)), "choice %s" % opt.key)
			if opt.has("favor"): ck(r.unlocked_extra_skills.count(16)==1, "bond reward once")
			if opt.has("echo"):
				r.current_floor=5
				ck(test.event_system.camp_echo(RunState.from_dict(r.to_dict()))==opt.echo, "personal camp echo")
				r.current_floor=12
				ck(test.event_system.camp_echo(r)=="", "no repeat next camp")
			if opt.has("energy"):
				r.current_floor=6; test.begin_floor(); test.start_battle()
				ck(test.battle_engine.state.player_energy==opt.energy and r.energy_source!="", "start energy carries to boss")
				test.battle_engine.state.phase="DEFEAT"; test._finish_battle(); test.retry_battle(); test.start_battle()
				ck(test.battle_engine.state.player_energy==opt.energy, "retry no stacking")
				test.battle_engine.state.phase="VICTORY"; test._finish_battle()
				ck(r.temp_start_energy==0 and r.energy_source=="", "energy spent once")
	return true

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
