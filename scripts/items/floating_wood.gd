extends StaticBody3D

const OceanSurface := preload("res://scripts/world/ocean_surface.gd")

@export var wood_amount: int = 1
@export var drift_velocity: Vector3 = Vector3(0.35, 0.0, 0.2)

@onready var _ocean := get_tree().get_first_node_in_group("ocean_surface") as OceanSurface
@onready var _seafloor: Node = get_tree().get_first_node_in_group("seafloor")


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("floating_wood")


func _process(delta: float) -> void:
	if not _ocean:
		return
	var next_position := _ocean.outside_hull(global_position + drift_velocity * delta,.9)
	if not is_instance_valid(_seafloor) or float(_seafloor.call("get_seafloor_height", next_position.x, next_position.z)) < _ocean.global_position.y - 0.15:
		global_position.x = next_position.x
		global_position.z = next_position.z

	# Sample both ends so the plank pitches in the same direction as the wave.
	var offset := global_basis.z.slide(Vector3.UP).normalized() * 0.81
	var front := _ocean.height_at(global_position - offset)
	var back := _ocean.height_at(global_position + offset)
	global_position.y = (front + back) * 0.5 + 0.025
	rotation.x = atan2(front - back, 1.62)


func get_interaction_prompt() -> String:
	return "[E] Coletar Madeira (+%d)" % wood_amount


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and player.has_method("add_wood"):
		player.add_wood(wood_amount)
		queue_free()
