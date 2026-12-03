extends Control
var c: GameController
var selected: int = 0
var banner: String = ""
var conflict_hint: String = ""
func setup(ctrl: GameController) -> void:
	c=ctrl; selected=0; banner=""; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",24); m.add_theme_constant_override("margin_right",24)
	m.add_theme_constant_override("margin_top",14); m.add_theme_constant_override("margin_bottom",14); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); m.add_child(v)
	var head:=HBoxContainer.new(); v.add_child(head)
	var t:=Label.new(); t.text="战术规则"; t.add_theme_font_size_override("font_size",26); t.add_theme_color_override("font_color",UITheme.GOLD); head.add_child(t)
	var back:=Button.new(); back.text="返回"; back.custom_minimum_size=Vector2(100,36); back.pressed.connect(func():
		if c.run.phase!="BATTLE_PREP": c.continue_floor()
		else: c.open_prep()); head.add_child(back)
	if banner!="": var bl:=Label.new(); bl.text=banner; bl.add_theme_color_override("font_color",UITheme.RED); v.add_child(bl)
	var main:=HBoxContainer.new(); main.add_theme_constant_override("separation",14); main.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(main)
	var left:=PanelContainer.new(); left.theme_type_variation="CardPanel"; left.size_flags_horizontal=Control.SIZE_EXPAND_FILL; left.clip_contents=true; main.add_child(left)
	var lv:=VBoxContainer.new(); lv.add_theme_constant_override("separation",2); left.add_child(lv)
	for i in range(8):
		var rule=c.run.gambit_rules[i]; var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",2); lv.add_child(row)
		var b:=Button.new(); b.text=GambitFormatter.rule_line(c.data,c.run,i,rule); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.custom_minimum_size=Vector2(0,44)
		if i==selected: b.theme_type_variation="PrimaryButton"
		else: b.theme_type_variation="SecondaryButton"
		b.add_theme_color_override("font_color",UITheme.YELLOW if GambitEvaluator.is_response(rule.cond1) else (UITheme.TEXT if rule.enabled else UITheme.DISABLED)); b.pressed.connect(func(): select_rule(i)); row.add_child(b)
		var up:=Button.new(); up.text="↑"; up.custom_minimum_size=Vector2(36,44); up.disabled=i==0; up.pressed.connect(func(): move_up(i)); row.add_child(up)
		var dn:=Button.new(); dn.text="↓"; dn.custom_minimum_size=Vector2(36,44); dn.disabled=i==7; dn.pressed.connect(func(): move_down(i)); row.add_child(dn)
		var cf:=GambitEvaluator.check_conflict(rule.cond1,rule.arg1,rule.cond2,rule.arg2)
		if cf!="":
			var cr:=Label.new(); cr.text="!"; cr.tooltip_text=cf; cr.add_theme_color_override("font_color",UITheme.RED); row.add_child(cr)
	var right:=PanelContainer.new(); right.theme_type_variation="CardPanel"; right.custom_minimum_size=Vector2(380,0); right.clip_contents=true; main.add_child(right)
	var rv:=VBoxContainer.new(); rv.add_theme_constant_override("separation",6); right.add_child(rv)
	var r:=c.run.gambit_rules[selected]
	var info:=Label.new(); info.text="当前：%s\n技能：%s" % [GambitFormatter.rule_line(c.data,c.run,selected,r),GambitFormatter.skill_label(c.data,r.skill_id)]; info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; rv.add_child(info)
	var skdesc: String = ""
	for sk in c.data.skills():
		if int(sk.id)==r.skill_id:
			skdesc=str(sk.desc); break
	var sd:=Label.new(); sd.text=skdesc; sd.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; sd.add_theme_color_override("font_color",UITheme.MUTED); rv.add_child(sd)
	if conflict_hint!="": var chl:=Label.new(); chl.text=conflict_hint; chl.add_theme_color_override("font_color",UITheme.RED); chl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; rv.add_child(chl)
	var actions:Array=[["启用/停用",func(): toggle_enabled()],["设定第一条件",func(): c.show_condition_picker(selected,false)],["启用/停用第二条件",func(): toggle_second()],["设定第二条件",func(): c.show_condition_picker(selected,true)],["选择行动技能",func(): c.show_skill_picker(selected)],["秘纹装配",func(): c.show_chip_mount(selected)],["战术预设",func(): c.show_presets()]]
	for a in actions:
		var b:=Button.new(); b.text=str(a[0]); b.custom_minimum_size=Vector2(220,34); b.theme_type_variation="PrimaryButton" if str(a[0])=="秘纹装配" else "SecondaryButton"; b.pressed.connect(a[1]); rv.add_child(b)
func select_rule(i:int)->void: selected=clampi(i,0,7); banner=""; conflict_hint=""; _build()
func move_up(i:int)->void:
	if i<=0: return
	swap_rules(i,i-1); selected=i-1; _build()
func move_down(i:int)->void:
	if i>=7: return
	swap_rules(i,i+1); selected=i+1; _build()
func swap_rules(a:int,b:int)->void:
	var t:=c.run.gambit_rules[a]; c.run.gambit_rules[a]=c.run.gambit_rules[b]; c.run.gambit_rules[b]=t
func toggle_enabled()->void: c.run.gambit_rules[selected].enabled=not c.run.gambit_rules[selected].enabled; _build()
func set_first(cid:int,arg:int)->void:
	var r:=c.run.gambit_rules[selected]
	var cf:=GambitEvaluator.check_conflict(cid,arg,r.cond2,r.arg2)
	r.cond1=cid; r.arg1=arg
	if r.cond2>0 and cf!="":
		r.cond2=0; r.arg2=0; banner="※ 已自动关闭冲突的第二条件（原第二条件与新触发条件无法同时满足）。"
	_build()
func toggle_second()->void:
	var r:=c.run.gambit_rules[selected]
	if r.cond2>0: r.cond2=0; r.arg2=0
	else:
		for cand in [4,7,46,37]:
			if GambitEvaluator.check_conflict(r.cond1,r.arg1,cand,0)=="": r.cond2=cand; break
	_build()
func set_second(cid:int,arg:int)->void:
	var r:=c.run.gambit_rules[selected]
	var cf:=GambitEvaluator.check_conflict(r.cond1,r.arg1,cid,arg)
	if cf!="": conflict_hint="条件冲突：%s" % cf; _build(); return
	r.cond2=cid; r.arg2=arg; conflict_hint=""; _build()
func set_skill(sid:int)->void:
	c.run.gambit_rules[selected].skill_id=sid; _build()
func _next_skill()->void:
	var r:=c.run.gambit_rules[selected]; var arr:Array[int]=[0,1,2,3]
	for x in c.run.equipped_extra_skills: if int(x)>0: arr.append(int(x))
	var pos:=arr.find(r.skill_id); r.skill_id=arr[(pos+1)%arr.size()]; _build()
