extends RefCounted

## One wood surface and one set of fastenings per section, shared by repeated tiles.
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const TIMBER := preload("res://shaders/timber.gdshader")
static var _decks: Dictionary[Vector2, ArrayMesh] = {}
static var _cord := Meshes.material(Color("967650"))
static var _peg := Meshes.material(Color("513424"))


static func add_deck(parent: Node3D, center: Vector3, size: float, variant: int) -> MeshInstance3D:
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh(size, variant)
	deck.position = center
	parent.add_child(deck)
	return deck


# Tie the new planks to the older ones just below the seam left by the rail.
static func add_joint(parent: Node3D, center: Vector3, side: Vector2i, length_m: float) -> MeshInstance3D:
	var beam := Meshes.box(parent, Vector3(length_m - 0.016, 0.12, 0.26), _peg, center - Vector3.UP * 0.18)
	if side.x != 0:
		beam.rotation.y = PI * 0.5
		beam.position.y -= 0.012
	return beam


static func deck_mesh(size: float, variant: int) -> ArrayMesh:
	var key := Vector2(size, variant)
	if not _decks.has(key):
		_decks[key] = _build_deck(size, variant)
	return _decks[key]


static func _build_deck(size: float, variant: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17145 + variant
	var boards := SurfaceTool.new()
	boards.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grain := ShaderMaterial.new()
	grain.shader = TIMBER
	boards.set_material(grain)
	var pins := SurfaceTool.new()
	pins.begin(Mesh.PRIMITIVE_TRIANGLES)
	pins.set_material(_peg)
	var peg := CylinderMesh.new()
	peg.height = 0.014
	peg.top_radius = 0.020
	peg.bottom_radius = 0.026
	peg.radial_segments = 7
	peg.rings = 0
	var wreck := variant == 0
	var half := size * 0.5
	var count := roundi(size / 0.38)
	var pitch := size / count
	var left := Vector2.ONE * (-half + 0.01)
	for i in range(count):
		# Share each seam between its neighbours, but shift the two ends independently.
		var right := Vector2.ONE * (-half + (i + 1) * pitch)
		var drift := 0.073 if wreck else 0.022
		if i < count - 1:
			right += Vector2(rng.randf_range(-drift, drift), rng.randf_range(-drift, drift))
		else:
			right -= Vector2.ONE * 0.01
		var gap := rng.randf_range(0.006, 0.016 if wreck else 0.009)
		var y := rng.randf_range(-0.015 if wreck else -0.006, 0.005)
		var tilt := rng.randf_range(-0.009, 0.009)
		var front := _end_profile(rng, half, wreck, i % 4 == 1)
		var stern := _end_profile(rng, half, wreck, i % 4 == 3 or i == 0)
		if wreck:
			# Abrupt changes in length break up the silhouette of the salvaged planks.
			if i == 2 or i == count - 2:
				for k in stern.size():
					stern[k] -= 0.13 * (1.0 - float(k) / stern.size())
			if i == 0:
				left.x += 0.068
			elif i == count - 1:
				right.y -= 0.077
		var seed_offset := rng.randf_range(0.0, 40.0)
		var bow := _row(left.x + gap, right.x - gap, y - tilt, -1.0, front)
		var aft := _row(left.y + gap, right.y - gap, y + tilt, 1.0, stern)
		if wreck and i in [1, 5, 8]:
			# Two short lengths spliced over a bearer. Keep an uneven split between them.
			var t := rng.randf_range(0.28, 0.72)
			var splice := _end_profile(rng, 0.0, true, true)
			var joint := PackedVector3Array()
			var next := PackedVector3Array()
			for k in bow.size():
				var point := bow[k].lerp(aft[k], t)
				point.z = lerpf(-half, half, t) + splice[k] * 0.58
				joint.append(point)
				next.append(point + Vector3(0, 0.006, rng.randf_range(0.018, 0.044)))
			_plank(boards, bow, joint, seed_offset)
			_plank(boards, next, aft, seed_offset + 2.36)
		else:
			_plank(boards, bow, aft, seed_offset)
		for direction: float in [-1.0, 1.0]:
			var t := 0.5 + direction * 0.36
			var pin := Vector3(lerpf(left.x + right.x, left.y + right.y, t) * 0.5,
					y + direction * tilt * 0.72, direction * size * 0.36)
			pin.x += rng.randf_range(-0.046, 0.046)
			pins.append_from(peg, 0, Transform3D(Basis.IDENTITY, pin))
		left = right
	var beam := BoxMesh.new()
	beam.size = Vector3(size - 0.028, 0.17, 0.26)
	for side: float in [-1.0, 1.0]:
		pins.append_from(beam, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.213, side * size * 0.36)))
	var result := boards.commit()
	pins.commit(result)
	return result


