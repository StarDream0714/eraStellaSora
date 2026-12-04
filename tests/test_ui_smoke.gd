extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	for p in ["res://src/scenes/main.tscn","res://src/scenes/title_screen.tscn","res://src/scenes/maou_setup.tscn","res://src/scenes/partner_select.tscn","res://src/scenes/employee_select.tscn","res://src/scenes/components/tower_hud.tscn","res://src/scenes/battle_prep_view.tscn","res://src/scenes/battle_view.tscn","res://src/scenes/loot_draft_view.tscn","res://src/scenes/route_view.tscn"]:
		var ps=load(p); ck(ps!=null,"load %s"%p)
		if ps!=null:
			var inst=ps.instantiate(); ck(inst!=null,"instantiate %s"%p); inst.queue_free()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	ck(main.get_node_or_null("UILayer")!=null,"main UILayer")
	var c:GameController=main
	var emp=load("res://src/scenes/employee_select.tscn").instantiate(); c.page_root.add_child(emp); emp.setup(c); ck(emp.grid!=null and emp.grid.get_child_count()==4,"employee 4 cards"); emp._refresh_cards(); ck(true,"employee refresh safe")
	var emp_text := _all_text(emp)
	ck(not emp_text.contains("4 位星塔同行者"), "employee page no old 4-companion heading")
	ck(not emp_text.contains("被动"), "employee page no passive tag")
	ck(emp_text.contains("潜能"), "employee page shows potential tag")
	var emp_cards: Array = emp.get("cards")
	var emp_layout_ok: bool = emp_cards.size() == 4
	for card_v in emp_cards:
		var card := card_v as PanelContainer
		var card_h: Node = card.get_child(0)
		var card_rv: Node = card_h.get_child(1)
		var pot_row: Node = card_rv.get_child(1)
		var desc_label: Node = card_rv.get_child(2)
		var ult_row: Node = card_rv.get_child(3)
		if not _all_text(pot_row).contains("潜能"):
			emp_layout_ok = false
		if not (desc_label is Label) or str((desc_label as Label).text).strip_edges() == "":
			emp_layout_ok = false
		if not _all_text(ult_row).contains("绝技"):
			emp_layout_ok = false
	ck(emp_layout_ok, "employee card description sits between potential and ultimate rows")
	ck(FileAccess.get_file_as_string("res://project.godot").contains("[dialogic]"),"dialogic enabled")
	ck(c.data!=null and c.save_manager!=null,"controller deps")
	# new game onboarding flow / BGM
	c.show_maou_setup()
	var maou_page: Node = c.page_root.get_child(0) if c.page_root.get_child_count() > 0 else null
	ck(maou_page != null and maou_page.name == "MaouSetup", "maou setup page")
	ck(c.bgm.current_track == "title", "maou setup title bgm")
	c.confirm_maou_setup("female", "")
	ck(c.pending_master_name == "魔王", "empty name defaults to 魔王")
	ck(c.pending_master_gender == "female", "female gender stored")
	var partner_page: Node = c.page_root.get_child(0) if c.page_root.get_child_count() > 0 else null
	ck(partner_page != null and partner_page.name == "PartnerSelect", "partner select page")
	var partner_chrome := _ui_chrome_text(partner_page)
	ck(not partner_chrome.contains("恩赐意志采购部"), "partner page no old affiliation label")
	ck(not partner_chrome.contains("自由切换"), "partner page no old free-switch copy")
	ck(not partner_chrome.contains("5 位搭档各有专属"), "partner page no old five-partner copy")
	var partner_footer: Node = partner_page.find_child("PortraitFooter", true, false)
	ck(partner_footer != null and not _all_text(partner_footer).contains("武器 · "), "partner portrait footer has no weapon label")
	ck(c.bgm.current_track == "partner_laru", "partner laru bgm")
	c.confirm_maou_setup("male", "星旅者")
	ck(c.pending_master_name == "星旅者", "custom master name stored")
	ck(c.pending_master_gender == "male", "male gender stored")
	c.start_new_game(1); ck(c.run.current_floor==1 and c.run.phase=="BATTLE_PREP","new game 1F prep")
	ck(c.bgm.current_track=="story_opening","new game opening bgm")
	DialogicStoryBridge.skip_current_timeline()
	await process_frame
	await create_timer(0.15).timeout
	DialogicStoryBridge.skip_current_timeline()
	await create_timer(0.2).timeout
	ck(c.bgm.current_track=="tower","opening skip -> 1F prep tower bgm")
	ck(c.run.master_name == "星旅者" and c.run.master_gender == "male", "new game master persisted to run")
	ck(c.next_fixed()=="5F 营火休整","next fixed 5F")
	var hud=load("res://src/scenes/components/tower_hud.tscn").instantiate(); hud.setup(c); ck(hud.find_child("Floor",true,false).text.contains("1F"),"hud floor")
	hud.queue_free()
	c.open_prep(); ck(c.page_root.get_child_count()>0,"prep page")
	c.start_battle(); ck(c.battle!=null and c.run.phase=="IN_BATTLE","battle start")
	c.battle.state.enemy_hp=1; c.submit_command(0)
	ck(c.run.phase=="LOOT_DRAFT","1F loot")
	var opts=c.loot_options(); ck(opts.size()>0,"loot options")
	c.confirm_loot(opts[0]); ck(c.run.current_floor==2,"loot to 2F")
	c.continue_floor(); ck(c.page_root.get_child_count()>0,"2F route page")
	# save/read
	c.save_game(1); ck(c.load_game(1),"save load")
	ck(c.run.current_floor>=2,"loaded floor")
	ck(c.run.master_name == "星旅者" and c.run.master_gender == "male", "master persisted through save load")
	# defeat/retry
	var t=TowerEngine.new(c.data,RandomNumberGenerator.new()); t.start_new_run(1,5); t.run.hp=1; t.run.atk=1; t.run.spd=1; t.run.phase="BATTLE_PREP"; t.current_enemy_id=130; t.start_battle(); t.battle_engine.state.player_hp=1; t.battle_engine.state.enemy_atk=9999; t.battle_engine.state.enemy_spd=99; t.battle_engine.state.phase="DEFEAT"; t._finish_battle()
	ck(t.run.phase=="BATTLE_DEFEAT","defeat phase")
	var hp=t.pre_battle_hp; t.retry_battle(); ck(t.run.phase=="BATTLE_PREP" and t.run.hp==hp,"retry prep/hp")
	ck(t.last_battle_stats.has("turns") and t.last_battle_stats.has("max_dmg"),"review stats")
	# employee/phase
	c.show_employee_select(); ck(c.page_root.get_child_count()>0,"employee page")
	c.show_title(); ck(c.page_root.get_child_count()>0,"title page")
	# quit not called
	main.queue_free()
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_SMOKE_PASS"); quit(0)
	else: print("UI_SMOKE_FAIL"); quit(1)

func _all_text(root: Node) -> String:
	var parts: Array[String] = []
	for lbl in root.find_children("*", "Label", true, false):
		parts.append(str((lbl as Label).text))
	for btn in root.find_children("*", "Button", true, false):
		parts.append(str((btn as Button).text))
	return "\n".join(parts)

func _ui_chrome_text(root: Node) -> String:
	# 长文本是角色介绍/台词等叙事文案；界面 chrome 只取短标签，便于卡住旧版标题残留。
	var parts: Array[String] = []
	for lbl in root.find_children("*", "Label", true, false):
		var t := str((lbl as Label).text)
		if t.length() <= 40:
			parts.append(t)
	for btn in root.find_children("*", "Button", true, false):
		parts.append(str((btn as Button).text))
	return "\n".join(parts)
