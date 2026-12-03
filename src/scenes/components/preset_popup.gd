extends PanelContainer
var c: GameController
var warnings: Array[String] = []
func setup(ctrl: GameController) -> void: c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var v:=VBoxContainer.new(); add_child(v)
	var t:=Label.new(); t.text="战术预设（跨存档 5 组）"; t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var presets:=c.save_manager.load_presets()
	for i in range(5):
		var row:=HBoxContainer.new(); v.add_child(row)
		var preset_name := "空槽位"
		if i<presets.size(): preset_name=str(presets[i].get("preset_name",presets[i].get("name","预设%d"%(i+1))))
		var l:=Label.new(); l.text="%d. %s" % [i+1,preset_name]; row.add_child(l)
		var save:=Button.new(); save.text="保存当前"; save.pressed.connect(func(): save_slot(i)); row.add_child(save)
		var empty:=i>=presets.size() or (presets[i] as Dictionary).is_empty()
		var apply:=Button.new(); apply.text="套用"; apply.disabled=empty; apply.pressed.connect(func(): apply_slot(i)); row.add_child(apply)
		var cl:=Button.new(); cl.text="清空"; cl.disabled=empty; cl.pressed.connect(func(): clear_slot(i)); row.add_child(cl)
	for w in warnings:
		var er:=Label.new(); er.text=w; er.add_theme_color_override("font_color",UITheme.RED); v.add_child(er)
func save_slot(idx:int,preset_name:String="") -> bool:
	var presets:=c.save_manager.load_presets()
	while presets.size()<=idx: presets.append({})
	var rules:Array=[]
	for r in c.run.gambit_rules: rules.append({"enabled":r.enabled,"cond1":r.cond1,"arg1":r.arg1,"cond2":r.cond2,"arg2":r.arg2,"skill_id":r.skill_id,"chip_id":r.chip_id})
	presets[idx]={"name":preset_name if preset_name!="" else "预设%d"%(idx+1),"rules":rules}
	c.meta.tactic_presets=presets; var ok:=c.save_manager.save_presets(c.meta); _build(); return ok
func apply_slot(idx:int) -> bool:
	var presets:=c.save_manager.load_presets(); c.meta.tactic_presets=presets
	warnings=c.save_manager.apply_preset(idx,c.run,c.meta)
	if c.gambit_editor != null and is_instance_valid(c.gambit_editor): c.gambit_editor._build()
	_build(); return warnings.is_empty()
func clear_slot(idx:int) -> void:
	var presets:=c.save_manager.load_presets(); if idx<presets.size(): presets[idx]={}; c.meta.tactic_presets=presets; c.save_manager.save_presets(c.meta); _build()
