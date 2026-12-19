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
	# 新局必须清空旧草稿缓存与来源标志。
	c.manual_draft_kind = "core"
	c.shop_return = true
	c.pending_draft_cache_valid = true
	c.pending_draft_options = [0, 1, 2]
	c.start_new_game(1)
	ck(c.manual_draft_kind == "" and not c.shop_return and not c.pending_draft_cache_valid, "new game clears stale draft state")
	ck(not c.has_pending_draft(), "new game has no pending draft")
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
	c.confirm_loot(-1)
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
		var lopts: Array[int] = c.current_draft_options()
		c.confirm_loot(lopts[0] if not lopts.is_empty() else -1)
	ck(c.run.current_floor == 7 and c.run.phase == "ROUTE_SELECT", "after 6F loot at 7F route")
	c.run.phase = "EVENT_ACTIVE"
	c.tower.current_event_id = 0
	c.run.coins = 500
	var ev_after_6f := c.event_action(3)
	ck(bool(ev_after_6f.get("ok", false)) and c.run.current_floor == 8 and c.run.phase == "ROUTE_SELECT", "7F event advances to 8F route")
	ck(c.shell.find_child("RouteView", true, false) != null and c.shell.find_child("BattlePrep", true, false) == null, "7F event shows route view not 6F battle prep")
	# Maou command impact logging (attack +60%, defend -75%, dodge +50en)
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
		if ev.format().contains("防御指令减伤75％"): def_logged = true
	ck(def_logged, "defend command 75% reduction logged")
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
	# 战斗底部操作栏回归：6 个按钮均不挂悬浮提示；仅非按钮的魔王指令点卡片提供说明与本回合预览。
	c.run.hp = c.run.max_hp
	c.run.phase = "BATTLE_PREP"
	c.tower.current_enemy_id = 1
	c.tower.pre_battle_hp = c.run.hp
	c.start_battle()
	await process_frame
	var bview = c.current_battle_view
	ck(bview != null and is_instance_valid(bview), "battle view enters for command button check")
	if bview != null:
		var cmd_arr = bview.get("cmd_buttons")
		var act_arr = bview.get("action_buttons")
		var skip_btn = bview.find_child("BattleSkipCheck", true, false)
		var bottom_btns: Array = []
		if cmd_arr is Array: bottom_btns.append_array(cmd_arr)
		if act_arr is Array: bottom_btns.append_array(act_arr)
		bottom_btns.append(skip_btn)
		var tip_ok: bool = bottom_btns.size() == 6
		for bb in bottom_btns:
			if bb == null or str((bb as Button).tooltip_text) != "": tip_ok = false
		ck(tip_ok, "all 6 bottom battle buttons have empty tooltips")
		var cp_card: Control = bview.find_child("CmdPointsCard", true, false) as Control
		var cp_tip := str(cp_card.tooltip_text) if cp_card != null else ""
		ck(cp_card != null and cp_tip.contains("魔王指令点") and cp_tip.contains("防御｜") and cp_tip.contains("闪避｜") and cp_tip.contains("攻击｜") and cp_tip.contains("护盾 +") and cp_tip.contains("完全闪避"), "CmdPointsCard tooltip explains command points and previews")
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

	# ── 阶段一：奖励草稿返回路径回归 ───────────────────────────
	# 1) 1F 战斗核心潜能草稿：HUD 战术规则/技能配置来回切换必须回到同一批选项，不消耗 RNG。
	c.run.current_floor = 1
	c.run.phase = "LOOT_DRAFT"
	c.tower.pending_rewards = ["core"]
	c.tower.current_draft_kind = ""
	c.run.potentials.erase("0")
	c.reset_pending_draft_state()
	c.show_loot()
	var core_view: Node = _draft_view(c)
	ck(core_view != null, "core draft route: draft view opens")
	var core_options: Array = _draft_options(core_view)
	ck(core_options.size() == 3, "core draft route: three options")
	var core_pick: int = -1
	if core_options.size() > 1:
		core_pick = int(core_options[1])
	var core_card_btn: Button = null
	if core_view != null and core_pick >= 0:
		core_card_btn = core_view.find_child("CardClick%d" % core_pick, true, false) as Button
	ck(core_card_btn != null, "core draft route: second card click target")
	if core_card_btn != null: core_card_btn.pressed.emit()
	ck(core_view != null and int(core_view.get("selected")) == core_pick, "core draft route: second card selected")
	var core_rng: int = c.draft.rng.state
	var gambit_nav: Button = c.shell.hud.get("gambit_btn") as Button
	ck(gambit_nav != null, "core draft route: HUD gambit button")
	if gambit_nav != null: gambit_nav.pressed.emit()
	await process_frame
	ck(c.gambit_editor != null and c.gambit_editor.find_child("GambitBackBtn", true, false) != null, "core draft route: gambit back button")
	_press_named(c.gambit_editor, "GambitBackBtn")
	await process_frame
	var core_view2: Node = _draft_view(c)
	ck(core_view2 != null, "core draft route: returns to loot view from gambit")
	ck(_same_int_array(_draft_options(core_view2), core_options), "core draft route: gambit return reuses same options")
	ck(c.draft.rng.state == core_rng, "core draft route: gambit return consumes no draft RNG")
	ck(core_view2 != null and int(core_view2.get("selected")) == core_pick, "core draft route: selection preserved from gambit")
	# 技能配置路径
	var skill_nav: Button = c.shell.hud.get("skill_btn") as Button
	ck(skill_nav != null, "core draft route: HUD skill button")
	if skill_nav != null: skill_nav.pressed.emit()
	await process_frame
	ck(c.page_root.find_child("SkillConfigBackBtn", true, false) != null, "core draft route: skill config back button")
	_press_named(c.page_root.find_child("SkillConfig", true, false), "SkillConfigBackBtn")
	await process_frame
	var core_view3: Node = _draft_view(c)
	ck(core_view3 != null and _same_int_array(_draft_options(core_view3), core_options), "core draft route: skill return reuses same options")
	ck(c.draft.rng.state == core_rng, "core draft route: skill return consumes no draft RNG")
	_press_named(core_view3, "ConfirmLootBtn")
	await process_frame
	ck(c.run.current_floor == 2 and not c.has_pending_draft(), "core draft confirm advances and clears draft")
	ck(not c.pending_draft_cache_valid, "core draft confirm invalidates cache")

	# 2) 营火核心调校：从战术规则返回必须回到原草稿，而不是营火三选一。
	c.run.current_floor = 5
	c.run.phase = "CAMPFIRE"
	c.tower.pending_rewards.clear()
	c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.show_campfire()
	c.campfire_action(2, "core")
	var camp_view: Node = _draft_view(c)
	ck(camp_view != null, "campfire draft route: draft opens")
	ck(c.run.phase == "CAMPFIRE" and c.has_pending_draft(), "campfire draft route: phase stays CAMPFIRE with pending draft")
	var camp_options: Array = _draft_options(camp_view)
	var camp_rng: int = c.draft.rng.state
	var camp_nav: Button = c.shell.hud.get("gambit_btn") as Button
	if camp_nav != null: camp_nav.pressed.emit()
	await process_frame
	_press_named(c.gambit_editor, "GambitBackBtn")
	await process_frame
	var camp_view2: Node = _draft_view(c)
	ck(camp_view2 != null and c.shell.find_child("CampfireView", true, false) == null, "campfire draft route: returns to draft not campfire choices")
	ck(_same_int_array(_draft_options(camp_view2), camp_options), "campfire draft route: options preserved")
	ck(c.draft.rng.state == camp_rng, "campfire draft route: no RNG consumed")
	_press_named(camp_view2, "ConfirmLootBtn")
	await process_frame
	ck(c.run.current_floor == 6 and c.run.phase == "BATTLE_PREP", "campfire draft confirm advances to 6F prep")
	ck(not c.has_pending_draft() and not c.pending_draft_cache_valid, "campfire draft confirm clears cache")

	# 3) 商店购买草稿：切换技能配置再回仍为同一草稿；付费刷新成功替换、失败保留。
	c.run.current_floor = 2
	c.run.phase = "SHOP"
	c.run.coins = 5000
	c.tower.shop_session = c.tower.shop.begin_session(c.run)
	c.reset_pending_draft_state()
	c.show_shop()
	var coin_before_buy: int = c.run.coins
	var chip_buy: Dictionary = c.buy_shop_item(2)
	ck(bool(chip_buy.get("ok", false)), "shop draft route: chip purchase ok")
	var shop_draft: Node = _draft_view(c)
	ck(shop_draft != null and c.shop_return and c.manual_draft_kind == "chip", "shop draft route: opens chip draft with return-to-shop")
	var bought_coins: int = c.run.coins
	ck(bought_coins < coin_before_buy, "shop draft route: purchase deducted once")
	_press_named(shop_draft, "RefreshLootBtn")
	await process_frame
	var shop_draft_refreshed: Node = _draft_view(c)
	ck(c.run.coins == bought_coins - 120, "shop draft route: paid refresh deducts 120")
	ck(shop_draft_refreshed != null and _same_int_array(_draft_options(shop_draft_refreshed), c.current_draft_options()), "shop draft route: paid refresh replaces cached options")
	var kept_options: Array = c.current_draft_options()
	var kept_coins: int = c.run.coins
	c.run.coins = 0
	var fail_refresh: Dictionary = c.refresh_pending_draft()
	ck(not bool(fail_refresh.get("ok", false)) and str(fail_refresh.get("error", "")) == "not_enough_coins", "shop draft route: failed refresh reports not_enough_coins")
	ck(c.run.coins == 0 and _same_int_array(c.current_draft_options(), kept_options), "shop draft route: failed refresh keeps cache and coins")
	ck(_same_int_array(_draft_options(_draft_view(c)), kept_options), "shop draft route: failed refresh keeps view options")
	c.run.coins = kept_coins
	var shop_rng: int = c.draft.rng.state
	var shop_skill_nav: Button = c.shell.hud.get("skill_btn") as Button
	if shop_skill_nav != null: shop_skill_nav.pressed.emit()
	await process_frame
	_press_named(c.page_root.find_child("SkillConfig", true, false), "SkillConfigBackBtn")
	await process_frame
	var shop_draft_returned: Node = _draft_view(c)
	ck(shop_draft_returned != null and c.shell.find_child("ShopView", true, false) == null, "shop draft route: returns to draft not shop")
	ck(_same_int_array(_draft_options(shop_draft_returned), kept_options), "shop draft route: options preserved across skill config")
	ck(c.draft.rng.state == shop_rng and c.run.coins == kept_coins, "shop draft route: return consumes no RNG and no coins")
	_press_named(shop_draft_returned, "ConfirmLootBtn")
	await process_frame
	ck(c.run.current_floor == 2 and c.run.phase == "SHOP" and c.shell.find_child("ShopView", true, false) != null, "shop draft confirm returns to shop without floor advance")
	# 无待处理草稿时，侧页返回沿用原路由：商店 -> 商店，不误回草稿。
	var shop_no_draft_nav: Button = c.shell.hud.get("skill_btn") as Button
	if shop_no_draft_nav != null: shop_no_draft_nav.pressed.emit()
	await process_frame
	_press_named(c.page_root.find_child("SkillConfig", true, false), "SkillConfigBackBtn")
	await process_frame
	ck(c.run.phase == "SHOP" and c.shell.find_child("ShopView", true, false) != null and not c.has_pending_draft(), "shop draft route: side page back without draft returns to shop")

	# 4) 连续奖励：确认第一份后开启第二份新草稿，离开再回仍复用第二份而不是重抽。
	c.run.current_floor = 2
	c.run.phase = "LOOT_DRAFT"
	c.tower.pending_rewards = ["general", "chip"]
	c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.show_loot()
	var first_batch: Node = _draft_view(c)
	var first_batch_opts: Array = _draft_options(first_batch)
	ck(first_batch_opts.size() > 0, "continuous rewards: first draft options")
	_press_named(first_batch, "ConfirmLootBtn")
	await process_frame
	var second_batch: Node = _draft_view(c)
	ck(second_batch != null and c.tower.pending_rewards.size() == 1 and c.loot_kind() == "chip", "continuous rewards: second draft opens as chip")
	var second_batch_opts: Array = _draft_options(second_batch)
	var second_rng: int = c.draft.rng.state
	var cont_nav: Button = c.shell.hud.get("gambit_btn") as Button
	if cont_nav != null: cont_nav.pressed.emit()
	await process_frame
	_press_named(c.gambit_editor, "GambitBackBtn")
	await process_frame
	var second_batch2: Node = _draft_view(c)
	ck(second_batch2 != null and _same_int_array(_draft_options(second_batch2), second_batch_opts), "continuous rewards: second draft reused after return")
	ck(c.draft.rng.state == second_rng, "continuous rewards: second draft return consumes no RNG")
	_press_named(second_batch2, "ConfirmLootBtn")
	await process_frame
	ck(c.run.current_floor == 3 and not c.has_pending_draft(), "continuous rewards: floor advances after both drafts")

	# 5) 空选项草稿也必须缓存：离开再回不重新抽取。
	var pot_backup: Dictionary = c.run.potentials.duplicate(true)
	for i in range(12):
		c.run.potentials[str(i)] = 1
	c.run.current_floor = 12
	c.run.phase = "CAMPFIRE"
	c.tower.pending_rewards.clear()
	c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.campfire_action(2, "core")
	var empty_view: Node = _draft_view(c)
	ck(empty_view != null and _draft_options(empty_view).is_empty(), "empty draft: cached empty options")
	ck(empty_view != null and empty_view.find_child("DraftEmptyHint", true, false) != null, "empty draft: empty hint shown")
	var empty_rng: int = c.draft.rng.state
	var empty_nav: Button = c.shell.hud.get("gambit_btn") as Button
	if empty_nav != null: empty_nav.pressed.emit()
	await process_frame
	_press_named(c.gambit_editor, "GambitBackBtn")
	await process_frame
	var empty_view2: Node = _draft_view(c)
	ck(empty_view2 != null and _draft_options(empty_view2).is_empty(), "empty draft: returns with empty options")
	ck(c.draft.rng.state == empty_rng, "empty draft: return consumes no RNG")
	c.run.potentials = pot_backup
	c.reset_pending_draft_state()

	# 6) 无 saved_context 的旧存档：读档仍丢弃旧草稿缓存与来源标志，回到存档中的楼层状态。
	c.run.current_floor = 5
	c.run.phase = "CAMPFIRE"
	c.tower.pending_rewards.clear()
	c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.manual_draft_kind = "core"
	c.shop_return = true
	c.pending_draft_cache_valid = true
	c.pending_draft_kind = "core"
	c.pending_draft_options = [0, 1, 2]
	c.pending_draft_selected = 1
	ck(c.save_game(3), "load invalidation: save draft run")
	var legacy_run := c.save_manager.load_run(3)
	legacy_run.saved_context = {}
	ck(legacy_run != null and c.save_manager.save_run(3, legacy_run), "load invalidation: strip saved_context for legacy save")
	c.run.potentials["99"] = 1
	ck(c.load_game(3), "load invalidation: load legacy saved run")
	ck(not c.pending_draft_cache_valid and not c.has_pending_draft(), "load invalidation: stale draft state cleared")
	ck(c.manual_draft_kind == "" and not c.shop_return, "load invalidation: stale draft source flags cleared")
	ck(c.run.current_floor == 5 and c.shell.find_child("CampfireView", true, false) != null, "load invalidation: restored campfire floor page")
	ck(not c.run.potentials.has("99"), "load invalidation: run state reloaded from slot")

	# ── Phase A：决策点存读档往返 ────────────────────────────────
	var pa_dir := "user://test_phase_a_saves_%d" % Time.get_ticks_usec()
	var old_sm := c.save_manager
	c.save_manager = SaveManager.new(pa_dir)
	c.reset_pending_draft_state()
	c.run.temp_start_energy = 0
	c.run.current_floor = 3; c.run.phase = "ROUTE_SELECT"; c.run.hp = 250; c.run.max_hp = 410
	c.tower.pending_rewards.clear(); c.tower.current_draft_kind = ""; c.tower.current_event_id = -1
	c.tower.route_options.clear(); c.tower.current_enemy_id = 0; c.tower.pre_battle_hp = 0
	c.tower.begin_floor()
	c.tower.choose_route(0)
	var pa_enemy := c.tower.current_enemy_id; var pa_hp := c.tower.pre_battle_hp
	c.start_battle()
	await process_frame
	ck(c.run.phase == "IN_BATTLE" and pa_enemy > 0 and pa_hp == 250, "phase A: battle setup")
	ck(c.shell != null and c.shell.hud != null and not c.shell.hud.hp_bar.visible, "phase A: hud hp bar hidden in battle")
	c.battle.state.player_energy = 0; c.current_battle_view.refresh()
	var ult_name := str(c.data.skill_for_partner(c.run.partner_id, 3).get("name", ""))
	var ult_lbl: Label = null
	for lbl in c.current_battle_view.find_children("*", "Label", true, false):
		if str(lbl.text).contains(ult_name): ult_lbl = lbl as Label
	ck(ult_lbl != null and str(ult_lbl.text).contains("差") and not str(ult_lbl.text).contains("已就绪"), "phase A: ult pill shows energy shortage not ready")
	var pa_pop = load("res://src/scenes/components/save_popup.tscn").instantiate()
	c.page_root.add_child(pa_pop); pa_pop.setup(c)
	ck(_has_label_text(pa_pop, "保存将记录本战开始前的战前准备状态"), "phase A: save popup warns battle snapshot")
	pa_pop.free()
	ck(c.save_game(1), "phase A: battle save ok")
	ck(c.run.phase == "IN_BATTLE", "phase A: battle save does not mutate live run")
	var pa_snap := c.save_manager.load_run(1)
	ck(pa_snap != null and pa_snap.phase == "BATTLE_PREP" and pa_snap.hp == pa_hp and int(pa_snap.saved_context.get("current_enemy_id", 0)) == pa_enemy and int(pa_snap.saved_context.get("pre_battle_hp", 0)) == pa_hp and bool(pa_snap.saved_context.get("from_battle", false)), "phase A: battle snapshot is prep with enemy and pre-hp")
	c.battle.state.player_hp = 1
	ck(c.load_game(1), "phase A: load battle snapshot")
	ck(c.run.phase == "BATTLE_PREP" and c.tower.current_enemy_id == pa_enemy and c.tower.pre_battle_hp == pa_hp and c.run.hp == pa_hp, "phase A: load restores battle prep enemy and hp")
	ck(c.shell != null and c.shell.find_child("BattlePrep", true, false) != null, "phase A: load shows battle prep page")
	c.start_battle()
	ck(c.run.phase == "IN_BATTLE" and c.battle.state.enemy_id == pa_enemy and c.battle.state.player_hp == pa_hp, "phase A: can start battle again from loaded prep")
	# 6F 首领第二份奖励（秘纹）存读档
	c.run.hp = c.run.max_hp; c.run.current_floor = 6; c.run.phase = "ROUTE_SELECT"
	c.tower.pending_rewards.clear(); c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.tower.begin_floor()
	c.start_battle()
	c.battle.state.player_spd = 99; c.battle.state.enemy_hp = 1
	c.submit_command(9)
	ck(c.run.phase == "LOOT_DRAFT" and c.tower.pending_rewards.size() == 2 and c.tower.pending_rewards[0] == "general" and c.tower.pending_rewards[1] == "chip", "phase A: 6F boss two rewards queued")
	var pa_gen_opts := c.current_draft_options()
	c.confirm_loot(pa_gen_opts[0] if not pa_gen_opts.is_empty() else -1)
	ck(c.run.phase == "LOOT_DRAFT" and c.tower.pending_rewards.size() == 1 and c.tower.pending_rewards[0] == "chip" and c.loot_kind() == "chip", "phase A: 6F second reward is chip")
	var pa_chip_opts := c.current_draft_options()
	ck(pa_chip_opts.size() == 3, "phase A: 6F chip draft has 3 candidates")
	ck(c.save_game(1), "phase A: save 6F second reward draft")
	c.tower.pending_rewards.clear(); c.reset_pending_draft_state()
	ck(c.load_game(1), "phase A: load 6F second reward draft")
	ck(c.run.phase == "LOOT_DRAFT" and c.tower.pending_rewards.size() == 1 and c.tower.pending_rewards[0] == "chip" and c.loot_kind() == "chip", "phase A: loaded second reward stays chip")
	ck(_same_int_array(c.current_draft_options(), pa_chip_opts), "phase A: loaded chip candidates identical")
	ck(_draft_view(c) != null, "phase A: loaded loot draft page shown")
	# 商店购买礼物 + 1 精魄后存读档
	c.run.current_floor = 4; c.run.act = 1; c.run.phase = "SHOP"; c.run.coins = 5000
	c.run.employee_ult_id = 2; c.run.potentials.erase("25"); c.run.potentials.erase(25)
	c.run.shop_reset_used = 0; c.run.spirit_buy_counts.clear(); c.run.favor = 0; c.run.bond_lv = 0
	c.tower.pending_rewards.clear(); c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.tower.shop_session = c.tower.shop.begin_session(c.run)
	c.show_shop()
	var pa_gift := c.buy_shop_item(4); var pa_sp := c.buy_spirit(0)
	ck(bool(pa_gift.get("ok", false)) and bool(pa_sp.get("ok", false)), "phase A: shop purchases ok")
	var pa_coins := c.run.coins
	ck(pa_coins < 5000 and int(c.tower.shop_session.item_stock[4]) == 0 and int(c.tower.shop_session.spirit_stock[0]) == 1, "phase A: shop stock consumed")
	ck(c.save_game(1), "phase A: save shop state")
	c.run.coins = 99999
	ck(c.load_game(1), "phase A: load shop state")
	ck(c.run.phase == "SHOP" and c.run.coins == pa_coins and int(c.run.spirit_buy_counts.get("0", 0)) == 1, "phase A: loaded shop keeps coins and spirit count")
	ck(c.tower.shop_session != null and int(c.tower.shop_session.item_stock[4]) == 0 and int(c.tower.shop_session.spirit_stock[0]) == 1, "phase A: loaded shop keeps sold-out stock")
	ck(c.shell != null and c.shell.find_child("ShopView", true, false) != null, "phase A: loaded shop page shown")
	ck(not bool(c.tower.shop_session.buy_item(4).get("ok", false)) and c.run.coins == pa_coins, "phase A: loaded sold-out gift cannot be bought again")
	var second := c.buy_spirit(0)
	ck(second.ok and second.price > pa_sp.price and c.buy_shop_item(2).ok, "4F buy second spirit and chip draft")
	_check_draft_resume(c, "shop")
	var paid := c.run.coins
	ck(c.shop_return and c.tower.shop.discount_pct == 75 and c.tower.shop_session.spirit_stock[0] == 0 and c.run.spirit_buy_counts["0"] == 2, "shop keeps discount and sold out spirits")
	ck(c.confirm_loot(c.pending_draft_selected) and c.run.phase == "SHOP" and c.run.coins == paid and c.run.current_floor == 4, "shop reward returns without extra charge")
	ck(not c.confirm_loot(-1) and c.run.current_floor == 4, "ignore stale second confirmation")
	c.leave_shop()
	c.campfire_action(2)
	var before_refresh := c.run.coins
	ck(c.refresh_pending_draft().ok and c.run.coins < before_refresh, "5F camp refresh paid once")
	_check_draft_resume(c, "camp")
	c.confirm_loot(-1)
	ck(c.run.current_floor == 6 and c.run.phase == "BATTLE_PREP" and not c.has_pending_draft(), "camp skip reaches boss once")
	c.run.current_floor = 7; c.run.phase = "EVENT_ACTIVE"; c.tower.current_event_id = 1
	ck(c.save_game(1) and c.load_game(1) and c.tower.current_event_id == 1, "resume exact event")
	c.event_action(2)
	_check_draft_resume(c, "event")
	c.confirm_loot(-1)
	ck(c.run.current_floor == 8, "event skip advances once")
	c.run.current_floor = 9; c.run.phase = "EMPLOYEE_ACTIVE"; c.run.selected_employee_id = 4; c.run.employee_step = 2
	c.employee_action(2)
	_check_draft_resume(c, "employee")
	c.confirm_loot(-1)
	ck(c.run.current_floor == 10, "employee draft skip advances once")
	c.tower.second_floor = "story_v1"; c.run.current_floor = 2; c.tower.begin_floor()
	ck(c.save_game(1) and c.load_game(1) and c.tower.route_options[2].version == "story_v1", "saved trial card survives control build")
	c.tower.choose_route(2)
	c.tower.current_event_id = 5; c.run.coins = 149
	ck(c.save_game(1) and c.load_game(1) and c.tower.event_version == "story_v1", "trial event version pinned")
	c.show_gambit_editor(); c.return_from_side_view()
	var paid_btn := c.shell.find_child("EventOption3", true, false) as Button
	ck(paid_btn != null and paid_btn.disabled and paid_btn.text.contains("辉光币不足"), "unaffordable option disabled")
	c.run.coins = 150
	ck(c.event_action(3, "reboot").ok and c.run.coins == 0, "trial pays once")
	_check_draft_resume(c, "trial vending")
	c.confirm_loot(-1)
	ck(c.run.current_floor == 3 and c.run.coins == 0, "vending draft returns to 3F without second payment")
	c.run.current_floor=5; c.tower.begin_floor(); c.run.hp=c.run.max_hp; c.show_campfire()
	var before_study := c.tower.rng.state
	ck(c.shell.find_child("CampRest",true,false).disabled, "full HP rest disabled")
	_press_named(c.shell, "CampChip")
	ck(is_instance_valid(c.active_modal) and c.tower.rng.state == before_study and not c.has_pending_draft(), "study confirmation before sampling")
	c.close_modal()
	ck(c.run.phase == "CAMPFIRE" and not c.has_pending_draft(), "cancel study keeps opportunity")
	# 白色房间保存使用当前槽位，不覆盖槽 1
	c.run.current_floor = 4; c.run.phase = "ROUTE_SELECT"; c.run.coins = 111
	c.tower.meta.rift_visited = true
	ck(c.save_game(1), "phase A: seed slot 1")
	c.run.current_floor = 7; c.run.phase = "ROUTE_SELECT"; c.run.coins = 222
	c.current_slot = 2
	c.show_white_room()
	var pa_wr_btn: Button = null
	for b in c.page_root.find_children("*", "Button", true, false):
		if str(b.text) == "保存(槽2)并返回标题": pa_wr_btn = b as Button
	ck(pa_wr_btn != null, "phase A: white room save button labels slot 2")
	if pa_wr_btn != null: pa_wr_btn.pressed.emit()
	await process_frame
	ck(c.shell == null and c.page_root.find_child("MenuButtons", true, false) != null, "phase A: white room save returns to title")
	var pa_s1 := c.save_manager.load_run(1); var pa_s2 := c.save_manager.load_run(2)
	ck(pa_s1 != null and pa_s1.current_floor == 4 and pa_s1.coins == 111, "phase A: white room save does not overwrite slot 1")
	ck(pa_s2 != null and pa_s2.current_floor == 7 and pa_s2.coins == 222 and c.current_slot == 2, "phase A: white room save writes current slot 2")
	c.show_white_room()
	c.run.coins = 333
	for b in c.page_root.find_children("*", "Button", true, false):
		if str(b.text) == "保存(槽2)并返回标题": b.pressed.emit()
	ck(is_instance_valid(c.active_modal), "occupied manual slot prompts before overwriting")
	if is_instance_valid(c.active_modal): c.active_modal.footer.get_child(0).pressed.emit()
	ck(c.save_manager.load_run(2).coins == 222, "cancel keeps manual slot")
	c.run.current_floor = 6; c.run.phase = "BATTLE_PREP"
	ck(c.save_game(3) and c.save_game(0) and c.load_game(0) and c.current_slot == 0, "auto resume retains auto ownership")
	var attempts := c.meta.attempt_count
	c.run.phase = "RUN_FAILED"; c._after_run_end()
	ck(c.load_game(0) and c.load_game(0) and c.meta.attempt_count == attempts + 1, "reopen room does not count twice")
	ck(c.save_manager.load_meta_slot(3).attempt_count == attempts and c.save_manager.load_run(3).current_floor == 6 and c.save_manager.load_run(1).coins == 111, "manual checkpoints untouched")
	c.save_manager.base_dir = pa_dir.path_join("missing/dir")
	c.save_white_room()
	ck(is_instance_valid(c.active_modal) and c.page_root.find_child("WhiteRoomColumns", true, false) != null, "failed save stays in room")
	c.close_modal()
	c.save_manager.base_dir = pa_dir
	c.save_white_room()
	ck(c.page_root.find_child("MenuButtons", true, false) != null, "retry returns to title")
	c.save_manager = old_sm
	_delete_dir(pa_dir)

	# ── Phase B：战中顶栏回合顺序条 / 按钮层级 / 指令实时预览 / 胜败亮点 ──
	c.battle_skip_animation = true
	c.run.current_floor = 2; c.run.act = 1; c.run.phase = "ROUTE_SELECT"; c.run.hp = c.run.max_hp
	c.tower.pending_rewards.clear(); c.tower.current_draft_kind = ""
	c.reset_pending_draft_state()
	c.tower.route_options.clear(); c.tower.current_enemy_id = 0
	c.tower.begin_floor()
	c.tower.choose_route(0)
	c.start_battle()
	await process_frame
	var pb_view = c.current_battle_view
	ck(pb_view != null and is_instance_valid(pb_view), "phase B: battle view ready")
	var pb_pill: Control = c.shell.find_child("TurnOrderPill", true, false) if c.shell != null else null
	ck(pb_pill != null and pb_pill.visible, "phase B: HUD TurnOrderPill visible in battle")
	ck(c.shell != null and c.shell.hud != null and not c.shell.hud.hp_bar.visible, "phase B: HUD hp bar hidden during battle")
	var pb_order_lbl: Label = c.shell.find_child("TurnOrderLabel", true, false) as Label if c.shell != null else null
	ck(pb_order_lbl != null and str(pb_order_lbl.text).contains("第 1 回合"), "phase B: HUD turn order label shows turn")
	ck(pb_order_lbl != null and (str(pb_order_lbl.text).contains(c.current_partner_name()) or str(pb_order_lbl.text).contains("敌")), "phase B: HUD turn order label shows acting sides")
	ck(pb_pill != null and str(pb_pill.tooltip_text).contains("先手") and str(pb_pill.tooltip_text).contains("速度"), "phase B: turn order pill tooltip explains speeds and initiative")
	if pb_view != null:
		var pb_actions: Array = pb_view.get("action_buttons")
		ck(pb_actions.size() == 2 and str((pb_actions[0] as Button).text) == "推进一回合" and str((pb_actions[0] as Button).theme_type_variation) == "AccentButton", "phase B: primary button advance-turn accent")
		ck(pb_actions.size() == 2 and str((pb_actions[1] as Button).text) == "自动至结束" and str((pb_actions[1] as Button).theme_type_variation) == "SecondaryButton", "phase B: secondary button auto-to-end")
		var pb_cmds: Array = pb_view.get("cmd_buttons")
		var pb_skip: Button = pb_view.find_child("BattleSkipCheck", true, false) as Button
		var pb_bottom_ok := pb_actions.size() == 2 and pb_cmds.size() == 3 and pb_skip != null
		for pb_btn in pb_actions + pb_cmds + [pb_skip]:
			if pb_btn == null or str((pb_btn as Button).tooltip_text) != "": pb_bottom_ok = false
		ck(pb_bottom_ok, "phase B: all 6 bottom battle buttons have empty tooltips")
		var pb_cp_card: Node = pb_view.find_child("CmdPointsCard", true, false)
		var pb_card_tip := str(pb_cp_card.tooltip_text) if pb_cp_card != null else ""
		ck(pb_cp_card != null and pb_card_tip.contains("魔王指令点") and pb_card_tip.contains("当前剩余") and pb_card_tip.contains("防御｜") and pb_card_tip.contains("闪避｜") and pb_card_tip.contains("攻击｜") and pb_card_tip.contains("护盾 +"), "phase B: CmdPointsCard tooltip explains command points and previews")
		c.battle.state.command_points = 0
		pb_view.refresh()
		ck(pb_cp_card != null and str(pb_cp_card.tooltip_text).contains("本战已用尽") and str(pb_cp_card.tooltip_text).contains("防御｜") and _has_label_text(pb_cp_card, "本战已用尽"), "phase B: exhausted command points hint")
		c.battle.state.command_points = 1
		c.battle.state.enemy_spd = 99
		c.battle.state.player_hp = 99999; c.battle.state.player_max_hp = 99999
		c.battle.state.enemy_hp = 99999; c.battle.state.enemy_max_hp = 99999
		c.submit_command(0)
		await process_frame
		ck(pb_order_lbl != null and str(pb_order_lbl.text).begins_with("第 2 回合") and str(pb_order_lbl.text).contains("敌"), "phase B: HUD turn order refreshes after submit_command")
		c.battle.state.player_spd = 999
		c.battle.state.enemy_hp = 1
		c.submit_command(0)
		await process_frame
		ck(c.run.phase == "LOOT_DRAFT", "phase B: victory resolved")
		var pb_hl: Array = c.tower.last_battle_stats.get("highlights", [])
		ck(pb_hl.size() > 0, "phase B: victory carries highlights")
		var pb_strip: Node = c.current_battle_view.find_child("VictoryHighlight", true, false) if c.current_battle_view != null and is_instance_valid(c.current_battle_view) else null
		ck(pb_strip != null and _has_label_text(pb_strip, "本战亮点"), "phase B: victory overlay shows highlight strip")

	# ── Phase B：战败存档回退战前准备 + 旧档安全降级 ──
	var pb_save_dir := "user://test_phase_b_saves_%d" % Time.get_ticks_usec()
	var pb_old_sm := c.save_manager
	c.save_manager = SaveManager.new(pb_save_dir)
	c.battle_skip_animation = true
	c.run.hp = c.run.max_hp; c.run.potentials = {}; c.run.bond_lv = 0; c.run.employee_ult_id = 0
	c.run.current_floor = 6; c.run.act = 1; c.run.phase = "BATTLE_PREP"
	c.tower.begin_floor()
	var boss_id := c.tower.current_enemy_id
	c.start_battle()
	c.battle.state.player_hp = 1; c.battle.state.player_shield = 0
	c.battle.state.enemy_spd = 999; c.battle.state.enemy_atk = 99999; c.battle.state.player_spd = 1
	c.submit_command(9)
	ck(c.run.phase == "BATTLE_DEFEAT", "phase B: defeat reached")
	ck(c.save_game(1), "phase B: defeat save ok")
	var pb_snap := c.save_manager.load_run(1)
	ck(pb_snap != null and pb_snap.phase == "BATTLE_PREP" and pb_snap.hp == c.tower.pre_battle_hp and bool(pb_snap.saved_context.get("from_battle", false)), "phase B: defeat save stores pre-battle snapshot")
	ck(c.load_game(1) and c.run.had_defeat_or_retry and c.tower.current_enemy_id == boss_id and c.run.hp == pb_snap.hp, "defeat returns to same 6F boss and preserves retry flag")
	pb_snap.saved_context = {}; pb_snap.phase = "BATTLE_DEFEAT"; pb_snap.current_floor = 3
	ck(c.save_manager.save_run(2, pb_snap) and c.save_manager.save_meta_slot(2, c.tower.meta), "phase B: legacy defeat save written")
	ck(c.load_game(2), "phase B: legacy defeat save loads")
	ck(c.run.phase == "ROUTE_SELECT" and c.shell != null and c.shell.find_child("RouteView", true, false) != null, "phase B: legacy defeat save safely degrades to floor start")
	await process_frame
	ck(is_instance_valid(c.active_modal) and _has_label_text(c.active_modal, "旧档缺少现场信息"), "legacy fallback explains recovery")
	c.close_modal()
	c.save_manager = pb_old_sm
	_delete_dir(pb_save_dir)

	# ── Phase B 批次 2/2：选路先手与防御 / 战前顺序预览 / 一键装配响应 / 1F 引导条 ──
	c.battle_skip_animation = true; c.onboarding_dismissed = false
	c.run.current_floor = 2; c.run.act = 1; c.run.phase = "ROUTE_SELECT"; c.run.hp = c.run.max_hp
	c.tower.pending_rewards.clear(); c.tower.current_draft_kind = ""; c.reset_pending_draft_state()
	c.tower.route_options.clear(); c.tower.begin_floor()
	c.continue_floor()
	await process_frame
	var p2_route: Node = c.shell.find_child("RouteView", true, false) if c.shell != null else null
	var p2_spd: Node = p2_route.find_child("RouteSpeedPill", true, false) if p2_route != null else null
	ck(p2_spd != null, "phase B2: route speed pill present")
	ck(p2_spd != null and _has_label_text(p2_spd, "速 ") and (_has_label_text(p2_spd, "先手") or _has_label_text(p2_spd, "动")), "phase B2: route speed pill shows initiative or multi-action")
	ck(p2_route != null and _has_label_text(p2_route, "防 "), "phase B2: route battle card shows defense")
	ck(p2_route != null and _has_label_text(p2_route, "高风险精英"), "phase B2: act1 elite route card warns risk and reward")
	var p2_enemy := c.tower._enemy(int(c.tower.route_options[0].get("enemy_id", 1)))
	var p2_old_spd := c.run.spd
	c.run.spd = maxi(int(p2_enemy.get("spd", 0)) * 2, 1)
	c.continue_floor()
	await process_frame
	var p2_fast_route: Node = c.shell.find_child("RouteView", true, false)
	var p2_fast_pill: Node = p2_fast_route.find_child("RouteSpeedPill", true, false) if p2_fast_route != null else null
	ck(p2_fast_pill != null and _has_label_text(p2_fast_pill, "我2动"), "phase B2: route speed pill shows multi-action when faster")
	c.run.spd = p2_old_spd
	# 战前首回合顺序预览
	c.run.phase = "BATTLE_PREP"; c.tower.current_enemy_id = int(c.tower.route_options[0].get("enemy_id", 1))
	c.open_prep()
	await process_frame
	var p2_prep: Node = c.shell.find_child("BattlePrep", true, false) if c.shell != null else null
	var p2_tp: Node = p2_prep.find_child("PrepTurnOrderPill", true, false) if p2_prep != null else null
	ck(p2_tp != null and _has_label_text(p2_tp, "首回合顺序：") and _has_label_text(p2_tp, "→"), "phase B2: prep turn order pill present")
	# 技能一键装配并设响应：只写停用槽，绝不覆盖已启用规则
	c.run.unlocked_extra_skills = [18]; c.run.equipped_extra_skills = [0, 0, 0, 0]
	for i in range(c.run.gambit_rules.size()):
		var gr: GambitRule = c.run.gambit_rules[i]
		gr.enabled = i != 1; gr.cond1 = 0; gr.arg1 = 0; gr.cond2 = 0; gr.arg2 = 0; gr.skill_id = 0; gr.chip_id = 0
	c.run.gambit_rules[0].enabled = true; c.run.gambit_rules[0].skill_id = 3
	c.run.gambit_rules[0].cond1 = 27; c.run.gambit_rules[0].cond2 = 47; c.run.gambit_rules[0].arg2 = 30
	var p2_sc = load("res://src/scenes/skill_config_view.tscn").instantiate()
	c.page_root.add_child(p2_sc); p2_sc.setup(c)
	ck(p2_sc.find_child("EquipRespBtn_18", true, false) != null, "phase B2: pool shows equip-and-response button")
	for i in range(c.run.gambit_rules.size()): c.run.gambit_rules[i].enabled = true
	p2_sc.setup(c)
	ck(not p2_sc.equip_and_set_response(18) and not c.run.equipped_extra_skills.has(18), "phase B2: no disabled rule refuses without equipping")
	c.run.gambit_rules[1].enabled = false
	ck(p2_sc.equip_and_set_response(18), "phase B2: equip_and_set_response succeeds")
	var p2_r0: GambitRule = c.run.gambit_rules[0]; var p2_r1: GambitRule = c.run.gambit_rules[1]
	ck(p2_r0.enabled and p2_r0.skill_id == 3 and p2_r0.cond1 == 27 and p2_r0.cond2 == 47 and p2_r0.arg2 == 30, "phase B2: enabled rule untouched")
	ck(p2_r1.enabled and p2_r1.cond1 == 23 and p2_r1.arg1 == 0 and p2_r1.cond2 == 0 and p2_r1.arg2 == 0 and p2_r1.skill_id == 18 and p2_r1.chip_id == 0, "phase B2: first disabled rule becomes response rule")
	ck(c.run.equipped_extra_skills.has(18), "phase B2: skill equipped into empty slot")
	ck(_has_label_text(p2_sc, "创建响应规则"), "phase B2: success notice shown")
	p2_r1.enabled = false; p2_r1.chip_id = 1; p2_r1.cond2 = 47; p2_r1.arg2 = 30
	var saved_rule := p2_r1.signature()
	c.run.equipped_extra_skills = [0,0,0,0]
	c.run.gambit_rules[6].enabled = false
	ck(p2_sc.equip_and_set_response(18) and c.run.gambit_rules[6].skill_id == 18 and p2_r1.signature() == saved_rule, "prefer later empty rule over configured one")
	c.run.equipped_extra_skills = [13,14,15,16]
	ck(not p2_sc.equip_and_set_response(18) and p2_r1.signature() == saved_rule, "full skill slots reject without mutation")
	c.run.equipped_extra_skills = [0,0,0,0]
	p2_sc.equip_and_set_response(18)
	ck(is_instance_valid(c.active_modal) and _has_label_text(c.active_modal, "基础消耗 40 能量"), "replacement shows response cost")
	c.close_modal()
	ck(p2_r1.signature() == saved_rule and not c.run.equipped_extra_skills.has(18), "cancel keeps skill, conditions and chip")
	p2_sc.equip_and_set_response(18)
	if is_instance_valid(c.active_modal): c.active_modal.footer.get_child(1).pressed.emit()
	ck(p2_r1.enabled and p2_r1.chip_id == 0 and p2_r1.cond2 == 0 and c.run.equipped_extra_skills.has(18), "confirm commits both changes")
	p2_sc.queue_free()
	await process_frame
	# 1F 战斗引导条可关闭且后续战斗不再出现
	c.run.current_floor = 1; c.run.act = 1; c.run.phase = "BATTLE_PREP"; c.tower.current_enemy_id = 1; c.run.hp = c.run.max_hp
	c.onboarding_dismissed = false
	c.start_battle()
	await process_frame
	var p2_bv: Node = c.current_battle_view
	var p2_onb: Control = p2_bv.find_child("OnboardingBanner", true, false) as Control if p2_bv != null else null
	ck(p2_onb != null and p2_onb.visible, "phase B2: 1F battle shows onboarding banner")
	ck(p2_onb != null and _has_label_text(p2_onb, "引导："), "phase B2: onboarding banner shows guide text")
	ck(p2_bv != null and p2_bv.find_child("OnboardingText", true, false) != null, "phase B2: onboarding text node present")
	var p2_dismiss: Button = p2_bv.find_child("DismissOnboardingBtn", true, false) as Button if p2_bv != null else null
	ck(p2_dismiss != null, "phase B2: onboarding dismiss button present")
	if p2_dismiss != null: p2_dismiss.pressed.emit()
	ck(c.onboarding_dismissed and p2_onb != null and not p2_onb.visible, "phase B2: dismiss hides onboarding banner")
	c.run.current_floor = 1; c.run.act = 1; c.run.phase = "BATTLE_PREP"; c.tower.current_enemy_id = 1; c.run.hp = c.run.max_hp
	c.start_battle()
	await process_frame
	var p2_bv2: Node = c.current_battle_view
	var p2_onb2: Control = p2_bv2.find_child("OnboardingBanner", true, false) as Control if p2_bv2 != null else null
	ck(p2_bv2 != null and (p2_onb2 == null or not p2_onb2.visible), "phase B2: dismissed onboarding stays hidden in later battles")

	DialogicStoryBridge.stop_if_running()
	await process_frame
	await process_frame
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

