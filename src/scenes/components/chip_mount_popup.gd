extends PanelContainer
var c: GameController
var rule_index: int = 0
var error_text: String = ""
func setup(ctrl: GameController, ri: int) -> void: c=ctrl; rule_index=ri; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var v:=VBoxContainer.new(); add_child(v)
	var t:=Label.new(); t.text="秘纹装配 ｜ 规则 %d" % (rule_index+1); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	for ch in c.data.load_table("chips"):
		var id:=int(ch.id); var own:=int(c.run.chips.get(str(id),0)); if own<=0: continue
		var used:=0; for r in c.run.gambit_rules: if r.chip_id==id: used+=1
		var b:=Button.new(); b.text="%s ｜已装配 %d / 持有 %d\n%s" % [ch.name,used,own,ch.full_desc]; b.disabled=used>=own
		b.pressed.connect(func(): mount(id)); v.add_child(b)
	var un:=Button.new(); un.text="卸下当前秘纹"; un.pressed.connect(func(): unmount()); v.add_child(un)
	if error_text!="": var er:=Label.new(); er.text=error_text; er.add_theme_color_override("font_color",UITheme.RED); v.add_child(er)
func mount(id:int) -> bool:
	var own:=int(c.run.chips.get(str(id),0)); var used:=0
	for r in c.run.gambit_rules: if r.chip_id==id: used+=1
	if used>=own: error_text="该秘纹已全部装配"; _build(); return false
	c.run.gambit_rules[rule_index].chip_id=id; _build(); return true
func unmount() -> void: c.run.gambit_rules[rule_index].chip_id=0; _build()
