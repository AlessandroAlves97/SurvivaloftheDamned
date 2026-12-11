extends RefCounted

const IslandRelief := preload("res://scripts/world/island_relief.gd")
const IslandResource := preload("res://scripts/world/island_resource.gd")
const PropMeshes := preload("res://scripts/world/island_prop_meshes.gd")

enum Prop { TREE, FIBER, STONE, BOULDER, GRASS, MINEABLE_ROCK }

var _meshes := PropMeshes.new()
var _rock_shape: ConvexPolygonShape3D
var _layout: Dictionary[Vector2i, Array] = {}
var _remaining_by_id: Dictionary[int, int] = {}
var _height_at: Callable
var _extent: float
var _next_id: int = 0


func initialize(extent: float, height_at: Callable) -> void:
	_extent = extent
	_height_at = height_at
	_rock_shape = _meshes.boulder.create_convex_shape()
	var rng := RandomNumberGenerator.new()
	rng.seed = 594042
	var rock_rng := RandomNumberGenerator.new()
	rock_rng.seed = 763421
	var forest_rng := RandomNumberGenerator.new()
	forest_rng.seed = 437229
	var canopy := FastNoiseLite.new()
	canopy.seed = 458311
	canopy.frequency = 0.091
	var first: Vector4 = IslandRelief.ISLANDS[0]
	var islet := Vector2(first.x, first.y)
	# The first shore teaches gathering without covering its landing area.
	_add_prop(Prop.TREE, islet + Vector2(0.64, -0.70), 0.79, 0.23, true)
	_add_prop(Prop.FIBER, islet + Vector2(-0.65, 0.30), 0.85, 1.50)
	_add_prop(Prop.FIBER, islet + Vector2(0.61, 1.08), 0.90, 0.80)
	_add_prop(Prop.STONE, islet + Vector2(-1.26, -0.20), 0.83, 0.18)
	_add_prop(Prop.STONE, islet + Vector2(-0.89, -1.03), 0.92, -0.46, false, 2)
	_add_prop(Prop.BOULDER, islet + Vector2(1.35, -0.54), 0.42, 0.26)
	for i in range(9):
		_add_prop(Prop.GRASS, islet + Vector2.from_angle(i * 2.4) * (0.70 + i * 0.11), 0.68, i * 0.35)

	for index in range(1, IslandRelief.ISLANDS.size()):
		var island: Vector4 = IslandRelief.ISLANDS[index]
		var area: float = PI * island.z * island.w
		var occupied := PackedVector2Array()
		_scatter(island, Prop.TREE, clampi(roundi(area / 142.0), 2, 48), 3.6, occupied, rng)
		_scatter(island, Prop.BOULDER, clampi(roundi(area / 240.0), 2, 23), 2.0, occupied, rng)
		_scatter(island, Prop.FIBER, clampi(roundi(area / 130.0), 5, 37), 1.15, occupied, rng)
		_scatter(island, Prop.STONE, clampi(roundi(area / 340.0), 2, 18), 0.85, occupied, rng)
		_scatter_grass(island, clampi(roundi(area / 57.0), 10, 146), rng)
		if minf(island.z, island.w) >= 8.0:
			_scatter(island, Prop.MINEABLE_ROCK, clampi(roundi(area / 650.0), 1, 14), 3.3, occupied, rock_rng)
		if island.z >= 26.0:
			_grow_forest(island, mini(roundi(area / 56.0), 156), occupied, forest_rng, canopy)