func _check_draft_resume(c: GameController, origin: String) -> void:
	var items := c.current_draft_options()
	var kind := c.loot_kind()
	var coins := c.run.coins
	var selected := items.back() as int if not items.is_empty() else -1
	c.note_pending_draft_selection(selected)
	c.show_gambit_editor(); c.return_from_side_view()
	ck(_draft_view(c) != null and c.current_draft_options() == items and c.pending_draft_selected == selected, origin + " side view keeps selection")
	ck(c.save_game(1) and c.load_game(1) and c.has_pending_draft() and c.loot_kind() == kind and c.current_draft_options() == items and c.pending_draft_selected == selected and c.run.coins == coins, origin + " save preserves draft and cost")

func _draft_view(c: GameController) -> Node:
	if c == null or c.shell == null or not is_instance_valid(c.shell):
		return null
	return c.shell.find_child("LootDraft", true, false)

func _draft_options(view: Node) -> Array:
	if view == null:
		return []
	return (view.get("options") as Array).duplicate()

func _press_named(root: Node, node_name: String) -> bool:
	if root == null:
		return false
	var b := root.find_child(node_name, true, false) as Button
	if b == null:
		return false
	b.pressed.emit()
	return true

func _same_int_array(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if int(a[i]) != int(b[i]):
			return false
	return true
