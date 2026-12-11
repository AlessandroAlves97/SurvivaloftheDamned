extends Node3D

const SURFACE_SHADER := preload("res://shaders/stone_pickaxe.gdshader")
const SHAFT: Array[Vector4] = [
	Vector4(-0.22, -0.022, 0.017, 0.027), Vector4(-0.12, -0.011, 0.009, 0.029),
	Vector4(0.036, 0.0, 0.0, 0.023), Vector4(0.17, 0.019, -0.008, 0.023),
	Vector4(0.27, 0.023, -0.012, 0.028), Vector4(0.352, 0.020, -0.015, 0.020),
]
# Each station describes x, center height, half-height and half-thickness.
const HEAD: Array[Vector4] = [
	Vector4(-0.225, 0.246, 0.077, 0.009), Vector4(-0.182, 0.267, 0.080, 0.030),
	Vector4(-0.077, 0.306, 0.060, 0.037), Vector4(0.025, 0.311, 0.058, 0.043),
	Vector4(0.116, 0.295, 0.041, 0.031), Vector4(0.186, 0.260, 0.026, 0.019),
	Vector4(0.239, 0.215, 0.011, 0.012), Vector4(0.262, 0.182, 0.002, 0.003),
]


func _ready() -> void:
	var wood := _material(0, Color("583620"), Color("ad7d49"))
	var stone := _material(1, Color("30383a"), Color("788886"))
	var cord := _material(2, Color("786343"), Color("ddc18a"))
	_build_handle(wood)
	_build_head(stone)
	var strand := TorusMesh.new()
	strand.inner_radius = 0.0395
	strand.outer_radius = 0.0525
	strand.rings = 20
	strand.ring_segments = 8
	strand.material = cord
	for i in range(3):
		var wrap: MeshInstance3D = _add_part("FiberWrap%d" % (i + 1), strand)
		wrap.position = Vector3(0.016, 0.288 + i * 0.022, -0.003)
		wrap.rotation = Vector3(0.12, 0.08 * i, -0.52 if i == 1 else 0.47)
		wrap.scale = Vector3(1.12, 0.84, 1.16)


func _build_handle(material: Material) -> void:
	var rings: Array[PackedVector3Array] = []
	var centers := PackedVector3Array()
	for station: Vector4 in SHAFT:
		var center := Vector3(station.y, station.x, station.z)
		centers.append(center)
		var ring := PackedVector3Array()
		for i in range(8):
			var angle: float = TAU * i / 8.0
			var radius: float = station.w * (1.0 + 0.10 * sin(i * 2.4 + station.x * 18.0))
			ring.append(center + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius * 0.91))
		rings.append(ring)
	_add_part("CarvedWoodHandle", _loft(rings, centers, material, true))


func _build_head(material: Material) -> void:
	var rings: Array[PackedVector3Array] = []
	var centers := PackedVector3Array()
	var bevel := PackedVector2Array([Vector2(0.70, -1.0), Vector2(1.0, -0.50), Vector2(0.89, 0.64),
		Vector2(0.56, 1.0), Vector2(-0.64, 1.0), Vector2(-1.0, 0.55), Vector2(-0.90, -0.64), Vector2(-0.58, -1.0)])
	for station: Vector4 in HEAD:
		var center := Vector3(station.x, station.y, 0.0)
		centers.append(center)
		var ring := PackedVector3Array()
		for corner: Vector2 in bevel:
			ring.append(center + Vector3(0.0, corner.x * station.z, corner.y * station.w))
		rings.append(ring)
	_add_part("KnappedStoneHead", _loft(rings, centers, material, false))


func _loft(rings: Array[PackedVector3Array], centers: PackedVector3Array, material: Material, smooth: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0 if smooth else -1)
	var sides: int = rings[0].size()
	var last: int = rings.size() - 1
	for row in range(last):
		var v0: float = float(row) / last
		var v1: float = float(row + 1) / last
		var center: Vector3 = (centers[row] + centers[row + 1]) * 0.5
		for side in range(sides):
			var next: int = (side + 1) % sides
			var u0: float = float(side) / sides
			var u1: float = float(side + 1) / sides
			var a: Vector3 = rings[row][side]
			var b: Vector3 = rings[row + 1][side]
			var c: Vector3 = rings[row][next]
			var d: Vector3 = rings[row + 1][next]
			var outward: Vector3 = (a + b + c + d) * 0.25 - center
			_triangle(surface, [a, b, c], [Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v0)], outward)
			_triangle(surface, [c, b, d], [Vector2(u1, v0), Vector2(u0, v1), Vector2(u1, v1)], outward)
	surface.set_smooth_group(-1)
	for end: int in [0, last]:
		var normal: Vector3 = centers[end] - centers[1 if end == 0 else last - 1]
		for side in range(sides):
			_triangle(surface, [centers[end], rings[end][side], rings[end][(side + 1) % sides]],
				[Vector2(0.5, 0.5), Vector2.ZERO, Vector2.ONE], normal)
	surface.generate_normals()
	surface.set_material(material)
	return surface.commit()


func _triangle(surface: SurfaceTool, positions: Array, uvs: Array, outward: Vector3) -> void:
	var normal: Vector3 = (positions[2] - positions[0]).cross(positions[1] - positions[0])
	var order: Array = [0, 1, 2] if normal.dot(outward) >= 0.0 else [0, 2, 1]
	for i: int in order:
		surface.set_uv(uvs[i])
		surface.add_vertex(positions[i])


func _add_part(part_name: String, mesh: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _material(kind: int, dark: Color, light: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE_SHADER
	material.set_shader_parameter("surface_kind", kind)
	material.set_shader_parameter("dark_color", dark)
	material.set_shader_parameter("light_color", light)
	return material
