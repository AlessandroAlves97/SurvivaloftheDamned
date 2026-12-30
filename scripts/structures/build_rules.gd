extends RefCounted

## Coordinates in decimetres. Even spans keep both shared edges exact on save.
const Catalog := preload("res://scripts/items/item_catalog.gd")
const HALF := 16
const SPAN := HALF * 2
const WIDTH := SPAN * 0.1
const HEIGHT := 2.65
const SIDES := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const NAMES := {"floor": "Fundação", "wall": "Parede", "window": "Janela", "door": "Porta", "roof": "Telhado"}
const COST := {
	"floor": {"wood": 5, "fiber": 2},
	"wall": {"wood": 3, "fiber": 3},
	"window": {"wood": 4, "fiber": 2},
	"door": {"wood": 5, "fiber": 2},
	"roof": {"wood": 3, "fiber": 5},
}
const GRADES := ["Madeira e palha", "Madeira reforçada", "Pedra", "Ferro"]
const HEALTH := [100, 240, 480, 960]
const UPGRADES := [{"wood": 6}, {"stone": 8}, {"iron_ingot": 4}]
const PLURAL := {"wood": "madeiras", "fiber": "fibras", "stone": "pedras", "iron_ingot": "barras de ferro"}
const UNITS := {"wood": "madeira", "fiber": "fibra", "stone": "pedra", "iron_ingot": "barra de ferro"}


static func layer(kind: String) -> int:
	return 0 if kind == "floor" else (2 if kind == "roof" else 1)


static func key(point: Vector2i, plane: int) -> Vector3i:
	return Vector3i(point.x, plane, point.y)


static func point_at(v: Vector3) -> Vector2i:
	return Vector2i(roundi(v.x * 10), roundi(v.z * 10))


static func at(point: Vector2i, y: float) -> Vector3:
	return Vector3(point.x * 0.1, y, point.y * 0.1)


static func side_of(v: Vector3) -> int:
	if absf(v.x) > absf(v.z):
		return 1 if v.x >= 0 else 3
	return 0 if v.z >= 0 else 2


static func price(cost: Dictionary) -> String:
	var amounts := PackedStringArray()
	for id: String in cost:
		amounts.append("%d %s" % [cost[id], PLURAL[id] if cost[id] > 1 else UNITS[id]])
	return "  +  ".join(amounts)


static func missing(cost: Dictionary, inventory: Dictionary) -> String:
	for id: String in cost:
		var count: int = inventory.get(id, 0)
		if count < cost[id]:
			return "Falta %s  ·  %d/%d" % [UNITS[id], count, cost[id]]
	return ""


static func _recipe(kind: String, tier: int) -> Dictionary:
	if kind == "deck_tile":
		return Catalog.RECIPES.deck_tile
	return COST[kind] if tier == 0 else UPGRADES[tier - 1]


# One blow mends the missing fraction using the material of the current grade.
static func repair_cost(kind: String, tier: int, hp: float) -> Dictionary:
	var cost := {}
	if hp < HEALTH[tier]:
		var fraction := 0.75 * (1.0 - hp / float(HEALTH[tier]))
		var recipe := _recipe(kind, tier)
		for id: String in recipe:
			cost[id] = ceili(recipe[id] * fraction)
	return cost


# Recover half of each investment, including previous upgrades. A single
# binding on a deck module remains reusable.
static func add_salvage(result: Dictionary, kind: String, tier: int) -> void:
	for grade in range(tier + 1):
		var recipe := _recipe(kind, grade)
		for id: String in recipe:
			result[id] = result.get(id, 0) + maxi(1, floori(recipe[id] * 0.5))


static func valid_save(records: Variant) -> bool:
	if not records is Array:
		return false
	var occupied := {}
	for data in records:
		if not data is Dictionary or not data.has_all(["x","z","y","kind","side","tier","hp","swing"]):
			return false
		if not data.kind is String or not COST.has(data.kind):
			return false
		for field in ["x","z","y","side","tier","hp","swing"]:
			var n = data[field]
			if not (n is int or n is float) or not is_finite(n) or absf(n) > 100000:
				return false
			if field != "y" and field != "hp" and n != int(n):
				return false
		if data.tier < 0 or data.tier >= HEALTH.size() or data.side < 0 or data.side > 3:
			return false
		if data.hp <= 0 or data.hp > HEALTH[int(data.tier)] or absf(data.swing) > 1 or data.y <= 0:
			return false
		if data.kind != "door" and data.swing != 0:
			return false
		var slot := Vector3i(int(data.x), layer(data.kind), int(data.z))
		if occupied.has(slot):
			return false
		occupied[slot] = true
	return true
