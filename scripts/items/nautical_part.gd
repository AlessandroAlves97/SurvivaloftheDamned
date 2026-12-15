extends MeshInstance3D

const Art := preload("res://scripts/items/nautical_art.gd")
@export var model: StringName


func _ready() -> void:
	mesh = Art.mesh(model)
