extends Control
var c: GameController
var entries: Array = []
var selected: int = 0
var act_filter: int = 0
func setup(ctrl: GameController) -> void:
	c=ctrl
	entries=c.tower.white_room.get_bestiary_list(c.tower.meta)
	if selected==0 and not entries.is_empty(): selected=int(entries[0].enemy_id)
	_build()
func _state_text(e:Dictionary)->String:
	match str(e.state):
		"UNMET": return "未遭遇"
		"MET": return "已遭遇"
		"COMPLETE": return "已完全记录（完）"
	return str(e.state)

func set_filter(a:int) -> void: act_filter=a; _build()
func select_enemy(eid:int) -> void: selected=eid; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var v:=HBoxContainer.new(); add_child(v)
	var left:=VBoxContainer.new(); left.custom_minimum_size=Vector2(360,0); left.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(left)
	for a in range(4):
		var fb:=Button.new(); fb.text=["全部","第一幕","第二幕","第三幕"][a]; fb.pressed.connect(func(): set_filter(a)); left.add_child(fb)
	var sc:=ScrollContainer.new(); sc.size_flags_vertical=Control.SIZE_EXPAND_FILL; left.add_child(sc)
	var lv:=VBoxContainer.new(); lv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; sc.add_child(lv)
	for e in entries:
		if act_filter>0 and int(e.act)!=act_filter: continue
		var b:=Button.new(); b.text=("%s%s" % [e.name,"（完）" if e.completed else ""]); b.disabled=false
		b.theme_type_variation="PrimaryButton" if int(e.enemy_id)==selected else "SecondaryButton"
		b.add_theme_color_override("font_color",UITheme.DISABLED if e.state=="UNMET" else (UITheme.GOLD if e.completed else UITheme.TEXT))
		b.pressed.connect(func(): select_enemy(int(e.enemy_id))); lv.add_child(b)
	var right:=VBoxContainer.new(); right.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_child(right)
	var cur:Dictionary={}
	for e in entries: if int(e.enemy_id)==selected: cur=e
	if cur.is_empty(): return
	var t:=Label.new(); t.text="%s ｜ %s ｜ 已解析 %d/%d" % [cur.name,_state_text(cur),cur.seen_count,cur.total_rules]; t.add_theme_color_override("font_color",UITheme.GOLD); right.add_child(t)
	var st:=Label.new(); st.text="HP %d ｜ 攻 %d ｜ 防 %d ｜ 速 %d ｜ 第%d幕" % [cur.hp,cur.atk,cur.def,cur.spd,cur.act]; right.add_child(st)
	for r in cur.rules:
		var l:=Label.new(); l.text=("[%d] %s" % [int(r.slot)+1,str(r.text)]) if bool(r.revealed) else "[未解析] ？？？ → ？？？"; l.add_theme_color_override("font_color",UITheme.MUTED if not bool(r.revealed) else UITheme.TEXT); right.add_child(l)
	var dan:="默认行动"
	for a in c.data.load_table("actions"):
		if int(a.id)==int(cur.default_action_id): dan=str(a.name); break
	var dl:=Label.new(); dl.text="[默认] → %s" % dan; dl.add_theme_color_override("font_color",UITheme.MUTED); right.add_child(dl)
	if cur.completed:
		var mL:=Label.new(); mL.text="记忆加成：终伤+%d％ / 受伤-%d％" % [cur.seen_count*5,cur.seen_count*5]; mL.add_theme_color_override("font_color",UITheme.CYAN); right.add_child(mL)
