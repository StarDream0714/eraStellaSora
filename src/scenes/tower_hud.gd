extends PanelContainer
var c: GameController
var hp_bar: Control
var gambit_btn: Button
var skill_btn: Button
var bgm_btn: Button
func setup(ctrl: GameController) -> void:
	c=ctrl; _build(); refresh()
func _build() -> void:
	var v:=VBoxContainer.new(); add_child(v)
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",8); v.add_child(row)
	var floor_label:=Label.new(); floor_label.name="Floor"; floor_label.add_theme_color_override("font_color",UITheme.GOLD); row.add_child(floor_label)
	var next:=Label.new(); next.name="Next"; next.add_theme_color_override("font_color",UITheme.MUTED); next.size_flags_horizontal=Control.SIZE_EXPAND_FILL; next.clip_text=true; row.add_child(next)
	gambit_btn=Button.new(); gambit_btn.text="战术规则"; gambit_btn.pressed.connect(func(): c.show_gambit_editor()); row.add_child(gambit_btn)
	skill_btn=Button.new(); skill_btn.text="技能配置"; skill_btn.pressed.connect(func(): c.show_skill_config()); row.add_child(skill_btn)
	var stb:=Button.new(); stb.text="状态/图鉴"; stb.pressed.connect(func(): c.show_status()); row.add_child(stb)
	var tutb:=Button.new(); tutb.text="教程"; tutb.pressed.connect(func(): c.show_tutorial()); row.add_child(tutb)
	bgm_btn=Button.new(); bgm_btn.custom_minimum_size=Vector2(78,0); bgm_btn.add_theme_font_size_override("font_size",14); bgm_btn.pressed.connect(func(): c.toggle_bgm(); _sync_bgm_btn()); row.add_child(bgm_btn)
	var save:=Button.new(); save.text="保存进度"; save.pressed.connect(func(): c.show_save_popup()); row.add_child(save)
	var title:=Button.new(); title.text="返回标题"; title.pressed.connect(func(): c.show_title()); row.add_child(title)
	var row2:=HBoxContainer.new(); row2.add_theme_constant_override("separation",10); v.add_child(row2)
	var stats:=Label.new(); stats.name="Stats"; stats.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row2.add_child(stats)
	hp_bar=preload("res://src/scenes/components/stat_bar.tscn").instantiate(); hp_bar.custom_minimum_size=Vector2(160,22); hp_bar.size_flags_horizontal=Control.SIZE_SHRINK_END; row2.add_child(hp_bar)
	_sync_bgm_btn()
func _sync_bgm_btn() -> void:
	if bgm_btn == null: return
	var is_muted: bool = c.bgm != null and c.bgm.muted
	bgm_btn.text = "静音" if is_muted else "♪ 音乐"
	bgm_btn.tooltip_text = "开启背景音乐" if is_muted else "静音背景音乐"
func refresh() -> void:
	if c==null or c.run==null: return
	var r:=c.run
	find_child("Floor",true,false).text="%dF ｜ 第%d幕" % [r.current_floor,r.act]
	find_child("Next",true,false).text="下一固定层：%s" % c.next_fixed()
	if gambit_btn: gambit_btn.disabled = r.phase=="IN_BATTLE"
	if skill_btn: skill_btn.disabled = r.phase=="IN_BATTLE"
	if hp_bar: hp_bar.setup("HP",r.hp,r.max_hp,"HpBar",true)
	_sync_bgm_btn()
	find_child("Stats",true,false).text="菈露 ｜ HP %d/%d ｜ 攻%d 防%d 速%d ｜ 暴击%d％ ｜ 能量上限%d ｜ 币%d ｜ 好感%d LV%d" % [r.hp,r.max_hp,r.atk,r.def,r.spd,r.crit,r.en_max,r.coins,r.favor,r.bond_lv]
