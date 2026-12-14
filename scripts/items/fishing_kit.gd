extends RefCounted

const Meshes := preload("res://scripts/items/survival_meshes.gd")
const TIP := Vector3(0, 1.44, 0)


static func make_rod(hand: Node3D) -> Node3D:
	var rod := _grip(hand, "FishingRod")
	var cane := Meshes.material(Color("ae713f"))
	var leather := Meshes.material(Color("503428"))
	var spool := Meshes.material(Color("345059"))
	var brass := Meshes.material(Color("c59654"))
	Meshes.shaft(rod, Vector3.DOWN * 0.18, Vector3.UP * 0.16, 0.025, leather)
	for i in range(4):
		var start := Vector3.UP * (0.15 + i * 0.32)
		var radius := 0.017 - 0.003 * i
		Meshes.shaft(rod, start, start + Vector3.UP * 0.33, radius, cane)
		Meshes.shaft(rod, start, start + Vector3.UP * 0.026, radius + 0.003, spool)
		Meshes.shaft(rod, start + Vector3.UP * 0.026, start + Vector3.UP * 0.035, radius + 0.002, brass)
	for y: float in [-0.156, -0.125, 0.082, 0.106, 0.13, 1.41]:
		var base := Vector3.UP * y
		Meshes.shaft(rod, base, base + Vector3.UP * 0.024, 0.011 if y > 1.0 else 0.027, Meshes.fiber)
	# Hand reel, raised flanges and crank facing the free hand.
	var center := Vector3(-0.042, 0.16, 0.034)
	Meshes.shaft(rod, center - Vector3.RIGHT * 0.024, center + Vector3.RIGHT * 0.036, 0.039, Meshes.fiber)
	for x: float in [-0.032, 0.024]:
		var start := center + Vector3.RIGHT * x
		Meshes.shaft(rod, start, start + Vector3.RIGHT * 0.012, 0.054, spool)
	Meshes.shaft(rod, center + Vector3.LEFT * 0.031, center + Vector3.LEFT * 0.046, 0.024, brass)
	var knob := center + Vector3(-0.046, 0.034, 0.04)
	Meshes.shaft(rod, center + Vector3.LEFT * 0.046, knob, 0.008, brass)
	Meshes.shaft(rod, knob, knob + Vector3.LEFT * 0.029, 0.012, leather)
	return rod


static func make_bottle(hand: Node3D) -> Node3D:
	var bottle := _grip(hand, "WaterBottle")
	var glaze := Meshes.material(Color("4099a5"))
	glaze.roughness = 0.24
	var dark := Meshes.material(Color("245566"))
	var cork := Meshes.material(Color("b6804b"))
	# Profile of the base, body, shoulder, lip and stopper.
	var levels := PackedFloat32Array([-0.117, -0.103, 0.055, 0.087, 0.111, 0.123, 0.147])
	var radii := PackedFloat32Array([0.043, 0.056, 0.056, 0.026, 0.026, 0.031, 0.022])
	var mats: Array[Material] = [dark, glaze, glaze, dark, glaze, cork]
	for i in range(mats.size()):
		var piece := CylinderMesh.new()
		piece.radial_segments = 12
		piece.rings = 0
		piece.bottom_radius = radii[i]
		piece.top_radius = radii[i + 1]
		piece.height = levels[i + 1] - levels[i]
		Meshes.part(bottle, piece, mats[i], Vector3.UP * (levels[i] + piece.height * 0.5))
	for y: float in [-0.065, -0.048, -0.031, -0.014, 0.003, 0.02, 0.096]:
		var start := Vector3.UP * y
		var band := CylinderMesh.new()
		band.radial_segments = 12
		band.rings = 0
		band.height = 0.015
		band.bottom_radius = 0.031 if y > 0.09 else 0.059
		band.top_radius = band.bottom_radius
		Meshes.part(bottle, band, Meshes.fiber, start + Vector3.UP * 0.008)
	return bottle


static func _grip(hand: Node3D, id: String) -> Node3D:
	var item := Node3D.new()
	item.name = id
	item.position = Vector3(0.0, -0.012, -0.071)
	item.hide()
	hand.add_child(item)
	return item
