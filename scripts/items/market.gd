extends RefCounted

const Catalog := preload("res://scripts/items/item_catalog.gd")
const MAX_GOLD := 999_999_999
const MAX_CASH := Catalog.COIN_STACK * 64
const MAX_BATCH := 99
# Prices from the player's perspective. Advanced equipment still requires forging.
const PROVISIONS := {
	"apple": 4, "banana": 3, "coconut": 6, "fish": 7, "cooked_fish": 12,
	"cooked_shark_meat": 28, "fiber": 3, "fishing_rod": 24
}
const HARDWARE := {
	"axe": 14, "pickaxe": 20, "dagger": 16, "spear": 18, "paddle": 12,
	"wood": 3, "stone": 3, "coal": 8
}
const PANTRY := {
	"apple": 2, "banana": 1, "coconut": 3, "fish": 4, "cooked_fish": 6,
	"shark_meat": 10, "cooked_shark_meat": 14, "fiber": 1, "fishing_rod": 9
}
const WORKSHOP := {
	"wood": 1, "stone": 1, "coal": 4, "clay": 2, "paddle": 4,
	"axe": 5, "pickaxe": 8, "dagger": 6, "spear": 7,
	"copper": 4, "tin": 6, "iron": 10, "titanium": 18,
	"copper_ingot": 10, "tin_ingot": 14, "iron_ingot": 22, "titanium_ingot": 38,
	"copper_axe": 24, "copper_pickaxe": 34, "copper_hammer": 24,
	"tin_axe": 32, "tin_pickaxe": 46, "iron_axe": 48, "iron_pickaxe": 70,
	"titanium_axe": 80, "titanium_pickaxe": 118
}


# gold on player is the protected balance from the original voyage format.
static func funds(player) -> int:
	return player.gold + player.inventory.get("gold",0)


static func bank(player, deposit: bool, count: int) -> bool:
	var cash: int = player.inventory.gold
	if count <= 0:
		return false
	if deposit:
		if count > cash or count > MAX_GOLD-player.gold:
			return false
		player._debit_item("gold",count)
		player.gold += count
	else:
		if count > player.gold or count > MAX_CASH-cash:
			return false
		player.gold -= count
		player._credit_pickup("gold",count)
	player._refresh_items()
	return true


static func prices(smith: bool, buying: bool) -> Dictionary:
	if buying:
		return HARDWARE if smith else PROVISIONS
	return WORKSHOP if smith else PANTRY


static func limit(player, smith: bool, buying: bool, item: String) -> int:
	var price: int = prices(smith,buying).get(item,0)
	if price == 0:
		return 0
	var owned: int = player.inventory.get(item,0)
	if not buying:
		return mini(owned,MAX_BATCH)
	var available := mini(MAX_BATCH,floori(float(funds(player))/price))
	if Catalog.kind(item) in Catalog.UNIQUE_CRAFTS:
		return 0 if owned > 0 else mini(1,available)
	return available


# A tool stack has a FIFO of used tools followed by any pristine ones.
static func total(player, smith: bool, buying: bool, item: String, count: int) -> int:
	var price: int = prices(smith,buying).get(item,0)
	if count < 1 or count > MAX_BATCH or price <= 0:
		return 0
	var amount := price*count
	var life := Catalog.durability(item)
	if not buying and life > 0:
		for condition in player.wear.first(item,count):
			amount -= price - maxi(1,floori(float(price*condition)/life))
	return amount


static func exchange(player, smith: bool, buying: bool, item: String, count: int) -> bool:
	if count < 1 or count > limit(player,smith,buying,item):
		return false
	var amount := total(player,smith,buying,item,count)
	if amount <= 0 or (not buying and player.inventory.gold > MAX_CASH - amount):
		return false
	if buying:
		var cash := mini(player.inventory.gold,amount)
		player._debit_item("gold",cash)
		player.gold -= amount-cash
		player._credit_pickup(item,count)
	else:
		player._credit_pickup("gold",amount)
		player._debit_item(item,count)
	player._refresh_items()
	return true
