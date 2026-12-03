class_name ShopSystem
extends RefCounted

var data: EraDataRegistry
var run: RunState
var discount_pct: int = 100
var tower: TowerEngine
var last_favor_events: Array[String] = []

func _init(registry: EraDataRegistry) -> void:
	data = registry

func begin_session(r: RunState) -> ShopSession:
	run = r
	refresh_discount()
	var s := ShopSession.new(self)
	return s

func refresh_discount() -> void:
	discount_pct = 100
	if int(run.potentials.get("25", run.potentials.get(25,0))) > 0: discount_pct = 85
	if run.employee_ult_id == 2: discount_pct = 75

func price(base: int) -> int:
	return base * discount_pct / 100

class ShopSession extends RefCounted:
	var shop: ShopSystem
	var item_stock: Dictionary = {}
	var spirit_stock: Dictionary = {}
	func _init(s: ShopSystem) -> void:
		shop = s
		for it in s.data.load_table("economy").shop.items:
			item_stock[int(it.id)] = int(it.limit_per_shop)
		for sp in s.data.load_table("economy").spirits:
			spirit_stock[int(sp.id)] = int(sp.limit_per_shop)
	func buy_item(id: int) -> Dictionary:
		var defs: Dictionary = {}
		for it in shop.data.load_table("economy").shop.items: defs[int(it.id)] = it
		var price: int = shop.price(int(defs[id].price))
		if int(item_stock.get(id,0)) <= 0: return {"ok":false,"error":"sold_out"}
		if shop.run.coins < price: return {"ok":false,"error":"not_enough_coins"}
		shop.run.coins -= price; item_stock[id] = int(item_stock[id]) - 1
		if id == 4:
			if shop.tower != null: shop.last_favor_events=shop.tower.add_favor(12)
			else: shop.run.favor += 12; shop.run.recalc_bond()
		return {"ok":true,"error":"","id":id,"kind":str(defs[id].name),"favor_events":shop.last_favor_events.duplicate()}
	func buy_spirit(id: int) -> Dictionary:
		var defs: Dictionary = {}
		for sp in shop.data.load_table("economy").spirits: defs[int(sp.id)] = sp
		var base_price := int(defs[id].base_price) + int(shop.run.spirit_buy_counts.get(str(id), shop.run.spirit_buy_counts.get(id,0))) * int(defs[id].price_step)
		var price := shop.price(base_price)
		if int(spirit_stock.get(id,0)) <= 0: return {"ok":false,"error":"sold_out"}
		if shop.run.coins < price: return {"ok":false,"error":"not_enough_coins"}
		shop.run.coins -= price; spirit_stock[id] = int(spirit_stock[id]) - 1
		shop.run.spirit_buy_counts[str(id)] = int(shop.run.spirit_buy_counts.get(str(id),0)) + 1
		match id:
			0: shop.run.max_hp += 30; shop.run.hp = mini(shop.run.max_hp, shop.run.hp + 30)
			1: shop.run.atk += 4
			2: shop.run.def += 3
			3: shop.run.spd += 3
			4: shop.run.crit += 8
			5: shop.run.critdmg += 30
		return {"ok":true,"error":"","id":id,"price":price}
	func reset_stock() -> Dictionary:
		var cfg: Dictionary = shop.data.load_table("economy").shop.refresh
		if shop.run.shop_reset_used >= int(cfg.limit_per_run): return {"ok":false,"error":"reset_limit"}
		if shop.run.coins < int(cfg.price): return {"ok":false,"error":"not_enough_coins"}
		shop.run.coins -= int(cfg.price); shop.run.shop_reset_used += 1
		for k in item_stock.keys(): item_stock[k] = 1
		for k in spirit_stock.keys(): spirit_stock[k] = 2
		return {"ok":true,"error":""}
