extends RefCounted

const Art := preload("res://scripts/items/nautical_art.gd")
const TIP := Vector3(0, 1.44, 0)


static func make_rod(hand: Node3D) -> Node3D:
	return _grip(hand, "FishingRod", &"Rod")


static func make_canteen(hand: Node3D) -> Node3D:
	var flask := Node3D.new()
	flask.name = "Cantil"
	# The long axis crosses the knuckles. The thumb rests on the near face.
	flask.position = Vector3(-0.013, -0.046, -0.072)
	flask.rotation_degrees = Vector3(13, 0, 90)
	flask.scale = Vector3.ONE * 0.77
	hand.add_child(flask)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("bac1bb")
	metal.metallic = 0.68
	metal.roughness = 0.37
	var leather := StandardMaterial3D.new()
	leather.albedo_color = Color("7e4829")
	leather.roughness = 0.91
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("b28b50")
	brass.metallic = 0.58
	# Flatten the body to fit the palm and leave the neck above the thumb.
	_shell(flask, metal, -0.088, -0.074, 0.058, 0.073)
	_shell(flask, metal, -0.074, 0.046, 0.073, 0.073)
	_shell(flask, metal, 0.046, 0.078, 0.073, 0.026)
	_shell(flask, metal, 0.078, 0.099, 0.026, 0.026, 0.89)
	_shell(flask, leather, 0.096, 0.118, 0.029, 0.029, 0.90)
	_shell(flask, brass, 0.094, 0.099, 0.030, 0.030, 0.90)
	_shell(flask, leather, -0.031, 0.004, 0.075, 0.075)
	_shell(flask, brass, -0.087, -0.081, 0.061, 0.068)
	flask.hide()
	return flask


static func _shell(parent: Node3D, mat: Material, low: float, high: float, bottom: float, top: float, flat := 0.56) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 0
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = high - low
	mesh.material = mat
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position.y = (low + high) * 0.5
	piece.scale.z = flat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)


static func _grip(hand: Node3D, id: String, model: StringName) -> Node3D:
	var item := Art.attach(hand, model)
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.name = id
	item.position = Vector3(0.0, -0.012, -0.071)
	item.hide()
	return item
