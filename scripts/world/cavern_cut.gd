extends RefCounted

## Excavate the same triangles that Godot uses for the seabed collider.
## The two signed distances delimit a pair of sinkholes inside a larger
## underground chamber. Each tile can rebuild its half independently.
const STRATA := [0.0, 0.22, 0.48, 0.80, 1.0]
# Counterclockwise neighbours in the seabed grid (diagonal from SW to NE).
const NEIGHBOURS := [Vector2i.RIGHT, Vector2i(1, -1), Vector2i.UP,
	Vector2i.LEFT, Vector2i(-1, 1), Vector2i.DOWN]

class Sample:
	var point: Vector2
	var top: float
	var roof: float
	var bed: float
	var chamber: float
	var mouth: float

	func crossing(other: Sample, opening: bool) -> Sample:
		# Always interpolate from the same end, including on tile boundaries.
		var a := mouth if opening else chamber
		var b := other.mouth if opening else other.chamber
		if a < 0:
			return other.crossing(self, opening)
		var t := a / (a - b)
		var cut := Sample.new()
		cut.point = point.lerp(other.point, t)
		cut.top = lerpf(top, other.top, t)
		cut.roof = lerpf(roof, other.roof, t)
		cut.bed = lerpf(bed, other.bed, t)
		cut.chamber = lerpf(chamber, other.chamber, t) if opening else 0.0
		cut.mouth = 0.0 if opening else lerpf(mouth, other.mouth, t)
		return cut

	func at(y: float) -> Vector3:
		return Vector3(point.x, y, point.y)


var rocks: Array[Transform3D] = []
var _rng := RandomNumberGenerator.new()
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()
var _origin: Vector2
var _dry := false
var _noise := FastNoiseLite.new()


func _init() -> void:
	_noise.frequency = 0.23
	_noise.fractal_octaves = 2


# The gallery can straddle unloaded tiles. Sample the actual triangle
# instead of guessing a constant height for each deposit.
func section(cave: Dictionary, at: Vector2, step: float) -> Sample:
	_dry = cave.get("dry", false)
	_noise.seed = cave.seed
	var p := (at / step).floor() * step
	var uv := (at - p) / step
	if uv.x + uv.y > 1.0:
		p += Vector2.ONE * step
		uv = Vector2.ONE - uv
		step = -step
	p -= _origin
	var a := _sample(cave, Vector3(p.x, 0, p.y))
	var b := _sample(cave, Vector3(p.x + step, 0, p.y))
	var c := _sample(cave, Vector3(p.x, 0, p.y + step))
	var result := Sample.new()
	result.bed = a.bed + (b.bed - a.bed) * uv.x + (c.bed - a.bed) * uv.y
	result.mouth = a.mouth + (b.mouth - a.mouth) * uv.x + (c.mouth - a.mouth) * uv.y
	result.chamber = a.chamber + (b.chamber - a.chamber) * uv.x + (c.chamber - a.chamber) * uv.y
	return result


# Walk the zero contour on the same triangular grid as _clip. A cave can cross
# tile boundaries, so follow the edges by grid address even in unloaded tiles.
# Each column runs from the vault to the bed, in the passage's local space.
func wall_loop(cave: Dictionary, step: float, height_at: Callable) -> Array[PackedVector3Array]:
	_dry = cave.get("dry", false)
	_noise.seed = cave.seed
	var grid: Dictionary[Vector2i, Sample] = {}
	var inside := Vector2i((cave.pos / step).round())
	var outside := inside + Vector2i.RIGHT
	while _grid_sample(cave, outside, step, height_at, grid).chamber > 0:
		inside = outside
		outside += Vector2i.RIGHT
	var start := Vector4i(inside.x, inside.y, outside.x, outside.y)
	var center := Vector3(cave.pos.x - _origin.x, cave.floor_y, cave.pos.y - _origin.y)
	var rotate := Basis(Vector3.UP, -cave.yaw)
	var loop: Array[PackedVector3Array] = []
	# There are at most two triangles per cell inside the enclosing square.
	var span := ceili(2.0 * cave.reach / step) + 2
	for i in range(2 * span * span):
		var a := _grid_sample(cave, inside, step, height_at, grid)
		var b := _grid_sample(cave, outside, step, height_at, grid)
		var edge := a.crossing(b, false)
		var column := PackedVector3Array()
		for t: float in STRATA:
			column.append(rotate * (_stratum(edge, false, t) - center))
		loop.append(column)
		# The third vertex of this triangle replaces the endpoint of like sign.
		var direction := NEIGHBOURS.find(outside - inside)
		var next: Vector2i = inside + NEIGHBOURS[(direction + 1) % 6]
		if _grid_sample(cave, next, step, height_at, grid).chamber > 0:
			inside = next
		else:
			outside = next
		if Vector4i(inside.x, inside.y, outside.x, outside.y) == start:
			return loop
	push_error("Contorno aberto na gruta %d" % cave.id)
	return []


