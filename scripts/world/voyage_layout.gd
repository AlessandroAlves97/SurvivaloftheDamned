extends RefCounted

## Zero is the pre-seed map. Never change the random sequence for an existing
## generation without retaining its implementation for previously saved voyages.
const GENERATION := 5
const Harbor := preload("res://scripts/world/harbor_site.gd")
const CHUNK_SIZE := 64.0
const CAVE_RANGES := [Vector2(24, 58), Vector2(74, 131), Vector2(143, 292)]
const CAVE_DEPTHS := [Vector2(15.5, 22), Vector2(30, 46), Vector2(56, 78)]
const Relief := preload("res://scripts/world/island_relief.gd")
const Waters := preload("res://scripts/world/apex_waters.gd")

var generation: int
var angle := 0.0
var caldera := Vector2(-170, -113)
var world_seed: int
var caves_by_tile: Dictionary[Vector2i, Array] = {}
var islands: Array[Vector4] = Relief.ISLANDS.duplicate()
var sites := Waters.CENTERS.duplicate()
var wreck := Vector2(-4, -51)
var kelp_bank := Vector2(-49, -31)
var harbors: Array[Harbor] = []
var land_caves: Array[Dictionary] = []
var land_by_tile: Dictionary[Vector2i, Array] = {}
var caves: Array[Dictionary] = []


func _init(value: int, passages: Array[Dictionary], version := GENERATION) -> void:
	world_seed = value
	# Map 3 uses exactly the same positions and deposit IDs as map 2.
	generation = maxi(3, version) if version >= 2 and value != 0 else 1
	if generation >= 2:
		_generate()
		return
	caves = passages.duplicate(true)
	if value == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = value ^ 63269
	# The approach to the wreck is always north, within a first dive.
	wreck = Vector2(rng.randf_range(-16, 7), rng.randf_range(-61, -49))
	for cave in caves:
		cave.pos += Vector2.from_angle(rng.randf() * TAU) * 2.5
		cave.yaw_deg += rng.randf_range(-25, 25)
		cave.width *= rng.randf_range(0.96, 1.16)
		cave.floor_y -= rng.randf_range(0, 3)

	kelp_bank += Vector2(rng.randf_range(-9, 7), rng.randf_range(-10, 9))

	rng.seed = value ^ 29871
	# Offset away from the shallows. No overlap with islands or the rift.
	sites[Waters.WHITE] += Vector2(rng.randf_range(24, 83), -rng.randf_range(0, 54))
	sites[Waters.HAMMER] += Vector2(-rng.randf_range(6, 71), rng.randf_range(8, 64))

	rng.seed = value ^ 89645
	# Keep the teaching islet and the first accessible coconut tree.
	for i in range(1, islands.size()):
		var island := islands[i]
		var spread := 14.0 if i < 4 else 31.0
		var offset := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6, spread)
		island.x += offset.x
		island.y += offset.y
		island.z = maxf(26 if i == 3 else 0, island.z * rng.randf_range(0.86, 1.1))
		island.w *= rng.randf_range(0.87, 1.13)
		if i == 5:
			# Preserve a sailing channel south of the eastern island, even at max radius.
			island.y = maxf(166.0, island.y)
		islands[i] = island
	# Break the outer shores into two small archipelagos.
	for i in [4, 5]:
		var main := islands[i]
		var radius := rng.randf_range(5.5, 10.5)
		var shift := main.z + radius + rng.randf_range(19, 35)
		islands.append(Vector4(main.x + shift * (1 if i == 4 else -1),
			main.y + rng.randf_range(-16, 16), radius, radius * 0.85))


