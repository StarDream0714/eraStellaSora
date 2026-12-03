extends Control
var c: GameController
var logbox: RichTextLabel
var player_bar: Control
var enemy_bar: Control
var tough_bar: Control
var player_card: PanelContainer
var enemy_card: PanelContainer
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var root:=VBoxContainer.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_theme_constant_override("separation",8); add_child(root)
	var top:=HBoxContainer.new(); top.add_theme_constant_override("separation",12); top.size_flags_vertical=Control.SIZE_EXPAND_FILL; root.add_child(top)
	player_card=PanelContainer.new(); player_card.theme_type_variation="CardPanel"; player_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; player_card.clip_contents=true; top.add_child(player_card)
	var pv:=VBoxContainer.new(); player_card.add_child(pv)
	var ph:=HBoxContainer.new(); ph.add_theme_constant_override("separation",10); pv.add_child(ph)
	var art:=Control.new(); art.custom_minimum_size=Vector2(120,110); art.clip_contents=true; PortraitLoader.apply_portrait(art,"laru","菈露","搭档"); ph.add_child(art)
	var pvv:=VBoxContainer.new(); pvv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; pvv.add_theme_constant_override("separation",5); ph.add_child(pvv)
	var pn:=Label.new(); pn.text="菈露"; pn.add_theme_color_override("font_color",UITheme.GOLD); pvv.add_child(pn)
	player_bar=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); pvv.add_child(player_bar)
	var energy=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); energy.name="EnergyBar"; energy.setup("能量",0,1,"EnergyBar"); pvv.add_child(energy)
	var pl:=Label.new(); pl.name="PlayerInfo"; pl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; pvv.add_child(pl)
	enemy_card=PanelContainer.new(); enemy_card.theme_type_variation="CardPanel"; enemy_card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; enemy_card.clip_contents=true; top.add_child(enemy_card)
	var ev:=VBoxContainer.new(); enemy_card.add_child(ev)
	var en:=Label.new(); en.name="EnemyName"; en.add_theme_color_override("font_color",UITheme.GOLD); ev.add_child(en)
	enemy_bar=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); ev.add_child(enemy_bar)
	tough_bar=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); ev.add_child(tough_bar)
	var el:=Label.new(); el.name="EnemyInfo"; el.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; ev.add_child(el)
	var intel:=Label.new(); intel.name="EnemyIntel"; intel.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; ev.add_child(intel)
	var logp:=PanelContainer.new(); logp.theme_type_variation="CardPanel"; logp.size_flags_vertical=Control.SIZE_EXPAND_FILL; logp.clip_contents=true; root.add_child(logp)
	logbox=RichTextLabel.new(); logbox.name="BattleLog"; logbox.bbcode_enabled=true; logbox.scroll_following=true; logbox.size_flags_vertical=Control.SIZE_EXPAND_FILL; logp.add_child(logbox)
	var cmd:=HBoxContainer.new(); cmd.alignment=BoxContainer.ALIGNMENT_CENTER; cmd.add_theme_constant_override("separation",8); root.add_child(cmd)
	var defs:=c.commands()
	var subs:Array[String]=["+15能・15％盾・减伤50％","闪避下攻・+50能","+30能・下次攻+60％"]
	for i in range(3):
		var b:=Button.new(); b.text="%s\n%s" % [defs[i].name,subs[i]]; b.tooltip_text=str(defs[i].desc); b.custom_minimum_size=Vector2(220,64); b.add_theme_font_size_override("font_size",13); b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.set_meta("cmd",i+1); b.pressed.connect(func(): _cmd(int(b.get_meta("cmd")))); cmd.add_child(b)
	var skip:=Button.new(); skip.text="跳过本回合"; skip.custom_minimum_size=Vector2(120,64); skip.pressed.connect(func(): _cmd(0)); cmd.add_child(skip)
	var auto:=Button.new(); auto.text="跳过整场"; auto.custom_minimum_size=Vector2(110,64); auto.pressed.connect(func(): _cmd(9)); cmd.add_child(auto)
	refresh()
func _cmd(id:int)->void:
	c.submit_command(id)
	if c.run.phase=="BATTLE_DEFEAT" or c.run.phase=="LOOT_DRAFT" or c.run.phase=="RUN_VICTORY": _overlay()
	else: refresh()