func _grow_forest(island: Vector4, quota: int, occupied: PackedVector2Array, rng: RandomNumberGenerator, canopy: FastNoiseLite) -> void:
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	var trees: int = 0
	for attempt in range(quota * 20):
		var unit: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.89
		if unit.x > 0.63 and absf(unit.y) < 0.14:
			continue
		var point: Vector2 = center + unit * radii
		var cover: float = IslandRelief.grass_coverage(point, 0.0)
		var density: float = smoothstep(-0.48, 0.35, canopy.get_noise_2dv(point))
		if cover < 0.50 or rng.randf() > lerpf(0.18, 1.0, density):
			continue
		var height: float = _height_at.call(point.x, point.y)
		var rise: float = absf(height - float(_height_at.call(point.x + 0.8, point.y + 0.45)))
		if height < 0.85 or rise > 0.66 or not _has_clearance(point, occupied, 3.05):
			continue
		var size: float = rng.randf_range(0.82, 1.62)
		var palm: bool = rng.randf() < lerpf(0.60, 0.24, cover)
		_add_prop(Prop.TREE, point, size, rng.randf() * TAU, palm)
		occupied.append(point)
		trees += 1
		for i in range(rng.randi_range(2, 5)):
			var undergrowth: Vector2 = point + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.55, 2.7)
			if i == 0 and rng.randf() < 0.46 and _has_clearance(undergrowth, occupied, 1.18):
				_add_prop(Prop.FIBER, undergrowth, rng.randf_range(1.05, 1.72), rng.randf() * TAU)
				occupied.append(undergrowth)
			else:
				_add_prop(Prop.GRASS, undergrowth, rng.randf_range(0.88, 1.59), rng.randf() * TAU)
		if trees >= quota:
			break


func _scatter(island: Vector4, kind: Prop, count: int, gap: float, occupied: PackedVector2Array, rng: RandomNumberGenerator) -> void:
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	var placed: int = 0
	for attempt in range(count * 15):
		var unit: Vector2 = Vector2.from_angle(rng.randf() * TAU) * (sqrt(rng.randf()) * 0.91)
		if island.z > 45.0 and unit.length_squared() < 0.23 * 0.23:
			continue
		if kind in [Prop.TREE, Prop.BOULDER, Prop.MINEABLE_ROCK] and unit.x > 0.63 and absf(unit.y) < 0.14:
			continue
		var point: Vector2 = center + unit * radii
		var height: float = _height_at.call(point.x, point.y)
		var rise: float = absf(height - float(_height_at.call(point.x + 0.8, point.y + 0.45)))
		if height < 0.38 or rise > 0.63 or not _has_clearance(point, occupied, gap):
			continue
		var palm: bool = height < 1.45 or rng.randf() < 0.42
		var size: float = rng.randf_range(0.73, 1.36)
		if kind == Prop.TREE:
			size = rng.randf_range(0.80, 1.30)
		elif kind == Prop.BOULDER:
			size = rng.randf_range(0.93, 1.92)
		elif kind == Prop.MINEABLE_ROCK:
			size = rng.randf_range(2.0, 3.2)
		_add_prop(kind, point, size, rng.randf() * TAU, palm)
		occupied.append(point)
		placed += 1
		if placed == count:
			break


func _has_clearance(point: Vector2, occupied: PackedVector2Array, gap: float) -> bool:
	for other: Vector2 in occupied:
		if point.distance_squared_to(other) < gap * gap:
			return false
	return true


func _scatter_grass(island: Vector4, patch_count: int, rng: RandomNumberGenerator) -> void:
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	for patch in range(patch_count):
		var unit: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.90
		var pocket: Vector2 = center + unit * radii
		for blade_patch in range(rng.randi_range(5, 9)):
			var point: Vector2 = pocket + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.15, 2.3)
			_add_prop(Prop.GRASS, point, rng.randf_range(0.65, 1.24), rng.randf() * TAU)


func _add_prop(kind: Prop, point: Vector2, size: float, yaw: float, palm: bool = false, amount: int = 0) -> void:
	var y: float = _height_at.call(point.x, point.y)
	if y < 0.28:
		return
	var key := Vector2i(floori(point.x / _extent), floori(point.y / _extent))
	if not _layout.has(key):
		_layout[key] = []
	var local := Vector3(point.x - key.x * _extent, y, point.y - key.y * _extent)
	_layout[key].append({"id": _next_id, "kind": kind, "position": local, "size": size, "yaw": yaw, "palm": palm, "amount": amount})
	_next_id += 1


func populate(chunk: Node3D, key: Vector2i) -> void:
	if not _layout.has(key):
		return
	var props := Node3D.new()
	props.name = "IslandPopulation"
	chunk.add_child(props)
	var grass: Array[Transform3D] = []
	for entry: Dictionary in _layout[key]:
		var kind: Prop = entry["kind"]
		var position: Vector3 = entry["position"]
		var size: float = entry["size"]
		var yaw: float = entry["yaw"]
		if kind == Prop.GRASS:
			grass.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), position - Vector3.UP * 0.055))
		else:
			_add_resource(props, entry)
	if not grass.is_empty():
		_add_grass(props, grass)


