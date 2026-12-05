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
	ck(list.size()==30,"bestiary 30")
	var e1:=wr.get_enemy_entry(1,meta)
	ck(str(e1.state)=="UNMET" and bool(e1.greyed_out),"unmet grey")
	ck(int(e1.hp)==409 and int(e1.atk)==55,"unmet panel")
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
	ck(run.coins==160,"departure 4*40")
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
	var rr:=RunState.create(1,1); rr.act_bosses={"1":106,"2":117,"3":131}
	rr.current_floor=6; var rec=wr.enter_white_room(rr,MetaProfile.new()); ck(str(rec.recap).contains("暴躁的重足蟹"),"recap act1 variant")
	rr.current_floor=13; ck(str(wr._recap(rr)).contains("赛尔西亚·疯狂战车"),"recap act2 variant")
	rr.current_floor=20; ck(str(wr._recap(rr)).contains("渊海主宰"),"recap act3 variant")
	rr.act_bosses={}
	rr.current_floor=6; ck(str(wr._recap(rr)).contains("猛进之灵"),"recap act1 fallback")
	rr.current_floor=13; ck(str(wr._recap(rr)).contains("流风美人"),"recap act2 fallback")
	rr.current_floor=20; ck(str(wr._recap(rr)).contains("翠煌之刃"),"recap act3 fallback")
	rr.current_floor=3; ck(str(wr._recap(rr)).contains("赌局"),"recap normal")
	# truth
	var tm:=MetaProfile.new(); ck(not bool(wr.check_deja_vu(tm).truth),"truth false")
	tm.truth_event_seen=true; ck(not bool(wr.check_deja_vu(tm).triggered),"truth no repeat")
	# endings
	var erun:=RunState.create(1,1); erun.favor=100; erun.had_defeat_or_retry=false; var em=MetaProfile.new()
	var end=wr.resolve_ending(erun,em); ck(str(end.ending_id)=="star_track","ending star")
	ck(str(end.title)=="未曾坠落的星轨","ending title star")
	ck(str(end.story_timeline)=="ending_03_special","ending star timeline")
	em.rift_visited=true; var end2=wr.resolve_ending(erun,em); ck(str(end2.ending_id)=="place_to_return","ending place")
	ck(str(end2.story_timeline)=="ending_02_true","ending place timeline")
	var erun2:=RunState.create(1,1); erun2.favor=20; var end3=wr.resolve_ending(erun2,em); ck(str(end3.ending_id)=="wind_at_summit","ending wind")
	ck(str(end3.story_timeline)=="ending_01_normal","ending wind timeline")
	ck(em.endings_unlocked.size()==3,"ending 3 unique")
	# SSOT：记忆馈赠携带状态真值（首次探索 / 携带 / 封存）
	var g_run:=RunState.create(1,1); g_run.mem_sealed=false
	var g_meta:=MetaProfile.new()
	ck(not WhiteRoomSystem.is_carrying_memory_gift(g_run,g_meta),"gift first explore false")
	g_meta.rift_visited=true
	ck(WhiteRoomSystem.is_carrying_memory_gift(g_run,g_meta),"gift carry true")
	g_run.mem_sealed=true
	ck(not WhiteRoomSystem.is_carrying_memory_gift(g_run,g_meta),"gift sealed false")
	# 结局 3 与尝试次数无关：第 2+ 次尝试封存记忆馈赠 + 满好感 + 零战败重试 → star_track
	var s_run:=RunState.create(1,1); s_run.favor=100; s_run.had_defeat_or_retry=false; s_run.mem_sealed=true
	var s_meta:=MetaProfile.new(); s_meta.attempt_count=3; s_meta.rift_visited=true
	var s_end=wr.resolve_ending(s_run,s_meta); ck(str(s_end.ending_id)=="star_track","ending star 2nd+ sealed")
	# 同上但曾战败重试 → place_to_return
	s_run.had_defeat_or_retry=true; var s_end2=wr.resolve_ending(s_run,s_meta); ck(str(s_end2.ending_id)=="place_to_return","ending place had retry")
	# 同上但携带记忆馈赠（mem_sealed=false）→ place_to_return
	s_run.had_defeat_or_retry=false; s_run.mem_sealed=false; var s_end3=wr.resolve_ending(s_run,s_meta); ck(str(s_end3.ending_id)=="place_to_return","ending place carry")
	# story：新版 StoryRunner 按搭档/通用/员工索引全部 63 个 .dtl，零旧 era %CALLNAME
	var sr:=StoryRunner.new(reg)
	var kojo:=0; for f in reg.load_table("functions"):
		if bool(f.get("is_kojo",false)): kojo+=1
	ck(kojo==56,"kojo index 56")
	var all_tl:=sr.list_all_timelines()
	ck(all_tl.size()==63,"story timelines 63")
	var tl_exist:=true; var tl_callname:=false; var tl_var:=false
	for p in all_tl:
		if not FileAccess.file_exists(p): tl_exist=false
		var raw:=FileAccess.get_file_as_string(p)
		if raw.contains("%CALLNAME"): tl_callname=true
		if raw.contains("〔变量〕"): tl_var=true
	ck(tl_exist,"all 63 dtl exist")
	ck(not tl_callname,"all 63 dtl no CALLNAME")
	ck(not tl_var,"all 63 dtl no 〔变量〕")
	ck(sr.get_common_timeline("opening")=="res://story/common/opening.dtl","common opening path")
	ck(sr.get_partner_timeline("laru","bond_lv5")=="res://story/partners/laru/bond_lv5.dtl","partner bond_lv5 path")
	ck(sr.get_partner_timeline("laru","truth_deja_vu")=="res://story/partners/laru/truth_deja_vu.dtl","partner truth path")
	# 4 位新搭档：intro / bond_lv5 / ending_03_special 精确路径与文件存在
	for pid in ["caramel","chitose","natsuka","xiaohe"]:
		for key in ["intro","bond_lv5","ending_03_special"]:
			var expect_path := "res://story/partners/%s/%s.dtl" % [pid,key]
			var got_path := sr.get_partner_timeline(pid,key)
			ck(got_path==expect_path,"partner %s/%s path" % [pid,key])
			ck(FileAccess.file_exists(got_path),"partner %s/%s exists" % [pid,key])
	ck(sr.get_employee_timeline(1,1)=="res://story/common/employees/betty_ch1.dtl","employee betty ch1 path")
	ck(sr.get_employee_timeline(4,3)=="res://story/common/employees/vega_ch3.dtl","employee vega ch3 path")
	var fmt:=sr.format_text("{master_name}带{partner_name}到{floor}层，{coins}币",{"coins":99})
	ck(fmt.contains("魔王") and fmt.contains("菈露") and fmt.contains("1") and fmt.contains("99"),"format modern")
	ck(not fmt.contains("%"),"format no percent")
	var fmt_xiaohe:=sr.format_text("{master_name}与{partner_name}抵达{floor}层",{"partner_name":"小禾"})
	ck(fmt_xiaohe.contains("小禾") and not fmt_xiaohe.contains("菈露"),"format partner xiaohe")
	# tutorial（5 章精简教程）
	var tut=reg.load_table("tutorial"); ck(tut.chapters.size()>=3,"tutorial >=3 chapters")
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
	ck(unmet_n==30,"all unmet initially")
	var e2b:=wr.get_enemy_entry(2,meta); ck(str(e2b.name)=="树树鼠投手","enemy2 name")
	ck(int(e2b.total_rules)==2,"enemy2 rules")
	var sm2:=SaveManager.new(tmp); var pmeta:=MetaProfile.new(); pmeta.tactic_presets=[{"name":"p","rules":[]}]; sm2.save_presets(pmeta); ck(sm2.load_presets().size()==1,"preset global read")
	var fresh3:=sm2.create_new_game_profile(3); ck(fresh3.get_fully_seen_enemy_count(reg.enemies())==0,"fresh bestiary zero")
	ck(tut.chapters[0].title.contains("一"),"tutorial title1")
	ck(tut.chapters[tut.chapters.size()-1].title.contains("六"),"tutorial last title")
	var oldm:=MetaProfile.new(); oldm.record_enemy_met(1); oldm.record_enemy_rule(1,0); sm2.save_meta(oldm); var lm2:=sm2.load_meta(); ck(lm2.get_enemy_seen_count(1)==1,"meta seen save")
	var depro=RunState.create(1,1); depro.coins=999; depro.mem_sealed=false; wr.prepare_departure(depro,meta); ck(depro.coins==160,"departure overwrites coins")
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