func refresh() -> void:
	if c.battle==null or c.battle.state==null: return
	var s:=c.battle.state
	player_bar.setup("HP",s.player_hp,s.player_max_hp,"HpBar")
	find_child("EnergyBar",true,false).setup("能量",s.player_energy,s.player_en_max,"EnergyBar")
	find_child("PlayerInfo",true,false).text="护盾 %d ｜ 指令 %d ｜ 状态：%s" % [s.player_shield,s.command_points,_status(s)]
	enemy_bar.setup("敌方HP",s.enemy_hp,s.enemy_max_hp,"ToughnessBar")
	tough_bar.setup("韧性",s.toughness,100,"ToughnessBar")
	find_child("EnemyName",true,false).text="%s ｜ %s" % [s.enemy_name,"【失衡！受伤+50％】" if s.staggered else "稳定"]
	find_child("EnemyInfo",true,false).text="攻 %d ｜ 防 %d ｜ 速 %d ｜ 增益：%s" % [s.enemy_atk,s.enemy_def,s.enemy_spd,_enemy_status(s)]
	var intel:=find_child("EnemyIntel",true,false) as Label
	if intel:
		var lines:Array[String]=[]; var eid:=s.enemy_id; var seen:Array=c.tower.meta.enemy_seen_rules.get(str(eid),[])
		var idx:=0
		for r in c.enemy().get("rules",[]):
			var an:="？？？"
			if seen.has(idx):
				for a in c.data.load_table("actions"):
					if int(a.id)==int(r.get("action_id",-1)): an=str(a.name); break
			lines.append("[%d] %s" % [idx+1,an]); idx+=1
		intel.text="敌方行动：" + " ｜ ".join(lines)
	logbox.clear()
	for ev in s.battle_log:
		var txt: String = ev.format()
		var t: String = str(ev.type)
		var col: String = "#E6EDF3"
		if txt.contains("护盾完全吸收"): col="#58A6FF"
		elif t.contains("TURN"): col="#8B949E"
		elif t.contains("RESPONSE"): col="#FFDD55"
		elif t.contains("DAMAGE") or t.contains("DEFEAT"): col="#F85149"
		elif t.contains("COMMAND"): col="#58A6FF"
		elif t.contains("DODGE"): col="#3FB950"
		logbox.append_text("[color=%s]%s[/color]\n" % [col,txt])
func _enemy_status(s:BattleState)->String:
	var a:Array[String]=[]
	if s.enemy_atk_buff_turns>0: a.append("增攻%d回合"%s.enemy_atk_buff_turns)
	if s.enemy_reduce_turns>0: a.append("减伤%d回合"%s.enemy_reduce_turns)
	if s.enemy_reflect_turns>0: a.append("反伤%d回合"%s.enemy_reflect_turns)
	return " / ".join(a) if a.size()>0 else "无"

func _status(s:BattleState)->String:
	var a:Array[String]=[]
	if s.dodge_ready: a.append("闪避")
	if s.attack_cmd_ready: a.append("攻击指令")
	if s.field_turns>0: a.append("雷域")
	if s.flash_stacks>0: a.append("闪点%d" % s.flash_stacks)
	if s.player_reflect_turns>0: a.append("反伤")
	return " / ".join(a) if a.size()>0 else "无"
func _overlay() -> void:
	var shade:=ColorRect.new(); shade.color=Color(0,0,0,0.6); shade.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(shade)
	var center:=CenterContainer.new(); center.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(center)
	var o:=PanelContainer.new(); o.theme_type_variation="CardPanel"; o.custom_minimum_size=Vector2(560,0); center.add_child(o)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); o.add_child(v)
	var win:=c.run.phase=="LOOT_DRAFT" or c.run.phase=="RUN_VICTORY"
	var t:=Label.new(); t.text="战斗胜利" if win else "战斗失败"; t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size",28); t.add_theme_color_override("font_color",UITheme.GOLD if win else UITheme.RED); v.add_child(t)
	if win:
		var hp:=Label.new(); hp.text="剩余 HP %d ｜ 辉光币 %d" % [c.run.hp,c.run.coins]; v.add_child(hp)
		var b:=Button.new(); b.text="领取战利品 / 继续前进"; b.custom_minimum_size=Vector2(240,44); b.theme_type_variation="PrimaryButton"; b.pressed.connect(func(): c.show_loot()); v.add_child(b)
	else:
		var st:=c.tower.last_battle_stats
		var rows:Array=[["交锋回合",st.get("turns",0)],["敌方剩余HP",c.battle.state.enemy_hp],["能量溢出",st.get("en_ovf",0)],["未命中主动规则",st.get("no_rule",0)],["响应受阻",st.get("resp_noen",0)+st.get("resp_cd",0)],["最高承伤",st.get("max_dmg",0)]]
		for row in rows:
			var l:=Label.new(); l.text="%s：%s" % [row[0],row[1]]; v.add_child(l)
		var retry:=Button.new(); retry.text="调整战术重试"; retry.custom_minimum_size=Vector2(240,44); retry.theme_type_variation="PrimaryButton"; retry.pressed.connect(func(): c.retry_battle()); v.add_child(retry)
		var ab:=Button.new(); ab.text="放弃撤离"; ab.custom_minimum_size=Vector2(160,40); ab.theme_type_variation="DangerButton"; ab.pressed.connect(func(): c.abandon_run()); v.add_child(ab)
