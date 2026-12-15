extends StaticBody3D

const Art := preload("res://scripts/items/nautical_art.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")


func _ready() -> void:
	collision_layer = 3
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.94, 0.23, 1.86), 0.115)
	Art.attach(self, &"Berth")


func get_interaction_prompt() -> String:
	return "[E] Dormir até o amanhecer"


func interact(player: Node) -> void:
	player.rest_in_bed(self)
