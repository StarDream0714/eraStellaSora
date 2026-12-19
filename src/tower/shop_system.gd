class_name ShopSystem
extends RefCounted

var data: EraDataRegistry
var run: RunState
var discount_pct: int = 100
var _tower_ref: WeakRef = null
var tower: TowerEngine:
	get: return _tower_ref.get_ref() as TowerEngine if _tower_ref != null else null
	set(v): _tower_ref = weakref(v) if v != null else null
var last_favor_events: Array[String] = []

func _init(registry: EraDataRegistry) -> void:
	data = registry

func begin_session(r: RunState) -> ShopSession:
	run = r
	refresh_discount()
	return ShopSession.new(self)

func refresh_discount() -> void:
	discount_pct = 75 if run.employee_ult_id == 2 else (85 if int(run.potentials.get("25", run.potentials.get(25, 0))) > 0 else 100)

func price(base: int) -> int:
	return base * discount_pct / 100

class ShopSession extends RefCounted:
	var _shop_ref: WeakRef
	var shop: ShopSystem:
		get: return _shop_ref.get_ref() as ShopSystem if _shop_ref != null else null
	var item_stock: Dictionary = {}
	var spirit_stock: Dictionary = {}

	func _init(s: ShopSystem) -> void:
		_shop_ref = weakref(s)
		var eco: Dictionary = s.data.economy()
		for it in eco.shop.items: item_stock[int(it.id)] = int(it.limit_per_shop)
		for sp in eco.spirits: spirit_stock[int(sp.id)] = int(sp.limit_per_shop)

	func _find(rows: Array, id: int) -> Dictionary:
		for r in rows:
			if int(r.id) == id: return r
		return {}

	func buy_item(id: int) -> Dictionary:
		var s := shop
		var def := _find(s.data.economy().shop.items, id)
		var cost: int = s.price(int(def.price))
		if int(item_stock.get(id, 0)) <= 0: return {"ok": false, "error": "sold_out"}
		if s.run.coins < cost: return {"ok": false, "error": "not_enough_coins"}
		s.run.coins -= cost
		item_stock[id] = int(item_stock[id]) - 1
		if id == 4:
			var t := s.tower
			if t != null: s.last_favor_events = t.add_favor(12)
			else: s.run.favor += 12; s.run.recalc_bond()
		return {"ok": true, "error": "", "id": id, "kind": str(def.name), "favor_events": s.last_favor_events.duplicate()}

	func buy_spirit(id: int) -> Dictionary:
		var s := shop
		var def := _find(s.data.economy().spirits, id)
		var cnt: int = int(s.run.spirit_buy_counts.get(str(id), s.run.spirit_buy_counts.get(id, 0)))
		var cost := s.price(int(def.base_price) + cnt * int(def.price_step))
		if int(spirit_stock.get(id, 0)) <= 0: return {"ok": false, "error": "sold_out"}
		if s.run.coins < cost: return {"ok": false, "error": "not_enough_coins"}
		s.run.coins -= cost
		spirit_stock[id] = int(spirit_stock[id]) - 1
		s.run.spirit_buy_counts[str(id)] = cnt + 1
		match id:
			0: s.run.max_hp += 60; s.run.hp = mini(s.run.max_hp, s.run.hp + 60)
			1: s.run.atk += 4
			2: s.run.def += 6
			3: s.run.spd += 3
			4: s.run.crit += 4
			5: s.run.critdmg += 15
		return {"ok": true, "error": "", "id": id, "price": cost}

	func to_dict() -> Dictionary:
		var items := {}; var spirits := {}
		for k in item_stock: items[str(k)] = int(item_stock[k])
		for k in spirit_stock: spirits[str(k)] = int(spirit_stock[k])
		return {"item_stock": items, "spirit_stock": spirits}

	func apply_dict(d: Dictionary) -> void:
		var items: Variant = d.get("item_stock", {})
		if items is Dictionary:
			for k in items: item_stock[int(k)] = int(items[k])
		var spirits: Variant = d.get("spirit_stock", {})
		if spirits is Dictionary:
			for k in spirits: spirit_stock[int(k)] = int(spirits[k])

	func reset_stock() -> Dictionary:
		var s := shop
		var cfg: Dictionary = s.data.economy().shop.refresh
		if s.run.shop_reset_used >= int(cfg.limit_per_run): return {"ok": false, "error": "reset_limit"}
		if s.run.coins < int(cfg.price): return {"ok": false, "error": "not_enough_coins"}
		s.run.coins -= int(cfg.price); s.run.shop_reset_used += 1
		for k in item_stock: item_stock[k] = 1
		for k in spirit_stock: spirit_stock[k] = 2
		return {"ok": true, "error": ""}
