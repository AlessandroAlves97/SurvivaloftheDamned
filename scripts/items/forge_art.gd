extends RefCounted

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
static var _models: Dictionary[String, ArrayMesh] = {}

# Stations along the head: X, center height, half height and half thickness.
# A narrow cutting edge, curved tine and two square striking faces respectively.
const PROFILES := {
	"axe": [[-52,272,39,33], [-44,272,46,39], [-23,272,47,41], [9,269,61,47],
		[48,272,49,40], [70,280,36,28], [99,276,40,19], [134,263,62,14],
		[153,243,96,11], [182,240,102,8], [196,239,106,1.5]],
	"pickaxe": [[-220,180,2,3], [-160,240,16,14], [-81,280,27,23], [-38,282,42,40],
		[57,281,42,40], [100,276,26,22], [240,226,19,31], [265,207,3,34]],
	"hammer": [[-113,273,41,36], [-106,273,48,42], [-70,273,48,42], [-55,273,39,34],
		[66,273,39,34], [83,273,49,43], [129,273,49,43], [137,273,42,37]],
	"bar": [[-116,0,20,39], [-106,0,30,48], [106,0,30,48], [116,0,20,39]],
}


static func equip(model: Node3D, id: String) -> void:
	var kind := Catalog.kind(id)
	var forged := Catalog.grade(id) > 0
	if kind == "pickaxe":
		model.get_node("FiberWrap1").visible = not forged
		model.get_node("CarvedWoodHandle").scale.y = 0.94 if forged else 1.0
		model.get_node("KnappedStoneHead").mesh = _metal(id, kind) if forged else Art.mesh(&"KnappedStoneHead")
		return
	var axe := model as MeshInstance3D
	axe.mesh = _handle() if forged else Art.mesh(&"Axe")
	var head := axe.get_node_or_null("Metal") as MeshInstance3D
	if forged and not head:
		head = MeshInstance3D.new()
		head.name = "Metal"
		head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		axe.add_child(head)
	if head:
		head.visible = forged
		if forged:
			head.mesh = _metal(id, kind)


static func _handle() -> ArrayMesh:
	if not _models.has("handle"):
		var source := Art.mesh(&"CarvedWoodHandle")
		var data := source.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			if vertices[i].y > 0.21:
				vertices[i].y = 0.21 + 0.83 * (vertices[i].y - 0.21)
		data[Mesh.ARRAY_VERTEX] = vertices
		var handle := ArrayMesh.new()
		handle.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		handle.surface_set_material(0, source.surface_get_material(0))
		_models.handle = handle
	return _models.handle


static func bar(metal: String) -> ArrayMesh:
	return _metal(metal, "bar")


static func _metal(id: String, kind: String) -> ArrayMesh:
	if _models.has(id):
		return _models[id]
	var tint := Color(Catalog.METAL_COLORS[id.get_slice("_", 0)])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	surface.set_uv(Vector2(0.5, 0))
	var prev := PackedVector3Array()
	for station: Array in PROFILES[kind]:
		var ring := PackedVector3Array()
		for corner: Vector2 in [Vector2(-1,-0.8), Vector2(-0.8,-1), Vector2(0.8,-1), Vector2(1,-0.8),
				Vector2(1,0.8), Vector2(0.8,1), Vector2(-0.8,1), Vector2(-1,0.8)]:
			var x: float = station[0]
			if kind == "axe" and x > 150.0:
				# Curved edge and a dropped heel below the neck.
				x += (1.0-absf(corner.x))*57.0 + minf(corner.x, 0.0)*19.0
			ring.append(Vector3(x, station[1] + station[2]*corner.x, station[3]*corner.y) * 0.001)
		for i in 8:
			var j := (i+1) % 8
			if prev.is_empty():
				if i > 0 and i < 7:
					_face(surface, ring[0], ring[i], ring[j], tint)
			else:
				var shade := tint.lightened(0.18) if i % 2 == 0 else tint
				if (kind == "axe" and station[0] > 190) or (kind == "pickaxe" and absi(station[0]) > 235):
					shade = tint.lightened(0.44)
				_face(surface, prev[i], ring[i], ring[j], shade)
				_face(surface, prev[i], ring[j], prev[j], shade)
		prev = ring
	for i in range(1, 7):
		_face(surface, prev[0], prev[i+1], prev[i], tint.lightened(0.12))
	surface.generate_normals()
	surface.set_material(Art.mesh(&"Axe").surface_get_material(0))
	_models[id] = surface.commit()
	return _models[id]


static func _face(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	surface.set_color(color.srgb_to_linear())
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
