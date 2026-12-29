extends Node3D

const Waters := preload("res://scripts/world/apex_waters.gd")

## The same patch of sea always has the same resident. Outside the active
## bubble only wounds and respawn deadlines need space in the save.
const Shark := preload("res://scripts/creatures/great_white_shark.gd")
const SHARK_SCENE := preload("res://scenes/creatures/great_white_shark.tscn")
const CELL := 39.0
const LAYER := 39.0
const LOAD_RADIUS := 56.0
const LEAVE_RADIUS := 71.0
const RETURN_SECONDS := 900.0

var active: Dictionary[String, Shark] = {}
var wounds := {}
var respawns := {}
@onready var world := get_parent()


func _defeated(id: String) -> void:
	active.erase(id)
	wounds.erase(id)
	respawns[id] = world.elapsed + RETURN_SECONDS


func create(id: String, species: Shark.Species, apex: bool) -> Shark:
	var shark := SHARK_SCENE.instantiate() as Shark
	shark.species = species
	shark.apex = apex
	shark.territory = id
	shark.water_level = world.water_level
	shark.defeated.connect(_defeated)
	shark.lunging.connect(world.soundscape.lunge)
	add_child(shark)
	active[id] = shark
	return shark


func _retire(shark: Shark) -> void:
	if shark.health < shark.max_health:
		wounds[shark.territory] = shark.health
	active.erase(shark.territory)
	shark.queue_free()


# A nearby sector takes precedence over a distant patrol, never over combat.
# The margin keeps the two sectors from trading places on every refresh.
func _make_room(focus: Vector3, incoming_distance: float) -> bool:
	if active.size() < world.shark_count:
		return true
	var farthest: Shark
	var distance := incoming_distance + 11.0
	for resident: Shark in active.values():
		if resident.apex or resident.state != Shark.SharkState.PATROL_DEEP:
			continue
		if focus.distance_squared_to(resident.global_position) < 36.0 * 36.0:
			continue
		var d := focus.distance_to(resident.patrol_center)
		if d > distance:
			farthest = resident
			distance = d
	if not farthest:
		return false
	_retire(farthest)
	return true


func refresh() -> void:
	var focus: Vector3 = world.player.global_position
	for id: String in active.keys():
		var shark := active[id]
		if not is_instance_valid(shark) or shark.is_queued_for_deletion():
			active.erase(id)
		elif shark.apex:
			var home := Vector2(shark.patrol_center.x, shark.patrol_center.z)
			if home.distance_to(Vector2(focus.x, focus.z)) > Waters.LEAVE_RADIUS:
				_retire(shark)
		elif focus.distance_squared_to(shark.global_position) > LEAVE_RADIUS * LEAVE_RADIUS or _inside_territory(shark.global_position):
			_retire(shark)
	for id: String in respawns.keys():
		if world.elapsed >= respawns[id]:
			respawns.erase(id)
	_load_boss(Vector2(focus.x, focus.z))
	# The nearest cell comes first, so nearby sharks always have a place.
	var cell := Vector3i(roundi(focus.x / CELL), maxi(0, roundi((world.water_level - focus.y - 14.0) / LAYER)), roundi(focus.z / CELL))
	var candidates: Array[Vector3i] = []
	for y in range(maxi(0, cell.y - 1), cell.y + 2):
		for z in range(cell.z - 1, cell.z + 2):
			for x in range(cell.x - 1, cell.x + 2):
				var key := Vector3i(x, y, z)
				if active.has(str(key)) or respawns.has(str(key)):
					continue
				if _center(key).distance_squared_to(focus) <= LOAD_RADIUS * LOAD_RADIUS:
					candidates.append(key)
	candidates.sort_custom(func(a: Vector3i, b: Vector3i) -> bool:
		return _center(a).distance_squared_to(focus) < _center(b).distance_squared_to(focus))
	for key in candidates:
		_populate(key)


func _inside_territory(point: Vector3) -> bool:
	return Waters.nearest_squared(Vector2(point.x, point.z), world.sea_floor.layout.sites) <= Waters.TERRITORY * Waters.TERRITORY


func _load_boss(focus: Vector2) -> void:
	for id: String in world.sea_floor.layout.sites:
		var site: Vector2 = world.sea_floor.layout.sites[id]
		if active.has(id) or respawns.has(id) or focus.distance_to(site) > Waters.LOAD_RADIUS:
			continue
		var center := Vector3(site.x, world.water_level - 14.0, site.y)
		# Spawn on a tangent to the approach, never directly over a returning diver.
		var start := (site - focus).angle() + PI * 0.5
		var offset := Vector3(cos(start), 0, sin(start)) * Waters.PATROL
		var species := Shark.Species.WHITE if id == Waters.WHITE else Shark.Species.HAMMERHEAD
		if _make_room(world.player.global_position, 0.0):
			_spawn(id, species, true, center + offset, Waters.PATROL, center)


func _spawn(id: String, species: Shark.Species, apex: bool, pos: Vector3, radius: float, center: Vector3) -> void:
	var shark := create(id, species, apex)
	shark.setup_shark(pos, radius, pos.y, center)
	shark.rotation.y = -shark._orbit_angle + (PI if shark._orbit_dir > 0 else 0.0)
	if wounds.has(id):
		shark.vitals.restore(wounds[id])
		wounds.erase(id)


func _center(cell: Vector3i) -> Vector3:
	return Vector3(cell.x * CELL, world.water_level - 14.0 - cell.y * LAYER, cell.z * CELL)


func _populate(cell: Vector3i) -> void:
	var center := _center(cell)
	if Waters.nearest_squared(Vector2(center.x, center.z), world.sea_floor.layout.sites) < Waters.CLEAR_RADIUS * Waters.CLEAR_RADIUS:
		return
	var floor_node: Node = world.sea_floor
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("offshore:" + str(cell)) ^ world.sea_floor.world_seed
	var species := Shark.Species.HAMMERHEAD if rng.randf() < 0.44 else Shark.Species.WHITE
	if world.sea_floor.layout.generation == 1 and cell == Vector3i.ZERO:
		species = Shark.Species.WHITE
	elif world.sea_floor.layout.generation == 1 and cell == Vector3i(0, 0, -1):
		species = Shark.Species.HAMMERHEAD
	var radius := rng.randf_range(9.0, 15.0)
	var start := rng.randf() * TAU
	var depth := center.y + rng.randf_range(-5.0, 5.0)
	# Try the other side of the patrol if the first point falls on an island.
	for attempt in 5:
		var offset := Vector2.from_angle(start + attempt * TAU / 5.0) * radius
		var point := Vector2(center.x, center.z) + offset
		if not floor_node.has_terrain_at(point):
			continue
		var bottom: float = floor_node.get_swim_floor(point.x, point.y) + 2.8
		if bottom > minf(world.water_level - 3.0, center.y + 12.0):
			continue
		var pos := Vector3(point.x, maxf(depth, bottom), point.y)
		var focus: Vector3 = world.player.global_position
		var distance := pos.distance_squared_to(focus)
		if distance < 8.0 * 8.0 or distance > (LEAVE_RADIUS - 2.0) * (LEAVE_RADIUS - 2.0):
			continue
		if not _make_room(focus, focus.distance_to(center)):
			return
		_spawn(str(cell), species, false, pos, radius, center)
		return
