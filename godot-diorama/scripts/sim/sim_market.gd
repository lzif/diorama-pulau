extends RefCounted
## Harga dari sisi pemain. Kedua lapak memakai stok desa yang sama.
## Kabar pedagang dan panji membaca penawaran desa, terlepas dari isi tas.

const SimEconomy = preload("res://scripts/sim/sim_economy.gd")

const FOOD_LOT := 2
const FOOD_CAP := 120.0
const WOOD_RESERVE := 4.0


static func _in_crisis(state, village: String) -> bool:
	return state.tension_food and state.tension_village == village


static func _sale_price(food: float, crisis: bool) -> int:
	return 2 if crisis or food < SimEconomy.MARKET_LOW else 1


static func _sale_reason(food: float, wood: float, price: int) -> String:
	if food + FOOD_LOT > FOOD_CAP:
		return "Lumbung tidak muat"
	if wood - price < WOOD_RESERVE:
		return "Kayu desa kurang"
	return ""


static func quote(state, village: String, buying: bool) -> Dictionary:
	var food := float(state.field_by_village[village])
	var wood := float(state.wood_by_village[village])
	var crisis := _in_crisis(state, village)
	var price := 1 if buying else _sale_price(food, crisis)
	var reason := ""
	if buying:
		if crisis:
			reason = "Desa sedang krisis"
		elif food - FOOD_LOT < SimEconomy.MARKET_LOW:
			reason = "Desa perlu %d pangan" % int(SimEconomy.MARKET_LOW + FOOD_LOT)
		elif wood + price > SimEconomy.MARKET_WOOD_CAP:
			reason = "Gudang kayu penuh"
	else:
		reason = _sale_reason(food, wood, price)
	return {"ok": reason == "", "reason": reason, "market_wood": price,
		"market_help": mini(3, state.tension_help + 1) if crisis and not buying else 0,
		"food_delta": FOOD_LOT if buying else -FOOD_LOT,
		"wood_delta": -price if buying else price}


## Dibaca panji tiap frame, tanpa membuat Dictionary penawaran.
static func pays_double(state, village: String) -> bool:
	var food := float(state.field_by_village[village])
	var price := _sale_price(food, _in_crisis(state, village))
	return price == 2 and _sale_reason(food, state.wood_by_village[village], price) == ""
