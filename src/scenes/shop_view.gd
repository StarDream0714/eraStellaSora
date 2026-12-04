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
	StellaBackdrop.attach(self, "shop")
	var m:=MarginContainer.new(); m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left",18); m.add_theme_constant_override("margin_right",18)
	m.add_theme_constant_override("margin_top",6); m.add_theme_constant_override("margin_bottom",6); add_child(m)
	var scroll:=ScrollContainer.new(); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; m.add_child(scroll)
	var v:=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation",10); scroll.add_child(v)

	var head:=PanelContainer.new(); head.theme_type_variation="CardPanel"; v.add_child(head)
	var hh:=HBoxContainer.new(); hh.add_theme_constant_override("separation",8); head.add_child(hh)
	hh.add_child(UIIcons.make_section_header("星塔商店", "store", UITheme.GOLD, 26))
	hh.add_child(_make_coin_pill("辉光币 %d" % c.run.coins, UITheme.GOLD_SOFT, UITheme.GOLD))
	hh.add_child(UIIcons.make_pill(c.shop_discount_text(), "sale", UITheme.AZURE_SOFT, UITheme.CYAN))
	var head_spacer:=Control.new(); head_spacer.size_flags_horizontal=Control.SIZE_EXPAND_FILL; hh.add_child(head_spacer)
	var reset:=Button.new(); reset.text="刷新库存（200 辉光币｜剩余 %d/3）" % (3-c.run.shop_reset_used); reset.icon=UIIcons.coin_texture(); reset.add_theme_constant_override("icon_max_width", 18); reset.custom_minimum_size=Vector2(260,36); reset.theme_type_variation="SecondaryButton"; reset.disabled=c.run.shop_reset_used>=3 or c.run.coins<200; reset.set_meta("sfx_key","coin"); reset.pressed.connect(func(): _confirm_reset()); hh.add_child(reset)
	var leave:=Button.new(); leave.text="离开商店"; leave.custom_minimum_size=Vector2(142,36); leave.theme_type_variation="AccentButton"; leave.pressed.connect(func(): c.leave_shop()); hh.add_child(leave)

	var items:=HBoxContainer.new(); items.name="ShopItems"; items.add_theme_constant_override("separation",10); v.add_child(items)
	for it in c.data.load_table("economy").shop.items:
		items.add_child(_make_item_card(it))

	var spirits:=GridContainer.new(); spirits.name="SpiritGrid"; spirits.columns=3; spirits.add_theme_constant_override("h_separation",10); spirits.add_theme_constant_override("v_separation",8); spirits.size_flags_horizontal=Control.SIZE_EXPAND_FILL; v.add_child(spirits)
	for sp in c.data.load_table("economy").spirits:
		spirits.add_child(_make_spirit_card(sp))

	UIMotion.enter_page(self)
	UIMotion.stagger_children(items, 0.05)
	UIMotion.stagger_children(spirits, 0.04)

func _make_item_card(it: Dictionary) -> PanelContainer:
	var item_id:=int(it.id)
	var card:=PanelContainer.new(); card.theme_type_variation="CardPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.size_flags_vertical=Control.SIZE_EXPAND_FILL; card.clip_contents=true
	var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",4); card.add_child(cv)
	var top:=HBoxContainer.new(); top.add_theme_constant_override("separation",10); cv.add_child(top)
	top.add_child(_make_icon_frame(UIIcons.shop_item_texture(item_id), 46, 38))
	var info:=VBoxContainer.new(); info.size_flags_horizontal=Control.SIZE_EXPAND_FILL; info.add_theme_constant_override("separation",3); top.add_child(info)
	var nl:=Label.new(); nl.text=str(it.name); nl.add_theme_font_size_override("font_size",18); nl.add_theme_color_override("font_color",UITheme.GOLD); nl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; info.add_child(nl)
	var stock:=int(session.item_stock[item_id])
	var limit_l:=Label.new(); limit_l.text=("已售罄" if stock<=0 else "限购 1 ｜ 剩余 %d" % stock); limit_l.add_theme_font_size_override("font_size",12); limit_l.add_theme_color_override("font_color",UITheme.RED if stock<=0 else UITheme.MUTED); info.add_child(limit_l)
	var dl:=Label.new(); dl.text=_effect(item_id); dl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; dl.size_flags_vertical=Control.SIZE_EXPAND_FILL; dl.add_theme_font_size_override("font_size",13); dl.add_theme_color_override("font_color",UITheme.MUTED); cv.add_child(dl)
	cv.add_child(_make_item_price_badge(item_id, stock))
	var b:=Button.new(); b.custom_minimum_size=Vector2(120,34); b.theme_type_variation="AccentButton"; b.disabled=stock<=0 or c.run.coins<c.shop_item_price(item_id)
	b.text="已售罄" if stock<=0 else ("辉光币不足" if c.run.coins<c.shop_item_price(item_id) else "购买")
	b.pressed.connect(func(): c.buy_shop_item(item_id)); cv.add_child(b)
	return card

