extends RefCounted

const CORAL_SHADER := preload("res://shaders/coral.gdshader")
const REEF_COLORS: Array[Color] = [Color(1.0, 0.39, 0.30), Color(1.0, 0.69, 0.28), Color(0.78, 0.31, 0.66), Color(0.22, 0.82, 0.69)]
const SHELF_COLORS: Array[Color] = [Color(0.49, 0.74, 0.79), Color(0.66, 0.53, 0.88), Color(0.86, 0.51, 0.39)]
const DEEP_COLORS: Array[Color] = [Color(0.34, 0.57, 0.74), Color(0.48, 0.48, 0.79)]

var _meshes: Array[ArrayMesh] = []


func _init() -> void:
	var branch := _cone(0.04, 0.11)
	var fan := _cone(0.018, 0.046)
	var bulb := SphereMesh.new()
	bulb.radial_segments = 7
	bulb.rings = 4
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_stem(surface, branch, Vector3.ZERO, Vector3(0, 0.92, 0), 1.25)
	for i in range(6):
		var angle: float = i * 2.4
		var end := Vector3(cos(angle) * 0.46, 0.72 + sin(i) * 0.20, sin(angle) * 0.46)
		_add_stem(surface, branch, Vector3(0, 0.19 + i * 0.08, 0), end)
		_add_stem(surface, branch, end * 0.78 + Vector3.UP * 0.12, end * 1.13 + Vector3.UP * 0.29, 0.70)
	_meshes.append(_finish(surface, 0.18))

	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_stem(surface, fan, Vector3.ZERO, Vector3(0.02, 0.74, 0), 1.46)
	for i in range(-4, 5):
		var spread: float = float(i) / 4.0
		var bend := Vector3(spread * 0.29, 0.57, spread * 0.08)
		var tip := Vector3(spread * 0.61, 1.12 - absf(spread) * 0.19, spread * 0.12)
		_add_stem(surface, fan, Vector3(0.0, 0.16, 0.0), bend)
		_add_stem(surface, fan, bend, tip)
		_add_stem(surface, fan, bend, tip + Vector3(-spread * 0.22, 0.12, 0.02), 0.66)
	_meshes.append(_finish(surface, 0.17))

	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var angle: float = i * 2.4
		var endpoint := Vector3(cos(angle) * 0.27, 0.46 + i * 0.10, sin(angle) * 0.25)
		_add_stem(surface, fan, endpoint * 0.18 - Vector3.UP * 0.15, endpoint)
		var globule := Basis.from_scale(Vector3(0.17, 0.105, 0.17))
		surface.append_from(bulb, 0, Transform3D(globule, endpoint))
	_meshes.append(_finish(surface, 0.54))


func populate(chunk: Node3D, chunk_key: Vector2i, extent: float, height_at: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(chunk_key) ^ 601847
	var positions: Array[Array] = [[], [], []]
	var origin := Vector2(chunk.position.x, chunk.position.z)
	for patch in range(9):
		var center := Vector2(rng.randf_range(5.0, extent - 5.0), rng.randf_range(5.0, extent - 5.0))
		var base_point: Vector2 = origin + center
		var depth: float = -height_at.call(base_point.x, base_point.y)
		if depth < 2.4 or (depth > 70.0 and rng.randf() > 0.45):
			continue
		var count: int = rng.randi_range(4, 8) if depth < 31.0 else rng.randi_range(2, 5)
		for i in range(count):
			var point: Vector2 = center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.25, 4.6)
			var world: Vector2 = origin + point
			var floor_y: float = height_at.call(world.x, world.y)
			var tilt: float = absf(floor_y - float(height_at.call(world.x + 0.75, world.y - 0.75)))
			if floor_y > -2.25 or tilt > 1.55:
				continue
			var form: int = 0 if floor_y > -28.0 else (1 if floor_y > -64.0 else 2)
			var size: float = rng.randf_range(0.65, 1.95) * (1.25 if form == 2 else 1.0)
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			positions[form].append(Transform3D(basis, Vector3(point.x, floor_y - 0.08, point.y)))

	for form in range(_meshes.size()):
		if positions[form].is_empty():
			continue
		var palette: Array[Color] = [REEF_COLORS, SHELF_COLORS, DEEP_COLORS][form]
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.use_colors = true
		instances.mesh = _meshes[form]
		instances.instance_count = positions[form].size()
		for index in range(instances.instance_count):
			instances.set_instance_transform(index, positions[form][index])
			instances.set_instance_color(index, palette[rng.randi_range(0, palette.size() - 1)])
		var reef := MultiMeshInstance3D.new()
		reef.name = "Coral%d" % form
		reef.multimesh = instances
		reef.visibility_range_end = 98.0
		reef.visibility_range_end_margin = 8.0
		reef.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(reef)


func _cone(tip_radius: float, root_radius: float) -> CylinderMesh:
	var cone := CylinderMesh.new()
	cone.top_radius = tip_radius
	cone.bottom_radius = root_radius
	cone.height = 1.0
	cone.radial_segments = 6
	cone.rings = 0
	cone.cap_bottom = false
	return cone


func _add_stem(surface: SurfaceTool, mesh: CylinderMesh, start: Vector3, end: Vector3, width: float = 1.0) -> void:
	var direction: Vector3 = end - start
	var orientation := Basis(Quaternion(Vector3.UP, direction.normalized()))
	orientation = orientation * Basis.from_scale(Vector3(width, direction.length(), width))
	surface.append_from(mesh, 0, Transform3D(orientation, (start + end) * 0.5))


func _finish(surface: SurfaceTool, glow: float) -> ArrayMesh:
	var material := ShaderMaterial.new()
	material.shader = CORAL_SHADER
	material.set_shader_parameter("glow_strength", glow)
	surface.set_material(material)
	return surface.commit()
