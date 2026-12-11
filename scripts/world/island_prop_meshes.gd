extends RefCounted

const GRASS_SHADER := preload("res://shaders/island_grass.gdshader")

var palm: ArrayMesh
var coastal_tree: ArrayMesh
var stump: ArrayMesh
var boulder: ArrayMesh
var mineable_boulder: ArrayMesh
var fiber: ArrayMesh
var loose_stones: ArrayMesh
var grass: ArrayMesh


func _init() -> void:
	var bark := _material(Color("70563a"))
	var warm_bark := _material(Color("86613d"))
	var foliage := _material(Color.WHITE)
	foliage.vertex_color_use_as_albedo = true
	foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	var stem := CylinderMesh.new()
	stem.top_radius = 0.78
	stem.bottom_radius = 1.0
	stem.height = 1.0
	stem.radial_segments = 7
	stem.rings = 0
	var crown_piece := SphereMesh.new()
	crown_piece.radial_segments = 8
	crown_piece.rings = 3

	palm = _make_palm(stem, bark, foliage)
	coastal_tree = _make_coastal_tree(stem, crown_piece, warm_bark)
	stump = _make_stump(stem, bark)
	boulder = _make_rock()
	mineable_boulder = _make_rock(true)

	var surface := _triangles()
	for i in range(11):
		var angle: float = i * 2.39996
		_append_leaf(surface, Vector3.ZERO, angle, 0.26 + (i % 4) * 0.075, 0.54 + (i % 3) * 0.09,
			0.12, Color("8fa646").lerp(Color("c3b957"), (i % 5) * 0.19), false)
	surface.generate_normals()
	surface.set_material(foliage)
	fiber = surface.commit()

	surface = _triangles()
	for i in range(3):
		var scale: float = 0.40 - i * 0.085
		var basis := Basis(Vector3.UP, i * 1.5).scaled(Vector3.ONE * scale)
		surface.append_from(boulder, 0, Transform3D(basis, Vector3((i - 1) * 0.22, 0.015, (i % 2) * 0.14)))
	surface.set_material(_material(Color("758289")))
	loose_stones = surface.commit()

	surface = _triangles()
	for i in range(10):
		var angle: float = i * 2.39996
		var offset := Vector3(cos(angle), 0.0, sin(angle)) * (i % 4) * 0.094
		_append_leaf(surface, offset, angle, 0.11 + (i % 4) * 0.029, 0.18 + (i % 5) * 0.048,
			0.038, Color("638249").lerp(Color("a0aa62"), (i % 5) * 0.17), false)
	surface.generate_normals()
	var wind := ShaderMaterial.new()
	wind.shader = GRASS_SHADER
	surface.set_material(wind)
	grass = surface.commit()


func _make_palm(stem: CylinderMesh, bark: Material, foliage: Material) -> ArrayMesh:
	var surface := _triangles()
	var base := Vector3(0.0, -0.11, 0.0)
	for i in range(6):
		var level: float = float(i + 1) / 6.0
		var top := Vector3(level * level * 0.55, 4.25 * level, 0.18 * level)
		_append_branch(surface, stem, base, top, lerpf(0.18, 0.105, level))
		base = top
	surface.set_material(bark)
	var mesh := surface.commit()
	surface = _triangles()
	for i in range(11):
		var tint: Color = Color("3a683d").lerp(Color("819a4d"), (i % 6) / 5.0)
		_append_leaf(surface, base + Vector3.UP * (i % 3) * 0.08, i * 2.39996, 1.30 + (i % 4) * 0.30,
			0.25 + (i % 4) * 0.13, 0.44 + (i % 3) * 0.08, tint, true)
	surface.generate_normals()
	surface.set_material(foliage)
	return surface.commit(mesh)


func _make_coastal_tree(stem: CylinderMesh, crown_piece: SphereMesh, bark: Material) -> ArrayMesh:
	var surface := _triangles()
	var fork := Vector3(0.10, 2.04, 0.0)
	_append_branch(surface, stem, Vector3(0.0, -0.12, 0.0), Vector3(-0.07, 1.07, 0.0), 0.26)
	_append_branch(surface, stem, Vector3(-0.07, 1.04, 0.0), fork, 0.21)
	var ends: Array[Vector3] = [Vector3(-0.80, 2.83, 0.23), Vector3(0.92, 2.65, 0.56),
		Vector3(0.08, 3.41, -0.54), Vector3(-0.34, 2.62, -0.94)]
	for end: Vector3 in ends:
		_append_branch(surface, stem, fork, end, 0.135)
	surface.set_material(bark)
	var mesh := surface.commit()
	for i in range(ends.size()):
		surface = _triangles()
		var basis := Basis(Vector3.UP, i * 1.6).scaled(Vector3(2.45 - i % 2 * 0.26, 1.73 + i % 3 * 0.14, 2.05))
		surface.append_from(crown_piece, 0, Transform3D(basis, ends[i] + Vector3.UP * 0.23))
		surface.set_material(_material(Color("395b3c").lerp(Color("65814e"), i * 0.26)))
		mesh = surface.commit(mesh)
	return mesh


