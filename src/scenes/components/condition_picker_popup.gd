extends PanelContainer
var c: GameController
var rule_index: int = 0
var second: bool = false
var error_text: String = ""
var on_pick: Callable
func setup(ctrl: GameController, ri: int, is_second: bool, cb: Callable = Callable()) -> void:
	c=ctrl; rule_index=ri; second=is_second; on_pick=cb; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var v:=VBoxContainer.new(); add_child(v)
	if error_text!="":
		var er:=Label.new(); er.text=error_text; er.add_theme_color_override("font_color",UITheme.RED); v.add_child(er)
	for cat in range(8):
		if second and (cat==0 or cat==7): continue
		var b:=Button.new(); b.text="[%d] %s" % [cat,_cat_name(cat)]; b.pressed.connect(func(): choose_category(cat)); v.add_child(b)
func _cat_name(cat:int)->String:
	return ["无条件","自身 HP","敌方 HP 与韧性","自身能量","护盾与回合","双方状态与潜能","技能冷却","响应条件"][cat]
func choose_category(cat:int) -> void:
	if cat==0: _apply(0,0); return
	var ids: Array[int] = []
	match cat:
		1: ids=[1,47,30,50]
		2: ids=[3,48,49,44,45,16,46]
		3: ids=[4,31,15,32,69,70]
		4: ids=[6,7,33,34,9,51,52,10,35,36]
		5: ids=[14,37,39,53,54,55,56,57]
		6: ids=[40,58,41,59,42,60,61,62,63,64,65,66,67,68]
		7: ids=[20,21,22,23,24,25,26,27]
	var v:=get_child(0) if get_child_count()>0 else null
	if v==null: return
	for id in ids:
		var b:=Button.new(); b.text=GambitFormatter.condition_text(c.data,c.run,id,0); b.pressed.connect(func(): _apply(id,0)); v.add_child(b)
func _apply(cid:int,arg:int) -> void:
	if second:
		var r:GambitRule=c.run.gambit_rules[rule_index]
		var cf:=GambitEvaluator.check_conflict(r.cond1,r.arg1,cid,arg)
		if cf!="": error_text="条件冲突：%s" % cf; _build(); return
	if on_pick.is_valid(): on_pick.call(cid,arg)
	visible=false
