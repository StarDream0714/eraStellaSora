extends Control
var c: GameController
func setup(ctrl: GameController) -> void:
	c=ctrl; _build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",32); m.add_theme_constant_override("margin_right",32)
	m.add_theme_constant_override("margin_top",20); m.add_theme_constant_override("margin_bottom",16); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",10); m.add_child(v)
	var meta:=c.tower.meta
	var t:=Label.new(); t.text="白色房间 ｜ 第 %d 次尝试" % meta.attempt_count; t.add_theme_font_size_override("font_size",30); t.add_theme_color_override("font_color",UITheme.GOLD); v.add_child(t)
	var full:=meta.get_fully_seen_enemy_count(c.data.enemies())
	var stat:=Label.new(); stat.text="完全记录敌人 %d ｜ 结局 %d/3 ｜ 辉光币 %d" % [full,meta.endings_unlocked.size(),c.run.coins]; stat.add_theme_color_override("font_color",UITheme.MUTED); v.add_child(stat)
	var cols:=HBoxContainer.new(); cols.add_theme_constant_override("separation",16); cols.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(cols)
	var left:=PanelContainer.new(); left.theme_type_variation="CardPanel"; left.size_flags_horizontal=Control.SIZE_EXPAND_FILL; left.clip_contents=true; cols.add_child(left)
	var lv:=VBoxContainer.new(); lv.add_theme_constant_override("separation",8); left.add_child(lv)
	var lt:=Label.new(); lt.text="本轮回归复盘"; lt.add_theme_color_override("font_color",UITheme.GOLD); lv.add_child(lt)
	var recap:=Label.new(); var enemy_name:="无"
	for e in c.data.enemies():
		if int(e.id)==c.tower.current_enemy_id: enemy_name=str(e.name); break
	recap.text="到达 %dF ｜ 最后对手：%s\n%s" % [c.run.current_floor,enemy_name,c.tower.white_room._recap(c.run)]; recap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; lv.add_child(recap)
	var right:=PanelContainer.new(); right.theme_type_variation="CardPanel"; right.size_flags_horizontal=Control.SIZE_EXPAND_FILL; right.clip_contents=true; cols.add_child(right)
	var rv:=VBoxContainer.new(); rv.add_theme_constant_override("separation",8); right.add_child(rv)
	var rt:=Label.new(); rt.text="记忆馈赠"; rt.add_theme_color_override("font_color",UITheme.GOLD); rv.add_child(rt)
	var seal:=Label.new(); seal.text=("已封存（本局不生效战斗记忆加成，不领取出发额外辉光币）" if c.run.mem_sealed else "携带：终伤+5％/条・受伤-5％/条（不设上限）\n出发获赠辉光币 +%d" % (full*50)); seal.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; seal.add_theme_color_override("font_color",UITheme.CYAN); rv.add_child(seal)
	var tb:=Button.new(); tb.text="切换为【封存记忆】" if not c.run.mem_sealed else "切换为【携带记忆】"; tb.custom_minimum_size=Vector2(220,42); tb.pressed.connect(func(): c.white_toggle()); rv.add_child(tb)
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",10); v.add_child(bottom)
	var dep:=Button.new(); dep.text="踏入星塔（选择同行员工）"; dep.custom_minimum_size=Vector2(260,44); dep.theme_type_variation="PrimaryButton"; dep.pressed.connect(func(): c.white_depart()); bottom.add_child(dep)
	var gal:=Button.new(); gal.text="记忆回廊"; gal.custom_minimum_size=Vector2(140,44); gal.pressed.connect(func(): c.show_gallery()); bottom.add_child(gal)
	var tut:=Button.new(); tut.text="游戏教程"; tut.custom_minimum_size=Vector2(140,44); tut.pressed.connect(func(): c.show_tutorial()); bottom.add_child(tut)
	var title:=Button.new(); title.text="保存并返回标题"; title.custom_minimum_size=Vector2(180,44); title.pressed.connect(func(): c.save_game(1); c.show_title()); bottom.add_child(title)
