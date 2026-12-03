extends Control
var c: GameController
var session: ShopSystem.ShopSession
func setup(ctrl: GameController) -> void:
	c=ctrl
	session=c.tower.shop_session
	if session==null:
		session=c.tower.shop.begin_session(c.run)
	_build()
func _build() -> void:
	for x in get_children(): x.queue_free()
	var bg:=ColorRect.new(); bg.color=UITheme.BG; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",20); m.add_theme_constant_override("margin_right",20)
	m.add_theme_constant_override("margin_top",10); m.add_theme_constant_override("margin_bottom",10); add_child(m)
	var v:=VBoxContainer.new(); v.add_theme_constant_override("separation",8); m.add_child(v)
	var top:=HBoxContainer.new(); top.add_theme_constant_override("separation",8); v.add_child(top)
	var t:=Label.new(); t.text="星塔商店"; t.add_theme_font_size_override("font_size",26); t.add_theme_color_override("font_color",UITheme.GOLD); top.add_child(t)
	var coin_art:=Control.new(); coin_art.custom_minimum_size=Vector2(26,26); coin_art.size_flags_vertical=Control.SIZE_SHRINK_CENTER; coin_art.clip_contents=true
	PortraitLoader.apply_image(coin_art, "res://assets/icons/coin.png", "", ""); top.add_child(coin_art)
	var info:=Label.new(); info.text="辉光币 %d ｜ %s" % [c.run.coins,c.shop_discount_text()]; info.add_theme_color_override("font_color",UITheme.CYAN); info.size_flags_vertical=Control.SIZE_SHRINK_CENTER; top.add_child(info)
	var items:=HBoxContainer.new(); items.add_theme_constant_override("separation",10); v.add_child(items)
	for it in c.data.load_table("economy").shop.items:
		var id:=int(it.id); var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.clip_contents=true; items.add_child(card)
		var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",4); card.add_child(cv)
		var nl:=Label.new(); nl.text=str(it.name); nl.add_theme_color_override("font_color",UITheme.GOLD); cv.add_child(nl)
		var pl:=Label.new(); pl.text="%d 币 ｜ 剩余 %d" % [c.shop_item_price(id),int(session.item_stock[id])]; cv.add_child(pl)
		var dl:=Label.new(); dl.text=_effect(id); dl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; dl.size_flags_vertical=Control.SIZE_EXPAND_FILL; cv.add_child(dl)
		var b:=Button.new(); b.text="购买"; b.custom_minimum_size=Vector2(120,36); b.theme_type_variation="SecondaryButton"; b.disabled=int(session.item_stock[id])<=0 or c.run.coins<c.shop_item_price(id)
		b.pressed.connect(func(): c.buy_shop_item(id)); cv.add_child(b)
	var spirits:=GridContainer.new(); spirits.columns=3; spirits.add_theme_constant_override("h_separation",10); spirits.add_theme_constant_override("v_separation",8); spirits.size_flags_vertical=Control.SIZE_EXPAND_FILL; v.add_child(spirits)
	for sp in c.data.load_table("economy").spirits:
		var id:=int(sp.id); var card:=PanelContainer.new(); card.theme_type_variation="SubPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.clip_contents=true; spirits.add_child(card)
		var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",10); card.add_child(row)
		var ic:=Control.new(); ic.custom_minimum_size=Vector2(52, 52); ic.size_flags_vertical=Control.SIZE_SHRINK_CENTER; ic.clip_contents=true
		PortraitLoader.apply_image(ic, "res://assets/icons/spirit_%d.png" % id, "", ""); row.add_child(ic)
		var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",3); cv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(cv)
		var nl:=Label.new(); nl.text="%s ｜ %s" % [sp.name,sp.effect_desc]; nl.add_theme_color_override("font_color",UITheme.GOLD); nl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(nl)
		var nl2:=Label.new(); nl2.text="当前 %d 币 ｜ 下次 %d ｜ 剩余 %d/2" % [c.shop_spirit_price(id),c.shop_spirit_price(id)+int(sp.price_step),int(session.spirit_stock[id])]; nl2.add_theme_font_size_override("font_size",13); nl2.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; cv.add_child(nl2)
		var b:=Button.new(); b.text="强化"; b.custom_minimum_size=Vector2(100,32); b.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN; b.disabled=int(session.spirit_stock[id])<=0 or c.run.coins<c.shop_spirit_price(id)
		b.pressed.connect(func(): c.buy_spirit(id)); cv.add_child(b)
	var bottom:=HBoxContainer.new(); bottom.alignment=BoxContainer.ALIGNMENT_CENTER; bottom.add_theme_constant_override("separation",12); v.add_child(bottom)
	var reset:=Button.new(); reset.text="重置限购次数（200 辉光币｜剩余 %d/3）" % (3-c.run.shop_reset_used); reset.custom_minimum_size=Vector2(280,42); reset.disabled=c.run.shop_reset_used>=3 or c.run.coins<200; reset.pressed.connect(func(): _confirm_reset()); bottom.add_child(reset)
	var leave:=Button.new(); leave.text="离开商店，继续前进"; leave.custom_minimum_size=Vector2(220,42); leave.theme_type_variation="PrimaryButton"; leave.pressed.connect(func(): c.leave_shop()); bottom.add_child(leave)
func _confirm_reset() -> void:
	var frame: ModalFrame=load("res://src/scenes/components/modal_frame.tscn").instantiate()
	add_child(frame); frame.setup(c,"重置限购确认",Vector2(560,300))
	var label:=Label.new(); label.text="重置本店商品与精魄限购，不重置精魄累计加价。\n消耗 200 辉光币。"; label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; frame.body.add_child(label)
	frame.add_footer_button("取消",func(): frame.close())
	var ok:=Button.new(); ok.text="确认重置"; ok.custom_minimum_size=Vector2(140,40); ok.theme_type_variation="PrimaryButton"; ok.pressed.connect(func(): c.reset_shop()); ok.pressed.connect(func(): frame.close()); frame.footer.add_child(ok)

func _effect(id:int)->String:
	match id:
		1: return "潜能 3 选 1"
		2: return "常规秘纹 3 选 1"
		3: return "额外技能 3 选 1"
		4: return "好感 +12，立即检查羁绊"
	return ""
