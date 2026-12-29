extends RefCounted

const Deposit := preload("res://scripts/world/marine_deposit.gd")
const FruitPickup := preload("res://scripts/world/fruit_pickup.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const IslandRelief := preload("res://scripts/world/island_relief.gd")
const IslandResource := preload("res://scripts/world/island_resource.gd")
const IslandCache := preload("res://scripts/world/island_cache.gd")
const PropMeshes := preload("res://scripts/world/island_prop_meshes.gd")

enum Prop { TREE, FIBER, STONE, BOULDER, GRASS, MINEABLE_ROCK }

const RIPEN_SECONDS := 600.0
const GROW_SECONDS := 120.0
const RENEW_SECONDS := {
	Prop.TREE: 900.0, Prop.FIBER: 300.0, Prop.STONE: 300.0,
	Prop.BOULDER: 600.0, Prop.MINEABLE_ROCK: 600.0,
}

var _geography: RefCounted
var _coal_by_tile: Dictionary[Vector2i, Array] = {}
var _islands: Array[Vector4]
var _island := 0
var _tree_number := 0
var _drops: Node3D
var _clock := 0.0
var _ripening: Dictionary[int, Dictionary] = {}
var _pending: Dictionary[int, Dictionary] = {}
var _meshes := PropMeshes.new()
var _rock_shape: ConvexPolygonShape3D
var _layout: Dictionary[Vector2i, Array] = {}
var _remaining_by_id: Dictionary[int, int] = {}
var _height_at: Callable
var _extent: float
var _next_id: int = 0


func initialize(extent: float, height_at: Callable, camps: Node3D, geography: RefCounted) -> void:
	_geography = geography
	_islands = geography.islands
	var world_seed: int = geography.world_seed
	_drops = Node3D.new()
	_drops.name = "FallenFruit"
	camps.get_parent().add_child(_drops)
	_extent = extent
	_height_at = height_at
	_rock_shape = _meshes.boulder.create_convex_shape()
	var rng := RandomNumberGenerator.new()
	rng.seed = 594042 ^ world_seed
	var rock_rng := RandomNumberGenerator.new()
	rock_rng.seed = 763421 ^ world_seed
	var forest_rng := RandomNumberGenerator.new()
	forest_rng.seed = 437229 ^ world_seed
	var canopy := FastNoiseLite.new()
	canopy.seed = 458311 ^ world_seed
	canopy.frequency = 0.091
	if geography.generation == 1:
		var first: Vector4 = _islands[0]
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

	for index in range(1 if geography.generation == 1 else 0, _islands.size()):
		_island = index
		_tree_number = 0
		var island: Vector4 = _islands[index]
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
		if index != 0:
			IslandCache.place(camps, index, island, occupied, height_at, world_seed, geography)
		_plan_coal(index, island, occupied, camps)


# Independent stream: additional deposits must not renumber trees or existing saves.
func _plan_coal(index: int, island: Vector4, occupied: PackedVector2Array, camps: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_geography.world_seed, index, 15477])
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	var count := clampi(ceili(island.z/11.0), 1, 5)
	var placed := 0
	var camp := camps.get_node_or_null("CastawayCamp%d" % index) as Node3D
	for attempt in 80:
		var point := center + Vector2.from_angle(rng.randf()*TAU)*radii*rng.randf_range(0.56,0.8)
		if not _has_clearance(point, occupied, 1.55 if attempt < 48 else 1.02):
			continue
		if camp and point.distance_to(Vector2(camp.position.x,camp.position.z)) < 2.0:
			continue
		var y: float = _height_at.call(point.x,point.y)
		if y < 0.48 or _geography.in_entrance(point):
			continue
		var key := Vector2i((point/_extent).floor())
		if not _coal_by_tile.has(key):
			_coal_by_tile[key] = []
		_coal_by_tile[key].append({"id": "shore_%d_%d" % [index,placed], "pos": Vector3(point.x,y+0.16,point.y)})
		occupied.append(point)
		placed += 1
		if placed == count:
			break


