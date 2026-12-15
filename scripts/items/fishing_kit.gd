extends RefCounted

const Art := preload("res://scripts/items/nautical_art.gd")
const TIP := Vector3(0, 1.44, 0)


static func make_rod(hand: Node3D) -> Node3D:
	return _grip(hand, "FishingRod", &"Rod")


static func make_bottle(hand: Node3D) -> Node3D:
	var bottle := _grip(hand, "WaterBottle", &"Bottle")
	bottle.position = Vector3(0.035, -0.054, -0.080)
	return bottle


static func _grip(hand: Node3D, id: String, model: StringName) -> Node3D:
	var item := Art.attach(hand, model)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.name = id
	item.position = Vector3(0.0, -0.012, -0.071)
	item.hide()
	return item
