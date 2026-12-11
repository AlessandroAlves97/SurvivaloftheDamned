extends StaticBody3D

const Meshes := preload("res://scripts/items/survival_meshes.gd")


func _ready() -> void:
	collision_layer = 3
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.91, 0.38, 1.86), 0.19)
	for x: float in [-0.42, 0.42]:
		Meshes.box(self, Vector3(0.075, 0.12, 1.86), Meshes.wood, Vector3(x, 0.19, 0))
		for z: float in [-0.84, 0.84]:
			Meshes.shaft(self, Vector3(x, 0, z), Vector3(x, 0.30, z), 0.06, Meshes.wood)
	var straw := Meshes.material(Color("948554"))
	var weave := Meshes.material(Color("b1a177"))
	Meshes.box(self, Vector3(0.80, 0.12, 1.68), straw, Vector3(0, 0.285, 0))
	for i in range(31):
		Meshes.box(self, Vector3(0.80, 0.018, 0.018), weave, Vector3(0, 0.350, (i - 15) * 0.054))
	Meshes.box(self, Vector3(0.66, 0.072, 0.34), Meshes.material(Color("b6ad91")), Vector3(0, 0.382, -0.62))


func get_interaction_prompt() -> String:
	return "[E] Dormir até o amanhecer"


func interact(player: Node) -> void:
	player.rest_in_bed(self)
