extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	for p in ["res://src/scenes/components/story_overlay.tscn","res://src/scenes/shop_view.tscn","res://src/scenes/campfire_view.tscn","res://src/scenes/event_view.tscn","res://src/scenes/employee_view.tscn"]:
		var ps=load(p); ck(ps!=null,"load %s"%p); if ps: var i=ps.instantiate(); ck(i!=null,"inst %s"%p); i.queue_free()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	var c:GameController=main; c.start_new_game(1)
	# story overlay
	var so=load("res://src/scenes/components/story_overlay.tscn").instantiate(); c.page_root.add_child(so); so.setup(c)
	var lines: Array[String] = ["%CALLNAME:MASTER%与%CALLNAME:TARGET%","第二行"]
	so.play_lines("测试",lines,"解锁")
	ck(so.steps.size()==2,"story 2 steps")
	so.advance(); ck(so.cursor==1,"story advance")
	so.skip_all(); ck(not so.visible,"story skip")
	so.on_done=Callable(); so.play_function("KOJO_K1_SCENE_2",{})
	ck(so.steps.size()>0,"story function")
	so.skip_all(); ck(so.completed,"story callback")
	# shop
	c.run.coins=5000; c.run.current_floor=2; c.run.phase="SHOP"; c.tower.shop_session=c.tower.shop.begin_session(c.run)
	c.show_shop(); ck(c.page_root.get_child_count()>0,"shop page")
	c.run.potentials["25"]=1; ck(c.shop_discount_text().contains("85"),"shop 85")
	ck(c.shop_item_price(1)==510,"shop item 85 price")
	c.run.employee_ult_id=2; ck(c.shop_discount_text().contains("75"),"shop 75")
	var old_hp=c.run.max_hp; var sp=c.buy_spirit(0); ck(bool(sp.ok) and c.run.max_hp==old_hp+30,"shop spirit")
	var shop_page=c.page_root.get_child(0); ck(shop_page.has_method("setup"),"shop rebuild")
	# chip buy -> loot -> return shop
	c.run.coins=5000; var before_floor=c.run.current_floor
	var buy=c.buy_shop_item(2); print("BUY",buy,"PAGE",c.page_root.get_child(0).name,"COINS",c.run.coins)
	ck(bool(buy.ok) and c.shell.find_child("LootDraft",true,false)!=null,"chip loot page")
	var opts=c.loot_options(); ck(opts.size()>0,"chip options")
	c.confirm_loot(opts[0]); ck(c.run.current_floor==before_floor and c.shell.find_child("ShopView",true,false)!=null,"loot return shop no floor")
	# gift favor
	c.run.favor=19; c.run.bond_lv=0; var gift=c.buy_shop_item(4); ck(bool(gift.ok) and c.run.favor==31,"gift favor")
	# reset
	var steps=c.run.spirit_buy_counts.get("0",0); c.run.coins=5000; var rs=c.reset_shop(); ck(bool(rs.ok) and c.run.spirit_buy_counts.get("0",0)==steps,"reset keeps steps")
	c.run.shop_reset_used=3; var rs2=c.reset_shop(); ck(not bool(rs2.ok),"reset limit4")
	# campfire
	c.run.hp=100; c.run.max_hp=300; c.run.phase="CAMPFIRE"; c.show_campfire(); c.campfire_action(1); ck(c.run.hp==250,"camp heal 50")
	c.leave_shop(); ck(c.run.current_floor>before_floor,"leave shop advance")
	# event
	c.run.current_floor=2; c.run.phase="EVENT_ACTIVE"; c.tower.current_event_id=0; c.run.coins=0; c.show_event(); ck(c.page_root.get_child_count()>0,"event page")
	var er=c.event_action(1); ck(not bool(er.get("ok",true)),"event insufficient")
	c.run.coins=500; c.tower.current_event_id=0; er=c.event_action(1); ck(bool(er.get("ok",false)),"event success")
	# event draft
	c.run.phase="EVENT_ACTIVE"; c.tower.current_event_id=1; c.tower.current_draft_kind=""; var evd=c.event_action(2); print("EV",evd,"PAGE",c.page_root.get_child(0).name)
	ck(c.shell.find_child("LootDraft",true,false)!=null,"event draft page")
	# campfire talk temp
	c.run.phase="CAMPFIRE"; c.run.favor=40; c.campfire_action(3); ck(c.run.temp_dmg_bonus_pct==15,"camp talk temp")
	# employee
	c.run.phase="EMPLOYEE_ACTIVE"; c.run.selected_employee_id=1; c.run.employee_step=0; c.tower.current_event_id=-1; c.tower.employee_system.enter(c.run,c.tower.meta); c.show_employee(); ck(c.page_root.get_child_count()>0,"employee page")
	var er2=c.employee_action(1); ck(bool(er2.get("ok",false)),"employee option")
	# mirror fail
	c.run.phase="EMPLOYEE_ACTIVE"; c.run.selected_employee_id=4; c.run.is_mirror_battle=true; c.run.hp=50; c.tower.pre_battle_hp=50; c.run.phase="BATTLE_PREP"; c.tower.current_enemy_id=1; c.start_battle(); c.battle.state.phase="DEFEAT"; c.tower._finish_battle(); ck(c.run.hp==50 and not c.run.had_defeat_or_retry,"mirror safe")
	# placeholders removed
	var route_text=FileAccess.get_file_as_string("res://src/scenes/route_view.gd")
	ck(not route_text.contains("M3-C"),"no route placeholder")
	ck(not route_text.contains("建设中"),"no construction placeholder")
	# temp labels
	c.run.temp_start_energy=40; c.open_prep(); ck(c.run.temp_start_energy==40,"temp energy prep")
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
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_TOWER_FLOW_PASS"); quit(0)
	else: print("UI_TOWER_FLOW_FAIL"); quit(1)
