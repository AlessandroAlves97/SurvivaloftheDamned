extends RefCounted

## Faceted limestone, with a broad base and irregular upper ledges.
static func limestone(size: Vector3, key: int, mat: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	surface.set_material(mat)
	var outline := PackedVector2Array([Vector2(1, -0.57), Vector2(1, 0.59), Vector2(0.56, 1),
		Vector2(-0.69, 1), Vector2(-1, 0.65), Vector2(-1, -0.6), Vector2(-0.64, -1), Vector2(0.64, -1)])
	var points := PackedVector3Array()
	for level in range(3):
		var radius: float = [0.94, 1.05, 0.77][level]
		var height: float = [-0.94, 0.14, 0.88][level]
		for corner in outline:
			var rim := corner * radius * rng.randf_range(0.91, 1.05)
			points.append(Vector3(rim.x, height + rng.randf_range(-0.14, 0.14), rim.y) * 0.5 * size)
	var n := outline.size()
	for i in range(n):
		var j := (i + 1) % n
		for row in [0, n]:
			_triangle(surface, points[row + i], points[row + j], points[row + n + i])
			_triangle(surface, points[row + n + i], points[row + j], points[row + n + j])
		_triangle(surface, points[j], points[i], Vector3.DOWN * size.y * 0.5)
		_triangle(surface, points[n * 2 + i], points[n * 2 + j], Vector3.UP * size.y * 0.55)
	surface.generate_normals()
	return surface.commit()


static func starfish() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var dir := Vector3.RIGHT.rotated(Vector3.UP, -i * TAU / 5.0)
		var side := Vector3.UP.cross(dir)
		var ridge := Vector3.UP * 0.067
		var left := dir * 0.056 - side * 0.0407
		var right := dir * 0.056 + side * 0.0407
		for j in range(1, 5):
			var t := j / 4.0
			var axis := dir * (0.057 + 0.161 * t) + side * t * t * 0.014
			var edge := side * (0.040 - 0.037 * t)
			var crest := axis + Vector3.UP * (0.058 - 0.054 * t)
			surface.set_color(Color.WHITE if j % 2 else Color(0.92, 0.82, 0.71))
			_triangle(surface, left, ridge, axis - edge)
			_triangle(surface, axis - edge, ridge, crest)
			_triangle(surface, ridge, right, crest)
			_triangle(surface, crest, right, axis + edge)
			surface.set_color(Color(0.88, 0.81, 0.72))
			_triangle(surface, left, axis - edge, right)
			_triangle(surface, right, axis - edge, axis + edge)
			left = axis - edge
			right = axis + edge
			ridge = crest
	surface.generate_normals()
	return surface.commit()


static func urchin() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := SphereMesh.new()
	body.radius = 0.71
	body.height = 1.13
	body.radial_segments = 9
	body.rings = 4
	surface.append_from(body, 0, Transform3D.IDENTITY)
	var spine := CylinderMesh.new()
	spine.radial_segments = 4
	spine.rings = 0
	spine.top_radius = 0.005
	spine.bottom_radius = 0.075
	spine.height = 0.68
	spine.cap_bottom = false
	for i in range(54):
		var y := lerpf(-0.32, 1.0, i / 54.0)
		var direction := Vector3(sqrt(1.0 - y * y), y, 0).rotated(Vector3.UP, i * 2.39996)
		var rotation := Basis(Quaternion(Vector3.UP, direction))
		var length := 0.43 + (i % 5) * 0.091
		rotation = rotation.scaled_local(Vector3(0.84, length / spine.height, 0.84))
		surface.append_from(spine, 0, Transform3D(rotation, direction * (0.52 + length * 0.5)))
	var mesh := surface.commit()
	var arrays := mesh.surface_get_arrays(0)
	var colors := PackedColorArray()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		colors.append(Color("55496d").lerp(Color("dbc8ff"), smoothstep(0.56, 1.32, vertex.length())))
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
