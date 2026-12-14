extends RefCounted

const GRASS_SHADER := preload("res://shaders/island_grass.gdshader")

var palm: ArrayMesh
var banana: ArrayMesh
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
	var palm_foliage := ShaderMaterial.new()
	palm_foliage.shader = preload("res://shaders/island_grass.gdshader")
	palm_foliage.set_shader_parameter("palm", true)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.78
	stem.bottom_radius = 1.0
	stem.height = 1.0
	stem.radial_segments = 7
	stem.rings = 0
	var crown_piece := SphereMesh.new()
	crown_piece.radial_segments = 8
	crown_piece.rings = 3

	palm = _make_palm(stem, bark, palm_foliage)
	banana = _make_banana(stem, palm_foliage)
	coastal_tree = _make_coastal_tree(stem, crown_piece, warm_bark)
	stump = _make_stump(stem, bark)
	boulder = _make_rock()
	mineable_boulder = _make_rock(true)

	var surface := _triangles()
	for i in range(11):
		var angle: float = i * 2.39996
		_append_leaf(surface, Vector3.ZERO, angle, 0.26 + (i % 4) * 0.075, 0.54 + (i % 3) * 0.09,
			0.12, Color("8fa646").lerp(Color("c3b957"), (i % 5) * 0.19))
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
			0.038, Color("638249").lerp(Color("a0aa62"), (i % 5) * 0.17))
	surface.generate_normals()
	var wind := ShaderMaterial.new()
	wind.shader = GRASS_SHADER
	surface.set_material(wind)
	grass = surface.commit()


func _make_palm(stem: CylinderMesh, bark: Material, foliage: Material) -> ArrayMesh:
	var surface := _triangles()
	var base := Vector3(0.0, -0.11, 0.0)
	for i in range(12):
		var level: float = float(i + 1) / 12.0
		var top := Vector3(level * level * 0.55, 4.25 * level, 0.18 * level)
		_append_branch(surface, stem, base, top, lerpf(0.184, 0.112, level))
		base = top
	surface.set_material(bark)
	var mesh := surface.commit()
	surface = _triangles()
	for i in range(14):
		var tint := Color("206147").lerp(Color("82a541"), (i % 6) / 5.0)
		var crown := base + Vector3.UP * (i % 4) * 0.06
		_frond(surface, crown, i * 2.39996, 1.65 + (i % 4) * 0.25, (i % 5) * 0.17, tint)
	surface.generate_normals()
	surface.set_material(foliage)
	return surface.commit(mesh)


# A bent rachis with pairs of swept leaflets. All fronds share one surface.
func _frond(surface: SurfaceTool, base: Vector3, angle: float, length: float, lift: float, tint: Color) -> void:
	var direction := Vector3(cos(angle), 0, sin(angle))
	var across := Vector3(-direction.z, 0, direction.x)
	var previous := base
	for i in range(1, 10):
		var u := i / 9.0
		var height := sin(u * PI * 0.88) * (0.42 + lift) - u * u * (1.15 - lift)
		var mid := base + direction * length * u + Vector3.UP * height
		var width := 0.028 * (1.1 - u * 0.7)
		var spread := 0.08 + 0.32 * sin(u * PI)
		for side: float in [-1, 1]:
			var edge := across * side
			var start := previous + edge * width
			var end := mid + edge * width
			var tip := mid + edge * spread + direction * (0.25 + u * 0.16) - Vector3.UP * (0.19 + u * 0.18)
			surface.set_color(tint.lightened(0.07))
			_add_triangle(surface, previous, mid, end)
			_add_triangle(surface, previous, end, start)
			surface.set_color(tint.darkened(0.12 * (i % 2)))
			_add_triangle(surface, start, end, tip)
			surface.set_color(tint.lerp(Color("a8b952"), u * 0.33))
			_add_triangle(surface, start, tip, tip - direction * 0.16 + Vector3.UP * 0.075)
		previous = mid


func _make_banana(stem: CylinderMesh, foliage: Material) -> ArrayMesh:
	var surface := _triangles()
	var crown := Vector3(0.09, 2.64, 0.0)
	_append_branch(surface, stem, Vector3.DOWN * 0.1, crown, 0.22)
	_append_branch(surface, stem, crown, Vector3(0.42, 2.1, 0.06), 0.053)
	for fruit: Vector3 in preload("res://scripts/items/fruit_models.gd").CLUSTERS.banana:
		_append_branch(surface, stem, Vector3(0.30, 2.45, 0), fruit + Vector3.UP * 0.16, 0.025)
	for i in range(5):
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0)
		_append_branch(surface, stem, side * 0.16, crown + side * 0.07, 0.085)
	surface.set_material(_material(Color("859344")))
	var mesh := surface.commit()
	surface = _triangles()
	# Fold both sides down along the midrib of each broad leaf.
	for leaf in range(12):
		var dir := Vector3.RIGHT.rotated(Vector3.UP, leaf * 2.4)
		var tint := Color("247333").lerp(Color("9bc443"), leaf / 13.0)
		var reach := 1.85 - leaf * 0.103
		for side: float in [-1, 1]:
			var across := Vector3.UP.cross(dir) * side
			var last := crown
			var edge := crown + across * 0.014
			for i in range(1, 10):
				var t := i / 9.0
				var lift := t * (leaf * 0.215 - 0.71) + 0.83 * sin(PI * t)
				var mid := crown + dir * t * reach + Vector3.UP * lift
				var width := 0.365 * sin(PI * t) + 0.015
				var next := mid + (across + Vector3.DOWN * 0.41) * width
				if (i + leaf) % 5 == 0:
					next -= dir * 0.075
				surface.set_color(tint.darkened(0.034 * (i % 2) + 0.073 * (1 + side)))
				_add_triangle(surface, last, mid, next)
				_add_triangle(surface, last, next, edge)
				last = mid
				edge = next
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
	width: float, tint: Color) -> void:
	var along := Vector3(cos(angle), 0.0, sin(angle))
	var across := Vector3(-along.z, 0.0, along.x)
	var left: Vector3 = base - across * width * 0.045
	var right: Vector3 = base + across * width * 0.045
	for i in range(1, 6):
		var t: float = i / 5.0
		var lift: float = rise * t
		lift += sin(t * PI) * rise * 0.17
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
