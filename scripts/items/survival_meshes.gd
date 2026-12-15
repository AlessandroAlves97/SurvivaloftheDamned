extends RefCounted

const Art := preload("res://scripts/items/nautical_art.gd")

static var wood: StandardMaterial3D = material(Color("745035"))
static var fiber: StandardMaterial3D = material(Color("b8a476"))
static var stone: StandardMaterial3D = material(Color("52616b"))


static func material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 0.92
	if glow > 0.0:
		result.emission_enabled = true
		result.emission = color
		result.emission_energy_multiplier = glow
	return result


static func part(parent: Node3D, mesh: Mesh, mat: Material, center: Vector3) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = mat
	visual.position = center
	parent.add_child(visual)
	return visual


static func box(parent: Node3D, dimensions: Vector3, mat: Material, center: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	return part(parent, mesh, mat, center)


static func shaft(parent: Node3D, start: Vector3, finish: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.bottom_radius = radius
	mesh.top_radius = radius * 0.85
	var axis: Vector3 = finish - start
	mesh.height = axis.length()
	var visual: MeshInstance3D = part(parent, mesh, mat, (start + finish) * 0.5)
	visual.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	return visual


static func rock(parent: Node3D, pos: Vector3, dimensions: Vector3, yaw: float) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 2
	var visual: MeshInstance3D = part(parent, mesh, stone, pos)
	visual.scale = dimensions
	visual.rotation = Vector3(0.29, yaw, 0.17)
	return visual


static func weapon(kind: String) -> Node3D:
	var model := Node3D.new()
	Art.attach(model, &"Spear" if kind == "spear" else &"Dagger")
	return model


static func collision_box(parent: StaticBody3D, dimensions: Vector3, height: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height
	parent.add_child(collider)
