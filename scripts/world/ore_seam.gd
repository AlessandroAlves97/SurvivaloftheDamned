extends RefCounted

## Unroll the cave's perimeter into (distance along wall, depth below
## vault). Keep the wall's folds and triangle diagonals under each outcrop.
const Cut := preload("res://scripts/world/cavern_cut.gd")
const Ore := preload("res://scripts/world/ore_mesh.gd")
const MID := 2
var anchor: Vector3
var _columns: Array[PackedVector3Array]
var _distance := PackedFloat32Array([0.0])
var _at := 0.0
var _depth: float
var _slope: float
var _span: float
var _seed: int
var _material: ShaderMaterial


func _init(columns: Array[PackedVector3Array], target: Vector3, mineral: String, seed_value: int) -> void:
	_columns = columns
	_material = Ore.material(mineral)
	_seed = seed_value
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_depth = rng.randf_range(0.39, 0.61)
	_slope = rng.randf_range(-0.45, 0.45)
	_span = rng.randf_range(1.64, 2.32)
	var nearest := INF
	for i in columns.size():
		var a := columns[i][MID]
		var b := columns[(i + 1) % columns.size()][MID]
		var length := a.distance_to(b)
		var p := Geometry3D.get_closest_point_to_segment(target, a, b)
		if p.distance_squared_to(target) < nearest:
			nearest = p.distance_squared_to(target)
			_at = _distance[i] + a.distance_to(p)
		_distance.append(_distance[i] + length)
	anchor = _wall_point(0, _depth)


func _wall_point(s: float, depth: float) -> Vector3:
	var arc := fposmod(_at + s, _distance[-1])
	var i := _distance.bsearch(arc, false) - 1
	var j := clampi(Cut.STRATA.bsearch(depth) - 1, 0, Cut.STRATA.size() - 2)
	var u := inverse_lerp(_distance[i], _distance[i + 1], arc)
	var v := inverse_lerp(Cut.STRATA[j], Cut.STRATA[j + 1], depth)
	var a := _columns[i]
	var b := _columns[(i + 1) % _columns.size()]
	if u + v <= 1.0:
		return a[j] + u * (b[j] - a[j]) + v * (a[j+1] - a[j])
	return b[j+1] + (1.0 - u) * (a[j+1] - b[j+1]) + (1.0 - v) * (b[j] - b[j+1])


# A strike chips away the exposed ridge. Rebuild only on a change of state:
# scaling a curved mesh around its pivot would pull it off the wall.
func mesh(fraction: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	surface.set_material(_material)
	var span := _span * (0.72 + 0.28 * fraction)
	_ribbon(surface, rng, Vector2(-span, span), Vector2.ZERO, 0.395, fraction)
	# Smaller splits can run parallel, pinch out or rejoin the main seam.
	for i in rng.randi_range(3, 5):
		var start := rng.randf_range(-1.1, 0.6)
		var end := minf(start + rng.randf_range(0.37, 1.17), 1.13)
		var side := -1 if i % 2 else 1
		var shift := Vector2(rng.randf_range(-0.14, 0.45), rng.randf_range(0.32, 0.72)) * side
		if rng.randf() < 0.5:
			shift = Vector2(shift.y, shift.x)
		_ribbon(surface, rng, Vector2(start, end) * span, shift, rng.randf_range(0.085, 0.18), fraction)
	surface.generate_normals()
	surface.index()
	return surface.commit()


func _ribbon(surface: SurfaceTool, rng: RandomNumberGenerator, extent: Vector2,
		shift: Vector2, width: float, fraction: float) -> void:
	var previous := PackedVector3Array()
	var count := 32 if shift == Vector2.ZERO else 12
	var phase := rng.randf() * TAU
	for i in range(count + 1):
		var t := float(i) / count
		var s := lerpf(extent.x, extent.y, t)
		var tangent := _wall_point(s + 0.14, _depth) - _wall_point(s - 0.14, _depth)
		var inward := tangent.cross(Vector3.DOWN).normalized()
		var height := maxf(2.0, _wall_point(s, 0).y - _wall_point(s, 1).y)
		var fold := 0.074 * (sin(s * 4.6 + phase) - sin(phase)) + rng.randf_range(-0.035, 0.035)
		var line := _depth + (s * _slope + fold + lerpf(shift.x, shift.y, t)) / height
		var taper := pow(maxf(0.0, sin(PI * t)), 0.56)
		var pinch := 0.77 + 0.28 * cos(s * 5.8) + 0.21 * sin(phase + s * 9.1)
		var size := width * taper * pinch * (0.39 + 0.61 * fraction)
		var row := PackedVector3Array()
		for lane in range(-2, 3):
			var delta := (lane * 0.5 + rng.randf_range(-0.16, 0.16)) * size
			var depth := clampf(line + delta / height, 0.055, 0.945)
			var relief := size * rng.randf_range(0.11, 0.34) - 0.009
			if absi(lane) == 2 or i == 0 or i == count:
				relief = -0.042
			elif lane == 0 and i * 2 == count and shift == Vector2.ZERO:
				depth = _depth
				relief = size * 0.35
			row.append(_wall_point(s, depth) - anchor + inward * relief)
		if i > 0:
			for j in 4:
				if i > 1:
					_vertex(surface, previous[j], j)
					_vertex(surface, previous[j+1], j+1)
					_vertex(surface, row[j], j)
				if i < count:
					_vertex(surface, row[j], j)
					_vertex(surface, previous[j+1], j+1)
					_vertex(surface, row[j+1], j+1)
		previous = row


func _vertex(surface: SurfaceTool, point: Vector3, lane: int) -> void:
	# UV.x runs from the metallic core to the weathered wall contact.
	surface.set_uv(Vector2(absf(lane * 0.5 - 1.0), 1.0))
	surface.add_vertex(point)
