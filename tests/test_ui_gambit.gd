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
	var rr=RunState.create(1,1); rr.potentials["11"]=1; ck(GambitFormatter.effective_en_max(rr)==145,"enmax 145")
	ck(GambitFormatter.condition_text(c.data,rr,69,170).contains("当前上限145"),"enmax text clamp")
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
	# 回归：切换当前搭档为小禾后，秘纹总览与右侧行动技能必须使用小禾技能名。
	var saved_partner: String = c.run.partner_id
	var saved_pending: String = c.pending_partner_id
	var saved_skills: Array[int] = []
	for gr in c.run.gambit_rules:
		saved_skills.append(int(gr.skill_id))
	c.run.partner_id = "xiaohe"
	c.pending_partner_id = "xiaohe"
	var xiaohe_skill_order: Array[int] = [0, 1, 2, 3, 0, 1, 2, 3]
	for i in range(c.run.gambit_rules.size()):
		c.run.gambit_rules[i].skill_id = xiaohe_skill_order[i % xiaohe_skill_order.size()]
	var cmx = load("res://src/scenes/components/chip_mount_popup.tscn").instantiate(); c.page_root.add_child(cmx); cmx.setup(c,0)
	var cmx_rule_text := ""
	for btn in cmx.find_children("*", "Button", true, false):
		var bt := str((btn as Button).text)
		if bt.contains("｜"):
			cmx_rule_text += bt + "\n"
	ck(cmx_rule_text.contains("心花连射") and cmx_rule_text.contains("企鹅出击") and cmx_rule_text.contains("星梦大回旋"), "xiaohe chip popup rule list shows partner skills")
	var cmx_action_text := ""
	for lbl in cmx.find_children("*", "Label", true, false):
		var lt := str((lbl as Label).text)
		if lt.begins_with("行动技能："):
			cmx_action_text = lt
	ck(cmx_action_text.contains("心花连射"), "xiaohe chip popup action skill uses partner skill")
	var cmx_all_text := _all_text(cmx)
	ck(not cmx_all_text.contains("疾雷落枪") and not cmx_all_text.contains("雷霆枪舞"), "xiaohe chip popup excludes laru skills")
	cmx.queue_free()
	c.run.partner_id = saved_partner
	c.pending_partner_id = saved_pending
	for i in range(c.run.gambit_rules.size()):
		c.run.gambit_rules[i].skill_id = saved_skills[i]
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
	# 响应条件入口：第一条件存在 ResponseCategoryBtn + 切到类别 7 显示 ResponseMechanismBanner
	var cp_first=load("res://src/scenes/components/condition_picker_popup.tscn").instantiate(); c.page_root.add_child(cp_first); cp_first.setup(c,0,false,func(a,b): pass)
	ck(cp_first.find_child("ResponseCategoryBtn", true, false) != null, "first condition has ResponseCategoryBtn")
	cp_first.choose_category(7)
	ck(cp_first.selected_cat==7, "response category selected")
	ck(cp_first.find_child("ResponseMechanismBanner", true, false) != null, "response banner present")
	# 第二条件不存在 ResponseCategoryBtn
	var cp_second=load("res://src/scenes/components/condition_picker_popup.tscn").instantiate(); c.page_root.add_child(cp_second); cp_second.setup(c,0,true,func(a,b): pass)
	ck(cp_second.find_child("ResponseCategoryBtn", true, false) == null, "second condition no ResponseCategoryBtn")
	# setup initial_cat=7 直达响应条件
	var cp7=load("res://src/scenes/components/condition_picker_popup.tscn").instantiate(); c.page_root.add_child(cp7); cp7.setup(c,0,false,func(a,b): pass,7)
	ck(cp7.selected_cat==7, "setup initial_cat 7 selects response")
	# GambitEditorView 存在 QuickResponseCondBtn
	ck(ed.find_child("QuickResponseCondBtn", true, false) != null, "gambit editor has QuickResponseCondBtn")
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
	ck(GambitFormatter.enemy_tier_label(1) == "普通" and GambitFormatter.enemy_tier_label(2) == "精英" and GambitFormatter.enemy_tier_label(3) == "BOSS", "enemy tier labels cn/BOSS")
	ck(GambitFormatter.enemy_cond_text(1, 0, 1) == "我方持有护盾" and GambitFormatter.enemy_cond_text(8, 80, 2) == "我方能量 ≥ 80％", "enemy condition text clear")
	ck(GambitFormatter.enemy_action_summary(c.data, 2).contains("击破护盾"), "enemy action summary clear")
	# Batch 3 regression: move_rule reorders cleanly and tracks the moved index.
	var order_before: Array[int] = []
	for gr in c.run.gambit_rules:
		order_before.append(int(gr.skill_id))
	var moved_skill := int(c.run.gambit_rules[0].skill_id)
	ed.move_rule(0, 2)
	ck(ed.selected == 2, "move_rule updates selected to target index")
	ck(int(c.run.gambit_rules[2].skill_id) == moved_skill, "move_rule moves rule to target slot")
	ck(int(c.run.gambit_rules[0].skill_id) == order_before[1] and int(c.run.gambit_rules[1].skill_id) == order_before[2], "move_rule shifts remaining rules cleanly")
	# Batch 3 regression: public enemy rule text never prefixes a vague 若 clause.
	var every3 := GambitFormatter.enemy_rule_text(c.data, 1, {"cond_type": 2, "cond_arg": 3, "action_id": 1, "cd": 2})
	ck(every3.contains("每 3 回合"), "enemy rule text contains every-3-turns condition")
	ck(not every3.begins_with("若 ") and not every3.contains("若 "), "enemy rule text has no 若 prefix")
	# Batch 2 regression: reset-to-default needs secondary confirmation.
	c.run.gambit_rules[0].skill_id = 0
	c.run.gambit_rules[0].chip_id = 6
	ed.request_reset_default()
	ck(ed.confirm_reset == true, "reset default requests confirmation")
	ed.cancel_reset_default()
	ck(ed.confirm_reset == false and int(c.run.gambit_rules[0].skill_id) == 0, "reset default cancel keeps edits")
	ed.request_reset_default()
	ed.confirm_reset_default()
	ck(ed.confirm_reset == false, "reset default confirm clears prompt")
	ck(int(c.run.gambit_rules[0].skill_id) == 3 and int(c.run.gambit_rules[0].chip_id) == 0, "reset default restores defaults")
	ck(ed.selected == 0, "reset default selects first rule")
	# Batch B regression: owned core potential is surfaced under the current-rule panel.
	c.run.potentials["6"] = 1
	c.run.gambit_rules[0].skill_id = 2
	ed.select_rule(0)
	var core_box: Node = ed.find_child("CorePotentialBox", true, false)
	ck(core_box != null, "core potential box shows when matching core owned")
	ck(_has_label_text(core_box, "超导引流"), "core potential box shows 超导引流")
	c.run.gambit_rules[0].skill_id = 0
	ed.select_rule(0)
	ck(ed.find_child("CorePotentialBox", true, false) == null, "core potential box hidden when no matching core")
	# Regression: selected & unselected response rules must maintain high contrast on PrimaryButton / SecondaryButton.
	c.run.gambit_rules[0].enabled = true
	c.run.gambit_rules[0].cond1 = 27
	c.run.gambit_rules[0].arg1 = 0
	c.run.gambit_rules[1].enabled = true
	c.run.gambit_rules[1].cond1 = 20
	c.run.gambit_rules[1].arg1 = 0
	ed.select_rule(0)
	var resp_sel_btn: Button = null
	var resp_unsel_btn: Button = null
	for btn in ed.find_children("*", "Button", true, false):
		if btn.get("rule_index") == 0:
			resp_sel_btn = btn as Button
		elif btn.get("rule_index") == 1:
			resp_unsel_btn = btn as Button
	ck(resp_sel_btn != null and resp_unsel_btn != null, "found selected and unselected response rule buttons")
	if resp_sel_btn != null:
		var col_sel: Color = resp_sel_btn.get_theme_color("font_color")
		ck(col_sel != Color("#FFF3C4") and col_sel.get_luminance() < 0.35, "selected response rule uses dark high-contrast text")
	if resp_unsel_btn != null:
		var col_unsel: Color = resp_unsel_btn.get_theme_color("font_color")
		ck(col_unsel.get_luminance() < 0.45, "unselected response rule uses dark readable text")
	# Batch B2: empty second condition exposes one add button; set state shows modify + remove.
	c.run.gambit_rules[0].cond2 = 0; c.run.gambit_rules[0].arg2 = 0
	ed.select_rule(0)
	ck(ed.find_child("AddCond2Btn", true, false) != null, "empty second condition shows AddCond2Btn")
	ck(ed.find_child("RemoveCond2Btn", true, false) == null, "empty second condition hides RemoveCond2Btn")
	var add_c2 := ed.find_child("AddCond2Btn", true, false) as Button
	if add_c2 != null: add_c2.pressed.emit()
	ck(c.active_modal != null, "AddCond2Btn opens condition picker")
	c.close_modal()
	ed.set_second(47, 30)
	ck(c.run.gambit_rules[0].cond2 == 47 and ed.find_child("RemoveCond2Btn", true, false) != null, "second condition set shows RemoveCond2Btn")
	ck(ed.find_child("AddCond2Btn", true, false) == null, "second condition set hides AddCond2Btn")
	var rm_c2 := ed.find_child("RemoveCond2Btn", true, false) as Button
	if rm_c2 != null: rm_c2.pressed.emit()
	ck(c.run.gambit_rules[0].cond2 == 0 and ed.find_child("AddCond2Btn", true, false) != null, "RemoveCond2Btn clears second condition")
	# Batch B2: last battle rule stats pill renders only non-zero counters.
	c.run._init_rules()
	c.run.current_floor = 13
	c.run.gambit_rules[5].enabled = true; c.run.gambit_rules[5].cond1 = 23; c.run.gambit_rules[5].skill_id = 17
	var keys := c.run.gambit_rules.map(func(g: GambitRule) -> Array: return g.signature())
	c.tower.last_battle_stats = {"rule_keys": keys, "rule_stats": {"0": {"used": 3, "cd_skip": 0, "en_skip": 2}, "5": {"used": 4}}}
	ed.select_rule(0)
	var rs_node: Node = ed.find_child("RuleLastBattleStats", true, false)
	ck(rs_node != null and _has_label_text(rs_node, "上场统计：发动 3 次 · 缺能跳过 2 次"), "rule last battle stats pill shows non-zero entries")
	ck(rs_node != null and not _has_label_text(rs_node, "冷却跳过"), "rule last battle stats omits zero entries")
	ed.move_rule(5, 4)
	ck(_has_label_text(ed, "上场统计：发动 4 次"), "13F move 6 to 5 follows unique rule")
	c.run.gambit_rules[4].skill_id = 18; ed.select_rule(4)
	ck(_has_label_text(ed, "暂无可比较记录") and ed.find_child("RuleLastBattleStats", true, false) == null, "skill edit hides stale counts")
	c.run.gambit_rules[4].skill_id = 17
	c.run.gambit_rules[5].enabled = true; c.run.gambit_rules[5].cond1 = 23; c.run.gambit_rules[5].skill_id = 17
	ed.select_rule(4)
	ck(_has_label_text(ed, "暂无可比较记录"), "duplicate signature cannot inherit counts")
	c.tower.last_battle_stats = {"rule_keys": keys, "rule_stats": {"0": {"used": 0, "cd_skip": 0, "en_skip": 0}}}
	ed.select_rule(0)
	ck(ed.find_child("RuleLastBattleStats", true, false) == null, "rule last battle stats hidden when all zero")
	_delete(tmp)
	print("CHECKS ",n," FAILURES ",fail.size())
	if fail.is_empty(): print("UI_GAMBIT_PASS"); quit(0)
	else: print("UI_GAMBIT_FAIL"); quit(1)

func _all_text(root: Node) -> String:
	var parts: Array[String] = []
	for lbl in root.find_children("*", "Label", true, false):
		parts.append(str((lbl as Label).text))
	for btn in root.find_children("*", "Button", true, false):
		parts.append(str((btn as Button).text))
	return "\n".join(parts)

func _has_label_text(root: Node, needle: String) -> bool:
	if root == null:
		return false
	for node in root.find_children("*", "Label", true, false):
		if str((node as Label).text).contains(needle):
			return true
	return false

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