func _grid_sample(cave: Dictionary, cell: Vector2i, step: float, height_at: Callable, grid: Dictionary) -> Sample:
	if not grid.has(cell):
		var p := Vector2(cell) * step
		var h: float = height_at.call(p.x, p.y)
		grid[cell] = _sample(cave, Vector3(p.x - _origin.x, h, p.y - _origin.y))
	return grid[cell]


func carve(data: Array, origin: Vector2, caves: Array, cells: int, step: float) -> void:
	_vertices = data[Mesh.ARRAY_VERTEX]
	_normals = data[Mesh.ARRAY_NORMAL]
	_colors = data[Mesh.ARRAY_COLOR]
	_indices = data[Mesh.ARRAY_INDEX]
	_origin = origin
	var row := cells + 1
	for cave: Dictionary in caves:
		var center: Vector2 = cave.pos - origin
		var radius: float = cave.reach
		var start := Vector2i(((center - Vector2.ONE * radius) / step).floor()).max(Vector2i.ZERO)
		var end := Vector2i(((center + Vector2.ONE * radius) / step).ceil()).min(Vector2i(cells, cells))
		if start.x >= end.x or start.y >= end.y:
			continue
		_dry = cave.get("dry", false)
		_noise.seed = cave.seed
		_rng.seed = cave.seed ^ hash(origin)
		var samples: Dictionary[int, Sample] = {}
		for z in range(start.y, end.y + 1):
			for x in range(start.x, end.x + 1):
				var i := z * row + x
				samples[i] = _sample(cave, _vertices[i])
				if not _dry:
					_colors[i].g = maxf(_colors[i].g, smoothstep(-3.7, 0.0, samples[i].mouth))
				if x == start.x or z == start.y:
					continue
				var face := ((z - 1) * cells + x - 1) * 6
				_cut(samples[i-row-1], samples[i-row], samples[i-1], face)
				_cut(samples[i-row], samples[i], samples[i-1], face+3)
	# Drop the original faces that crossed an opening, including their collision.
	var write := 0
	for read in range(0, _indices.size(), 3):
		if _indices[read] < 0:
			continue
		if read != write:
			for j in 3:
				_indices[write+j] = _indices[read+j]
		write += 3
	_indices.resize(write)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_INDEX] = _indices


