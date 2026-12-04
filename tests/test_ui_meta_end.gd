extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	for p in ["res://src/scenes/white_room_view.tscn","res://src/scenes/components/bestiary_view.tscn","res://src/scenes/components/status_popup.tscn","res://src/scenes/gallery_view.tscn","res://src/scenes/components/tutorial_view.tscn"]:
		var ps=load(p); ck(ps!=null,"load %s"%p); if ps: var i=ps.instantiate(); ck(i!=null,"inst %s"%p); i.queue_free()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	var c:GameController=main
	var tmp:="user://r3_test_%d" % Time.get_ticks_usec()
	c.save_manager=SaveManager.new(tmp)
	c.start_new_game(1)
	# portrait
	var holder:=Control.new(); c.page_root.add_child(holder); PortraitLoader.apply_portrait(holder,"laru","菈露","搭档")
	ck(holder.get_child_count()>0,"portrait existing")
	var holder2:=Control.new(); c.page_root.add_child(holder2); PortraitLoader.apply_portrait(holder2,"missing","未知","占位")
	ck(holder2.get_child_count()>0,"portrait fallback")
	# bestiary
	c.tower.meta=MetaProfile.new(); c.meta=c.tower.meta
	var bv=load("res://src/scenes/components/bestiary_view.tscn").instantiate(); c.page_root.add_child(bv); bv.setup(c)
	ck(bv.entries.size()==30,"bestiary 30")
	bv.select_enemy(1); ck(bv.selected==1,"unmet selectable")
	var e1=c.tower.white_room.get_enemy_entry(1,c.tower.meta); ck(e1.state=="UNMET" and e1.greyed_out,"unmet state")
	ck(int(e1.hp)>0 and int(e1.atk)>0,"unmet panel")
	ck(not bool(e1.rules[0].revealed),"unmet rules hidden")
	c.tower.meta.record_enemy_met(1); c.tower.meta.record_enemy_rule(1,0); var e2=c.tower.white_room.get_enemy_entry(1,c.tower.meta); ck(e2.state=="MET","met state")
	c.tower.meta.unlock_all_enemy_rules(1,2); var e3=c.tower.white_room.get_enemy_entry(1,c.tower.meta); ck(e3.state=="COMPLETE" and e3.completed,"complete state")
	# status
	c.show_status(); ck(c.page_root.get_child_count()>0,"status popup")
	# white room fail
	c.run.phase="RUN_FAILED"; var before=c.tower.meta.attempt_count; c.finish_run(); ck(c.tower.meta.attempt_count==before+1 and c.tower.meta.rift_visited,"white attempt")
	ck(c.page_root.get_child(0).name=="WhiteRoom","white page")
	var seal=c.run.mem_sealed; c.white_toggle(); ck(c.run.mem_sealed!=seal and c.tower.meta.rift_visited,"toggle keeps rift")
	# depart carry
	c.tower.meta.unlock_all_enemy_rules(2,2); c.tower.meta.unlock_all_enemy_rules(3,2); c.tower.meta.unlock_all_enemy_rules(4,2)
	c.run.mem_sealed=false
	c.white_depart(); ck(c.departing,"depart flag")
	var full=c.tower.meta.get_fully_seen_enemy_count(c.data.enemies())
	c.start_new_game(1); ck(c.run.coins==full*40,"depart coins")
	ck(c.run.mem_sealed==false,"depart seal carried")
	# victory ending flow（Dialogic 结局时间轴 + 平滑进入白色房间）
	c.tower.last_ending={"ending_id":"wind_at_summit","title":"塔顶的风","story_timeline":"ending_01_normal"}
	c.run.phase="RUN_VICTORY"; c.finish_run()
	ck(DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/ending_01_normal.dtl"),"ending timeline started")
	c._after_run_end()
	ck(c.tower.meta.attempt_count>=2,"ending white attempt")
	ck(c.page_root.get_child(0).name=="WhiteRoom","ending white page")
	# 白色房间术语统一：记忆馈赠，无旧词“记忆加成”
	var wr_view := c.page_root.get_child(0)
	var wr_text := _text_of(wr_view)
	ck(wr_text.contains("记忆馈赠"), "white room 记忆馈赠")
	ck(wr_text.contains("封存记忆馈赠") or wr_text.contains("携带记忆馈赠"), "white room 封存/携带文案")
	ck(not wr_text.contains("记忆加成"), "white room 无旧词记忆加成")
	# gallery
	c.show_gallery(); ck(c.page_root.get_child_count()>0,"gallery page")
	# 图鉴 Tab 4/6 详细触发条件与机制；Tab 5 员工档案无触发条件
	var gal4_text := _gallery_text(c, 4)
	for lv in range(1, 6):
		ck(gal4_text.contains("羁绊 LV%d" % lv), "gallery bond lv%d" % lv)
	ck(gal4_text.contains("触发条件"), "gallery bond 触发条件")
	ck(gal4_text.contains("机制说明"), "gallery bond 机制说明")
	ck(gal4_text.contains("既视感的彼端"), "gallery truth row")
	ck(gal4_text.contains("好感达到 20") and gal4_text.contains("声东击西"), "gallery lv1 details")
	var gal6_text := _gallery_text(c, 6)
	ck(gal6_text.contains("特殊结局"), "gallery ending3 subtitle")
	ck(gal6_text.contains("真结局"), "gallery ending2 subtitle")
	ck(gal6_text.contains("普通结局"), "gallery ending1 subtitle")
	ck(gal6_text.contains("触发条件") and gal6_text.contains("机制说明"), "gallery ending 触发/机制")
	ck(gal6_text.contains("未携带【记忆馈赠】"), "gallery ending3 未携带")
	ck(gal6_text.contains("与尝试次数无关"), "gallery ending3 尝试次数无关")
	var gal5_text := _gallery_text(c, 5)
	ck(not gal5_text.contains("触发条件"), "gallery staff no 触发条件")
	ck(not gal5_text.contains("机制说明"), "gallery staff no 机制说明")
	# tutorial
	c.show_tutorial(); var tv=c.page_root.get_child(c.page_root.get_child_count()-1); ck(tv.chapters.size()>=3,"tutorial >=3")
	ck(tv.frame != null and tv.frame._scrollable == false,"tutorial frame not scrollable")
	var all=""; for ch in tv.chapters: all += str(ch.title)+" "+" ".join(ch.lines)
	ck(not all.contains("%"),"tutorial no half percent")
	# new game isolation/presets
	c.tower.meta.tactic_presets=[{"name":"p","rules":[]}]; c.save_manager.save_presets(c.tower.meta); var old_end=c.tower.meta.endings_unlocked.size()
	c.show_employee_select(); c.start_new_game(2); ck(c.meta.attempt_count==0 and not c.meta.rift_visited,"new game clean")
	ck(c.meta.endings_unlocked.is_empty(),"new ending empty")
	ck(c.save_manager.load_presets().size()>0,"presets global")
	# status tabs
	c.show_status(); ck(c.page_root.get_child_count()>0,"status again")
	# status tab 1 embeds a full-size enemy bestiary
	var sp := load("res://src/scenes/components/status_popup.tscn").instantiate() as Node
	c.page_root.add_child(sp)
	sp.call("setup", c)
	sp.set("tab", 1)
	sp.call("_build")
	var bv_tab := sp.find_child("Bestiary", true, false) as Control
	ck(bv_tab != null and bv_tab.custom_minimum_size.y >= 400, "status tab1 bestiary embed")
	sp.free()
	# bestiary filter fresh
	var bv2=load("res://src/scenes/components/bestiary_view.tscn").instantiate(); c.page_root.add_child(bv2); bv2.setup(c); bv2.set_filter(1); ck(bv2.act_filter==1,"bestiary filter")
	# portrait names
	ck(FileAccess.file_exists("res://assets/portraits/laru.png"),"laru asset")
	var bv3=load("res://src/scenes/components/bestiary_view.tscn").instantiate(); c.page_root.add_child(bv3); bv3.setup(c)
	var act1:=0; for e in bv3.entries: if int(e.act)==1: act1+=1
	ck(act1>0,"bestiary act1 count")
	ck(int(e1.default_action_id)>=0,"unmet default action")
	var gal=load("res://src/scenes/gallery_view.tscn").instantiate(); c.page_root.add_child(gal); gal.setup(c); ck(gal.tab==0,"gallery default tab")
	gal.open_ending("wind_at_summit"); ck(DialogicStoryBridge.last_started_paths.has("res://story/partners/laru/ending_01_normal.dtl"),"ending replay dialogic")
	ck(tv.chapters[0].lines.size()>0,"tutorial ch1 body")
	ck(tv.chapters[tv.chapters.size()-1].lines.size()>0,"tutorial last body")
	var wr2=c.tower.white_room.enter_white_room(c.run,c.tower.meta); ck(int(wr2.attempt)>=1,"white room recap attempt")
	ck(str(wr2.recap)!="","white room recap text")
	c.start_new_game(1)
	c.show_presets(); ck(c.active_modal!=null,"preset modal open"); c.close_modal(); ck(c.active_modal==null,"preset modal close")
	c.show_chip_mount(0); ck(c.active_modal!=null,"chip modal open"); c.close_modal(); ck(c.active_modal==null,"chip modal close")
	c.show_condition_picker(0,false); ck(c.active_modal!=null,"cond modal open"); c.close_modal(); ck(c.active_modal==null,"cond modal close")
	c.show_arg_picker(0,false,1); ck(c.active_modal!=null,"arg modal open"); c.close_modal(); ck(c.active_modal==null,"arg modal close")
	c.show_status(); var sf=c.page_root.find_child("ModalFrame",true,false); ck(sf!=null,"status modal open"); if sf: sf.close(); await process_frame; ck(c.page_root.find_child("ModalFrame",true,false)==null,"status modal close")
	c.show_tutorial(); var tf=c.page_root.find_child("ModalFrame",true,false); ck(tf!=null,"tutorial modal open"); if tf: tf.close(); await process_frame; ck(c.page_root.find_child("ModalFrame",true,false)==null,"tutorial modal close")
	DialogicStoryBridge.stop_if_running()
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_META_END_PASS"); quit(0)
	else: print("UI_META_END_FAIL"); quit(1)

func _text_of(root: Node) -> String:
	if root == null:
		return ""
	var out := ""
	for l in root.find_children("*", "Label", true, false):
		out += str((l as Label).text)
	for b in root.find_children("*", "Button", true, false):
		out += str((b as Button).text)
	return out

func _gallery_text(c: GameController, tab_idx: int) -> String:
	var g = load("res://src/scenes/gallery_view.tscn").instantiate()
	c.page_root.add_child(g)
	g.setup(c)
	g.set("tab", tab_idx)
	g.call("_build")
	return _text_of(g)

func _delete(path:String)->void:
	var d:=DirAccess.open(path)
	if d==null: return
	d.list_dir_begin(); var f:=d.get_next()
	while f!="":
		if d.current_is_dir(): _delete(path.path_join(f))
		else: d.remove(f)
		f=d.get_next()
	d.list_dir_end(); DirAccess.remove_absolute(path)
