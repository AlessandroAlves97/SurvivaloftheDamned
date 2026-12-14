extends RefCounted

## One wood surface and one set of fastenings per section, shared by repeated tiles.
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const TIMBER := preload("res://shaders/timber.gdshader")
static var _decks: Dictionary[Vector2, ArrayMesh] = {}
static var _cord := Meshes.material(Color("cfad72"))
static var _peg := Meshes.material(Color("513424"))


static func add_deck(parent: Node3D, center: Vector3, size: float, variant: int) -> void:
	var key := Vector2(size, variant)
	if not _decks.has(key):
		_decks[key] = _build_deck(size, variant)
	var deck := MeshInstance3D.new()
	deck.mesh = _decks[key]
	deck.position = center
	parent.add_child(deck)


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
	var count := roundi(size / 0.38)
	var pitch := size / count
	for i in range(count):
		var x := (i + 0.5) * pitch - size * 0.5
		var y := rng.randf_range(-0.009, 0.003)
		var end := size * 0.5 - rng.randf_range(0.008, 0.052)
		var origin := Vector3(x, y, rng.randf_range(-0.008, 0.008))
		_plank(boards, origin, pitch * 0.5 - 0.006, end, rng.randf_range(0.0, 40.0))
		for direction: float in [-1.0, 1.0]:
			var pin := origin + Vector3(rng.randf_range(-0.046, 0.046), 0.0, direction * size * 0.36)
			pins.append_from(peg, 0, Transform3D(Basis.IDENTITY, pin))
	var beam := BoxMesh.new()
	beam.size = Vector3(size - 0.028, 0.17, 0.26)
	for side: float in [-1.0, 1.0]:
		pins.append_from(beam, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.213, side * size * 0.36)))
	var result := boards.commit()
	pins.commit(result)
	return result


# Extrude an octagonal cross section. UVs are in metres, offset for each plank.
static func _plank(surface: SurfaceTool, origin: Vector3, w: float, end: float, seed_offset: float) -> void:
	var section := PackedVector2Array([Vector2(-w + 0.017, 0), Vector2(w - 0.017, 0),
		Vector2(w, -0.017), Vector2(w, -0.125), Vector2(w - 0.02, -0.145),
		Vector2(-w + 0.02, -0.145), Vector2(-w, -0.125), Vector2(-w, -0.017)])
	for i in range(section.size()):
		var a := Vector3(section[i].x, section[i].y, 0)
		var b := Vector3(section[(i + 1) % 8].x, section[(i + 1) % 8].y, 0)
		var back := Vector3.BACK * end
		surface.set_normal(Vector3.BACK.cross(b - a).normalized())
		for v: Vector3 in [a - back, b - back, b + back, a - back, b + back, a + back]:
			surface.set_uv(Vector2(v.x + seed_offset, v.z))
			surface.add_vertex(origin + v)
		for side: float in [-1.0, 1.0]:
			surface.set_normal(Vector3.BACK * side)
			for v: Vector3 in [Vector3.DOWN * 0.07, a if side > 0 else b, b if side > 0 else a]:
				surface.set_uv(Vector2(v.x + seed_offset, v.y))
				surface.add_vertex(origin + v + side * back)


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