func place_coal(chunk: Node3D, key: Vector2i, changes: Dictionary) -> void:
	for entry: Dictionary in _coal_by_tile.get(key, []):
		var rock := Deposit.new()
		rock.position = entry.pos - chunk.position
		rock.add_to_group("shore_deposit")
		rock.setup(entry.id, "coal", changes, elapsed)
		chunk.add_child(rock)


func _grow_forest(island: Vector4, quota: int, occupied: PackedVector2Array, rng: RandomNumberGenerator, canopy: FastNoiseLite) -> void:
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	var trees: int = 0
	for attempt in range(quota * 20):
		var unit: Vector2 = Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.89
		if unit.x > 0.63 and absf(unit.y) < 0.14:
			continue
		var point: Vector2 = center + unit * radii
		var cover: float = IslandRelief.grass_coverage(point, 0.0, _islands)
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
	if y < 0.28 or _geography.in_entrance(point):
		return
	var key := Vector2i(floori(point.x / _extent), floori(point.y / _extent))
	if not _layout.has(key):
		_layout[key] = []
	var local := Vector3(point.x - key.x * _extent, y, point.y - key.y * _extent)
	var entry := {"id": _next_id, "kind": kind, "position": local, "size": size, "yaw": yaw, "palm": palm, "amount": amount}
	if kind != Prop.GRASS:
		entry.key = key
		entry.island = _island
	if kind == Prop.TREE:
		# Keep the original terrain RNG sequence independent of fruit varieties.
		var fruit := ""
		if _island < 2:
			fruit = "coconut" if _tree_number == 0 else ""
		else:
			match _tree_number % 8:
				0: fruit = "banana"
				1: fruit = "apple"
				2: fruit = "coconut"
		_tree_number += 1
		entry.fruit = fruit
		if not fruit.is_empty():
			entry.palm = fruit == "coconut"
	_layout[key].append(entry)
	_next_id += 1


func populate(chunk: Node3D, key: Vector2i) -> void:
	populate_batch(chunk, key, 0, 0x7fffffff)


func populate_batch(chunk: Node3D, key: Vector2i, start: int, budget: int) -> int:
	if not _layout.has(key):
		return -1
	var props := _get_props(key, chunk)
	var layout: Array = _layout[key]
	for index in range(start, layout.size()):
		var entry: Dictionary = layout[index]
		if entry.kind != Prop.GRASS:
			if budget == 0:
				return index
			_add_resource(props, entry)
			budget -= 1
	# Keep a single MultiMesh for all the grass, even on tiles built in batches.
	var grass: Array[Transform3D] = []
	for entry: Dictionary in layout:
		if entry.kind != Prop.GRASS:
			continue
		var position: Vector3 = entry["position"]
		var size: float = entry["size"]
		var yaw: float = entry["yaw"]
		grass.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), position - Vector3.UP * 0.055))
	if not grass.is_empty():
		_add_grass(props, grass)
	return -1


func _add_resource(parent: Node3D, entry: Dictionary) -> void:
	var kind: Prop = entry["kind"]
	var id: int = entry["id"]
	if entry.has("matures_at"):
		_add_sapling(parent, entry)
		return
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
	prop.remaining_changed.connect(_remember.bind(entry))
	var collider := CollisionShape3D.new()
	if kind == Prop.TREE:
		var palm: bool = entry["palm"]
		prop.amount = roundi(lerpf(4.0, 16.0, size_factor))
		prop.standing = _visual(_tree_mesh(entry))
		prop.standing.name = "StandingTree"
		prop.grow_fruit(entry.fruit, int(entry.get("picked", 0)))
		prop.crop_changed.connect(_record_crop.bind(entry))
		prop.fruit_dropped.connect(_drop_fruit)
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
		if entry.fruit == "banana":
			# Fit the narrow stalk so it doesn't cover the bunches.
			trunk.radius = 0.16
			collider.position.x = 0.0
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
		var detail := _visual(_meshes.fiber if kind == Prop.FIBER else _meshes.loose_stones)
		detail.visibility_range_end = 50.0
		detail.visibility_range_end_margin = 6.0
		prop.add_child(detail)
		var pickup := SphereShape3D.new()
		pickup.radius = 0.42 if kind == Prop.FIBER else 0.33
		collider.position.y = 0.36 if kind == Prop.FIBER else 0.18
		collider.shape = pickup
	prop.hit_shape = collider
	prop.add_child(collider)
	parent.add_child(prop)