func _make_item_price_badge(item_id: int, stock: int) -> PanelContainer:
	var p:=PanelContainer.new(); p.name="ItemPriceBadge"; p.mouse_filter=Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var sb:=StyleBoxFlat.new()
	var price:=c.shop_item_price(item_id)
	var affordable:=stock>0 and c.run.coins>=price
	if stock<=0:
		sb.bg_color=UITheme.SUB
		sb.border_color=UITheme.BORDER
	else:
		sb.bg_color=Color("#FFF6DC") if affordable else UITheme.RED_SOFT
		sb.border_color=Color("#E6A820") if affordable else Color(UITheme.RED.r,UITheme.RED.g,UITheme.RED.b,0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left=10
	sb.content_margin_right=10
	sb.content_margin_top=3
	sb.content_margin_bottom=3
	p.add_theme_stylebox_override("panel", sb)
	var h:=HBoxContainer.new(); h.alignment=BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",6); h.mouse_filter=Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	if stock<=0:
		var sold:=Label.new(); sold.text="已售罄"; sold.add_theme_font_size_override("font_size",16); sold.add_theme_color_override("font_color",UITheme.MUTED); sold.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(sold)
	else:
		h.add_child(_make_tex_rect(UIIcons.coin_texture(), Vector2(20,20)))
		var l:=Label.new(); l.text="%d 辉光币" % price; l.add_theme_font_size_override("font_size",19); l.add_theme_color_override("font_color",Color("#9A5800") if affordable else UITheme.RED); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(l)
	return p

func _make_spirit_card(sp: Dictionary) -> PanelContainer:
	var spirit_id:=int(sp.id)
	var card:=PanelContainer.new(); card.theme_type_variation="SubPanel"; card.size_flags_horizontal=Control.SIZE_EXPAND_FILL; card.clip_contents=true
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",10); card.add_child(row)
	row.add_child(_make_icon_frame(UIIcons.spirit_texture(spirit_id), 48, 38))
	var cv:=VBoxContainer.new(); cv.add_theme_constant_override("separation",3); cv.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(cv)
	var name_row:=HBoxContainer.new(); name_row.add_theme_constant_override("separation",6); cv.add_child(name_row)
	var nl:=Label.new(); nl.text=str(sp.name); nl.add_theme_font_size_override("font_size",17); nl.add_theme_color_override("font_color",UITheme.GOLD); nl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; nl.size_flags_horizontal=Control.SIZE_EXPAND_FILL; name_row.add_child(nl)
	var stock:=int(session.spirit_stock[spirit_id])
	var stock_pill:=UIIcons.make_pill("剩余 %d/2" % stock, "star", UITheme.AZURE_SOFT if stock>0 else UITheme.RED_SOFT, UITheme.CYAN if stock>0 else UITheme.RED)
	name_row.add_child(stock_pill)
	var effect:=Label.new(); effect.text=str(sp.effect_desc); effect.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; effect.add_theme_font_size_override("font_size",13); effect.add_theme_color_override("font_color",UITheme.TEXT); cv.add_child(effect)
	cv.add_child(_make_spirit_price_row(spirit_id, sp, stock))
	var b:=Button.new(); b.text="强化"; b.custom_minimum_size=Vector2(100,30); b.size_flags_horizontal=Control.SIZE_EXPAND_FILL; b.theme_type_variation="AccentButton"; b.disabled=stock<=0 or c.run.coins<c.shop_spirit_price(spirit_id)
	b.pressed.connect(func(): c.buy_spirit(spirit_id)); cv.add_child(b)
	return card

func _make_spirit_price_row(spirit_id: int, sp: Dictionary, stock: int) -> HBoxContainer:
	var row:=HBoxContainer.new(); row.add_theme_constant_override("separation",6)
	var price:=c.shop_spirit_price(spirit_id)
	var affordable:=stock>0 and c.run.coins>=price
	var badge:=PanelContainer.new(); badge.name="SpiritPriceBadge"; badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sb:=StyleBoxFlat.new()
	if stock<=0:
		sb.bg_color=UITheme.SUB
		sb.border_color=UITheme.BORDER
	else:
		sb.bg_color=Color("#FFF6DC") if affordable else UITheme.RED_SOFT
		sb.border_color=Color("#E6A820") if affordable else Color(UITheme.RED.r,UITheme.RED.g,UITheme.RED.b,0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(999)
	sb.content_margin_left=8
	sb.content_margin_right=9
	sb.content_margin_top=2
	sb.content_margin_bottom=2
	badge.add_theme_stylebox_override("panel", sb)
	var bh:=HBoxContainer.new(); bh.add_theme_constant_override("separation",4); bh.mouse_filter=Control.MOUSE_FILTER_IGNORE; badge.add_child(bh)
	if stock<=0:
		var sold:=Label.new(); sold.text="已售罄"; sold.add_theme_font_size_override("font_size",13); sold.add_theme_color_override("font_color",UITheme.MUTED); sold.mouse_filter=Control.MOUSE_FILTER_IGNORE; bh.add_child(sold)
	else:
		bh.add_child(_make_tex_rect(UIIcons.coin_texture(), Vector2(17,17)))
		var pl:=Label.new(); pl.text="%d" % price; pl.add_theme_font_size_override("font_size",16); pl.add_theme_color_override("font_color",Color("#9A5800") if affordable else UITheme.RED); pl.mouse_filter=Control.MOUSE_FILTER_IGNORE; bh.add_child(pl)
	row.add_child(badge)
	var next_l:=Label.new(); next_l.text="下次 %d" % (price+int(sp.price_step)); next_l.add_theme_font_size_override("font_size",12); next_l.add_theme_color_override("font_color",UITheme.MUTED); next_l.size_flags_vertical=Control.SIZE_SHRINK_CENTER; next_l.mouse_filter=Control.MOUSE_FILTER_IGNORE; row.add_child(next_l)
	return row

func _make_tex_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr:=TextureRect.new()
	tr.texture=tex
	tr.custom_minimum_size=sz
	tr.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tr.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	return tr

func _make_icon_frame(tex: Texture2D, outer_size: int, inner_size: int) -> PanelContainer:
	var frame:=PanelContainer.new(); frame.theme_type_variation="SubPanel"; frame.custom_minimum_size=Vector2(outer_size,outer_size); frame.size_flags_vertical=Control.SIZE_SHRINK_CENTER; frame.clip_contents=true
	var center:=CenterContainer.new(); frame.add_child(center)
	center.add_child(_make_tex_rect(tex, Vector2(inner_size,inner_size)))
	return frame

func _make_coin_pill(text: String, bg: Color, fg: Color) -> PanelContainer:
	var p:=PanelContainer.new(); p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var sb:=StyleBoxFlat.new(); sb.bg_color=bg; sb.border_color=Color(fg.r,fg.g,fg.b,0.28); sb.set_border_width_all(1); sb.set_corner_radius_all(999); sb.content_margin_left=10; sb.content_margin_right=10; sb.content_margin_top=4; sb.content_margin_bottom=4
	p.add_theme_stylebox_override("panel",sb)
	var h:=HBoxContainer.new(); h.add_theme_constant_override("separation",5); h.mouse_filter=Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	h.add_child(_make_tex_rect(UIIcons.coin_texture(), Vector2(18,18)))
	var l:=Label.new(); l.text=text; l.add_theme_font_size_override("font_size",13); l.add_theme_color_override("font_color",fg); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; h.add_child(l)
	return p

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