func _sample(cave: Dictionary, vertex: Vector3) -> Sample:
	var s := Sample.new()
	s.point = Vector2(vertex.x, vertex.z)
	s.top = vertex.y
	var p: Vector2 = (s.point + _origin - cave.pos).rotated(cave.yaw)
	var half: float = cave.length * 0.5
	var t := clampf(p.y / cave.length + 0.5, 0.0, 1.0)
	var offset: float = p.x - cave.bend * sin(t * PI)
	var grain := _noise.get_noise_2dv(p)
	var lobes := _noise.get_noise_2dv(p * 0.48 + Vector2(52, 7))
	if _dry:
		# The two open approaches merge back into the uncut hillside.
		var distance := absf(p.y) - half
		var side := absf(offset)
		var flare := smoothstep(0.0, 5.5, distance)
		s.chamber = 3.6 + 0.89*grain + 0.82*lobes + 1.1*flare - Vector2(offset, maxf(0.0, distance-6.6)).length()
		s.mouth = distance + grain * 1.44 + lobes * 0.8 - 0.19 * offset
		var scree := smoothstep(1.45, 4.5, side)
		s.bed = lerpf(cave.floor_y + grain*0.25 + scree*0.49, s.top, smoothstep(3.8, 8.0, distance))
		s.roof = clampf(cave.floor_y + cave.height + lobes*0.82 + grain*0.5 - 1.46*scree, s.bed, s.top)
		return s
	var radius: float = cave.width * 0.54 + 1.5 + 1.1 * lobes + 0.72 * grain
	# Bulges follow the strata instead of forming parallel tunnel walls.
	var chamber_offset := sin(PI * t) * sin(TAU * t + cave.seed % 19)
	radius += 1.24 * chamber_offset + 0.65 * sin(p.y * 0.61) * signf(offset)
	s.chamber = clampf(radius, cave.width * 0.48 + 0.95, 7.85) - Vector2(offset, maxf(0.0, absf(p.y) - half)).length()
	# A broad collapse and a smaller, offset chimney. Avoid axis-aligned lips.
	var side := signf(p.y)
	var opening := Vector2(p.x + side * 0.36 + 0.34 * (absf(p.y) - half), absf(p.y) - half)
	opening.y *= 1.0 + side * 0.25
	var hole: float = cave.width * 0.43 - side * 0.54 + grain * 1.55 + lobes * 0.81
	s.mouth = minf(s.chamber - 1.14, maxf(2.2, hole) - opening.length())
	var wall := 1.0 - smoothstep(0.0, 2.3, s.chamber)
	s.bed = cave.floor_y + grain * 0.32 + wall * (0.65 + lobes * 0.53)
	s.roof = minf(s.top - 0.85, cave.floor_y + cave.height + 1.36 * lobes - grain * 0.78 - wall * 1.05 + chamber_offset * 0.62)
	return s


func _cut(a: Sample, b: Sample, c: Sample, face: int) -> void:
	if maxf(a.chamber, maxf(b.chamber, c.chamber)) <= 0:
		return
	var tri: Array[Sample] = [a, b, c]
	var inside := _clip(tri, false, true)
	_fan(inside, 0)
	if _dry:
		_indices[face] = -1
		_fan(_clip(tri, false, false, true), 2)
		var covered := _clip(inside, true, true)
		_fan(covered, 1)
		_fan(covered, 2)
		return
	if maxf(a.mouth, maxf(b.mouth, c.mouth)) > 0:
		_indices[face] = -1
		_fan(_clip(tri, true, false), 2)
		inside = _clip(inside, true, true)
	_fan(inside, 1)


# The edge shared by the two clipped polygons is also the exact rim of the wall.
func _clip(points: Array[Sample], opening: bool, build_wall: bool, exterior := false) -> Array[Sample]:
	var result: Array[Sample] = []
	var a := points.back() as Sample
	var first: Sample
	var last: Sample
	for b in points:
		var keep_a := a.mouth <= 0 if opening else a.chamber > 0
		var keep_b := b.mouth <= 0 if opening else b.chamber > 0
		if exterior:
			keep_a = not keep_a
			keep_b = not keep_b
		if keep_a != keep_b:
			var cut := a.crossing(b, opening)
			result.append(cut)
			if keep_a:
				first = cut
			else:
				last = cut
		if keep_b:
			result.append(b)
		a = b
	if build_wall and first and last:
		if opening:
			_wall(first, last, true)
		else:
			if _dry and (first.mouth > 0 or last.mouth > 0):
				# Split both wall strips at exactly the same portal vertex.
				if first.mouth <= 0 or last.mouth <= 0:
					var lip := last.crossing(first, true)
					_wall(last, lip, false)
					_wall(lip, first, false)
					if last.mouth > 0:
						_wall(last, lip, true)
					else:
						_wall(lip, first, true)
					return result
				_wall(last, first, true)
			_wall(last, first, false)
	return result