# Long splinters parallel to the grain, with occasional missing corners.
static func _end_profile(rng: RandomNumberGenerator, half: float, wreck: bool, split: bool) -> PackedFloat32Array:
	var loss := rng.randf_range(0.012, 0.125 if wreck else 0.038)
	var skew := rng.randf_range(-0.055, 0.055) if wreck else 0.01
	var notch := rng.randi_range(2, 7)
	var profile := PackedFloat32Array()
	for k in range(10):
		var cut := loss + skew * (k - 4.5) / 4.5 + rng.randf_range(0.0, 0.032 if wreck else 0.007)
		if wreck and split:
			cut += 0.205 if k == notch else rng.randf_range(0.0, 0.074)
			cut += 0.075 * maxf(0.0, 1.0 - absf(k - notch) * 0.45)
		profile.append(half - clampf(cut, 0.003, 0.39))
	return profile


static func _row(left: float, right: float, height: float, direction: float, profile: PackedFloat32Array) -> PackedVector3Array:
	var row := PackedVector3Array()
	for k in profile.size():
		var edge := k == 0 or k == profile.size() - 1
		var u := float(k - 1) / (profile.size() - 3)
		var x := lerpf(left + 0.014, right - 0.014, u)
		if edge:
			x = left if k == 0 else right
		row.append(Vector3(x, height - (0.014 if edge else 0.0), direction * profile[k]))
	return row


static func _plank(surface: SurfaceTool, front: PackedVector3Array, back: PackedVector3Array, offset: float) -> void:
	const DROP := Vector3.DOWN * 0.145
	for k in range(1, front.size()):
		var a := front[k - 1]
		var b := front[k]
		var c := back[k]
		var d := back[k - 1]
		_face(surface, a, b, c, d, offset)
		_face(surface, d + DROP, c + DROP, b + DROP, a + DROP, offset)
		_face(surface, a + DROP, b + DROP, b, a, offset)
		_face(surface, d, c, c + DROP, d + DROP, offset)
		if k == 1:
			_face(surface, a + DROP, a, d, d + DROP, offset)
		if k == front.size() - 1:
			_face(surface, b, b + DROP, c + DROP, c, offset)


static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, offset: float) -> void:
	var n := (d - a).cross(b - a).normalized()
	surface.set_normal(n)
	for p: Vector3 in [a, b, c, a, c, d]:
		var uv := Vector2(p.x, p.z)
		if absf(n.y) < 0.1:
			uv = Vector2(p.y, p.z) if absf(n.x) > absf(n.z) else Vector2(p.x, p.y)
		surface.set_uv(uv + Vector2(offset, 0))
		surface.add_vertex(p)


static func rig_mast(mast: Node3D) -> void:
	# Bindings follow their yard so the broken and repaired versions switch together.
	var broken := mast.get_node("BrokenMast/DamagedYard") as Node3D
	var sail := mast.get_node("Sail") as Node3D
	_bind(mast, Vector3(0, 0.37, 0), 0.161, 5)
	_bind(mast, Vector3(0, 1.37, 0), 0.148, 3)
	for side: float in [-1.0, 1.0]:
		_bind(broken, Vector3(side * 0.80, 0, 0), 0.063, 3, true)
		_bind(sail, Vector3(side * 1.21, 0.86, -0.10), 0.065, 3, true)
		_bind(sail.get_node("FurledCloth"), Vector3(0, side * 0.80, 0), 0.126, 2)
		_rope(sail, Vector3(side * 1.21, 0.83, -0.1), Vector3(0, 0.05, 0), 0.13)
	_rope(broken, Vector3(0.82, -0.02, 0), Vector3(0.02, -0.12, 0.22), 0.26)
	_rope(broken, Vector3(-0.8, -0.02, 0), Vector3(-0.63, -0.82, 0.10), 0.12)


static func _bind(parent: Node3D, center: Vector3, radius: float, turns: int, horizontal := false) -> void:
	var coil := TorusMesh.new()
	coil.inner_radius = radius - 0.018
	coil.outer_radius = radius + 0.018
	coil.rings = 14
	coil.ring_segments = 6
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame := Basis(Vector3.BACK, PI * 0.5 if horizontal else 0.0)
	for i in range(turns):
		var offset := frame.y * ((i - (turns - 1) * 0.5) * 0.034)
		surface.append_from(coil, 0, Transform3D(frame.rotated(Vector3.RIGHT, 0.025), offset))
	Meshes.part(parent, surface.commit(), _cord, center)


static func _rope(parent: Node3D, a: Vector3, b: Vector3, sag: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var link := CylinderMesh.new()
	link.radial_segments = 6
	link.rings = 0
	link.top_radius = 0.013
	link.bottom_radius = 0.013
	var last := a
	for step in range(1, 9):
		var t := step / 8.0
		var point := a.lerp(b, t) + Vector3.DOWN * (4.0 * sag * t * (1.0 - t))
		var axis := point - last
		link.height = axis.length() + 0.004
		surface.append_from(link, 0, Transform3D(Basis(Quaternion(Vector3.UP, axis.normalized())), (point + last) * 0.5))
		last = point
	Meshes.part(parent, surface.commit(), _cord, Vector3.ZERO)
