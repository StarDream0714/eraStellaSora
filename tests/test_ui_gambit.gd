extends SceneTree
var n:int=0
var fail:Array[String]=[]
func ck(ok:bool,m:String)->void:
	n+=1
	if not ok: fail.append(m); print("FAIL ",m)

func _initialize()->void:
	var pslist=["res://src/scenes/gambit_editor_view.tscn","res://src/scenes/components/condition_picker_popup.tscn","res://src/scenes/components/arg_picker_popup.tscn","res://src/scenes/components/chip_mount_popup.tscn","res://src/scenes/skill_config_view.tscn","res://src/scenes/components/preset_popup.tscn"]
	for p in pslist:
		var ps=load(p); ck(ps!=null,"load %s"%p); if ps: var i=ps.instantiate(); ck(i!=null,"inst %s"%p); i.queue_free()
	var main=load("res://src/scenes/main.tscn").instantiate(); get_root().add_child(main); await process_frame
	var c:GameController=main
	var tmp:="user://r3_gambit_%d" % Time.get_ticks_usec()
	c.save_manager=SaveManager.new(tmp)
	c.start_new_game(1)
	var ed=load("res://src/scenes/gambit_editor_view.tscn").instantiate(); c.page_root.add_child(ed); ed.setup(c); c.gambit_editor=ed
	ck(ed.banner=="","new editor no banner")
	ck(ed.selected==0,"default rule1")
	var r=c.run.gambit_rules[0]; var sid=r.skill_id
	ed.move_down(0); ck(c.run.gambit_rules[1].skill_id==sid,"move down")
	ed.move_up(1); ck(c.run.gambit_rules[0].skill_id==sid,"move up")
	var en=r.enabled; ed.toggle_enabled(); ck(r.enabled!=en,"toggle enabled")
	ed._next_skill(); ck(r.skill_id!=sid,"skill cycle")
	# conflict and auto clear
	r.cond2=47; r.arg2=90
	ed.select_rule(0); ed.set_first(27,0)
	ck(r.cond1==27 and r.cond2==0 and ed.banner!="","auto clear conflict")
	ed.conflict_hint=""; ed.set_second(47,90); ck(ed.conflict_hint!="" and r.cond2==0,"reject conflict")
	ed.set_second(47,30); ck(r.cond2==47 and r.arg2==30,"accept legal second")
	# formatter all ids
	var bad:=0; var empty:=0
	for cid in range(71):
		var s:=GambitFormatter.condition_text(c.data,c.run,cid,40)
		if s=="": empty+=1
		if s.contains("%"): bad+=1
	ck(empty==0 and bad==0,"formatter 0-70 clean")
	ck(GambitFormatter.rule_line(c.data,c.run,0,r).contains("→"),"rule line")
	# arg picker
	var ap=load("res://src/scenes/components/arg_picker_popup.tscn").instantiate(); c.page_root.add_child(ap); var got:=0; ap.setup(c,1,1,99,func(v): got=v)
	ck(not ap.submit_text("0"),"arg reject low"); ck(ap.error_text!="","arg error shown")
	ck(ap.submit_text("35") and ap.submitted==35,"arg custom 35")
	var ap2=load("res://src/scenes/components/arg_picker_popup.tscn").instantiate(); c.page_root.add_child(ap2); ap2.setup(c,1,1,99,func(v): got=v); ck(ap2.submit_text("73") and ap2.submitted==73,"arg 73")
	# effective enmax
	var rr=RunState.create(1,1); rr.potentials["11"]=1; ck(GambitFormatter.effective_en_max(rr)==150,"enmax 150")
	ck(GambitFormatter.condition_text(c.data,rr,69,170).contains("当前上限150"),"enmax text clamp")
	# chip
	c.run.chips["6"]=1
	var cm=load("res://src/scenes/components/chip_mount_popup.tscn").instantiate(); c.page_root.add_child(cm); cm.setup(c,0)
	ck(cm.mount(6),"chip mount rule1"); ck(not cm.mount(6),"chip stock reject")
	cm.unmount(); ck(c.run.gambit_rules[0].chip_id==0,"chip unmount")
	# batch chip manager: mount on rule 0 and rule 1, then clear all 8 rules
	c.run.chips["6"]=2
	var cmb=load("res://src/scenes/components/chip_mount_popup.tscn").instantiate(); c.page_root.add_child(cmb); cmb.setup(c,0)
	ck(cmb.mount(6),"batch chip mount rule1")
	cmb.rule_index=1
	ck(cmb.mount(6),"batch chip mount rule2")
	ck(c.run.gambit_rules[0].chip_id==6 and c.run.gambit_rules[1].chip_id==6,"batch chip both mounted")
	cmb.unmount_all()
	ck(c.run.gambit_rules[0].chip_id==0 and c.run.gambit_rules[1].chip_id==0,"batch chip unmount all")
	# skill
	c.run.unlocked_extra_skills=[18]; var sc=load("res://src/scenes/skill_config_view.tscn").instantiate(); c.page_root.add_child(sc); sc.setup(c)
	ck(sc.equip(18),"equip extra18"); ck(not sc.equip(18),"duplicate extra18")
	ck(GambitFormatter.condition_text(c.data,c.run,61,0).contains("净空驱散"),"dynamic extra name")
	# preset degrade
	var pp=load("res://src/scenes/components/preset_popup.tscn").instantiate(); c.page_root.add_child(pp); pp.setup(c)
	c.run.gambit_rules[0].skill_id=18; c.run.gambit_rules[0].chip_id=6; c.run.chips["6"]=1
	pp.save_slot(0,"测试预设"); ck(c.save_manager.load_presets().size()==1,"preset saved")
	var fresh=RunState.create(1,1); fresh.potentials.clear(); fresh.chips.clear(); fresh.unlocked_extra_skills.clear()
	var old_run=c.run; c.run=fresh; var applied=pp.apply_slot(0); ck(pp.warnings.size()>0,"preset warnings")
	c.run=old_run
	# condition popup category
	var cp=load("res://src/scenes/components/condition_picker_popup.tscn").instantiate(); c.page_root.add_child(cp); cp.setup(c,0,true,func(a,b): pass)
	cp.choose_category(3)
	ck(cp.selected_cat==3,"condition cat3 selected")
	ck(cp.get_child_count()==1,"condition single root")
	var cat3_buttons:=_condition_button_count(cp)
	ck(cat3_buttons==6,"condition cat3 has 6 sub buttons")
	cp.choose_category(4)
	ck(cp.selected_cat==4,"condition cat4 selected")
	ck(cp.get_child_count()==1,"condition no stacking root")
	var cat4_buttons:=_condition_button_count(cp)
	ck(cat4_buttons==10 and cat4_buttons!=cat3_buttons+6,"condition pane replaced not stacked")
	# sync prep
	c.show_gambit_editor(); ck(c.page_root.get_child_count()>0,"editor page")
	c.open_prep(); ck(c.page_root.get_child_count()>0,"back prep")
	for rid in range(20,28):
		var rs:=GambitFormatter.condition_text(c.data,c.run,rid,0)
		ck(rs!="" and not rs.contains("%"), "response text %d" % rid)
	# skill kind tags + skill picker modal + condition picker input hints
	ck(GambitFormatter.skill_label(c.data, 0) == "雷霆枪舞（普）", "basic skill tag")
	ck(GambitFormatter.skill_label(c.data, 1) == "震雷刺击（主）", "main skill tag")
	ck(GambitFormatter.skill_label(c.data, 2) == "天雷地涌（辅）", "sub skill tag")
	ck(GambitFormatter.skill_label(c.data, 3) == "疾雷落枪（绝）", "ult skill tag")
	ck(GambitFormatter.skill_label(c.data, 18) == "净空驱散（额外）", "extra skill tag")
	ck(GambitFormatter.condition_picker_text(c.data, c.run, 10).contains("输入数值") and not GambitFormatter.condition_picker_text(c.data, c.run, 10).contains("0"), "condition picker arg hint no 0")
	ck(GambitFormatter.condition_picker_text(c.data, c.run, 33).contains("输入数值") and not GambitFormatter.condition_picker_text(c.data, c.run, 33).contains("%"), "condition picker fullwidth percent")
	var spick = load("res://src/scenes/components/skill_picker_popup.tscn").instantiate()
	c.page_root.add_child(spick)
	var picked: Array[int] = [-1]
	spick.setup(c, 0, func(s): picked[0] = s)
	ck(spick.available_skill_ids().has(18), "skill picker lists equipped extra skill")
	spick.pick_skill(18)
	ck(picked[0] == 18, "skill picker callback sets skill")
	ed.set_skill(18)
	ck(c.run.gambit_rules[0].skill_id == 18, "gambit editor set_skill works")
	spick.queue_free()
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_GAMBIT_PASS"); quit(0)
	else: print("UI_GAMBIT_FAIL"); quit(1)

func _condition_button_count(popup: PanelContainer) -> int:
	var root: Node = popup.get_child(0)
	var right: Node = root.get_child(1)
	var right_box: Node = right.get_child(0)
	var scroll: Node = right_box.get_child(right_box.get_child_count() - 1)
	var list_node: Node = scroll.get_child(0)
	return list_node.get_child_count()

func _delete(path:String)->void:
	var d:=DirAccess.open(path)
	if d==null: return
	d.list_dir_begin(); var f:=d.get_next()
	while f!="":
		if d.current_is_dir(): _delete(path.path_join(f))
		else: d.remove(f)
		f=d.get_next()
	d.list_dir_end(); DirAccess.remove_absolute(path)
