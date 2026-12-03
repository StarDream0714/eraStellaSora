extends PanelContainer
var c: GameController
var cond_id: int = 1
var min_v: int = 1
var max_v: int = 99
var error_text: String = ""
var submitted: int = 0
var on_pick: Callable
var input: LineEdit
func setup(ctrl: GameController, cid: int, lo: int, hi: int, cb: Callable = Callable()) -> void:
	c=ctrl; cond_id=cid; min_v=lo; max_v=hi; on_pick=cb; _build()
func _title_for(cid:int)->String:
	match cid:
		1,2,47,30,50: return "自身 HP"
		3,11,48,49: return "敌方 HP"
		4,5,15,31,32,69,70: return "自身能量"
		6,7,33,34: return "自身护盾"
		44,45: return "敌方韧性"
		10,51,52: return "回合条件"
		13: return "闪点层数"
		_:
			if cid>=61 and cid<=68: return "额外技能冷却"
	return GambitFormatter.condition_text(c.data,c.run,cid,0)

func _build() -> void:
	for x in get_children(): x.queue_free()
	var v:=VBoxContainer.new(); add_child(v)
	var title:=Label.new(); title.text=_title_for(cond_id); title.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(title)
	if cond_id==69 or cond_id==70:
		var l:=Label.new(); l.text="当前角色能量上限：%d" % GambitFormatter.effective_en_max(c.run); v.add_child(l)
	var quick:=HBoxContainer.new(); v.add_child(quick)
	var vals: Array[int] = []
	if cond_id==33 or cond_id==34: vals=[10,15,20,25,30,40,50]
	elif cond_id==44 or cond_id==45: vals=[10,20,25,30,40,50,60,75]
	elif cond_id==51 or cond_id==52: vals=[1,2,3,4,5,6]
	elif cond_id==10: vals=[2,3,4,5,6]
	elif cond_id>=61 and cond_id<=68: vals=[1,2,3,4,5]
	elif cond_id==69 or cond_id==70:
		for x in [20,40,60,80,100,120,150,180]: if x<=max_v: vals.append(x)
	else:
		for x in [10,20,30,40,50,60,70,80,90]: if x>=min_v and x<=max_v: vals.append(x)
	for x in vals:
		var b:=Button.new(); b.text="%d" % x; b.pressed.connect(func(): select_value(x)); quick.add_child(b)
	input=LineEdit.new(); input.placeholder_text="请输入 %d ~ %d 的整数" % [min_v,max_v]; v.add_child(input)
	var confirm:=Button.new(); confirm.text="确认"; confirm.pressed.connect(func(): submit_text(input.text)); v.add_child(confirm)
	if error_text!="":
		var er:=Label.new(); er.text=error_text; er.add_theme_color_override("font_color",UITheme.RED); v.add_child(er)
func submit_text(s:String) -> bool:
	if not s.is_valid_int(): error_text="请输入整数"; _build(); return false
	var x:=int(s)
	if x<min_v or x>max_v: error_text="请输入 %d ~ %d 的整数" % [min_v,max_v]; _build(); return false
	return select_value(x)
func select_value(x:int) -> bool:
	if x<min_v or x>max_v: error_text="请输入 %d ~ %d 的整数" % [min_v,max_v]; _build(); return false
	submitted=x
	submitted=x
	if on_pick.is_valid(): on_pick.call(x)
	visible=false; return true
