extends RefCounted

# Build one vertex-painted mesh per animated segment. All species face -Z.
var offset := Vector3.ZERO
var _surface := SurfaceTool.new()


func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish(glow := 0.0) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.46
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = Color("41eddb")
		mat.emission_energy_multiplier = glow
	_surface.set_material(mat)
	_surface.generate_normals()
	_surface.index()
	return _surface.commit()


# A station gives longitudinal position, beam, upper and lower contours.
# Stripe colors belong to the space between stations, keeping crisp edges.
func body(stations: Array[Vector4], back: Color, flank: Color, belly: Color, bands := {}, silver := false) -> void:
	const SIDES := 16
	var prev := PackedVector3Array()
	for i in range(stations.size()):
		var station := stations[i]
		var points := PackedVector3Array()
		for j in range(SIDES):
			var a := j * TAU / SIDES
			points.append(Vector3(station.y * cos(a), lerpf(station.w, station.z, 0.5 + 0.5 * sin(a)), station.x))
		if i > 0:
			for j in range(SIDES):
				var k := (j + 1) % SIDES
				var h := sin((j + 0.5) * TAU / SIDES)
				var shade := flank.lerp(back, smoothstep(0.05, 0.92, h))
				shade = shade.lerp(belly, smoothstep(0.26, 0.53, -h))
				if bands.has(i):
					shade = bands[i].lerp(shade, absf(h) * 0.29)
				if silver and h > 0 and h < 0.25:
					shade = Color("e5faff")
				triangle(prev[j], points[j], points[k], shade)
				triangle(prev[j], points[k], prev[k], shade)
		if i == 0 or i == stations.size() - 1:
			for j in range(1, SIDES - 1):
				triangle(points[0], points[j if i == 0 else j+1], points[j+1 if i == 0 else j], flank)
		prev = points


func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_surface.set_color(tint)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)


func fin(root: Vector3, edge: Array[Vector3], base: Color, tip: Color) -> void:
	for i in range(1, edge.size()):
		_surface.set_color(base)
		_surface.add_vertex(root + offset)
		_surface.set_color(tip.darkened(0.09 * (i % 2)))
		_surface.add_vertex(edge[i-1] + offset)
		_surface.add_vertex(edge[i] + offset)


func spot(center: Vector3, radii: Vector3, tint: Color) -> void:
	var previous := PackedVector3Array()
	for j in range(5):
		var elevation := -PI / 2.0 + PI * j / 4.0
		var ring := PackedVector3Array()
		for i in range(10):
			var a := TAU * i / 10.0
			ring.append(center + radii * Vector3(sin(elevation), cos(elevation) * cos(a), cos(elevation) * sin(a)))
		if j > 0:
			for i in range(10):
				var k := (i + 1) % 10
				if j > 1:
					triangle(previous[i], ring[i], previous[k], tint)
				if j < 4:
					triangle(previous[k], ring[i], ring[k], tint)
		previous = ring


func eyes(location: Vector3, radius: float, iris: Color) -> void:
	for side: float in [-1, 1]:
		var eye := Vector3(location.x * side, location.y, location.z)
		spot(eye, Vector3(0.62, 1, 1) * radius, iris)
		spot(eye + Vector3(0.39 * side, 0, -0.09) * radius, Vector3(0.48, 0.76, 0.77) * radius, Color("070f19"))
		spot(eye + Vector3(0.80 * side, 0.26, -0.31) * radius, Vector3.ONE * 0.15 * radius, Color("edffff"))
