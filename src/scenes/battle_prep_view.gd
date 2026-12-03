extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",20); m.add_theme_constant_override("margin_right",20)
	m.add_theme_constant_override("margin_top",10); m.add_theme_constant_override("margin_bottom",10); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); m.add_child(v)
	var cols:=HBoxContainer.new(); cols.size_flags_vertical=Control.SIZE_EXPAND_FILL; cols.add_theme_constant_override("separation",16); v.add_child(cols)
	var left:=PanelContainer.new(); left.theme_type_variation="CardPanel"; left.size_flags_horizontal=Control.SIZE_EXPAND_FILL; left.size_flags_vertical=Control.SIZE_EXPAND_FILL; left.clip_contents=true; cols.add_child(left)
	var lv:=VBoxContainer.new(); lv.add_theme_constant_override("separation",5); left.add_child(lv)
	var header:=HBoxContainer.new(); header.add_theme_constant_override("separation",10); lv.add_child(header)
	var art:=Control.new(); art.custom_minimum_size=Vector2(125,112); art.clip_contents=true; header.add_child(art)
	PortraitLoader.apply_portrait(art,"laru","菈露","星塔搭档")
	var hv:=VBoxContainer.new(); hv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hv.add_theme_constant_override("separation",4); header.add_child(hv)
	var lt:=Label.new(); lt.text="我方战备 ｜ 菈露"; lt.add_theme_color_override("font_color",UITheme.GOLD); hv.add_child(lt)
	var bar=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); bar.setup("HP",c.run.hp,c.run.max_hp,"HpBar"); hv.add_child(bar)
	var en_max := GambitFormatter.effective_en_max(c.run)
	var start_en := mini(en_max, c.run.temp_start_energy + (20 if c.run.bond_lv >= 2 else 0))
	var ebar = preload("res://src/scenes/components/stat_bar.tscn").instantiate(); ebar.setup("能量", start_en, en_max, "EnergyBar"); hv.add_child(ebar)
	var stat:=Label.new(); stat.text="攻 %d ｜ 防 %d ｜ 速 %d\n暴击 %d％ ｜ 暴伤 %d％" % [c.run.atk, c.run.def, c.run.spd, c.run.crit, c.run.critdmg]
	stat.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; hv.add_child(stat)
	_add_temp(hv,"夜谈：下场终伤+%d％" % c.run.temp_dmg_bonus_pct,c.run.temp_dmg_bonus_pct>0,UITheme.CYAN)
	_add_temp(hv,"处方：下场受伤-%d％" % c.run.temp_dmg_reduce_pct,c.run.temp_dmg_reduce_pct>0,UITheme.CYAN)
	_add_temp(hv,"下场初始能量+%d" % c.run.temp_start_energy,c.run.temp_start_energy>0,UITheme.GOLD)
	var rules:=Label.new(); rules.text="战术规则（8 条）"; rules.add_theme_color_override("font_color",UITheme.GOLD); lv.add_child(rules)
	var sc:=ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; lv.add_child(sc)
	var rv:=VBoxContainer.new(); rv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(rv)
	for i in range(c.run.gambit_rules.size()):
		var rule=c.run.gambit_rules[i]; var rl:=Label.new(); rl.text=GambitFormatter.rule_line(c.data,c.run,i,rule); rl.add_theme_font_size_override("font_size",14)
		rl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		rl.add_theme_color_override("font_color",UITheme.YELLOW if GambitEvaluator.is_response(rule.cond1) else (UITheme.TEXT if rule.enabled else UITheme.DISABLED))
		rv.add_child(rl)
	var right:=PanelContainer.new(); right.theme_type_variation="CardPanel"; right.size_flags_horizontal=Control.SIZE_EXPAND_FILL; right.size_flags_vertical=Control.SIZE_EXPAND_FILL; right.clip_contents=true; cols.add_child(right)
	var rv2:=VBoxContainer.new(); rv2.add_theme_constant_override("separation",6); right.add_child(rv2)
	var e:=c.enemy()
	var ehead:=HBoxContainer.new(); ehead.add_theme_constant_override("separation",10); rv2.add_child(ehead)
	var eart:=Control.new(); eart.custom_minimum_size=Vector2(112,112); eart.clip_contents=true; ehead.add_child(eart)
	PortraitLoader.apply_monster(eart,e)
	var eiv:=VBoxContainer.new(); eiv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; eiv.add_theme_constant_override("separation",4); ehead.add_child(eiv)
	var name_l:=Label.new(); name_l.text="%s ｜ %s" % [e.get("name",""),_tier(e)]; name_l.add_theme_color_override("font_color",UITheme.GOLD); name_l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; eiv.add_child(name_l)
	var ehb=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); ehb.setup("敌方HP",int(e.get("hp",1)),int(e.get("hp",1)),"EnemyHpBar"); eiv.add_child(ehb)
	var tbar = preload("res://src/scenes/components/stat_bar.tscn").instantiate(); tbar.setup("韧性", 100, 100, "ToughnessBar"); eiv.add_child(tbar)
	var es:=Label.new(); es.text="攻 %d ｜ 防 %d ｜ 速 %d" % [e.get("atk", 0), e.get("def", 0), e.get("spd", 0)]; es.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; eiv.add_child(es)
	var el:=Label.new(); el.text="敌方行动情报"; el.add_theme_color_override("font_color",UITheme.GOLD); rv2.add_child(el)
	var esc:=ScrollContainer.new(); esc.size_flags_vertical=Control.SIZE_EXPAND_FILL; rv2.add_child(esc)
	var elv:=VBoxContainer.new(); elv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; esc.add_child(elv)
	var seen:Array = c.tower.meta.enemy_seen_rules.get(str(e.get("id",0)),[])
	var idx:=0
	for r in e.get("rules",[]):
		var txt:="[未解析] ？？？ → ？？？"
		if seen.has(idx):
			var aid:=int(r.get("action_id",-1)); var an:="行动"
			for a in c.data.load_table("actions"):
				if int(a.id)==aid: an=str(a.name); break
			txt="条件%d → %s" % [int(r.get("cond_type",0)),an]
		var rl:=Label.new(); rl.text=txt; rl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; elv.add_child(rl); idx+=1
	var def:=Label.new(); var dan:="默认行动"
	for a in c.data.load_table("actions"):
		if int(a.id)==int(e.get("default_action_id",0)): dan=str(a.name); break
	def.text="[默认] → %s" % dan; def.add_theme_color_override("font_color",UITheme.MUTED)
	var def_gap:=Control.new(); def_gap.custom_minimum_size=Vector2(0,6); elv.add_child(def_gap)
	elv.add_child(def)
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",12); v.add_child(bottom)
	var start:=Button.new(); start.text="开始战斗"; start.custom_minimum_size=Vector2(240,42); start.theme_type_variation="PrimaryButton"; start.pressed.connect(func(): c.start_battle()); bottom.add_child(start)
	var ab:=Button.new(); ab.text="放弃本局"; ab.custom_minimum_size=Vector2(160,42); ab.theme_type_variation="DangerButton"; ab.pressed.connect(func(): c.abandon_run()); bottom.add_child(ab)
func _add_temp(parent:VBoxContainer,text:String,is_visible:bool,color:Color)->void:
	if not is_visible: return
	var l:=Label.new(); l.text=text; l.add_theme_color_override("font_color",color); parent.add_child(l)
func _tier(e:Dictionary)->String:
	var r:=int(e.get("tier",e.get("rank",1))); return "首领" if r==3 else ("精英" if r==2 else "普通")
