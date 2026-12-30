extends Node3D

const CavernCut := preload("res://scripts/world/cavern_cut.gd")
const Waters := preload("res://scripts/world/apex_waters.gd")

const SEAFLOOR_SHADER := preload("res://shaders/seafloor.gdshader")
const IslandRelief := preload("res://scripts/world/island_relief.gd")
const CoralHabitat := preload("res://scripts/world/coral_habitat.gd")
const IslandPopulation := preload("res://scripts/world/island_population.gd")
const Layout := preload("res://scripts/world/voyage_layout.gd")
const CHUNK_SIZE := Layout.CHUNK_SIZE
const GRID_STEP := 2.0
const CELLS := 32
const STRIDE := CELLS + 3
const VIEW_RADIUS := 2
const STREAM_MARGIN := 6.0

var _noise := FastNoiseLite.new()
var _corals := CoralHabitat.new()
var caverns := preload("res://scripts/world/seabed_caverns.gd").new()
var _island_population := IslandPopulation.new()
var _material := ShaderMaterial.new()
var _layout: Layout
var _chunks: Dictionary[Vector2i, StaticBody3D] = {}
var _heights: Dictionary[Vector2i, PackedFloat32Array] = {}
var _pending: Array[Vector2i] = []
# Only the tile at the head of the queue may have partial work.
var _rows := PackedFloat32Array()
var _building: StaticBody3D
var _resource_index := 0
var _center := Vector2i(0x3fffffff, 0x3fffffff)


func initialize(layout: Layout, camps: Node3D, voyage: Dictionary = {}) -> void:
	_layout = layout
	_noise.seed = 420891 ^ layout.world_seed
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.028
	_noise.fractal_octaves = 3
	# Anchor each gallery below the local seabed, including the abyssal slope.
	if layout.generation >= 2:
		for cave in layout.caves:
			var seabed := _sample_height(cave.pos, layout.islands, false)
			cave.floor_y = seabed - cave.height - 3.9
	_material.shader = SEAFLOOR_SHADER
	_material.set_shader_parameter("caldera_center", _layout.caldera)
	_island_population.initialize(CHUNK_SIZE, height_at, camps, layout)
	var start := Vector3.ZERO
	if not voyage.is_empty():
		_island_population.restore(voyage.islands)
		caverns.changes = voyage.get("deposits", {}).duplicate(true)
		var pos: Array = voyage.player.pos
		start = Vector3(pos[0], pos[1], pos[2])
	# Build collisions around the saved player before the first physics step.
	var origin := _chunk_at(Vector2(start.x, start.z))
	for z in range(-1, 2):
		for x in range(-1, 2):
			_build_chunk(origin + Vector2i(x, z))
	update_focus(start)


func _physics_process(delta: float) -> void:
	_island_population.advance(delta, _chunks, _pending.front() if _building else null)


func plant_tree(fruit: String, point: Vector3) -> bool:
	var key := _chunk_at(Vector2(point.x, point.z))
	return _chunks.has(key) and _island_population.plant(fruit, point, key, _chunks)


func set_daylight(daylight: float) -> void:
	_material.set_shader_parameter("daylight", daylight)


func update_focus(world_position: Vector3) -> void:
	var focus := Vector2(world_position.x, world_position.z)
	var center: Vector2i = _chunk_at(focus)
	if center != _center and _chunks.has(_center):
		var drift: Vector2 = (focus - (Vector2(_center) + Vector2(0.5, 0.5)) * CHUNK_SIZE).abs()
		if maxf(drift.x, drift.y) < CHUNK_SIZE * 0.5 + STREAM_MARGIN:
			center = _center
	if center != _center:
		_center = center
		if _building:
			_building.queue_free()
			_heights.erase(_pending.front())
			_building = null
		_rows.clear()
		_resource_index = 0
		_pending.clear()
		for key: Vector2i in _chunks.keys():
			var offset: Vector2i = (key - _center).abs()
			if maxi(offset.x, offset.y) > VIEW_RADIUS:
				_chunks[key].queue_free()
				_chunks.erase(key)
				_heights.erase(key)
		if not _chunks.has(_center):
			_build_chunk(_center)
		# Generate the closest missing tiles first.
		for radius in range(1, VIEW_RADIUS + 1):
			for z in range(-radius, radius + 1):
				for x in range(-radius, radius + 1):
					var key := _center + Vector2i(x, z)
					if maxi(absi(x), absi(z)) == radius and not _chunks.has(key):
						_pending.append(key)
	if not _pending.is_empty():
		_stream_chunk(_pending.front())


