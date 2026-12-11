extends RefCounted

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
	var spear: bool = kind == "spear"
	var handle_tip: float = -0.67 if spear else -0.074
	shaft(model, Vector3(0, 0, 1.12 if spear else 0.14), Vector3(0, 0, handle_tip), 0.022 if spear else 0.028, wood)
	var head := SurfaceTool.new()
	head.begin(Mesh.PRIMITIVE_TRIANGLES)
	head.set_smooth_group(-1)
	var width: float = 0.064 if spear else 0.049
	var point := Vector3(-width * 0.18, 0, -0.95 if spear else -0.32)
	var edges := PackedVector3Array([
		Vector3(-width * 0.40, 0, handle_tip + 0.03), Vector3(width * 0.46, 0, handle_tip + 0.026),
		Vector3(width, 0, handle_tip - 0.05), Vector3(width * 0.44, 0, point.z + 0.055), point,
		Vector3(-width * 0.64, 0, point.z + 0.080), Vector3(-width, 0, handle_tip - 0.071),
	])
	var ridge := Vector3(0, 0.016, lerpf(handle_tip, point.z, 0.33))
	for i in range(edges.size()):
		var next: int = (i + 1) % edges.size()
		for vertex: Vector3 in [ridge, edges[next], edges[i], ridge * Vector3(1, -1, 1), edges[i], edges[next]]:
			head.add_vertex(vertex)
	head.generate_normals()
	var flint := material(Color("66747a"))
	flint.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(model, head.commit(), flint, Vector3.ZERO)
	for i in range(5):
		var z: float = handle_tip + (i - 1) * 0.015
		shaft(model, Vector3(-0.005, 0, z - 0.007), Vector3(0.003, 0, z + 0.008), 0.028 if spear else 0.032, fiber)
	return model


static func collision_box(parent: StaticBody3D, dimensions: Vector3, height: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height
	parent.add_child(collider)