func _add_resource(parent: Node3D, entry: Dictionary) -> void:
	var kind: Prop = entry["kind"]
	var id: int = entry["id"]
	var resource_kind: IslandResource.Kind
	match kind:
		Prop.TREE: resource_kind = IslandResource.Kind.TREE
		Prop.FIBER: resource_kind = IslandResource.Kind.FIBER
		Prop.STONE: resource_kind = IslandResource.Kind.STONE
		Prop.BOULDER, Prop.MINEABLE_ROCK: resource_kind = IslandResource.Kind.MINEABLE_ROCK
		_: return
	var size: float = entry["size"]
	var is_rock: bool = resource_kind == IslandResource.Kind.MINEABLE_ROCK
	var size_factor: float = 0.0
	if kind == Prop.TREE:
		size_factor = clampf(inverse_lerp(0.79, 1.62, size), 0.0, 1.0)
	elif is_rock:
		size_factor = clampf(inverse_lerp(0.42, 3.2, size), 0.0, 1.0)
	var solid: bool = kind == Prop.TREE or is_rock
	var total_hits: int = roundi(lerpf(4.0, 15.0, size_factor)) if solid else 1
	var remaining: int = _remaining_by_id.get(id, total_hits)
	if remaining == 0 and kind != Prop.TREE:
		return
	var prop := IslandResource.new()
	prop.kind = resource_kind
	prop.name = "%s_%d" % [["Tree", "FiberPlant", "LooseStone", "MineableRock"][resource_kind], id]
	prop.position = entry["position"]
	prop.rotation.y = entry["yaw"]
	prop.scale = Vector3.ONE * size
	prop.total_hits = total_hits
	prop.remaining = remaining
	prop.collision_layer = 3 if solid else 2
	prop.collision_mask = 0
	prop.remaining_changed.connect(_remember.bind(id))
	var collider := CollisionShape3D.new()
	if kind == Prop.TREE:
		var palm: bool = entry["palm"]
		prop.amount = roundi(lerpf(4.0, 16.0, size_factor))
		prop.standing = _visual(_meshes.palm if palm else _meshes.coastal_tree)
		prop.standing.name = "StandingTree"
		prop.standing.visible = remaining > 0
		prop.add_child(prop.standing)
		prop.stump = _visual(_meshes.stump)
		prop.stump.name = "Stump"
		prop.stump.visible = remaining == 0
		prop.add_child(prop.stump)
		var trunk := CylinderShape3D.new()
		trunk.radius = 0.23 if palm else 0.33
		trunk.height = 3.4 if palm else 2.35
		collider.position = Vector3(0.093, trunk.height * 0.5, 0.025)
		collider.shape = trunk
		collider.disabled = remaining == 0
	elif is_rock:
		prop.amount = roundi(lerpf(2.0, 15.0, size_factor))
		prop.standing = _visual(_meshes.mineable_boulder if kind == Prop.MINEABLE_ROCK else _meshes.boulder)
		prop.add_child(prop.standing)
		prop.rock_hull = _rock_shape
		collider.shape = _rock_shape
	else:
		prop.amount = 2 if kind == Prop.FIBER else 1
		if int(entry["amount"]) > 0:
			prop.amount = int(entry["amount"])
		prop.add_child(_visual(_meshes.fiber if kind == Prop.FIBER else _meshes.loose_stones))
		var pickup := SphereShape3D.new()
		pickup.radius = 0.42 if kind == Prop.FIBER else 0.33
		collider.position.y = 0.36 if kind == Prop.FIBER else 0.18
		collider.shape = pickup
	prop.hit_shape = collider
	prop.add_child(collider)
	parent.add_child(prop)


func _remember(remaining: int, id: int) -> void:
	_remaining_by_id[id] = remaining


func _visual(mesh: Mesh) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	return visual


func _add_grass(parent: Node3D, transforms: Array[Transform3D]) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _meshes.grass
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var ground_cover := MultiMeshInstance3D.new()
	ground_cover.name = "GroundGrass"
	ground_cover.multimesh = multimesh
	ground_cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_cover.extra_cull_margin = 0.20
	parent.add_child(ground_cover)
