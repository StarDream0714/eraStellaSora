extends SceneTree

var n: int = 0
var fail: Array[String] = []
func ck(ok: bool, msg: String) -> void:
	n += 1
	if not ok: fail.append(msg); print("FAIL ", msg)

class BrokenMetaSave extends SaveManager:
	func save_meta_slot(_slot: int, _meta: MetaProfile) -> bool: return false

func _initialize() -> void:
	var reg := EraDataRegistry.new()
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	var run := RunState.create(7, 1)
	ck(run.current_floor==1 and run.act==1, "run init floor")
	ck(run.hp==410 and run.max_hp==410 and run.atk==47 and run.def==11 and run.spd==11 and run.en_max==185, "run init stats")
	ck(run.gambit_rules.size()==8, "run 8 rules")
	ck(run.gambit_rules[0].enabled and not run.gambit_rules[4].enabled, "default enabled")
	run.potentials["3"]=1; run.chips["1"]=2; run.coins=999; run.favor=60; run.recalc_bond()
	var roundtrip := RunState.from_dict(run.to_dict())
	ck(roundtrip.favor==60 and roundtrip.bond_lv==3, "run roundtrip favor")
	ck(int(roundtrip.potentials["3"])==1 and int(roundtrip.chips["1"])==2, "run roundtrip build")
	ck(roundtrip.gambit_rules.size()==8, "roundtrip rules")
	var meta := MetaProfile.new(); meta.record_enemy_met(2); meta.record_enemy_rule(2,0); meta.record_enemy_rule(2,1)
	ck(meta.get_enemy_seen_count(2)==2, "meta seen count")
	meta.unlock_all_enemy_rules(2,2); ck(meta.get_fully_seen_enemy_count(reg.enemies())>=1, "meta fully seen")
	var m2 := MetaProfile.from_dict(meta.to_dict()); ck(m2.get_enemy_seen_count(2)==2, "meta roundtrip")
	# save
	var tmp := "user://dsh_test_saves_%d" % Time.get_ticks_usec()
	var sm := SaveManager.new(tmp)
	run.coins=321; run.spirit_buy_counts["0"]=2; run.mem_sealed=true
	ck(sm.save_run(1,run), "save run")
	var sr := sm.load_run(1)
	ck(sr != null and sr.coins==321 and sr.mem_sealed, "load run")
	ck(sm.save_meta(meta), "save meta")
	var smeta := sm.load_meta(); ck(smeta != null and smeta.get_enemy_seen_count(2)==2, "load meta")
	var pair := MetaProfile.new()
	ck(sm.save_slot(3, run, pair), "seed pair")
	pair.attempt_count += 1; sr.coins += 50
	ck(not BrokenMetaSave.new(tmp).save_slot(3, sr, pair), "metadata failure reported")
	var reopened := SaveManager.new(tmp)
	ck(reopened.load_run(3).coins == 321 and reopened.load_meta_slot(3).attempt_count == pair.attempt_count - 1, "reopen retains previous pair")
	ck(reopened.save_slot(3, sr, pair) and sm.load_run(3).coins == 371 and sm.load_meta_slot(3).attempt_count == pair.attempt_count, "retry commits both")
	# preset degrade
	var prun := RunState.create(1,1); prun.unlocked_extra_skills=[13]; prun.chips={"1":1}
	meta.tactic_presets=[{"name":"p","rules":[{"enabled":true,"cond1":0,"skill_id":14,"chip_id":1},{"enabled":true,"cond1":0,"skill_id":1,"chip_id":1}]}]
	var warns := sm.apply_preset(0,prun,meta)
	ck(prun.gambit_rules[0].skill_id==0 and prun.gambit_rules[1].skill_id==1, "preset extra downgrade")
	ck(warns.size()>=2, "preset warnings")
	# draft
	var rd := RewardDraft.new(reg,rng)
	var drun := RunState.create(1,1); drun.potentials["0"]=1
	var core := rd.draft_core_potentials(drun); ck(not core.has(0) and not core.has(1) and not core.has(2), "core mutex")
	var coreg:Array[int]=[]
	for cid in core:
		for pp in reg.potentials():
			if int(pp.id)==cid: coreg.append(int(pp.mutex_group))
	ck(coreg.size()==3 and _unique_int(coreg)==1,"core draft same skill group")
	var gen := rd.draft_general_potentials(drun); ck(gen.size()==3 and gen[0]>=12, "general draft")
	drun.potentials["12"]=3; var gen2 := rd.draft_general_potentials(drun); ck(not gen2.has(12), "general lv3 out")
	var chips := rd.draft_chips(drun); ck(not chips.has(2), "bond chip excluded")
	drun.chips["1"]=3; var chips2 := rd.draft_chips(drun); ck(not chips2.has(1), "chip max out")
	var ex := rd.draft_extra_skills(drun); ck(not ex.has(16) and not ex.has(17), "bond skills excluded")
	drun.unlocked_extra_skills.append(13); ck(not rd.draft_extra_skills(drun).has(13), "extra learned out")
	drun.coins=0; ck(not bool(rd.refresh_draft(drun,[], "core")["ok"]), "refresh no coin")
	# refresh core: one skill group, different from the previous one
	drun.coins=500
	var rcore := rd.refresh_draft(drun, core, "core")
	ck(bool(rcore.ok) == true, "refresh core ok")
	ck(drun.coins == 380, "refresh core cost")
	var rcore_items: Array = rcore["items"]
	var rcoreg: Array[int] = []
	for rcid in rcore_items:
		for pp in reg.potentials():
			if int(pp.id)==int(rcid): rcoreg.append(int(pp.mutex_group))
	ck(rcoreg.size()==3 and _unique_int(rcoreg)==1 and rcoreg[0]!=coreg[0], "refresh core same group different")
	# mark 3 of 4 core groups owned -> only group 3 [9,10,11] remains
	drun.potentials["0"]=1; drun.potentials["3"]=1; drun.potentials["6"]=1
	var last_core := rd.draft_core_potentials(drun)
	var expect_core: Array[int] = [9, 10, 11]
	ck(last_core == expect_core, "last core group3")
	var coins_before := drun.coins
	var res := rd.refresh_draft(drun, last_core, "core")
	ck(not bool(res.ok), "refresh no alternative fails")
	ck(str(res.error) == "no_alternative_group", "refresh no alternative error")
	ck(drun.coins == coins_before, "refresh no alternative no coin")
	drun.coins=120; ck(bool(rd.refresh_draft(drun,[], "core")["ok"]) and drun.coins==0, "refresh cost")
	# shop
	var sdrun := RunState.create(1,1); sdrun.coins=5000; sdrun.favor=19
	var shop := ShopSystem.new(reg); var sess := shop.begin_session(sdrun)
	ck(shop.discount_pct==100, "shop base discount")
	ck(bool(sess.buy_item(1)["ok"]) and sdrun.coins==4400, "buy item 600")
	ck(not bool(sess.buy_item(1)["ok"]), "item limit1")
	ck(bool(sess.buy_item(4)["ok"]) and sdrun.favor==31 and sdrun.bond_lv==1, "gift favor/bond")
	sdrun.potentials["25"]=1; shop.refresh_discount(); ck(shop.discount_pct==85, "poxia 85")
	sdrun.employee_ult_id=2; shop.refresh_discount(); ck(shop.discount_pct==75, "poxia 75")
	var sp1:=sess.buy_spirit(0); ck(bool(sp1["ok"]) and sdrun.max_hp==470, "spirit hp")
	var p1:=int(sp1["price"]); var sp2:=sess.buy_spirit(0); ck(p1 == 56 and int(sp2["price"]) == 75, "spirit price step")
	ck(not bool(sess.buy_spirit(0)["ok"]), "spirit limit2")
	var base_def := sdrun.def; var base_crit := sdrun.crit; var base_critdmg := sdrun.critdmg
	var sp_def := sess.buy_spirit(2); ck(bool(sp_def["ok"]) and sdrun.def == base_def + 6, "spirit def +6")
	var sp_crit := sess.buy_spirit(4); ck(bool(sp_crit["ok"]) and sdrun.crit == base_crit + 4, "spirit crit +4")
	var sp_critdmg := sess.buy_spirit(5); ck(bool(sp_critdmg["ok"]) and sdrun.critdmg == base_critdmg + 15, "spirit critdmg +15")
	var before_sp:=int(sdrun.spirit_buy_counts["0"]); ck(bool(sess.reset_stock()["ok"]) and int(sdrun.spirit_buy_counts["0"])==before_sp, "reset keeps counts")
	sdrun.shop_reset_used=3; ck(not bool(sess.reset_stock()["ok"]), "reset limit3")
	# tower
	var tower := TowerEngine.new(reg,rng); tower.start_new_run(1,9)
	ck(tower.run.current_floor==1 and tower.run.phase=="ROUTE_SELECT", "tower start")
	ck(tower.get_next_fixed_floor_text(1)=="5F 营火休整", "fixed text 5")
	ck(tower.get_next_fixed_floor_text(5)=="6F 首领战", "fixed text 6")
	ck(tower.get_next_fixed_floor_text(12)=="13F 首领战", "fixed text 13")
	ck(tower.get_next_fixed_floor_text(19)=="20F 首领战", "fixed text 20")
	tower.begin_floor(); ck(tower.run.phase=="BATTLE_PREP" and tower.current_enemy_id>=1 and tower.current_enemy_id<=5, "1F prep")
	tower.start_battle(); ck(tower.run.phase=="IN_BATTLE", "battle start")
	tower.battle_engine.state.enemy_hp=1
	tower.submit_battle(0); ck(tower.run.phase=="LOOT_DRAFT" and tower.pending_rewards.has("core"), "1F core reward")
	var core2:=tower.draft.draft_core_potentials(tower.run); ck(core2.size()==3, "post core draft")
	tower.run.current_floor=5; tower.begin_floor(); ck(tower.run.phase=="CAMPFIRE", "5F camp")
	var hp0:=tower.run.hp; tower.campfire(1); ck(tower.run.hp>=hp0, "camp heal")
	var fav0:=tower.run.favor; tower.campfire(3); ck(tower.run.favor==fav0+15 and tower.run.temp_dmg_bonus_pct==15, "camp talk")
	var ev=tower.add_favor(60); ck(tower.run.bond_lv>=3 and tower.run.unlocked_extra_skills.has(16) and tower.run.unlocked_extra_skills.has(17), "bond unlock skills")
	tower.add_favor(40); ck(int(tower.run.chips.get("2",0))>=1, "lv5 chip")
	# 6F boss favor
	tower.run.current_floor=6; tower.run.phase="BATTLE_PREP"; tower.current_enemy_id=tower.run.get_act_boss(1); tower.meta=MetaProfile.new(); tower.run.hp=300; tower.run.favor=0; tower.run.bond_lv=0
	tower.start_battle(); tower.battle_engine.state.enemy_hp=1; tower.submit_battle(0)
	ck(tower.run.favor==10, "6F boss favor10")
	# 6F/13F/20F 首领判定按抽选变体池
	var boss_pools := {1:[105,106,107],2:[115,116,117],3:[130,131,132]}
	for act in [1,2,3]:
		ck((boss_pools[act] as Array).has(tower.run.get_act_boss(act)), "act %d boss in variant pool" % act)
	tower.run.act_bosses={"1":106,"2":117,"3":132}
	tower.run.current_floor=6; tower.run.phase="ROUTE_SELECT"; tower.begin_floor(); ck(tower.current_enemy_id==106, "6F uses act1 variant")
	tower.run.current_floor=13; tower.run.phase="ROUTE_SELECT"; tower.begin_floor(); ck(tower.current_enemy_id==117, "13F uses act2 variant")
	tower.run.current_floor=20; tower.run.phase="ROUTE_SELECT"; tower.begin_floor(); ck(tower.current_enemy_id==132, "20F uses act3 variant")
	# defeat/retry
	tower.run.current_floor=7; tower.run.hp=300; tower.run.phase="BATTLE_PREP"; tower.current_enemy_id=21
	tower.start_battle(); tower.pre_battle_hp=250; tower.run.hp=250; tower.battle_engine.state.player_hp=1; tower.battle_engine.state.phase="DEFEAT"; tower._finish_battle()
	ck(tower.run.phase=="BATTLE_DEFEAT" and tower.run.had_defeat_or_retry, "defeat state")
	tower.retry_battle(); ck(tower.run.phase=="BATTLE_PREP" and tower.run.hp==250, "retry hp")
	tower.abandon_run(); ck(tower.run.phase=="RUN_FAILED", "abandon")
	ck(tower.act_for_floor(7)==2 and tower.act_for_floor(14)==3, "acts")
	ck(reg.potentials().size()==28 and reg.enemies().size()==30, "data registry")
	# cleanup
	var da := DirAccess.open("user://")
	# best effort recursive delete
	_delete_dir(tmp)
	var route := TowerEngine.new(reg,rng); route.start_new_run(1,3); route.begin_floor(); ck(route.route_options.size()==3, "route 3 options")
	ck(route.meta.get_enemy_seen_count(route.current_enemy_id)>=0, "meta bridge")
	var clean := SaveManager.new(tmp); ck(clean.load_run(99)==null, "missing slot null")
	# v0.9.9 Phase A: mirror safe fail keeps had_defeat_or_retry + current act pool
	var mreg := EraDataRegistry.new()
	var mrng := RandomNumberGenerator.new(); mrng.seed = 11
	var mtw := TowerEngine.new(mreg, mrng)
	mtw.start_new_run(4, 11, "laru")
	mtw.meta = MetaProfile.new()
	mtw.meta.record_enemy_met(23)
	mtw.run.act = 2; mtw.run.phase = "EMPLOYEE_ACTIVE"; mtw.run.had_defeat_or_retry = true
	var mres := mtw.choose_employee_option(1)
	ck(bool(mres.get("ok", false)) and bool(mres.get("mirror", false)) and mtw.current_enemy_id == 23 and mtw.run.phase == "BATTLE_PREP", "mirror picks met enemy in current act pool")
	ck(mtw.run.had_defeat_or_retry, "mirror prep keeps prior defeat flag")
	var mfall := TowerEngine.new(mreg, mrng); mfall.start_new_run(4, 11, "laru"); mfall.meta = MetaProfile.new()
	mfall.run.act = 3; mfall.run.phase = "EMPLOYEE_ACTIVE"; mfall.choose_employee_option(1)
	ck(mfall.current_enemy_id == 41, "mirror falls back to first enemy of current act pool")
	mtw.run.hp = 50; mtw.pre_battle_hp = 50; mtw.start_battle()
	mtw.battle_engine.state.phase = "DEFEAT"; mtw._finish_battle()
	ck(mtw.run.phase == "ROUTE_SELECT" and mtw.run.hp == 50 and not mtw.run.is_mirror_battle and mtw.run.had_defeat_or_retry, "mirror safe fail preserves prior had_defeat_or_retry")
	# v0.9.9 Phase A: ShopSession stock serialization roundtrip
	var ss_run := RunState.create(1, 1); ss_run.coins = 5000
	var ss_shop := ShopSystem.new(mreg); var ss_a := ss_shop.begin_session(ss_run)
	ss_a.buy_item(1); ss_a.buy_spirit(0)
	var ss_rt = JSON.parse_string(JSON.stringify(ss_a.to_dict()))
	var ss_b := ss_shop.begin_session(ss_run); ss_b.apply_dict(ss_rt)
	ck(int(ss_b.item_stock[1]) == 0 and int(ss_b.spirit_stock[0]) == 1, "shop session stock roundtrip")
	var ss_c := ss_shop.begin_session(ss_run); ss_c.apply_dict({"item_stock": {"2": 0}})
	ck(int(ss_c.item_stock[2]) == 0 and int(ss_c.item_stock[1]) == 1 and int(ss_c.spirit_stock[1]) == 2, "shop session apply keeps missing defaults")
	ck(route.run.equipped_extra_skills.size()==4, "equip 4 slots")
	_delete_dir(tmp)
	print("CHECKS ", n, " FAILURES ", fail.size())
	if fail.is_empty(): print("TOWER_CORE_PASS"); quit(0)
	else: print("TOWER_CORE_FAIL"); quit(1)

func _unique_int(a:Array[int])->int:
	var s:={}
	for x in a: s[x]=1
	return s.size()

func _delete_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if d.current_is_dir(): _delete_dir(path.path_join(f))
		else: d.remove(f)
		f = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)
