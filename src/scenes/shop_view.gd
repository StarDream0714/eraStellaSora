extends Control

const EFFECTS := {1: "通用潜能 3 选 1", 2: "常规秘纹 3 选 1", 3: "额外技能 3 选 1"}

var c: GameController
var session: ShopSystem.ShopSession

func setup(ctrl: GameController) -> void:
	c = ctrl; session = c.tower.shop_session
	if session == null: session = c.tower.shop.begin_session(c.run)
	_build()

func _icon_frame(tex: Texture2D, outer: int, inner: int) -> PanelContainer:
	var f := UI.panel(null, "SubPanel", false, false, Vector2(outer, outer), true)
	f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cc := CenterContainer.new(); f.add_child(cc); UI.tex(cc, tex, Vector2(inner, inner)); return f

func _build() -> void:
	UI.clear(self); StellaBackdrop.attach(self, "shop")
	var m := MarginContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 18); m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 6); m.add_theme_constant_override("margin_bottom", 6); add_child(m)
	var v := UI.scroll_vbox(m, 10)[1] as VBoxContainer

	var hh := UI.hbox(UI.panel(v, "CardPanel"), 8)
	hh.add_child(UIIcons.make_section_header("星塔商店", "store", UITheme.GOLD, 26))
	hh.add_child(UI.coin_pill("辉光币 %d" % c.run.coins, UITheme.GOLD_SOFT, UITheme.GOLD, 18))
	hh.add_child(UIIcons.make_pill(c.shop_discount_text(), "sale", UITheme.AZURE_SOFT, UITheme.CYAN)); UI.spacer(hh)
	var reset := UI.btn(hh, "刷新库存（200 辉光币｜剩余 %d/3）" % (3 - c.run.shop_reset_used), _confirm_reset, "SecondaryButton", Vector2(260, 36), false, c.run.shop_reset_used >= 3 or c.run.coins < 200)
	reset.icon = UIIcons.coin_texture(); reset.add_theme_constant_override("icon_max_width", 18); reset.set_meta("sfx_key", "coin")
	UI.btn(hh, "离开商店", func() -> void: c.leave_shop(), "AccentButton", Vector2(142, 36))

	var econ: Dictionary = c.data.load_table("economy") as Dictionary
	var items := UI.hbox(v, 10); items.name = "ShopItems"
	for raw in (econ["shop"]["items"] as Array): items.add_child(_item_card(raw as Dictionary))
	var spirits := GridContainer.new(); spirits.name = "SpiritGrid"; spirits.columns = 3
	spirits.add_theme_constant_override("h_separation", 10); spirits.add_theme_constant_override("v_separation", 8)
	spirits.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(spirits)
	for raw in (econ["spirits"] as Array): spirits.add_child(_spirit_card(raw as Dictionary))
	UIMotion.enter_page(self); UIMotion.stagger_children(items, 0.05); UIMotion.stagger_children(spirits, 0.04)

