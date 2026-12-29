extends "res://scripts/experiments/sculta_studio.gd"

const AXE := preload("res://scenes/items/stone_axe_model.tscn")
const NAVIGATION := preload("res://scripts/items/navigation_instruments.gd")
const STARTER := preload("res://scenes/structures/starter_storage_chest.tscn")
const STUDIES := [
	preload("res://assets/models/sculta/axe.glb"),
	preload("res://assets/models/sculta/compass.glb"),
	preload("res://assets/models/sculta/chest.glb"),
]


func _init() -> void:
	_titles = ["Machado de pedra", "Bússola de bolso", "Baú de madeira naval"]
	_sources = ["Blender", "Godot", "Tripo"]
	_angles = [Vector3(0.11, -0.39, -0.45), Vector3(-0.24, -0.215, 0.0), Vector3(0.32, -0.50, 0.0)]
	_extents = [0.872, 0.455, 1.39]
	_offsets = [0.008, 0.047, 0.047]


func _original() -> Node3D:
	if _item == 0:
		return AXE.instantiate()
	var holder: Node3D
	var model: Node3D
	if _item == 1:
		holder = Node3D.new()
		var kit := NAVIGATION.new()
		kit.fit(holder, holder)
		model = kit.compass
		model.show()
	else:
		holder = STARTER.instantiate()
		model = holder.get_node("NavalChestModel")
	holder.remove_child(model)
	holder.free()
	model.position = Vector3.ZERO
	return model


func _populate(pivot: Node3D, side: int) -> void:
	var visual: Node3D = _original() if side == 0 else STUDIES[_item].instantiate()
	pivot.add_child(visual)
	if _item == 1 and side == 1:
		visual.rotation.x = PI / 2.0
	var bounds := AABB()
	for part: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
		var box := part.global_transform * part.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	visual.position -= bounds.get_center()