func _tree_mesh(entry: Dictionary) -> Mesh:
	if entry.fruit == "banana":
		return _meshes.banana
	if entry.fruit == "apple":
		return _meshes.apple
	return _meshes.palm if entry.palm else _meshes.coastal_tree


func _drop_fruit(item: String, start: Vector3, base: Vector3, index: int) -> void:
	var landing := base
	for attempt in range(12):
		var dir := Vector3.RIGHT.rotated(Vector3.UP, index * TAU / 3.0 + attempt * 0.49)
		var point := base + dir * (1.08 if attempt < 6 else 0.73)
		point.y = _height_at.call(point.x, point.z)
		if point.y >= 0.18 and absf(base.y - point.y) < 0.72 and _vacant(point, 0.20, 0.94):
			landing = point
			break
	landing.y += 0.12 if item == "apple" else 0.16
	FruitPickup.new().drop(_drops, item, start, landing)


func _record_crop(mask: int, entry: Dictionary) -> void:
	entry.picked = mask
	entry.ripens_at = _clock + RIPEN_SECONDS
	_ripening[entry.id] = entry


func _clear_crop(entry: Dictionary) -> void:
	entry.erase("picked")
	entry.erase("ripens_at")
	_ripening.erase(entry.id)


func _remember(remaining: int, entry: Dictionary) -> void:
	_remaining_by_id[entry.id] = remaining
	if remaining == 0:
		_clear_crop(entry)
		entry.due = _clock + (3.0 if entry.get("planted", false) else RENEW_SECONDS[entry.kind])
		_pending[entry.id] = entry


func elapsed() -> float:
	return _clock


# Only depleted resources and saplings have deadlines. The layout survives streaming.
func advance(delta: float, chunks: Dictionary, building_key: Variant = null) -> void:
	var prior := floori(_clock)
	_clock += delta
	if prior == floori(_clock):
		return
	for id: int in _ripening.keys():
		var entry := _ripening[id]
		# Wait for partially populated tiles before refreshing their fruit meshes.
		if entry.key != building_key and _clock >= entry.ripens_at:
			_clear_crop(entry)
			if chunks.has(entry.key):
				var tree := chunks[entry.key].get_node_or_null("IslandPopulation/Tree_%d" % id) as IslandResource
				if tree:
					tree.ripen()
	if _pending.is_empty():
		return
	var budget := 8
	for id: int in _pending.keys():
		if budget <= 0:
			break
		var entry: Dictionary = _pending[id]
		if _clock < entry.due or not chunks.has(entry.key):
			continue
		var props: Node3D = chunks[entry.key].get_node("IslandPopulation")
		if entry.has("matures_at"):
			var sapling := props.get_node("Sapling_%d" % id) as Node3D
			if _clock < entry.matures_at:
				sapling.scale = _young_scale(entry)
				entry.due = minf(entry.matures_at, _clock + 3.0)
				continue
			budget -= 1
			if not _clear(sapling.global_position, 1.12, chunks, id):
				entry.due = _clock + 5.0
				continue
			sapling.queue_free()
			entry.erase("matures_at")
		else:
			var stump := props.get_node_or_null("Tree_%d" % id)
			# A planted tree is replaced by planting its seeds. Do not multiply
			# permanent wild populations every time a player harvests an orchard.
			if entry.get("planted", false):
				if stump:
					stump.queue_free()
				_layout[entry.key].erase(entry)
				_remaining_by_id.erase(id)
				_pending.erase(id)
				continue
			budget -= 1
			if not _relocate(entry, chunks):
				entry.due = _clock + 8.0
				continue
			if stump:
				props.remove_child(stump)
				stump.queue_free()
			props = _get_props(entry.key, chunks[entry.key])
		_remaining_by_id.erase(id)
		_pending.erase(id)
		entry.erase("due")
		_add_resource(props, entry)