func _price_badge(node_name: String, price: int, stock: int, suffix: String, radius: int, fs: int, icon_sz: int, expand_x: bool) -> PanelContainer:
	var aff := stock > 0 and c.run.coins >= price
	var p := UI.panel(null, "", expand_x); p.name = node_name; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box(UITheme.SUB if stock <= 0 else (Color("#FFF6DC") if aff else UITheme.RED_SOFT), UITheme.BORDER if stock <= 0 else (Color("#E6A820") if aff else Color(UITheme.RED, 0.45)), radius, 10 if expand_x else 8, 3 if expand_x else 2))
	var h := UI.hbox(p, 6 if expand_x else 4, BoxContainer.ALIGNMENT_CENTER if expand_x else BoxContainer.ALIGNMENT_BEGIN); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if stock <= 0:
		UI.lbl(h, "已售罄", 16 if expand_x else 13, UITheme.MUTED, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		UI.tex(h, UIIcons.coin_texture(), Vector2(icon_sz, icon_sz)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UI.lbl(h, "%d%s" % [price, suffix], fs, Color("#9A5800") if aff else UITheme.RED, false).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _item_card(it: Dictionary) -> PanelContainer:
	var id := int(it.id); var stock := int(session.item_stock[id]); var price := c.shop_item_price(id)
	var card := UI.panel(null, "CardPanel", true, true, Vector2.ZERO, true)
	var cv := UI.vbox(card, 4); var top := UI.hbox(cv, 10)
	top.add_child(_icon_frame(UIIcons.shop_item_texture(id), 46, 38))
	var inf := UI.vbox(top, 3, true)
	UI.lbl(inf, str(it.name), 18, UITheme.GOLD)
	UI.lbl(inf, "已售罄" if stock <= 0 else "限购 1 ｜ 剩余 %d" % stock, 12, UITheme.RED if stock <= 0 else UITheme.MUTED, false)
	var effect := "好感 %d → %d" % [c.run.favor, c.tower.favor_preview(int(it.favor)).favor] if id == 4 else str(EFFECTS.get(id, ""))
	var full := not c.tower.shop.has_reward(c.run, id)
	UI.lbl(cv, "已全部收集" if full else effect, 13, UITheme.MUTED).size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(_price_badge("ItemPriceBadge", price, stock, " 辉光币", 10, 19, 20, true))
	var action := "已集齐" if full else ("辉光币不足" if c.run.coins < price else "购买")
	UI.btn(cv, "已售罄" if stock <= 0 else action, c.buy_shop_item.bind(id), "AccentButton", Vector2(120, 34), false, full or stock <= 0 or c.run.coins < price)
	return card

func _spirit_card(sp: Dictionary) -> PanelContainer:
	var offer := c.tower.shop.spirit_offer(c.run, sp)
	var id := int(sp.id); var stock := int(session.spirit_stock[id]); var price := int(offer.price)
	var card := UI.panel(null, "SubPanel", true, false, Vector2.ZERO, true)
	var row := UI.hbox(card, 10); row.add_child(_icon_frame(UIIcons.spirit_texture(id), 48, 38))
	var cv := UI.vbox(row, 3, true); var nr := UI.hbox(cv, 6)
	UI.lbl(nr, str(sp.name), 17, UITheme.GOLD, true, true)
	nr.add_child(UIIcons.make_pill("剩余 %d/2" % stock, "star", UITheme.AZURE_SOFT if stock > 0 else UITheme.RED_SOFT, UITheme.CYAN if stock > 0 else UITheme.RED))
	var effect := str(sp.effect_desc)
	if stock > 0:
		effect += "  ｜  %d → %d" % [offer.before, offer.after]
		if id == 0: effect += "（HP → %d）" % offer.hp
	UI.lbl(cv, effect, 13, UITheme.TEXT)
	var pr := UI.hbox(cv, 6)
	pr.add_child(_price_badge("SpiritPriceBadge", price, stock, "", 999, 16, 17, false))
	var nl := UI.lbl(pr, "下次 %d" % offer.next, 12, UITheme.MUTED, false)
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.btn(cv, "强化", func() -> void: c.buy_spirit(id), "AccentButton", Vector2(100, 30), true, stock <= 0 or c.run.coins < price)
	return card

func _confirm_reset() -> void:
	var fr := (load("res://src/scenes/components/modal_frame.tscn") as PackedScene).instantiate() as ModalFrame
	add_child(fr); fr.setup(c, "重置限购确认", Vector2(560, 300))
	UI.lbl(fr.body, "重置本店商品与精魄限购，不重置精魄累计加价。\n消耗 200 辉光币。", 0, UITheme.TEXT)
	fr.add_footer_button("取消", fr.close)
	UI.btn(fr.footer, "确认重置", func() -> void: c.reset_shop(); fr.close(), "PrimaryButton", Vector2(140, 40))
