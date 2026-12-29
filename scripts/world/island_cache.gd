extends RefCounted

const Chest := preload("res://scripts/structures/storage_chest.gd")
const CACHE := preload("res://scenes/structures/starter_storage_chest.tscn")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const COMPASS_CHANCE := 0.60


# Keep them outside the streamed chunks so unloading a chunk never resets loot or damage.
static func place(camps: Node3D, index: int, island: Vector4, occupied: PackedVector2Array, height_at: Callable, world_seed: int, geography: RefCounted) -> void:
	var center := Vector2(island.x, island.y)
	var radii := Vector2(island.z, island.w)
	var best := Vector3.ZERO
	var best_score := -INF
	for i in range(96):
		var angle := (i % 24) * TAU / 24.0
		var point := center - center.normalized().rotated(angle) * radii * (0.80 - floorf(i / 24.0) * 0.12)
		var y: float = height_at.call(point.x, point.y)
		if y < 0.48 or geography.in_entrance(point):
			continue
		var gap := 3.4
		for other in occupied:
			gap = minf(gap, point.distance_to(other))
		var slope := 0.0
		for offset: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var edge := point + offset * 0.53
			slope = maxf(slope, absf(y - float(height_at.call(edge.x, edge.y))))
		var score := gap - 5.0 * slope + cos(angle) * 0.7 - 0.2 * y
		if score > best_score:
			best_score = score
			best = Vector3(point.x, y, point.y)
	if best_score == -INF:
		return
	var site := Node3D.new()
	site.name = "CastawayCamp%d" % index
	site.position = best
	site.rotation.y = atan2(best.x - center.x, best.z - center.y)
	camps.add_child(site)
	var chest := CACHE.instantiate() as Chest
	chest.name = "IslandChest"
	chest.is_starter = false
	chest.add_to_group("island_cache")
	site.add_child(chest)
	if index == 1:
		chest.store("clay", 1)
	else:
		chest.store("fiber", 2)
	chest.store("stone", 1)
	var loot := RandomNumberGenerator.new()
	loot.seed = world_seed ^ (3547 * index)
	if index != 1 and loot.randf() < COMPASS_CHANCE:
		chest.store("compass", 1)
	_marker(site)
	for visual: Node in site.find_children("*", "GeometryInstance3D", true, false):
		visual.visibility_range_end = 85.0


static func _marker(site: Node3D) -> void:
	# A snapped spar, two old floorboards and a frayed orange pennant above the grass.
	var pole := Vector3(-0.62, 0, -0.18)
	Meshes.shaft(site, pole + Vector3.DOWN * 0.54, pole + Vector3.UP * 2.15, 0.044, Meshes.wood)
	for i in range(2):
		Meshes.box(site, Vector3(1.26, 0.12, 0.34), Meshes.wood, Vector3(0, -0.065, i * 0.36 - 0.18)).rotation.y = i * 0.06
	var cloth := Meshes.material(Color("e65a2c"))
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var x := i * 0.115
		var a := pole + Vector3(x, 2.04 - x * 0.23, sin(x * 9.0) * 0.085)
		var b := pole + Vector3(x + 0.115, 2.04 - (x + 0.115) * 0.23, sin((x + 0.115) * 9.0) * 0.085)
		var c := a + Vector3.DOWN * (0.42 - x * 0.54)
		var d := b + Vector3.DOWN * (0.36 - x * 0.54)
		for point: Vector3 in [a,b,c,c,b,d]:
			surface.add_vertex(point)
	surface.generate_normals()
	Meshes.part(site, surface.commit(), cloth, Vector3.ZERO)