func _relocate(entry: Dictionary, chunks: Dictionary) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([entry.id, floori(entry.due)])
	var chunk: Node3D = chunks[entry.key]
	var old := chunk.to_global(entry.position)
	var island: Vector4 = _islands[entry.island]
	var radius := 0.42
	if entry.kind == Prop.TREE:
		radius = 1.3 if entry.island > 0 else 0.58
	elif entry.kind in [Prop.MINEABLE_ROCK, Prop.BOULDER]:
		radius = maxf(0.52, 0.72 * entry.size)
	for attempt in range(24):
		var distance := rng.randf_range(0.95, minf(13.0, island.w * 0.88))
		var point := old + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * distance

		# Try the rest of this island if construction occupies the original area.
		if attempt >= 16:
			var offset := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.86
			point = Vector3(island.x + offset.x * island.z, 0, island.y + offset.y * island.w)
		var key := Vector2i(floori(point.x / _extent), floori(point.z / _extent))
		if not chunks.has(key) or point.distance_squared_to(Vector3(old.x, point.y, old.z)) < 0.81:
			continue
		var unit := (Vector2(point.x, point.z) - Vector2(island.x, island.y)) / Vector2(island.z, island.w)
		if unit.length_squared() > 0.90 or (unit.x > 0.63 and absf(unit.y) < 0.14):
			continue
		if island.z > 45.0 and unit.length_squared() < 0.23 * 0.23:
			continue
		point.y = _height_at.call(point.x, point.z)
		if not _clear(point, radius, chunks):
			continue
		if key != entry.key:
			_layout[entry.key].erase(entry)
			entry.key = key
			_layout.get_or_add(key, []).append(entry)
		entry.moved = true
		entry.position = chunks[key].to_local(point)
		entry.yaw = rng.randf() * TAU
		return true
	return false


func _clear(point: Vector3, radius: float, chunks: Dictionary, ignore_id := -1) -> bool:
	if point.y < 0.28 or _geography.in_entrance(Vector2(point.x, point.z)):
		return false
	for axis: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var p := Vector2(point.x, point.z) + axis * minf(0.68, radius)
		var h: float = _height_at.call(p.x, p.y)
		if h < 0.08 or absf(h - point.y) > 0.49:
			return false
	# Check the actual footprint, including bases, the player and nearby rocks.
	# Only the terrain itself may overlap. Keep a buffer for young trees too.
	for id: int in _pending:
		var other: Dictionary = _pending[id]
		if id != ignore_id and other.has("matures_at") and chunks.has(other.key):
			var position: Vector3 = chunks[other.key].to_global(other.position)
			var gap := point.distance_to(position)
			if gap < radius + 0.85:
				return false
	return _vacant(point, radius, 5.0)


func _vacant(point: Vector3, radius: float, height: float) -> bool:
	var excluded: Array[RID] = []
	for chunk: StaticBody3D in _drops.get_tree().get_nodes_in_group("island_ground"):
		excluded.append(chunk.get_rid())
	var query := PhysicsShapeQueryParameters3D.new()
	var footprint := CylinderShape3D.new()
	footprint.radius = radius
	footprint.height = height
	query.shape = footprint
	query.transform.origin = point + Vector3.UP * (height * 0.5 - 0.42)
	query.exclude = excluded
	return _drops.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func plant(fruit: String, point: Vector3, key: Vector2i, chunks: Dictionary) -> bool:
	if not Catalog.FRUITS.has(fruit):
		return false
	point.y = _height_at.call(point.x, point.z)
	if not _clear(point, 1.55, chunks):
		return false
	var chunk: Node3D = chunks[key]
	var props := _get_props(key, chunk)
	var entry := {"id": _next_id, "kind": Prop.TREE, "key": key, "position": chunk.to_local(point),
		"size": 1.0, "yaw": _next_id * 2.4, "palm": fruit == "coconut", "fruit": fruit,
		"planted": true, "matures_at": _clock + GROW_SECONDS, "due": _clock + 3.0}
	_next_id += 1
	_layout[key].append(entry)
	_pending[entry.id] = entry
	_add_sapling(props, entry)
	return true