func _make_stump(stem: CylinderMesh, bark: Material) -> ArrayMesh:
	var surface := _triangles()
	_append_branch(surface, stem, Vector3(0, -0.085, 0), Vector3(0, 0.30, 0), 0.24)
	surface.set_material(bark)
	var mesh := surface.commit()
	surface = _triangles()
	_append_branch(surface, stem, Vector3(0, 0.287, 0), Vector3(0, 0.315, 0), 0.179)
	surface.set_material(_material(Color("c39c64")))
	return surface.commit(mesh)


func _make_rock(mineable: bool = false) -> ArrayMesh:
	var surface := _triangles()
	var bottom := PackedVector3Array()
	var waist := PackedVector3Array()
	var top := PackedVector3Array()
	const SIDES := 7
	for i in range(SIDES):
		var angle: float = TAU * i / SIDES
		var radial := Vector3(cos(angle), 0.0, sin(angle) * 0.77)
		bottom.append(radial * (0.43 + i % 2 * 0.09) - Vector3.UP * 0.07)
		waist.append(radial * (0.56 + i % 3 * 0.06) + Vector3.UP * (0.24 + i % 2 * 0.06))
		top.append(radial * (0.22 + i % 3 * 0.035) + Vector3(-0.06, 0.54 + i % 3 * 0.08, 0.08))
	surface.set_smooth_group(-1)
	for i in range(SIDES):
		var next: int = (i + 1) % SIDES
		if mineable:
			surface.set_color(Color("434e55").lerp(Color("6f7b80"), (i % 4) / 3.0))
		_add_triangle(surface, bottom[i], bottom[next], waist[i])
		_add_triangle(surface, bottom[next], waist[next], waist[i])
		if mineable:
			surface.set_color(Color("63757c").lerp(Color("889790"), (i % 3) / 2.0))
		_add_triangle(surface, waist[i], waist[next], top[i])
		_add_triangle(surface, waist[next], top[next], top[i])
		_add_triangle(surface, top[i], top[next], Vector3(-0.06, 0.68, 0.08))
	surface.generate_normals()
	var material := _material(Color.WHITE if mineable else Color("77766b"))
	material.vertex_color_use_as_albedo = mineable
	surface.set_material(material)
	return surface.commit()


func _append_branch(surface: SurfaceTool, segment: CylinderMesh, start: Vector3, end: Vector3, radius: float) -> void:
	var axis: Vector3 = end - start
	var basis := Basis(Quaternion(Vector3.UP, axis.normalized()))
	basis *= Basis.from_scale(Vector3(radius, axis.length() + 0.025, radius))
	surface.append_from(segment, 0, Transform3D(basis, (start + end) * 0.5))


func _append_leaf(surface: SurfaceTool, base: Vector3, angle: float, length: float, rise: float,
	width: float, tint: Color, drooping: bool) -> void:
	var along := Vector3(cos(angle), 0.0, sin(angle))
	var across := Vector3(-along.z, 0.0, along.x)
	var left: Vector3 = base - across * width * 0.045
	var right: Vector3 = base + across * width * 0.045
	for i in range(1, 6):
		var t: float = i / 5.0
		var lift: float = rise * t
		if drooping:
			lift = rise * sin(t * PI * 0.89) - t * t * 0.76
		var spine: Vector3 = base + along * (length * t) + Vector3.UP * lift
		var half_width: float = width * (0.02 + 0.52 * sin(t * PI))
		var next_left: Vector3 = spine - across * half_width
		var next_right: Vector3 = spine + across * half_width - Vector3.UP * half_width * 0.40
		surface.set_color(tint.lerp(tint.lightened(0.32), t * 0.60))
		_add_triangle(surface, left, next_left, right)
		_add_triangle(surface, right, next_left, next_right)
		left = next_left
		right = next_right


func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)


func _triangles() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return surface


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.93
	return material