func _fan(poly: Array[Sample], layer: int) -> void:
	for i in range(2, poly.size()):
		var a := poly[0]
		var b := poly[i-1]
		var c := poly[i]
		match layer:
			0:
				var start := _colors.size()
				_triangle(a.at(a.bed), b.at(b.bed), c.at(c.bed), 0.48, 0.68)
				if _dry and _colors.size() > start:
					for j in 3:
						var sample: Sample = [a,b,c][j]
						var sun := smoothstep(-2.2, 4.2, sample.mouth)
						_colors[start+j] = Color(smoothstep(3.2, 8.1, sample.mouth), 0.85*(1.0-sun), 1.0-sun)
			1: _triangle(a.at(a.roof), c.at(c.roof), b.at(b.roof), 1.0)
			2:
				var first := _colors.size()
				_triangle(a.at(a.top), b.at(b.top), c.at(c.top), 1.0)
				if _dry and _colors.size() > first:
					for j in 3:
						_colors[first+j] = Color(1,0,0)
				elif _colors.size() > first:
					_colors[first].g = smoothstep(-3.7, 0.0, a.mouth)
					_colors[first+1].g = smoothstep(-3.7, 0.0, b.mouth)
					_colors[first+2].g = smoothstep(-3.7, 0.0, c.mouth)


func _stratum(s: Sample, opening: bool, t: float) -> Vector3:
	var v := s.at(lerpf(s.top, s.roof, t) if opening else lerpf(s.roof, s.bed, t))
	if t > 0 and t < 1:
		var p := s.point + _origin
		var shift := Vector2(_noise.get_noise_3d(p.x, v.y, p.y), _noise.get_noise_3d(p.y, v.y, -p.x))
		var strength := 1.06
		if _dry:
			strength = minf(0.7, absf(s.top - s.roof if opening else s.roof - s.bed)*0.5)
		v += Vector3(shift.x, 0, shift.y) * strength
	return v


func _wall(a: Sample, b: Sample, opening: bool) -> void:
	var u := _stratum(a, opening, 0)
	var v := _stratum(b, opening, 0)
	var length := a.point.distance_to(b.point)
	if _dry and not opening and length > 0.55 and maxf(a.mouth, b.mouth) < 4.5:
		var place := a.at(a.bed).lerp(b.at(b.bed), 0.5)
		var rock_size := _noise.get_noise_2dv(a.point + _origin)
		if rock_size > -0.18:
			_cluster(place, atan2(u.z-v.z, v.x-u.x), 0.29+0.94*rock_size)
	if length > 0.45 and not _dry:
		# Embed small fallen slabs at the actual water/rock boundary.
		var tangent := (v-u).normalized()
		var yaw := atan2(-tangent.z, tangent.x)
		var spread := _noise.get_noise_2dv(a.point + _origin + Vector2(7, 1))
		if opening:
			if spread > 0.09:
				var place := u.lerp(v, 0.4) - Vector3.UP * 0.11
				_cluster(place, yaw, minf(1.55, length) * (0.3 + spread * 1.8))
		else:
			_cluster(a.at(a.bed).lerp(b.at(b.bed), 0.5), yaw, _rng.randf_range(0.21, 1.64))
		if opening and spread < -0.18:
			_cluster(_stratum(a, opening, _rng.randf_range(0.14, 0.85)), yaw, _rng.randf_range(0.4, 1.14))
	for i in range(1, STRATA.size()):
		var t: float = STRATA[i]
		var low_u := _stratum(a, opening, t)
		var low_v := _stratum(b, opening, t)
		_triangle(u, low_u, v, 0.9)
		_triangle(v, low_u, low_v, 0.9)
		u = low_u
		v = low_v


func _triangle(a: Vector3, b: Vector3, c: Vector3, rock: float, shade := 0.0) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-12:
		return
	normal = normal.normalized()
	for p: Vector3 in [a, b, c]:
		_indices.append(_vertices.size())
		_vertices.append(p)
		_normals.append(normal)
		_colors.append(Color(0, rock, shade))


func _cluster(place: Vector3, yaw: float, size: float) -> void:
	for i in 3:
		var angle := yaw + _rng.randf_range(-0.82, 0.82)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.42, 0.42), angle, _rng.randf_range(-0.35, 0.35)))
		var extent := Vector3(1.3, _rng.randf_range(0.42, 0.83), _rng.randf_range(0.61, 1.05)) * size
		rocks.append(Transform3D(tilt.scaled_local(extent), place))
		place += tilt.x * size * 0.31
		size *= 0.58