func _stream_chunk(key: Vector2i) -> void:
	# Split the expensive noise samples and the dense forest over separate frames.
	if _rows.size() < STRIDE * STRIDE and not _building:
		_sample_rows(key, _rows, 12)
		return
	if not _building:
		_building = _mesh_chunk(key, _rows)
		_rows = PackedFloat32Array()
		return
	_resource_index = _island_population.populate_batch(_building, key, _resource_index, 18)
	if _resource_index < 0:
		# Publish only complete tiles so growing trees always have a matching node.
		_chunks[key] = _building
		_pending.pop_front()
		_building = null
		_resource_index = 0


func height_at(x: float, z: float) -> float:
	var world_xz := Vector2(x, z)
	var key: Vector2i = _chunk_at(world_xz)
	var grid: Vector2 = (world_xz - Vector2(key) * CHUNK_SIZE) / GRID_STEP
	var cell := Vector2i(clampi(floori(grid.x), 0, CELLS - 1), clampi(floori(grid.y), 0, CELLS - 1))
	var uv: Vector2 = grid - Vector2(cell)
	var h00: float
	var h10: float
	var h01: float
	var h11: float
	if _heights.has(key):
		var corner: int = (cell.y + 1) * STRIDE + cell.x + 1
		var heights: PackedFloat32Array = _heights[key]
		h00 = heights[corner]
		h10 = heights[corner + 1]
		h01 = heights[corner + STRIDE]
		h11 = heights[corner + STRIDE + 1]
	else:
		var base: Vector2 = Vector2(key) * CHUNK_SIZE + Vector2(cell) * GRID_STEP
		h00 = _sample_height(base)
		h10 = _sample_height(base + Vector2(GRID_STEP, 0.0))
		h01 = _sample_height(base + Vector2(0.0, GRID_STEP))
		h11 = _sample_height(base + Vector2(GRID_STEP, GRID_STEP))
	# Match the same diagonal used by the mesh and its collision.
	if uv.x + uv.y <= 1.0:
		return h00 + (h10 - h00) * uv.x + (h01 - h00) * uv.y
	return h11 + (h01 - h11) * (1.0 - uv.x) + (h10 - h11) * (1.0 - uv.y)


func trench_center(z: float) -> float:
	return 124.0 + sin(z * 0.023) * 13.0 + z * 0.13


func has_chunk_at(point: Vector2) -> bool:
	return _chunks.has(_chunk_at(point))


func _chunk_at(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / CHUNK_SIZE), floori(point.y / CHUNK_SIZE))