# The seed recreates the original forest. Keep only changes, including
# entries on distant islands whose scene nodes no longer exist.
func snapshot() -> Dictionary:
	var changes := []
	for entries: Array in _layout.values():
		for entry: Dictionary in entries:
			var id: int = entry.id
			if not (_remaining_by_id.has(id) or entry.has("picked") or entry.has("moved") or entry.has("planted")):
				continue
			var point: Vector3 = entry.position
			var change := {"id": id, "chunk": [entry.key.x, entry.key.y], "pos": [point.x, point.y, point.z], "yaw": entry.yaw}
			if entry.has("planted"):
				change.planted = entry.fruit
			if _remaining_by_id.has(id):
				change.hits = _remaining_by_id[id]
			for field in ["matures_at", "due", "picked", "ripens_at", "moved"]:
				if entry.has(field):
					change[field] = entry[field]
			changes.append(change)
	var fruit := []
	for drop: FruitPickup in _drops.get_children():
		if not drop.is_queued_for_deletion():
			fruit.append(drop.snapshot())
	return {"clock": _clock, "next_id": _next_id, "changes": changes, "fallen": fruit}


func restore(data: Dictionary) -> void:
	_clock = data.clock
	_next_id = maxi(_next_id, int(data.next_id))
	var wild := {}
	for entries: Array in _layout.values():
		for entry: Dictionary in entries:
			if entry.kind != Prop.GRASS:
				wild[entry.id] = entry
	for change: Dictionary in data.changes:
		var id := int(change.id)
		var key := Vector2i(change.chunk[0], change.chunk[1])
		var entry: Dictionary
		if change.has("planted"):
			entry = {"id": id, "kind": Prop.TREE, "size": 1.0, "planted": true,
				"fruit": change.planted, "palm": change.planted == "coconut"}
		else:
			if not wild.has(id):
				continue
			entry = wild[id]
			_layout[entry.key].erase(entry)
		entry.key = key
		entry.position = Vector3(change.pos[0], change.pos[1], change.pos[2])
		entry.yaw = change.yaw
		_layout.get_or_add(key, []).append(entry)
		if change.has("hits"):
			_remaining_by_id[id] = int(change.hits)
		for field in ["matures_at", "due", "picked", "ripens_at", "moved"]:
			if change.has(field):
				entry[field] = change[field]
		if entry.has("due"):
			_pending[id] = entry
		if entry.has("ripens_at"):
			_ripening[id] = entry
	for record: Dictionary in data.fallen:
		var point := Vector3(record.pos[0], record.pos[1], record.pos[2])
		FruitPickup.new().drop(_drops, record.item, point, point, record.lifetime)


func _get_props(key: Vector2i, chunk: Node3D) -> Node3D:
	var props := chunk.get_node_or_null("IslandPopulation") as Node3D
	if not props:
		props = Node3D.new()
		props.name = "IslandPopulation"
		chunk.add_child(props)
		if not _layout.has(key):
			_layout[key] = []
	return props


func _young_scale(entry: Dictionary) -> Vector3:
	var t := 1.0 - (float(entry.matures_at) - _clock) / GROW_SECONDS
	return Vector3.ONE * lerpf(0.16, 0.85, smoothstep(0.0, 1.0, t))


func _add_sapling(props: Node3D, entry: Dictionary) -> void:
	var sapling := _visual(_tree_mesh(entry))
	sapling.name = "Sapling_%d" % entry.id
	sapling.position = entry.position
	sapling.rotation.y = entry.yaw
	sapling.scale = _young_scale(entry)
	sapling.add_to_group("saplings")
	props.add_child(sapling)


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
	ground_cover.visibility_range_end = 80.0
	ground_cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground_cover.extra_cull_margin = 0.20
	parent.add_child(ground_cover)
