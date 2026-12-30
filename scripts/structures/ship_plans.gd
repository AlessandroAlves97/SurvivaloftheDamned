extends RefCounted

## The four salvaged tiles stay free. Each ship replaces the complete hull.
const EXTRA_LIMIT := 4
const HOLD_Y := -0.68
const HATCH := Vector2(-1.38, 1.05)
const LANDING := Vector2(-1.38, 2.26)
const NAMES := ["Jangada", "Balandra", "Escuna", "Brigue"]
const CELLS := [Vector2i(2,2), Vector2i(3,5), Vector2i(4,7), Vector2i(5,9)]
const HEIGHTS := [0.20, 1.68, 1.90, 2.12]
# Heights above deck, from the repaired raft mast and the ship models.
const MAST_HEIGHTS := [Vector2(4.10,0), Vector2(9.74,0), Vector2(11.49,12.72), Vector2(15.84,17.14)]
const COSTS := [
	{},
	{"wood": 28, "fiber": 10, "copper_ingot": 2},
	{"wood": 48, "fiber": 18, "copper_ingot": 4, "tin_ingot": 3},
	{"wood": 76, "fiber": 28, "copper_ingot": 6, "tin_ingot": 5, "iron_ingot": 4}
]
const LAST := 3
const PITCH := 2.1


static func half(tier: int) -> Vector2:
	return Vector2(CELLS[tier]) * (PITCH * 0.5)


static func hold(tier: int) -> Vector2:
	return half(tier) - Vector2(0.63, 0.68)


static func bow_length(tier: int) -> float:
	return half(tier).x*.79


static func mast_z(tier: int) -> float:
	return -half(tier).y * 0.47


static func aft_z(tier: int) -> float:
	return half(tier).y * 0.38


static func helm_at(tier: int) -> Vector3:
	return Vector3(1.1, HEIGHTS[tier], half(tier).y - 1.66)


static func reserved(tier: int, area: Rect2, below: bool) -> bool:
	# Neither a chest nor a rotated bed should be able to trap a sailor.
	if area.intersects(Rect2(HATCH - Vector2(.74,.71), Vector2(1.48,2.6))):
		return true
	if below:
		return false
	var span := half(tier)
	var mount := helm_at(tier)
	if area.intersects(Rect2(mount.x-.6, mount.z-.4, 1.2, 2.0)):
		return true
	if area.intersects(Rect2(-.43, mast_z(tier)-.43, .86, .86)):
		return true
	if tier >= 2 and area.intersects(Rect2(-.36, aft_z(tier)-.36, .72, .72)):
		return true
	for side in [-1, 1]:
		if area.intersects(Rect2(side*(span.x-.72)-.74, -.89, 1.48, 1.78)):
			return true
	return false
