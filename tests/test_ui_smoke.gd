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
	var tmp_save := "user://dsh_smoke_saves_%d" % Time.get_ticks_usec()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	ck(main.get_node_or_null("UILayer")!=null,"main UILayer")
	var c:GameController=main
	c.save_manager = SaveManager.new(tmp_save)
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
	var all_skill_desc_ok := true
	for partner_v in c.data.partners():
		var partner: Dictionary = partner_v as Dictionary
		var skills: Array = partner.get("skills", [])
		if skills.size() != 4:
			all_skill_desc_ok = false
		for skill_v in skills:
			var skill: Dictionary = skill_v as Dictionary
			if not str(skill.get("desc", "")).contains("％"):
				all_skill_desc_ok = false
	ck(all_skill_desc_ok, "all 5 partners have 4 default skill descs with multipliers")
	# new game onboarding flow / BGM
	c.show_maou_setup()
	var maou_page: Node = c.page_root.get_child(0) if c.page_root.get_child_count() > 0 else null
	ck(maou_page != null and maou_page.name == "MaouSetup", "maou setup page")
	ck(not _all_text(maou_page).contains("星塔的魔王 · 启程"), "maou setup has no bottom departure pill")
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
	ck(partner_footer != null and partner_footer.get_child_count() == 0 and not (partner_footer as Control).visible, "partner portrait footer has no independent element pill")
	var switch_strip: Node = partner_page.find_child("PartnerSwitchStrip", true, false)
	ck(switch_strip != null and switch_strip.get_child_count() == 5, "partner switch cards retain five top element labels")
	var details_content: Node = partner_page.get("details_content")
	var details_header: Node = details_content.get_child(0) if details_content != null and details_content.get_child_count() > 0 else null
	ck(details_header != null and details_header.get_child_count() == 1, "partner details header has no independent element pill")
	var yellow_card: Node = partner_page.find_child("ElementSynergyCard", true, false)
	ck(yellow_card != null, "partner yellow element synergy card present")
	ck(yellow_card != null and _all_text(yellow_card).contains("破韧效果") and not _all_text(yellow_card).contains("耀光爆裂"), "yellow synergy card uses unified break text")
	var all_partners_no_weapon: bool = true
	for pid in ["laru", "caramel", "chitose", "natsuka", "xiaohe"]:
		partner_page._select_partner(pid)
		if _all_text(partner_page).contains("武器 · "):
			all_partners_no_weapon = false
	partner_page._select_partner("laru")
	ck(all_partners_no_weapon, "partner select has no weapon pill for any of 5 partners")
	ck(c.bgm.current_track == "partner_laru", "partner laru bgm")
	c.confirm_maou_setup("male", "星旅者")
	ck(c.pending_master_name == "星旅者", "custom master name stored")
	ck(c.pending_master_gender == "male", "male gender stored")
	c.start_new_game(1); ck(c.run.current_floor==1 and c.run.phase=="BATTLE_PREP","new game 1F prep")
	var auto_1f := c.save_manager.load_run(0)
	ck(auto_1f != null and auto_1f.current_floor == 1 and auto_1f.phase == "BATTLE_PREP", "new game writes 1F autosave slot 0")
	ck(c.save_game(1) and c.save_manager.load_run(1) != null and c.save_manager.load_run(1).current_floor == 1, "manual slot 1 saved at 1F")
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
	var cp_card: Node = c.current_battle_view.get("cmd_points_card") if c.current_battle_view != null else null
	ck(cp_card != null and not _all_text(cp_card).contains("协同："), "battle CmdPointsCard has no synergy subtitle")
	c.battle.state.enemy_hp=1; c.submit_command(0)
	ck(c.run.phase=="LOOT_DRAFT","1F loot")
	var opts=c.loot_options(); ck(opts.size()>0,"loot options")
	c.confirm_loot(opts[0]); ck(c.run.current_floor==2,"loot to 2F")
	c.continue_floor(); ck(c.page_root.get_child_count()>0,"2F route page")
	var auto_2f := c.save_manager.load_run(0)
	ck(auto_2f != null and auto_2f.current_floor == 2, "2F start updates autosave slot 0")
	var manual_1f := c.save_manager.load_run(1)
	ck(manual_1f != null and manual_1f.current_floor == 1, "manual slot 1 is not overwritten by autosave")
	ck(c.load_game(0), "load autosave slot 0")
	ck(c.run.current_floor == 2 and c.tower.route_options.size() == 3, "autosave load restores 2F with three routes")
	ck(c.current_slot == 0, "autosave load never selects a manual slot")
	# title page autosave banner
	c.show_title()
	await process_frame
	var title_auto_page: Node = c.page_root.get_child(0)
	var load_btn := _find_button_by_text(title_auto_page, "读取存档")
	ck(load_btn != null, "title load-save button present")
	if load_btn != null:
		load_btn.pressed.emit()
	await process_frame
	var auto_slot_btn: Button = title_auto_page.find_child("AutoSaveSlotBtn", true, false) as Button
	ck(auto_slot_btn != null and auto_slot_btn.text.contains("自动存档：2F"), "title page shows 2F autosave button")
	ck(c.load_game(0) and c.run.current_floor == 2, "restore 2F autosave after title check")
	# return-title confirmation
	var return_btn: Button = c.page_root.find_child("ReturnTitleBtn", true, false) as Button
	ck(return_btn != null, "tower HUD return-title button present")
	if return_btn != null:
		return_btn.pressed.emit()
	await process_frame
	var return_overlay: Node = c.page_root.find_child("ReturnTitleConfirmOverlay", true, false)
	ck(return_overlay != null and c.shell != null, "return title asks for confirmation instead of leaving immediately")
	var cancel_return: Button = null
	if return_overlay != null:
		cancel_return = return_overlay.find_child("CancelReturnTitleBtn", true, false) as Button
	ck(cancel_return != null, "return title cancel button present")
	if cancel_return != null:
		cancel_return.pressed.emit()
	await process_frame
	ck(c.page_root.find_child("ReturnTitleConfirmOverlay", true, false) == null and c.shell != null, "return title cancel keeps current page")
	if return_btn != null:
		return_btn.pressed.emit()
	await process_frame
	return_overlay = c.page_root.find_child("ReturnTitleConfirmOverlay", true, false)
	var confirm_return: Button = null
	if return_overlay != null:
		confirm_return = return_overlay.find_child("ConfirmReturnTitleBtn", true, false) as Button
	ck(confirm_return != null, "return title confirm button present")
	if confirm_return != null:
		confirm_return.pressed.emit()
	await process_frame
	await process_frame
	ck(c.shell == null and c.page_root.find_child("MenuButtons", true, false) != null, "return title confirm switches to title page")
	ck(c.load_game(0) and c.run.current_floor == 2, "restore 2F after return-title flow")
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
	var title_page: Node = c.page_root.get_child(0)
	var title_text := _all_text(title_page)
	var expected_ver := "v" + str(ProjectSettings.get_setting("application/config/version", ""))
	ck(not title_text.contains("星塔旅人 · STELLA SORA"), "title screen has no top-left stella sora pill")
	ck(expected_ver.length() > 1 and title_text.contains(expected_ver) and not title_text.contains("v0.9.2"), "title screen displays version from project settings")
	ck(title_page.find_child("CopyrightMicroNotice", true, false) != null, "title page has copyright micro notice")
	var disclaimer_btn := title_page.find_child("DisclaimerBtn", true, false) as Button
	ck(disclaimer_btn != null, "title page has disclaimer button")
	ck(title_page.get_node_or_null("DisclaimerOverlay") == null, "title page does not auto-open disclaimer overlay")
	if disclaimer_btn != null:
		disclaimer_btn.pressed.emit()
	await process_frame
	var disclaimer_overlay: Node = title_page.get_node_or_null("DisclaimerOverlay")
	ck(disclaimer_overlay != null, "disclaimer overlay opens on button click")
	var disclaimer_text := _all_text(disclaimer_overlay) if disclaimer_overlay != null else ""
	ck(disclaimer_text.contains("Yostar") and disclaimer_text.contains("2468599729@qq.com"), "disclaimer overlay contains rights holder and contact")
	var disclaimer_close: Button = null
	if disclaimer_overlay != null:
		disclaimer_close = disclaimer_overlay.find_child("DisclaimerCloseBtn", true, false) as Button
	ck(disclaimer_close != null, "disclaimer overlay has close button")
	if disclaimer_close != null:
		disclaimer_close.pressed.emit()
	await process_frame
	ck(title_page.get_node_or_null("DisclaimerOverlay") == null, "disclaimer overlay closes normally")
	# quit not called
	main.queue_free()
	await process_frame
	_delete_dir(tmp_save)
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

func _find_button_by_text(root: Node, needle: String) -> Button:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.text.contains(needle):
			return button
	return null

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
