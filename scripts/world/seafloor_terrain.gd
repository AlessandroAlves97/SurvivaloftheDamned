extends Node3D

const SEAFLOOR_SHADER := preload("res://shaders/seafloor.gdshader")
const IslandRelief := preload("res://scripts/world/island_relief.gd")
const CoralHabitat := preload("res://scripts/world/coral_habitat.gd")
const IslandPopulation := preload("res://scripts/world/island_population.gd")
const CHUNK_SIZE := 64.0
const GRID_STEP := 2.0
const CELLS := 32
const STRIDE := CELLS + 3
const VIEW_RADIUS := 2
const STREAM_MARGIN := 6.0
const KELP_BANK := Vector2(-49.0, -31.0)
const WRECK_SITE := Vector2(-4.0, -51.0)
const CALDERA_SITE := Vector2(-170.0, -113.0)

var _noise := FastNoiseLite.new()
var _corals := CoralHabitat.new()
var _island_population := IslandPopulation.new()
var _material := ShaderMaterial.new()
var _caves: Array[Dictionary]
var _chunks: Dictionary[Vector2i, StaticBody3D] = {}
var _heights: Dictionary[Vector2i, PackedFloat32Array] = {}
var _pending: Array[Vector2i] = []
var _center := Vector2i(0x3fffffff, 0x3fffffff)


func initialize(caves: Array[Dictionary], camps: Node3D, voyage: Dictionary = {}) -> void:
	_caves = caves
	_noise.seed = 420891
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.028
	_noise.fractal_octaves = 3
	_material.shader = SEAFLOOR_SHADER
	_material.set_shader_parameter("caldera_center", CALDERA_SITE)
	_island_population.initialize(CHUNK_SIZE, height_at, camps)
	var start := Vector3.ZERO
	if not voyage.is_empty():
		_island_population.restore(voyage.islands)
		var pos: Array = voyage.player.pos
		start = Vector3(pos[0], pos[1], pos[2])
	# Build collisions around the saved player before the first physics step.
	var origin := _chunk_at(Vector2(start.x, start.z))
	for z in range(-1, 2):
		for x in range(-1, 2):
			_build_chunk(origin + Vector2i(x, z))
	update_focus(start)


func _physics_process(delta: float) -> void:
	_island_population.advance(delta, _chunks)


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
		_pending.clear()
		for key: Vector2i in _chunks.keys():
			var offset: Vector2i = (key - _center).abs()
			if maxi(offset.x, offset.y) > VIEW_RADIUS:
				_chunks[key].queue_free()
				_chunks.erase(key)
				_heights.erase(key)
		if not _chunks.has(_center):
			_build_chunk(_center)
		# Generate the closest missing tiles first, one per frame.
		for radius in range(1, VIEW_RADIUS + 1):
			for z in range(-radius, radius + 1):
				for x in range(-radius, radius + 1):
					var key := _center + Vector2i(x, z)
					if maxi(absi(x), absi(z)) == radius and not _chunks.has(key):
						_pending.append(key)
	if not _pending.is_empty():
		_build_chunk(_pending.pop_front())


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


func _sample_height(point: Vector2) -> float:
	var x: float = point.x
	var z: float = point.y
	var rolling: float = _noise.get_noise_2d(x, z)
	var crags: float = _noise.get_noise_2d(x * 2.9 + 294.0, z * 2.9 - 110.0)
	var bank_distance: float = (point * Vector2(0.90, 1.03)).length() + rolling * 12.0
	var shelf_drop: float = smoothstep(54.0, 89.0, bank_distance)
	var slope_drop: float = smoothstep(92.0, 154.0, bank_distance)
	var abyss_drop: float = smoothstep(172.0, 250.0, bank_distance)
	var height: float = -15.0 - 22.0 * shelf_drop - 31.0 * slope_drop - 44.0 * abyss_drop
	height += rolling * lerpf(6.0, 16.0, shelf_drop) + crags * lerpf(1.2, 5.4, slope_drop)
	height += sin(x * 0.16 + sin(z * 0.13) * 1.8) * (1.0 - abyss_drop) * 0.8

	var kelp_distance: float = ((point - KELP_BANK) / Vector2(1.18, 0.90)).length()
	var kelp_bank: float = 1.0 - smoothstep(8.0, 34.0, kelp_distance)
	height = lerpf(height, -16.0 + rolling * 4.0 + crags * 1.7, kelp_bank)

	var trench_span: float = smoothstep(-165.0, -105.0, z) * (1.0 - smoothstep(3.0, 68.0, z))
	var trench_distance: float = absf(x - trench_center(z) + crags * 4.0)
	var shoulder: float = (1.0 - smoothstep(21.0, 43.0, trench_distance)) * trench_span
	var trench: float = (1.0 - smoothstep(5.0, 24.0, trench_distance)) * trench_span
	height -= 15.0 * shoulder + 38.0 * trench

	var summit_offset: Vector2 = point - CALDERA_SITE
	var summit_distance: float = (summit_offset * Vector2(1.0, 1.10)).length()
	var caldera_mass: float = 1.0 - smoothstep(12.0, 76.0, summit_distance)
	var crater_bowl: float = 1.0 - smoothstep(7.0, 22.0, summit_distance)
	var breach: float = (1.0 - smoothstep(3.5, 12.0, absf(summit_offset.x + summit_offset.y * 0.27)))
	breach *= smoothstep(5.0, 21.0, summit_offset.y)
	var summit: float = -29.0 - crater_bowl * 22.0 - breach * 13.0 + rolling * 5.5 + crags * 2.5
	height = lerpf(height, summit, caldera_mass)

	# Blend into the passage floors so the ribs never intersect the swim lane.
	if point.length_squared() < 2500.0:
		for cave: Dictionary in _caves:
			var cave_point: Vector2 = cave["pos"]
			var length: float = cave["length"]
			var blend: float = 1.0 - smoothstep(length * 0.57, length * 0.92, point.distance_to(cave_point))
			height = lerpf(height, float(cave["floor_y"]), blend)
	var wreck_flat: float = 1.0 - smoothstep(8.0, 17.0, point.distance_to(WRECK_SITE))
	height = lerpf(height, -23.0, wreck_flat)
	return IslandRelief.height_at(point, clampf(height, -142.0, -8.5), rolling, crags)


func _build_chunk(key: Vector2i) -> void:
	var origin: Vector2 = Vector2(key) * CHUNK_SIZE
	var heights := PackedFloat32Array()
	heights.resize(STRIDE * STRIDE)
	# A one-vertex border gives adjacent chunks identical edge normals.
	for z in range(STRIDE):
		for x in range(STRIDE):
			heights[z * STRIDE + x] = _sample_height(origin + Vector2(x - 1, z - 1) * GRID_STEP)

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
				turf = IslandRelief.grass_coverage(point, _noise.get_noise_2d(point.x, point.y))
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
	_chunks[key] = chunk
	_heights[key] = heights
	_corals.populate(chunk, key, CHUNK_SIZE, height_at)
	_island_population.populate(chunk, key)
