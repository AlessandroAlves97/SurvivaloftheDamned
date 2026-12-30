extends StaticBody3D

## One starting cache. The barrel bobs in place, outside the plank respawn pool.
const OceanSurface := preload("res://scripts/world/ocean_surface.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
@onready var _ocean := get_tree().get_first_node_in_group("ocean_surface") as OceanSurface


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("loot_container")
	add_to_group("hard_wood")
	Meshes.collision_box(self, Vector3(0.8, 0.8, 1.0), 0.0)
	Art.attach(self, &"Barrel")


func _process(_delta: float) -> void:
	if _ocean:
		global_position = _ocean.outside_hull(global_position,.7)
		var bow := _ocean.height_at(global_position - Vector3.BACK * 0.46)
		var stern := _ocean.height_at(global_position + Vector3.BACK * 0.46)
		global_position.y = (bow + stern) * 0.5
		rotation.x = atan2(bow - stern, 0.92) - 0.12


func get_interaction_prompt() -> String:
	return "[E] Recuperar madeira e fibra"


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and player.can_access_container(self):
		player.receive_resources({"wood": 1, "fiber": 1}, "Barril recuperado  ·  +1 madeira   +1 fibra")
		queue_free()