func _sample_height(point: Vector2, islands: Array[Vector4] = _layout.islands, cover := true) -> float:
	var x: float = point.x
	var z: float = point.y
	var rolling: float = _noise.get_noise_2d(x, z)
	var crags: float = _noise.get_noise_2d(x * 2.9 + 294.0, z * 2.9 - 110.0)
	var local := point.rotated(-_layout.angle) if _layout.generation >= 2 else point
	var bank_distance: float = (local * Vector2(0.90, 1.03)).length() + rolling * 12.0
	var shelf_drop: float = smoothstep(54.0, 89.0, bank_distance)
	var slope_drop: float = smoothstep(92.0, 154.0, bank_distance)
	var abyss_drop: float = smoothstep(172.0, 250.0, bank_distance)
	var height: float = -15.0 - 22.0 * shelf_drop - 31.0 * slope_drop - 44.0 * abyss_drop
	height += rolling * lerpf(6.0, 16.0, shelf_drop) + crags * lerpf(1.2, 5.4, slope_drop)
	height += sin(x * 0.16 + sin(z * 0.13) * 1.8) * (1.0 - abyss_drop) * 0.8

	if point.distance_squared_to(_layout.kelp_bank) < 41.0 * 41.0:
		var kelp_distance: float = ((point - _layout.kelp_bank) / Vector2(1.18, 0.90)).length()
		var kelp_bank: float = 1.0 - smoothstep(8.0, 34.0, kelp_distance)
		height = lerpf(height, -16.0 + rolling * 4.0 + crags * 1.7, kelp_bank)

	if local.y > -165.0 and local.y < 68.0:
		var trench_span: float = smoothstep(-165.0, -105.0, local.y) * (1.0 - smoothstep(3.0, 68.0, local.y))
		var trench_distance: float = absf(local.x - trench_center(local.y) + crags * 4.0)
		var shoulder: float = (1.0 - smoothstep(21.0, 43.0, trench_distance)) * trench_span
		var trench: float = (1.0 - smoothstep(5.0, 24.0, trench_distance)) * trench_span
		height -= 15.0 * shoulder + 38.0 * trench

	if point.distance_squared_to(_layout.caldera) < 76.0 * 76.0:
		var summit_offset: Vector2 = point - _layout.caldera
		var summit_distance: float = (summit_offset * Vector2(1.0, 1.10)).length()
		var caldera_mass: float = 1.0 - smoothstep(12.0, 76.0, summit_distance)
		var crater_bowl: float = 1.0 - smoothstep(7.0, 22.0, summit_distance)
		var breach: float = (1.0 - smoothstep(3.5, 12.0, absf(summit_offset.x + summit_offset.y * 0.27)))
		breach *= smoothstep(5.0, 21.0, summit_offset.y)
		var summit: float = -29.0 - crater_bowl * 22.0 - breach * 13.0 + rolling * 5.5 + crags * 2.5
		height = lerpf(height, summit, caldera_mass)

	if _layout.generation >= 2:
		# Offshore shelves and the rims of Apex basins can overlap the cave
		# apron. Finish the coast first so neither seals an entrance.
		height = Waters.basin_height(point, height, rolling, _layout.sites)
		height = IslandRelief.height_at(point, clampf(height, -142.0, -8.5), rolling, crags, islands)
		if cover:
			for cave: Dictionary in _layout.caves_by_tile.get(_chunk_at(point), []):
				var dist: float = point.distance_to(cave.pos)
				if dist > cave.reach + 6.0:
					continue
				# Retain the slope and folds, but keep solid rock above the vault.
				var shelf: float = cave.floor_y + cave.height + 3.9
				var local_y := shelf + clampf((height - shelf) * 0.4, -1.7, 2.8) + crags * 0.68
				var axis: Vector2 = (point - cave.pos).rotated(cave.yaw)
				var rim := Vector2(axis.x, absf(axis.y) - cave.length * 0.5).length()
				var erosion := 1.0 - smoothstep(1.0, cave.width * 0.97, rim + crags * 1.6)
				local_y -= erosion * maxf(0.0, local_y - shelf + 1.96)
				height = lerpf(local_y, height, smoothstep(cave.reach, cave.reach + 6.0, dist))
	elif point.length_squared() < 2500.0:
		for cave: Dictionary in _layout.caves:
			var cave_point: Vector2 = cave["pos"]
			var length: float = cave["length"]
			var blend: float = 1.0 - smoothstep(length * 0.57, length * 0.92, point.distance_to(cave_point))
			height = lerpf(height, float(cave["floor_y"]), blend)
	if point.distance_squared_to(_layout.wreck) < 17.0 * 17.0:
		var wreck_flat: float = 1.0 - smoothstep(8.0, 17.0, point.distance_to(_layout.wreck))
		height = lerpf(height, -23.0, wreck_flat)
	if _layout.generation >= 2:
		if _layout.land_by_tile.has(_chunk_at(point)):
			for cave: Dictionary in _layout.land_by_tile[_chunk_at(point)]:
				var p: Vector2 = (point - cave.pos).rotated(cave.yaw)
				var ridge := (1.0 - smoothstep(2.2, 13.5, absf(p.x) + rolling + 0.24*p.y)) * (1.0 - smoothstep(2.0, 6.5, absf(p.y) - cave.length*0.5 + 0.18*p.x))
				var crown: float = cave.floor_y + cave.height + 2.2 + crags * 1.3 + rolling * 0.63
				# Keep both approaches walkable even beside a tall hill.
				var approach := (1.0 - smoothstep(2.0, 7.5, absf(p.x))) * (1.0 - smoothstep(8.0, 14.0, absf(p.y)-cave.length*0.5))
				height = lerpf(height, minf(height, 3.51 + crags*0.27), approach)
				height = lerpf(height, maxf(height, crown), ridge)
		for site in _layout.harbors:
			height = site.grade(point, height)
		return height
	height = Waters.basin_height(point, height, rolling, _layout.sites)
	return IslandRelief.height_at(point, clampf(height, -142.0, -8.5), rolling, crags, islands)


