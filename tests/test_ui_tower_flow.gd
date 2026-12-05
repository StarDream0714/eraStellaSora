extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	for p in ["res://src/scenes/components/story_overlay.tscn","res://src/scenes/shop_view.tscn","res://src/scenes/campfire_view.tscn","res://src/scenes/event_view.tscn","res://src/scenes/employee_view.tscn"]:
		var ps=load(p); ck(ps!=null,"load %s"%p); if ps: var i=ps.instantiate(); ck(i!=null,"inst %s"%p); i.queue_free()
	var tmp_save := "user://r4_ui_tower_flow_%d" % Time.get_ticks_usec()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	var c:GameController=main
	c.save_manager = SaveManager.new(tmp_save)
	c.start_new_game(1)
	# story overlay（轻量纯文本弹窗，零 %CALLNAME）
	var so=load("res://src/scenes/components/story_overlay.tscn").instantiate(); c.page_root.add_child(so); so.setup(c)
	var lines: Array[String] = ["{master_name}与{partner_name}","第二行"]
	so.play_lines("测试",lines,"解锁")
	ck(so.steps.size()==2,"story 2 steps")
	ck(str(so.steps[0].text).contains("魔王") and str(so.steps[0].text).contains("菈露"),"story modern format")
	so.advance(); ck(so.cursor==1,"story advance")
	so.skip_all(); ck(not so.visible,"story skip")
	ck(so.completed,"story callback")
	# shop
	c.run.coins=5000; c.run.current_floor=2; c.run.phase="SHOP"; c.tower.shop_session=c.tower.shop.begin_session(c.run)
	c.show_shop(); ck(c.page_root.get_child_count()>0,"shop page")
	var shop_view: Node = c.shell.find_child("ShopView", true, false)
	ck(shop_view != null and shop_view.find_child("ItemPriceBadge", true, false) != null, "shop item price badge present")
	ck(shop_view != null and shop_view.find_child("SpiritPriceBadge", true, false) != null, "shop spirit price badge present")
	ck(c.bgm.current_track=="shop","shop bgm active")
	c.show_gambit_editor()
	ck(c.bgm.current_track=="shop","gambit editor keeps shop bgm")
	c.continue_floor()
	ck(c.bgm.current_track=="shop","continue floor keeps shop bgm")
	c.run.potentials["25"]=1; ck(c.shop_discount_text().contains("85"),"shop 85")
	ck(c.shop_item_price(1)==510,"shop item 85 price")
	c.run.employee_ult_id=2; ck(c.shop_discount_text().contains("75"),"shop 75")
	var old_hp=c.run.max_hp; var sp=c.buy_spirit(0); ck(bool(sp.ok) and c.run.max_hp==old_hp+60,"shop spirit")
	var shop_page=c.page_root.get_child(0); ck(shop_page.has_method("setup"),"shop rebuild")
	# chip buy -> loot -> return shop
	c.run.coins=5000; var before_floor=c.run.current_floor
	var buy=c.buy_shop_item(2)
	ck(bool(buy.ok) and c.shell.find_child("LootDraft",true,false)!=null,"chip loot page")
	var opts=c.loot_options(); ck(opts.size()>0,"chip options")
	c.confirm_loot(opts[0]); ck(c.run.current_floor==before_floor and c.shell.find_child("ShopView",true,false)!=null,"loot return shop no floor")
	# gift favor must NOT re-trigger bond story on next battle turn!
	c.run.favor=19; c.run.bond_lv=0; var gift=c.buy_shop_item(4); ck(bool(gift.ok) and c.run.favor==31,"gift favor")
	ck(c.tower.last_favor_events.is_empty(), "gift favor consumed last_favor_events so battle will not replay it")
	# reset
	var steps=c.run.spirit_buy_counts.get("0",0); c.run.coins=5000; var rs=c.reset_shop(); ck(bool(rs.ok) and c.run.spirit_buy_counts.get("0",0)==steps,"reset keeps steps")
	c.run.shop_reset_used=3; var rs2=c.reset_shop(); ck(not bool(rs2.ok),"reset limit4")
	# campfire
	c.run.hp=100; c.run.max_hp=300; c.run.phase="CAMPFIRE"; c.show_campfire(); c.campfire_action(1); ck(c.run.hp==205,"camp heal 35%")
	c.leave_shop(); ck(c.run.current_floor>before_floor,"leave shop advance")
	# event
	c.run.current_floor=2; c.run.phase="EVENT_ACTIVE"; c.tower.current_event_id=0; c.run.coins=0; c.show_event(); ck(c.page_root.get_child_count()>0,"event page")
	var er=c.event_action(1); ck(not bool(er.get("ok",true)),"event insufficient")
	c.run.coins=500; c.tower.current_event_id=0; er=c.event_action(1); ck(bool(er.get("ok",false)),"event success")
	# event draft
	c.run.phase="EVENT_ACTIVE"; c.tower.current_event_id=1; c.tower.current_draft_kind=""; var evd=c.event_action(2)
	ck(c.shell.find_child("LootDraft",true,false)!=null,"event draft page")
	# campfire talk temp
	c.run.phase="CAMPFIRE"; c.run.favor=40; c.campfire_action(3); ck(c.run.temp_dmg_bonus_pct==15,"camp talk temp")
	# employee
	c.run.phase="EMPLOYEE_ACTIVE"; c.run.selected_employee_id=1; c.run.employee_step=0; c.tower.current_event_id=-1; c.tower.employee_system.enter(c.run,c.tower.meta); c.show_employee(); ck(c.page_root.get_child_count()>0,"employee page")
	var er2=c.employee_action(1); ck(bool(er2.get("ok",false)),"employee option")
	# employee ch3 ult popup
	c.run.phase="EMPLOYEE_ACTIVE"; c.run.selected_employee_id=1; c.run.employee_step=3; c.run.employee_ult_id=0; c.tower.current_draft_kind=""
	var er3:=c.employee_action(1)
	ck(int(er3.get("ult_unlocked",0))==1 and c.run.employee_ult_id==1,"employee ch3 ult_unlocked")
	var emp_ov: Node = c.page_root.find_child("EmployeeUltOverlay", true, false)
	ck(emp_ov != null, "employee ult overlay appears")
	ck(_has_label_text(emp_ov, "员工绝技解锁"), "employee ult title present")
	ck(_has_label_text(emp_ov, "纯白护佑"), "employee ult name present")
	var emp_close = emp_ov.find_child("EmployeeUltCloseBtn", true, false) if emp_ov != null else null
	ck(emp_close != null, "employee ult close button exists")
	if emp_close != null:
		emp_close.pressed.emit()
	await process_frame
	await process_frame
	ck(c.page_root.find_child("EmployeeUltOverlay", true, false) == null, "employee ult overlay clears after closing")
	# mirror fail
	c.run.phase="EMPLOYEE_ACTIVE"; c.run.selected_employee_id=4; c.run.is_mirror_battle=true; c.run.hp=50; c.tower.pre_battle_hp=50; c.run.phase="BATTLE_PREP"; c.tower.current_enemy_id=1; c.start_battle(); c.battle.state.phase="DEFEAT"; c.tower._finish_battle(); ck(c.run.hp==50 and not c.run.had_defeat_or_retry,"mirror safe")
	# retry must keep the tower shell and its HUD alive
	c.run.phase="BATTLE_DEFEAT"
	c.retry_battle()
	ck(c.shell!=null and is_instance_valid(c.shell),"retry keeps shell")
	ck(c.shell.find_child("TowerHUD",true,false)!=null,"retry keeps TowerHUD")
	# placeholders removed
	var route_text=FileAccess.get_file_as_string("res://src/scenes/route_view.gd")
	ck(not route_text.contains("M3-C"),"no route placeholder")
	ck(not route_text.contains("建设中"),"no construction placeholder")
	# temp labels
	c.run.temp_start_energy=40; c.open_prep(); ck(c.run.temp_start_energy==40,"temp energy prep")
	var prep_view: Node = c.shell.find_child("BattlePrep", true, false)
	ck(prep_view != null, "battle prep view present for card checks")
	if prep_view != null:
		for i in range(8):
			ck(prep_view.find_child("PlayerRuleCard%d" % (i + 1), true, false) != null, "player rule card %d present" % (i + 1))
		ck(prep_view.find_child("EnemyDefaultRuleCard", true, false) != null, "enemy default rule card present")
	ck(c.run.phase!="RUN_FAILED","not failed")
	ck(c.run.bond_lv>=1,"gift bond lv1")
	ck(c.run.shop_reset_used==3,"reset used3")
	c.run.phase="CAMPFIRE"; var cp:=c.tower.campfire(2); ck(bool(cp.ok) and str(cp.kind)=="draft","camp draft")
	c.run.coins=0; var fail_ev=c.tower.event_system.apply(c.run,0,1,c.tower); ck(not bool(fail_ev.ok),"event insufficient backend")
	var f0=c.run.current_floor; c.tower.pending_rewards=["potential","chip"]; c.tower.current_draft_kind=""; c.manual_draft_kind=""; c.show_loot()
	var o1=c.loot_options(); c.confirm_loot(o1[0]); ck(c.tower.pending_rewards.size()==1 and c.shell.find_child("LootDraft",true,false)!=null,"loot queue second")
	var o2=c.loot_options(); c.confirm_loot(o2[0]); ck(c.run.current_floor==f0+1,"loot queue advance")
	# tutorial modal keeps page
	c.open_prep(); var before_children=c.page_root.get_child_count(); c.show_tutorial(); ck(c.page_root.get_child_count()==before_children+1,"tutorial modal add"); c.page_root.get_child(c.page_root.get_child_count()-1).queue_free()
	# draft titles must resolve real data names (anti-regression)
	c.manual_draft_kind="extra"
	var ld_extra: Variant = load("res://src/scenes/loot_draft_view.tscn").instantiate()
	ld_extra.set("c", c)
	ck(str(ld_extra.call("_title", 19))=="震荡破韧","extra draft title 19 real skill")
	ck(str(ld_extra.call("_title", 13))=="破甲斩击","extra draft title 13 real skill")
	ld_extra.free()
	c.manual_draft_kind="chip"
	var ld_chip: Variant = load("res://src/scenes/loot_draft_view.tscn").instantiate()
	ld_chip.set("c", c)
	ck(str(ld_chip.call("_title", 1))=="刀与斧的铮鸣","chip draft title 1 real chip")
	ld_chip.free()
	c.manual_draft_kind=""
	# core potential #0: confirm vs skip -1
	c.shop_return=false
	c.tower.current_draft_kind=""
	c.run.potentials.erase("0")
	c.manual_draft_kind="core"
	var pr_skip: Array[String] = ["core", "core"]
	c.tower.pending_rewards=pr_skip
	var skip_ok: bool = c.confirm_loot(-1)
	ck(skip_ok and int(c.run.potentials.get("0", 0))==0,"core skip no grant #0")
	c.tower.current_draft_kind=""
	c.run.potentials.erase("0")
	c.manual_draft_kind="core"
	var pr_take: Array[String] = ["core", "core"]
	c.tower.pending_rewards=pr_take
	var take_ok: bool = c.confirm_loot(0)
	ck(take_ok and int(c.run.potentials.get("0", 0))==1,"core confirm grants #0")
	c.manual_draft_kind=""
	# 6F boss -> 7F random event must advance to 8F ROUTE_SELECT, NOT replay 6F battle/rewards
	c.run.hp = c.run.max_hp
	c.run.current_floor = 6
	c.tower.begin_floor()
	ck(c.run.phase == "BATTLE_PREP" and c.tower.current_enemy_id in [105, 106, 107], "6F boss prep")
	c.start_battle()
	c.battle.state.player_spd = 99
	c.battle.state.enemy_hp = 1
	c.submit_command(9)
	ck(c.run.phase == "LOOT_DRAFT" and int(c.tower.last_victory_summary.get("coins_gained", 0)) > 0, "6F skip battle shows victory summary")
	ck(c.current_battle_view != null and is_instance_valid(c.current_battle_view) and bool(c.current_battle_view.get("_overlay_shown")), "victory overlay shown on battle view")
	while not c.tower.pending_rewards.is_empty():
		var lopts := c.loot_options()
		c.confirm_loot(lopts[0] if not lopts.is_empty() else -1)
	ck(c.run.current_floor == 7 and c.run.phase == "ROUTE_SELECT", "after 6F loot at 7F route")
	c.run.phase = "EVENT_ACTIVE"
	c.tower.current_event_id = 0
	c.run.coins = 500
	var ev_after_6f := c.event_action(3)
	ck(bool(ev_after_6f.get("ok", false)) and c.run.current_floor == 8 and c.run.phase == "ROUTE_SELECT", "7F event advances to 8F route")
	ck(c.shell.find_child("RouteView", true, false) != null and c.shell.find_child("BattlePrep", true, false) == null, "7F event shows route view not 6F battle prep")
	# Maou command impact logging (attack +60%, defend -50%, dodge +50en)
	var be := BattleEngine.new()
	be.start_battle({"enemy_id": 1, "seed": 42, "rules": [{"enabled": true, "cond1": 0, "skill_id": 0}], "player_spd": 99, "command_points": 3})
	be.submit_command(3)
	var atk_logged := false
	for ev in be.state.battle_log:
		if ev.format().contains("攻击指令生效 +60％"): atk_logged = true
	ck(atk_logged, "attack command +60% logged on skill")
	var be2 := BattleEngine.new()
	be2.start_battle({"enemy_id": 1, "seed": 42, "rules": [{"enabled": true, "cond1": 0, "skill_id": 0}], "player_spd": 1, "command_points": 3})
	be2.submit_command(1)
	var def_logged := false
	for ev in be2.state.battle_log:
		if ev.format().contains("防御指令减伤50％"): def_logged = true
	ck(def_logged, "defend command 50% reduction logged")
	var be3 := BattleEngine.new()
	be3.start_battle({"enemy_id": 1, "seed": 42, "rules": [{"enabled": true, "cond1": 0, "skill_id": 0}], "player_spd": 1, "command_points": 3})
	be3.submit_command(2)
	var dodge_logged := false
	for ev in be3.state.battle_log:
		if ev.format().contains("闪避指令生效"): dodge_logged = true
	ck(dodge_logged, "dodge command logged")
	# Save popup modal saves cleanly to slot 2 in the test's isolated temp dir.
	var spop = load("res://src/scenes/components/save_popup.tscn").instantiate()
	c.page_root.add_child(spop)
	spop.setup(c)
	ck(spop.save_to_slot(2) and c.current_slot == 2 and c.save_manager.load_run(2) != null, "save popup saves slot 2")
	# Batch 3 regression: overwrite + delete confirmation flows.
	spop.request_overwrite(2)
	ck(spop.pending_action == "overwrite" and spop.pending_slot == 2, "save popup overwrite pending state")
	ck(spop.confirm_pending() and spop.pending_action == "", "save popup overwrite confirm clears pending")
	spop.request_delete(2)
	ck(spop.pending_action == "delete" and spop.pending_slot == 2, "save popup delete pending state")
	ck(spop.confirm_pending() and c.save_manager.load_run(2) == null, "save popup delete confirm removes slot 2")
	ck(spop.pending_action == "", "save popup delete confirm clears pending")
	spop.queue_free()
	# Batch 3 regression: reusable CompendiumView loads all three catalogs.
	var comp_script = load("res://src/scenes/components/compendium_view.gd")
	for pair in [["potentials", 28], ["skills", 18], ["chips", 14]]:
		var comp = comp_script.new()
		comp.setup(c, str(pair[0]))
		ck(comp.item_count() == int(pair[1]), "compendium %s has %d entries" % [str(pair[0]), int(pair[1])])
		ck(comp.items.size() == int(pair[1]), "compendium %s items loaded" % str(pair[0]))
		comp.free()
	# Batch 3 / Element expansion regression: BattleView command buttons carry element synergy tooltips and CD pills populate.
	c.run.hp = c.run.max_hp
	c.run.phase = "BATTLE_PREP"
	c.tower.current_enemy_id = 1
	c.tower.pre_battle_hp = c.run.hp
	c.start_battle()
	await process_frame
	var bview = c.current_battle_view
	ck(bview != null and is_instance_valid(bview), "battle view enters for command button check")
	if bview != null:
		var tip_ok := true
		var cmd_arr = bview.get("cmd_buttons")
		if cmd_arr == null or (cmd_arr as Array).size() != 3:
			tip_ok = false
		else:
			for cb in cmd_arr:
				if not str(cb.tooltip_text).contains("属性协同"):
					tip_ok = false
		ck(tip_ok, "battle command buttons show element synergy tooltips")
		var cdrow = bview.get("player_cd_row")
		ck(cdrow != null and cdrow.get_child_count() > 1, "battle player_cd_row has populated pills")
	# Batch 3 regression: 6F BOSS victory must unlock bond LV1 and trigger bond_lv1.dtl.
	c.run.hp = c.run.max_hp
	c.run.current_floor = 6
	c.run.favor = 15
	c.run.bond_lv = 0
	c.run.phase = "ROUTE_SELECT"
	c.tower.begin_floor()
	ck(c.run.phase == "BATTLE_PREP" and c.tower.current_enemy_id in [105, 106, 107], "bond boss prep")
	c.start_battle()
	c.battle.state.player_spd = 99
	c.battle.state.enemy_hp = 1
	c.submit_command(9)
	ck(c.run.bond_lv == 1, "boss victory unlocks bond lv1")
	ck(DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/bond_lv1.dtl"), "bond lv1 dialogic triggered")
	# Batch 3: LV5 二周目(rift_visited)紧接触发 truth_deja_vu
	c.tower.meta.seen_timelines.clear()
	c.tower.meta.rift_visited = true
	c.tower.meta.attempt_count = 1
	c.tower.meta.truth_event_seen = false
	c.run.mem_sealed = false
	c._favor_story(["BOND_LV5"])
	ck(DialogicStoryBridge.last_started_paths.size() == 2, "lv5 ng+ two timelines")
	ck(DialogicStoryBridge.last_started_paths[0] == "res://story/partners/laru/bond_lv5.dtl", "lv5 ng+ bond_lv5 first")
	ck(DialogicStoryBridge.last_started_paths[1] == "res://story/partners/laru/truth_deja_vu.dtl", "lv5 ng+ truth second")
	ck(c.tower.meta.truth_event_seen, "lv5 ng+ marks truth")
	# Batch 3: LV5 一周目(rift_visited=false, attempt_count=0)不触发 truth_deja_vu
	c.tower.meta.rift_visited = false
	c.tower.meta.attempt_count = 0
	c.tower.meta.truth_event_seen = false
	c._favor_story(["BOND_LV5"])
	ck(DialogicStoryBridge.last_started_paths.size() == 1, "lv5 ng one timeline")
	ck(DialogicStoryBridge.last_started_paths[0] == "res://story/partners/laru/bond_lv5.dtl", "lv5 ng bond_lv5 only")
	ck(not DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/truth_deja_vu.dtl"), "lv5 ng no truth")
	ck(not c.tower.meta.truth_event_seen, "lv5 ng no truth mark")
	# Batch 3: 封存记忆馈赠（rift_visited + mem_sealed）满好感不触发 truth_deja_vu
	c.tower.meta.seen_timelines.clear()
	c.tower.meta.rift_visited = true
	c.tower.meta.attempt_count = 2
	c.tower.meta.truth_event_seen = false
	c.run.mem_sealed = true
	DialogicStoryBridge.last_started_paths.clear()
	c._favor_story(["BOND_LV5"])
	ck(DialogicStoryBridge.last_started_paths.size() == 1, "lv5 sealed one timeline")
	ck(DialogicStoryBridge.last_started_paths[0] == "res://story/partners/laru/bond_lv5.dtl", "lv5 sealed bond_lv5 only")
	ck(not DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/truth_deja_vu.dtl"), "lv5 sealed no truth")
	ck(not c.tower.meta.truth_event_seen, "lv5 sealed no truth mark")
	c.run.mem_sealed = false
	# TowerEngine：记忆馈赠规则加减伤仅在白色房间后携带时生效
	var tw_mem := TowerEngine.new(c.data, RandomNumberGenerator.new())
	tw_mem.start_new_run(1, 1)
	tw_mem.meta = MetaProfile.new()
	tw_mem.run.current_floor = 1
	tw_mem.current_enemy_id = 1
	tw_mem.meta.record_enemy_met(1)
	tw_mem.meta.unlock_all_enemy_rules(1, 2)
	tw_mem.run.mem_sealed = false
	tw_mem.run.phase = "BATTLE_PREP"
	tw_mem.start_battle()
	ck(tw_mem.battle_engine.modifiers.memory_bonus() == 0, "first explore memory bonus 0 despite rules")
	tw_mem.meta.rift_visited = true
	tw_mem.run.phase = "BATTLE_PREP"
	tw_mem.start_battle()
	ck(tw_mem.battle_engine.modifiers.memory_bonus() > 0, "white room carry memory bonus > 0")
	tw_mem.run.mem_sealed = true
	tw_mem.run.phase = "BATTLE_PREP"
	tw_mem.start_battle()
	ck(tw_mem.battle_engine.modifiers.memory_bonus() == 0, "sealed memory bonus 0")
	# Batch A: 羁绊剧情结束/跳过后弹出羁绊 LV 奖励结算卡
	c.tower.meta.attempt_count = 0
	c.tower.meta.seen_timelines.clear()
	c._favor_story(["BOND_LV1"])
	ck(DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/bond_lv1.dtl"), "bond reward: bond_lv1 playback starts")
	DialogicStoryBridge.skip_current_timeline()
	await process_frame
	var bond_ov: Node = c.page_root.find_child("BondRewardOverlay", true, false)
	ck(bond_ov != null, "bond reward overlay appears after bond story")
	var bond_card: Node = bond_ov.find_child("BondRewardCard", true, false) if bond_ov != null else null
	ck(bond_card != null, "bond reward card exists")
	ck(_has_label_text(bond_ov, "羁绊升级"), "bond reward title present")
	ck(_has_label_text(bond_ov, "习得额外技能"), "bond reward skill line present")
	ck(_has_label_text(bond_ov, "声东击西"), "bond reward skill name present")
	var bond_close = bond_ov.find_child("BondRewardCloseBtn", true, false) if bond_ov != null else null
	ck(bond_close != null, "bond reward close button exists")
	if bond_close != null:
		bond_close.pressed.emit()
	await process_frame
	await process_frame
	ck(c.page_root.find_child("BondRewardOverlay", true, false) == null, "bond reward overlay clears after closing")

	# Batch A: 第 2 次尝试已阅 bond_lv1 -> 跳过确认 -> 仍发奖励
	c.tower.meta.attempt_count = 1
	c.tower.meta.seen_timelines.clear()
	c.tower.meta.mark_timeline_seen("res://story/partners/laru/bond_lv1.dtl")
	c._favor_story(["BOND_LV1"])
	var skip_ov: Node = c.page_root.find_child("SeenStorySkipOverlay", true, false)
	ck(skip_ov != null, "seen story skip overlay appears on second attempt")
	ck(_has_label_text(skip_ov, "已阅剧情跳过提示"), "seen story skip title present")
	var skip_seen_btn = skip_ov.find_child("SkipSeenBtn", true, false) if skip_ov != null else null
	ck(skip_seen_btn != null, "skip seen button exists")
	var paths_before_skip: Array[String] = DialogicStoryBridge.last_started_paths.duplicate()
	if skip_seen_btn != null:
		skip_seen_btn.pressed.emit()
	await process_frame
	await process_frame
	ck(DialogicStoryBridge.last_started_paths == paths_before_skip, "skip seen bond does not replay timeline")
	var bond_ov2: Node = c.page_root.find_child("BondRewardOverlay", true, false)
	ck(bond_ov2 != null, "skip seen bond still grants bond reward overlay")
	if bond_ov2 != null:
		var close2 = bond_ov2.find_child("BondRewardCloseBtn", true, false)
		if close2 != null:
			close2.pressed.emit()
	await process_frame

	# Batch A: 第 2 次尝试混合序列 bond_lv5(已阅) + truth_deja_vu(未阅)
	c.tower.meta.attempt_count = 1
	c.tower.meta.seen_timelines.clear()
	c.tower.meta.mark_timeline_seen("res://story/partners/laru/bond_lv5.dtl")
	c.tower.meta.truth_event_seen = false
	c.tower.meta.rift_visited = true
	c._favor_story(["BOND_LV5"])
	var mix_ov: Node = c.page_root.find_child("SeenStorySkipOverlay", true, false)
	ck(mix_ov != null, "mixed seen/unseen sequence prompts skip overlay")
	ck(_has_label_text(mix_ov, "其中包含首次触发的新剧情"), "mixed sequence new-story hint present")
	var mix_skip_btn = mix_ov.find_child("SkipSeenBtn", true, false) if mix_ov != null else null
	ck(mix_skip_btn != null, "mixed skip button exists")
	DialogicStoryBridge.last_started_paths.clear()
	if mix_skip_btn != null:
		mix_skip_btn.pressed.emit()
	await process_frame
	await create_timer(0.1).timeout
	ck(DialogicStoryBridge.last_started_paths.size() == 1, "mixed skip plays exactly one unseen timeline")
	ck(DialogicStoryBridge.last_started_paths.size() == 1 and DialogicStoryBridge.last_started_paths[0] == "res://story/partners/laru/truth_deja_vu.dtl", "mixed skip plays only truth_deja_vu")
	DialogicStoryBridge.skip_current_timeline()
	await process_frame
	var bond_ov3: Node = c.page_root.find_child("BondRewardOverlay", true, false)
	ck(bond_ov3 != null, "mixed sequence still rewards after unseen story ends")
	if bond_ov3 != null:
		var close3 = bond_ov3.find_child("BondRewardCloseBtn", true, false)
		if close3 != null:
			close3.pressed.emit()
	await process_frame

	# Batch 3: 员工事件 3 幕严格上限（6F前≤1、13F前≤2、20F前≤3）
	var emp_tw := TowerEngine.new(c.data, RandomNumberGenerator.new())
	emp_tw.start_new_run(1, 1)
	emp_tw.run.employee_done_in_act.clear()
	emp_tw.run.employee_step = 0
	emp_tw.run.current_floor = 3
	emp_tw.run.act = emp_tw.act_for_floor(3)
	emp_tw._roll_routes()
	ck(_has_kind(emp_tw.route_options, "employee"), "act1 employee offered once")
	emp_tw.run.employee_step = 1
	emp_tw.run.employee_done_in_act["1"] = true
	emp_tw._roll_routes()
	ck(not _has_kind(emp_tw.route_options, "employee"), "act1 no second employee")
	emp_tw.run.employee_step = 1
	emp_tw.run.employee_done_in_act.clear()
	emp_tw.run.current_floor = 9
	emp_tw.run.act = emp_tw.act_for_floor(9)
	emp_tw._roll_routes()
	ck(_has_kind(emp_tw.route_options, "employee"), "act2 employee offered (step1<2)")
	emp_tw.run.employee_step = 2
	emp_tw.run.employee_done_in_act["2"] = true
	emp_tw._roll_routes()
	ck(not _has_kind(emp_tw.route_options, "employee"), "act2 no third employee")
	emp_tw.run.employee_step = 2
	emp_tw.run.employee_done_in_act.clear()
	emp_tw.run.current_floor = 15
	emp_tw.run.act = emp_tw.act_for_floor(15)
	emp_tw._roll_routes()
	ck(_has_kind(emp_tw.route_options, "employee"), "act3 employee offered (step2<3)")
	emp_tw.run.employee_step = 3
	emp_tw.run.employee_done_in_act["3"] = true
	emp_tw._roll_routes()
	ck(not _has_kind(emp_tw.route_options, "employee"), "act3 no fourth employee")
	_delete_dir(tmp_save)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_TOWER_FLOW_PASS"); quit(0)
	else: print("UI_TOWER_FLOW_FAIL"); quit(1)

func _delete_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if d.current_is_dir():
			_delete_dir(path.path_join(f))
		else:
			d.remove(f)
		f = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)

func _has_label_text(root: Node, needle: String) -> bool:
	if root == null:
		return false
	for node in root.find_children("*", "Label", true, false):
		if str((node as Label).text).contains(needle):
			return true
	return false


func _has_kind(routes: Array, kind: String) -> bool:
	for r in routes:
		if str(r.get("kind", "")) == kind:
			return true
	return false
