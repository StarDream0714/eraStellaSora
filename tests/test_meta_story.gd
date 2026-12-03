extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	var reg:=EraDataRegistry.new(); var rng:=RandomNumberGenerator.new(); rng.seed=9
	var wr:=WhiteRoomSystem.new(reg); var meta:=MetaProfile.new(); var run:=RunState.create(1,1)
	var list:=wr.get_bestiary_list(meta)
	ck(list.size()==24,"bestiary 24")
	var e1:=wr.get_enemy_entry(1,meta)
	ck(str(e1.state)=="UNMET" and bool(e1.greyed_out),"unmet grey")
	ck(int(e1.hp)==264 and int(e1.atk)==36,"unmet panel")
	ck(not bool(e1.rules[0].revealed),"unmet rules hidden")
	meta.record_enemy_met(1); meta.record_enemy_rule(1,0)
	var e2:=wr.get_enemy_entry(1,meta); ck(str(e2.state)=="MET","met state")
	ck(bool(e2.rules[0].revealed) and not bool(e2.rules[1].revealed),"rule reveal")
	meta.unlock_all_enemy_rules(1,2); var e3:=wr.get_enemy_entry(1,meta)
	ck(str(e3.state)=="COMPLETE" and bool(e3.completed),"complete state")
	ck(meta.get_fully_seen_enemy_count(reg.enemies())>=1,"fully count")
	# departure
	meta.unlock_all_enemy_rules(2,2); meta.unlock_all_enemy_rules(3,2); meta.unlock_all_enemy_rules(4,2)
	run.coins=0; run.mem_sealed=false; wr.prepare_departure(run,meta)
	ck(run.coins==200,"departure 4*50")
	run.mem_sealed=true; run.coins=0; wr.prepare_departure(run,meta); ck(run.coins==0,"sealed 0")
	ck(meta.rift_visited==false,"toggle not rift")
	wr.toggle_memory_seal(run); ck(not run.mem_sealed,"toggle seal")
	# new game isolation/presets
	var tmp:="user://m2b2_%d" % Time.get_ticks_usec(); var sm:=SaveManager.new(tmp)
	meta.rift_visited=true; meta.attempt_count=3; meta.endings_unlocked=["wind_at_summit"]; meta.tactic_presets=[{"name":"p","rules":[]}]
	ck(sm.save_meta(meta),"save meta old"); ck(sm.save_presets(meta),"save presets")
	var fresh:=sm.create_new_game_profile(2)
	ck(fresh.attempt_count==0 and not fresh.rift_visited,"fresh meta clean")
	ck(fresh.enemy_met_ids.is_empty() and fresh.endings_unlocked.is_empty(),"fresh no gallery")
	ck(sm.load_presets().size()==1,"presets shared")
	var fresh2:=sm.load_meta_slot(2); ck(fresh2.attempt_count==0,"meta slot clean")
	# recap
	var rr:=RunState.create(1,1); rr.current_floor=6; var rec=wr.enter_white_room(rr,MetaProfile.new()); ck(str(rec.recap).contains("鼠群暴君"),"recap 105")
	rr.current_floor=13; ck(str(wr._recap(rr)).contains("苍穹领主"),"recap 115")
	rr.current_floor=20; ck(str(wr._recap(rr)).contains("古代巨神兵"),"recap 130")
	rr.current_floor=3; ck(str(wr._recap(rr)).contains("赌局"),"recap normal")
	# truth
	var tm:=MetaProfile.new(); ck(not bool(wr.check_deja_vu(tm).truth),"truth false")
	tm.truth_event_seen=true; ck(not bool(wr.check_deja_vu(tm).triggered),"truth no repeat")
	# endings
	var erun:=RunState.create(1,1); erun.favor=100; erun.had_defeat_or_retry=false; var em=MetaProfile.new()
	var end=wr.resolve_ending(erun,em); ck(str(end.ending_id)=="star_track","ending star")
	ck(str(end.title)=="未曾坠落的星轨","ending title star")
	em.rift_visited=true; var end2=wr.resolve_ending(erun,em); ck(str(end2.ending_id)=="place_to_return","ending place")
	var erun2:=RunState.create(1,1); erun2.favor=20; var end3=wr.resolve_ending(erun2,em); ck(str(end3.ending_id)=="wind_at_summit","ending wind")
	ck(em.endings_unlocked.size()==3,"ending 3 unique")
	# story
	var sr:=StoryRunner.new(reg)
	var kojo:=0; for f in reg.load_table("functions"):
		if bool(f.get("is_kojo",false)): kojo+=1
	ck(kojo==56,"kojo index 56")
	var d:=sr.dispatch_kojo(1,"2","",{})
	ck(d.size()>0,"kojo dispatch nonempty")
	ck(sr.has_function("GENERIC_SCENE_13"),"ending fn wind")
	ck(sr.has_function("GENERIC_SCENE_14"),"ending fn place")
	ck(sr.has_function("GENERIC_SCENE_15"),"ending fn star")
	var steps:=sr.play_all("GENERIC_SCENE_13",{"FLOOR":20,"ATTEMPT":2,"COINS":300})
	ck(steps.size()>0,"ending play wind")
	var steps2:=sr.play_all("GENERIC_SCENE_14",{"FLOOR":20})
	ck(steps2.size()>0,"ending play place")
	var steps3:=sr.play_all("GENERIC_SCENE_15",{"FLOOR":20})
	ck(steps3.size()>0,"ending play star")
	var fmt:=sr.format_text("%CALLNAME:MASTER%带%CALLNAME:TARGET%到{FLOOR}层，{COINS}币",{"COINS":99})
	ck(fmt.contains("魔王") and fmt.contains("菈露") and fmt.contains("99"),"format names/coins")
	ck(not fmt.contains("%CALLNAME"),"format no leak")
	ck(sr.format_text("%NAME%",{"NAME":"测试"})=="测试","format custom")
	# tutorial
	var tut=reg.load_table("tutorial"); ck(tut.chapters.size()==7,"tutorial 7")
	var alltut:=""; var nonempty:=true
	for c in tut.chapters:
		alltut += str(c.title)+" "+" ".join(c.lines)
		if c.lines.is_empty(): nonempty=false
	ck(nonempty,"tutorial nonempty")
	ck(not alltut.contains("%"),"tutorial no half percent")
	# save roundtrip meta/run
	run.mem_sealed=true; sm.save_run(1,run); sm.save_meta(em); var lr=sm.load_run(1); var lm=sm.load_meta()
	ck(lr.mem_sealed and lr.coins==0,"run roundtrip sealed")
	ck(lm.endings_unlocked.size()==3,"meta roundtrip endings")
	# tower bridge
	var tw:=TowerEngine.new(reg,rng); tw.start_new_run(1,4); tw.meta=MetaProfile.new()
	tw.run.current_floor=20; tw.run.hp=tw.run.max_hp; tw.run.atk=9999; tw.run.spd=9999; tw.begin_floor(); tw.start_battle(); tw.battle_engine.state.enemy_hp=1; tw.submit_battle(0)
	ck(tw.run.phase=="RUN_VICTORY","tower victory")
	ck(not tw.last_ending.is_empty(),"tower ending")
	var wrr:=tw.enter_white_room(); ck(int(wrr.attempt)>=1,"tower white room")
	# cleanup
	# extra coverage
	var all_best:=wr.get_bestiary_list(MetaProfile.new()); var unmet_n:=0
	for b in all_best: if str(b.state)=="UNMET": unmet_n+=1
	ck(unmet_n==24,"all unmet initially")
	var e2b:=wr.get_enemy_entry(2,meta); ck(str(e2b.name)=="树树鼠投手","enemy2 name")
	ck(int(e2b.total_rules)==2,"enemy2 rules")
	var sm2:=SaveManager.new(tmp); var pmeta:=MetaProfile.new(); pmeta.tactic_presets=[{"name":"p","rules":[]}]; sm2.save_presets(pmeta); ck(sm2.load_presets().size()==1,"preset global read")
	var fresh3:=sm2.create_new_game_profile(3); ck(fresh3.get_fully_seen_enemy_count(reg.enemies())==0,"fresh bestiary zero")
	ck(tut.chapters[0].title.contains("第一章"),"tutorial title1")
	ck(tut.chapters[6].title.contains("第七章"),"tutorial title7")
	ck(sr.play_all("GENERIC_SCENE_13",{}).size()>0,"story wind replay")
	ck(sr.play_all("GENERIC_SCENE_14",{}).size()>0,"story place replay")
	ck(sr.play_all("GENERIC_SCENE_15",{}).size()>0,"story star replay")
	var d2:=sr.dispatch_kojo(1,"","0",{}); ck(d2.size()>0,"kojo event dispatch")
	var oldm:=MetaProfile.new(); oldm.record_enemy_met(1); oldm.record_enemy_rule(1,0); sm2.save_meta(oldm); var lm2:=sm2.load_meta(); ck(lm2.get_enemy_seen_count(1)==1,"meta seen save")
	var depro=RunState.create(1,1); depro.coins=999; depro.mem_sealed=false; wr.prepare_departure(depro,meta); ck(depro.coins==200,"departure overwrites coins")
	var e105=wr.get_enemy_entry(105,MetaProfile.new()); ck(int(e105.act)==1,"105 act1")
	var e115=wr.get_enemy_entry(115,MetaProfile.new()); ck(int(e115.act)==2,"115 act2")
	var emeta=MetaProfile.new(); emeta.record_enemy_met(1); emeta.record_enemy_rule(1,1); var e1x=wr.get_enemy_entry(1,emeta); ck(not bool(e1x.rules[0].revealed) and bool(e1x.rules[1].revealed),"rule slot reveal")
	ck(str(e1x.rules[1].text)!="1","rule action name")
	var prun2=RunState.create(1,1); prun2.chips={"6":1}; var pmeta2=MetaProfile.new(); pmeta2.tactic_presets=[{"name":"p","rules":[{"enabled":true,"cond1":0,"skill_id":0,"chip_id":6}]}]
	var w2=sm.apply_preset(0,prun2,pmeta2); ck(prun2.gambit_rules[0].chip_id==6 and w2.is_empty(),"preset string chip key")
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("META_STORY_PASS"); quit(0)
	else: print("META_STORY_FAIL"); quit(1)

func _delete(path:String)->void:
	var d:=DirAccess.open(path); if d==null:return
	d.list_dir_begin(); var f:=d.get_next()
	while f!="":
		if d.current_is_dir(): _delete(path.path_join(f))
		else: d.remove(f)
		f=d.get_next()
	d.list_dir_end(); DirAccess.remove_absolute(path)
