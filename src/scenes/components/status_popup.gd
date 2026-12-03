extends Control
var c: GameController
var tab: int = 0
var frame: ModalFrame
func setup(ctrl: GameController) -> void:
	c=ctrl
	frame=load("res://src/scenes/components/modal_frame.tscn").instantiate()
	add_child(frame); frame.setup(c,"状态 / 图鉴",Vector2(1080,620))
	frame.closed.connect(func(): queue_free())
	_build()
func _fmt_chips(chips:Dictionary)->String:
	var a:Array[String]=[]
	for k in chips.keys(): a.append("%s×%d" % [k,int(chips[k])])
	return "、".join(a) if a.size()>0 else "无"

func _build() -> void:
	for x in frame.body.get_children(): frame.body.remove_child(x); x.queue_free()
	var h:=HBoxContainer.new(); frame.body.add_child(h)
	for i in range(2):
		var b:=Button.new(); b.text=["当前构筑","敌人图鉴"][i]; b.custom_minimum_size=Vector2(160,38); b.theme_type_variation="PrimaryButton" if i==tab else "SecondaryButton"; b.pressed.connect(func(): tab=i; _build()); h.add_child(b)
	if tab==1:
		var holder:=PanelContainer.new(); holder.theme_type_variation="SubPanel"; holder.clip_contents=true; frame.body.add_child(holder)
		var bv=load("res://src/scenes/components/bestiary_view.tscn").instantiate(); holder.add_child(bv); bv.setup(c)
	else:
		var r:=c.run
		var l:=Label.new(); l.text="HP %d/%d ｜ 攻%d 防%d 速%d ｜ 暴击%d％ ｜ 好感%d LV%d ｜ 记忆%s" % [r.hp,r.max_hp,r.atk,r.def,r.spd,r.crit,r.favor,r.bond_lv,"封存" if r.mem_sealed else "携带"]; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; frame.body.add_child(l)
		var ch:=Label.new(); ch.text="秘纹：%s ｜ 额外技：%s" % [_fmt_chips(r.chips),str(r.equipped_extra_skills)]; ch.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; frame.body.add_child(ch)
