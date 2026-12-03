extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	for p in ["res://src/scenes/main.tscn","res://src/scenes/title_screen.tscn","res://src/scenes/employee_select.tscn","res://src/scenes/components/tower_hud.tscn","res://src/scenes/battle_prep_view.tscn","res://src/scenes/battle_view.tscn","res://src/scenes/loot_draft_view.tscn","res://src/scenes/route_view.tscn"]:
		var ps=load(p); ck(ps!=null,"load %s"%p)
		if ps!=null:
			var inst=ps.instantiate(); ck(inst!=null,"instantiate %s"%p); inst.queue_free()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	ck(main.get_node_or_null("UILayer")!=null,"main UILayer")
	var c:GameController=main
	var emp=load("res://src/scenes/employee_select.tscn").instantiate(); c.page_root.add_child(emp); emp.setup(c); ck(emp.grid!=null and emp.grid.get_child_count()==4,"employee 4 cards"); emp._refresh_cards(); ck(true,"employee refresh safe")
	ck(not FileAccess.get_file_as_string("res://project.godot").contains("[dialogic]"),"dialogic disabled")
	ck(c.data!=null and c.save_manager!=null,"controller deps")
	c.start_new_game(1); ck(c.run.current_floor==1 and c.run.phase=="BATTLE_PREP","new game 1F prep")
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