# Generate the large features before resolving the smaller ones. Separate
# streams keep the coastlines independent of the contents of the caverns.
func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 73491
	angle = rng.randf_range(-PI, PI)
	wreck = Vector2.from_angle(angle + rng.randf_range(-1.96, -1.17)) * rng.randf_range(47, 68)
	kelp_bank = Vector2.from_angle(angle + rng.randf_range(-2.98, -2.65)) * rng.randf_range(49, 68)
	caldera = Vector2.from_angle(angle + rng.randf_range(-2.72, -2.28)) * rng.randf_range(177, 222)
	var boss_angle := rng.randf() * TAU
	sites[Waters.WHITE] = Vector2.from_angle(boss_angle) * rng.randf_range(351, 411)
	sites[Waters.HAMMER] = Vector2.from_angle(boss_angle + PI + rng.randf_range(-0.68, 0.68)) * rng.randf_range(351, 411)

	islands.clear()
	var count := rng.randi_range(7, 10)
	for i in count:
		var radius := rng.randf_range(5.5, 15.0)
		if i == 0:
			radius = rng.randf_range(5.4, 10.0)
		elif i < 3:
			radius = rng.randf_range(35.0, 58.0)
		elif i < 5:
			radius = rng.randf_range(16.0, 30.0)
		var aspect := rng.randf_range(0.74, 1.0)
		for attempt in 256:
			var dist := rng.randf_range(59, 77) if i == 0 else rng.randf_range(85 + radius, 267)
			var point := Vector2.from_angle(rng.randf() * TAU) * dist
			if not _clear_site(point, radius + 9.0):
				continue
			islands.append(Vector4(point.x, point.y, radius, radius * aspect))
			break

	rng.seed = world_seed ^ 26549
	for i in rng.randi_range(10, 14):
		var tier := 0 if i < 3 else (1 if i < 7 else 2)
		for attempt in range(150):
			var dist := rng.randf_range(CAVE_RANGES[tier].x, CAVE_RANGES[tier].y)
			var point := Vector2.from_angle(rng.randf() * TAU) * dist
			var length := rng.randf_range(13, 19) + tier * 3.0
			var reach := length * 0.5 + 8.0
			if not _clear_site(point, reach):
				continue
			var floor_y := -rng.randf_range(CAVE_DEPTHS[tier].x, CAVE_DEPTHS[tier].y)
			var cave := {"id": i, "pos": point, "length": length, "tier": tier, "floor_y": floor_y,
				"yaw": rng.randf_range(-PI, PI), "width": rng.randf_range(6.2, 8.6),
				"height": rng.randf_range(4.6, 6.3), "bend": rng.randf_range(-1.6, 1.6),
				"seed": rng.randi(), "reach": reach}
			caves.append(cave)
			_index(cave, caves_by_tile, reach + 10.0)
			break

	if generation < 4:
		return
	rng.seed = world_seed ^ 492137
	for i in islands.size():
		var island := islands[i]
		if island.z < 35.0:
			continue
		var center := Vector2(island.x, island.y) + Vector2.from_angle(rng.randf()*TAU)*1.8
		var tunnel := {"dry": true, "id": 1000+i, "pos": center, "length": rng.randf_range(10, 13),
			"floor_y": 2.65, "height": rng.randf_range(3.45, 3.95), "bend": rng.randf_range(-0.8,0.8),
			"yaw": rng.randf_range(-PI, PI), "seed": rng.randi(), "reach": 21.0}
		land_caves.append(tunnel)
		_index(tunnel, land_by_tile, 23.0)
	if generation >= 5:
		_plan_harbors()


func _plan_harbors() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ 873496
	# The two largest islands have a central tunnel. Always leave one for a base.
	if land_caves.size() >= 2:
		var tunnel: Dictionary = land_caves[rng.randi_range(0, land_caves.size()-1)]
		var i := int(tunnel.id)-1000
		var direction: float = tunnel.yaw + (PI/2 if rng.randf() < 0.5 else -PI/2)
		harbors.append(Harbor.new(i, islands[i], direction, rng.randf() < 0.5))
	# A second port fits on a broad secondary island in some archipelagos.
	for j in islands.size():
		var shape := islands[j]
		if shape.z >= 26 and shape.z < 35 and shape.w >= 22:
			var heading := PI/2 if rng.randf() < 0.5 else -PI/2
			harbors.append(Harbor.new(j, shape, heading, harbors.is_empty() or not harbors[0].mirrored))
			break


func reserved(point: Vector2) -> bool:
	if in_entrance(point):
		return true
	for site in harbors:
		if site.reserved(point):
			return true
	return false


func village_island(point: Vector2) -> bool:
	for site in harbors:
		if site.protected_land(point):
			return true
	return false


static func _index(cave: Dictionary, tiles: Dictionary, radius: float) -> void:
	var extent := Vector2.ONE * radius
	var first := Vector2i(((cave.pos - extent) / CHUNK_SIZE).floor())
	var last := Vector2i(((cave.pos + extent) / CHUNK_SIZE).floor())
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var key := Vector2i(x, y)
			if not tiles.has(key):
				tiles[key] = []
			tiles[key].append(cave)


func in_entrance(point: Vector2) -> bool:
	for cave in land_caves:
		var p: Vector2 = (point - cave.pos).rotated(cave.yaw)
		var distance: float = absf(p.y) - cave.length * 0.5
		if absf(p.x) < 6.8 and distance > -3.2 and distance < 11.5:
			return true
	return false


func in_passage(point: Vector2) -> bool:
	for cave: Dictionary in caves_by_tile.get(Vector2i((point / CHUNK_SIZE).floor()), []):
		if point.distance_to(cave.pos) < cave.reach:
			return true
	return false


func _clear_site(point: Vector2, radius: float) -> bool:
	if point.distance_to(wreck) < radius + 17 or point.distance_to(kelp_bank) < radius + 19:
		return false
	if point.distance_to(caldera) < radius + 32 or sqrt(Waters.nearest_squared(point, sites)) < Waters.CLEAR_RADIUS + radius * 2.0:
		return false
	var local := point.rotated(-angle)
	if local.y > -152 - radius and local.y < 46 + radius and absf(local.x - (124.0 + local.y * 0.13)) < 33 + radius:
		return false
	for island in islands:
		if point.distance_to(Vector2(island.x, island.y)) < island.z + radius + 12.0:
			return false
	for cave in caves:
		if point.distance_to(cave.pos) < radius + cave.reach + 4.0:
			return false
	return true
