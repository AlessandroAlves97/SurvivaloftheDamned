extends StaticBody3D

const Catalog := preload("res://scripts/items/item_catalog.gd")
const FruitModels := preload("res://scripts/items/fruit_models.gd")

var _item: String


func drop(parent: Node3D, item: String, start: Vector3, landing: Vector3) -> void:
	_item = item
	collision_layer = 0
	collision_mask = 0
	parent.add_child(self)
	global_position = landing
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	shape.shape.radius = 0.24
	add_child(shape)
	var visual := MeshInstance3D.new()
	visual.mesh = FruitModels.model(item)
	visual.position = start - landing
	visual.visibility_range_end = 45.0
	add_child(visual)
	# Keep collision at rest until the visible fruit has landed.
	var fall := create_tween()
	var duration := sqrt(2.0 * maxf(start.y - landing.y, 0.01) / 9.8)
	fall.tween_property(visual, "position:y", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(visual, "position:x", 0.0, duration)
	fall.parallel().tween_property(visual, "position:z", 0.0, duration)
	fall.parallel().tween_property(visual, "rotation", Vector3(1.4, 3.0, 0.0), duration)
	fall.tween_property(visual, "position:y", 0.10, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fall.tween_property(visual, "position:y", 0.0, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_callback(_land)
	fall.tween_callback(queue_free).set_delay(300.0)


func _land() -> void:
	collision_layer = 2
	add_to_group("interactable")
	add_to_group("fallen_fruit")


func get_interaction_prompt() -> String:
	return "[E] Recolher " + Catalog.ITEMS[_item].name.to_lower()


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and is_in_group("fallen_fruit"):
		player.receive_resources({_item: 1}, "+1 " + Catalog.ITEMS[_item].name.to_lower())
		queue_free()