func _build_chunk(key: Vector2i) -> void:
	var heights := PackedFloat32Array()
	_sample_rows(key, heights, STRIDE)
	var chunk := _mesh_chunk(key, heights)
	_island_population.populate(chunk, key)
	_chunks[key] = chunk


func _sample_rows(key: Vector2i, heights: PackedFloat32Array, count: int) -> void:
	var origin: Vector2 = Vector2(key) * CHUNK_SIZE
	@warning_ignore("integer_division")
	var start := heights.size() / STRIDE
	var end := mini(start + count, STRIDE)
	heights.resize(end * STRIDE)
	# Cull islands once per batch, including the one-vertex border for normals.
	var area := Rect2(origin, Vector2.ONE * CHUNK_SIZE).grow(GRID_STEP)
	var islands := IslandRelief.nearby(area, _layout.islands)
	for z in range(start, end):
		for x in range(STRIDE):
			heights[z * STRIDE + x] = _sample_height(origin + Vector2(x - 1, z - 1) * GRID_STEP, islands)


func _mesh_chunk(key: Vector2i, heights: PackedFloat32Array) -> StaticBody3D:
	var origin: Vector2 = Vector2(key) * CHUNK_SIZE
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var row: int = CELLS + 1
	vertices.resize(row * row)
	normals.resize(row * row)
	colors.resize(row * row)
	indices.resize(CELLS * CELLS * 6)
	for z in range(row):
		for x in range(row):
			var sample_index: int = (z + 1) * STRIDE + x + 1
			var vertex_index: int = z * row + x
			var vertex := Vector3(x * GRID_STEP, heights[sample_index], z * GRID_STEP)
			vertices[vertex_index] = vertex
			var turf: float = 0.0
			if vertex.y > 0.25:
				var point: Vector2 = origin + Vector2(vertex.x, vertex.z)
				turf = IslandRelief.grass_coverage(point, _noise.get_noise_2d(point.x, point.y), _layout.islands)
				for site in _layout.harbors:
					turf *= 1.0 - site.street(point)
			colors[vertex_index] = Color(turf, 0.0, 0.0, 1.0)
			normals[vertex_index] = Vector3(
				heights[sample_index - 1] - heights[sample_index + 1], GRID_STEP * 2.0,
				heights[sample_index - STRIDE] - heights[sample_index + STRIDE]
			).normalized()
			if x == CELLS or z == CELLS:
				continue
			var face: int = (z * CELLS + x) * 6
			indices[face] = vertex_index
			indices[face + 1] = vertex_index + 1
			indices[face + 2] = vertex_index + row
			indices[face + 3] = vertex_index + 1
			indices[face + 4] = vertex_index + row + 1
			indices[face + 5] = vertex_index + row

	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var cut: CavernCut
	var passages: Array = _layout.caves_by_tile.get(key, []).duplicate()
	passages.append_array(_layout.land_by_tile.get(key, []))
	if not passages.is_empty():
		cut = CavernCut.new()
		cut.carve(data, origin, passages, CELLS, GRID_STEP)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var chunk := StaticBody3D.new()
	chunk.add_to_group("island_ground")
	chunk.name = "Seabed_%d_%d" % [key.x, key.y]
	chunk.position = Vector3(origin.x, 0.0, origin.y)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = _material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(visual)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	chunk.add_child(collision)
	add_child(chunk)
	_heights[key] = heights
	_corals.populate(chunk, key, CHUNK_SIZE, height_at, _layout)
	if cut:
		caverns.add_scree(chunk, cut.rocks)
	_island_population.place_coal(chunk, key, caverns.changes)
	for cave: Dictionary in passages:
		if _chunk_at(cave.pos) == key:
			caverns.build(chunk, cave, _island_population.elapsed, cut, GRID_STEP, height_at)
	return chunk
