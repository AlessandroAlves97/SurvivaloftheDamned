extends StaticBody3D

const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const RaftHelm := preload("res://scripts/structures/raft_helm.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Details := preload("res://scripts/structures/raft_details.gd")

@export var water_drag: float = 1.8
@export var angular_drag: float = 2.6
@export var max_speed: float = 5.5
@export var paddle_acceleration: float = 11.0
@export var sail_speed: float = 3.8

const TILE_SIZE := 2.10
const STRUCTURE_MARGIN := 0.10
const DECK_HEIGHT := 0.20
const TILE_OFFSET := Vector2.ONE * TILE_SIZE
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
# The tiller sweeps over the stern, independently of the wheel to starboard.
const TILLER_AREA := Rect2(-0.46, TILE_SIZE - 0.81, 0.92, 0.81)
const ROWING_EDGE_WIDTH: float = 0.65
const BOARDING_MAX_GAP: float = 0.60
const SHORE_CLEARANCE: float = 0.30

signal shore_impact(point: Vector3)

var linear_velocity_xz: Vector3 = Vector3.ZERO
var angular_velocity_y: float = 0.0
var _rails: Dictionary[Vector2i, MeshInstance3D] = {}
var _deck_cells: Dictionary[Vector2i, bool] = {
	Vector2i(0, 0): true, Vector2i(0, 1): true, Vector2i(1, 0): true, Vector2i(1, 1): true,
}

@onready var mast: RaftMast = $Mast
@onready var helm: RaftHelm = $Helm
@onready var _seafloor: Node = get_tree().get_first_node_in_group("seafloor")
@onready var placed_structures: Node3D = $PlacedStructures


func _ready() -> void:
	add_to_group("raft")
	Details.add_deck($Visuals, Vector3.UP * DECK_HEIGHT, TILE_SIZE * 2.0, 0)
	Details.rig_mast(mast)
	for cell: Vector2i in _deck_cells:
		_update_rails(cell)


func _physics_process(delta: float) -> void:
	if mast.sail_raised:
		var bow: Vector3 = -global_basis.z
		linear_velocity_xz = linear_velocity_xz.lerp(bow * sail_speed, 1.0 - exp(-1.9 * delta))
	if linear_velocity_xz.length_squared() < 0.0001 and absf(angular_velocity_y) < 0.0001:
		return

	var next_position: Vector3 = global_position + linear_velocity_xz * delta
	var rot_delta: float = angular_velocity_y * delta
	if _hits_shore(next_position, rot_delta):
		if not is_zero_approx(rot_delta) and not _hits_shore(next_position, 0.0):
			rot_delta = 0.0
			angular_velocity_y = 0.0
		else:
			next_position = global_position
			# A hard grounding kicks the hull back once. Low-speed sail pressure simply stops.
			if linear_velocity_xz.length_squared() > 4.0:
				shore_impact.emit(global_position + linear_velocity_xz.normalized() * TILE_SIZE)
				linear_velocity_xz *= -0.22
			else:
				linear_velocity_xz = Vector3.ZERO
			if _hits_shore(next_position, rot_delta):
				rot_delta = 0.0
				angular_velocity_y = 0.0

	# Se o jogador estiver em cima do raft, move-o junto com a embarcação
	var players := get_tree().get_nodes_in_group("player")
	for p in players:
		if p is CharacterBody3D and is_player_on_raft(p):
			var rel_pos: Vector3 = p.global_position - global_position
			p.global_position = next_position + rel_pos.rotated(Vector3.UP, rot_delta)
			p.rotate_y(rot_delta)

	global_position = next_position
	rotate_y(rot_delta)
	if not mast.sail_raised:
		linear_velocity_xz *= exp(-water_drag * delta)
	angular_velocity_y *= exp(-angular_drag * delta)


func _hits_shore(next_position: Vector3, turn: float) -> bool:
	if not is_instance_valid(_seafloor):
		return false
	var basis: Basis = global_basis.rotated(Vector3.UP, turn)
	for cell: Vector2i in _deck_cells:
		if _tile_hits_shore(cell, next_position, basis):
			return true
	return false


func _tile_hits_shore(cell: Vector2i, origin: Vector3, basis: Basis) -> bool:
	var center: Vector3 = origin + basis * tile_center(cell)
	for x in range(-1, 2):
		for z in range(-1, 2):
			var sample: Vector3 = center + basis * Vector3(x, 0.0, z) * (TILE_SIZE * 0.5)
			if float(_seafloor.call("get_seafloor_height", sample.x, sample.z)) > origin.y - SHORE_CLEARANCE:
				return true
	return false


func is_player_on_raft(player: CharacterBody3D) -> bool:
	if player.get("is_swimming") or player.get("is_boarding"):
		return false
	var local_pos: Vector3 = to_local(player.global_position)
	if local_pos.y < 0.05 or local_pos.y > 3.5:
		return false
	var point := Vector2(local_pos.x, local_pos.z)
	if _deck_cells.has(_cell_at(point)):
		return true
	for direction: Vector2i in DIRECTIONS:
		if _deck_cells.has(_cell_at(point + Vector2(direction) * 0.30)):
			return true
	return false


func is_player_on_deck(player: CharacterBody3D) -> bool:
	if not player.is_on_floor() or player.get("is_swimming"):
		return false
	var foot: Vector3 = to_local(player.global_position)
	return absf(foot.y - DECK_HEIGHT) <= 0.12 and _deck_cells.has(deck_cell_at(foot))


func get_rowing_edge(player: CharacterBody3D) -> Vector3:
	if not is_player_on_deck(player):
		return Vector3.ZERO
	var right: float = get_distance_to_edge(player.global_position, global_basis.x)
	var left: float = get_distance_to_edge(player.global_position, -global_basis.x)
	if minf(left, right) <= ROWING_EDGE_WIDTH:
		return global_basis.x if right < left else -global_basis.x
	return Vector3.ZERO


func get_distance_to_edge(world_position: Vector3, edge: Vector3) -> float:
	var foot: Vector3 = to_local(world_position)
	var cell: Vector2i = deck_cell_at(foot)
	var side: int = 1 if edge.dot(global_basis.x) > 0.0 else -1
	var step := Vector2i(side, 0)
	while _deck_cells.has(cell + step):
		cell += step
	var boundary: float = tile_center(cell).x + side * TILE_SIZE * 0.5
	return maxf(0.0, (boundary - foot.x) * side)


func apply_paddle_stroke(edge: Vector3, direction: float, effort: float, delta: float) -> void:
	var side: float = signf(edge.dot(global_basis.x))
	var forward: Vector3 = -global_basis.z
	var force: Vector3 = (forward + edge * 0.28) * direction * paddle_acceleration * effort
	linear_velocity_xz = (linear_velocity_xz + force * delta).limit_length(max_speed)
	# No Godot, yaw negativo leva a proa para boreste (+X).
	angular_velocity_y = clampf(angular_velocity_y - side * direction * effort * delta * 3.0, -1.05, 1.05)


func steer_helm(input_turn: float, delta: float) -> void:
	helm.set_turn(input_turn)
	var flow: float = linear_velocity_xz.dot(-global_basis.z)
	var turn_rate: float = clampf(-input_turn * flow * 0.25, -0.85, 0.85)
	angular_velocity_y = lerpf(angular_velocity_y, turn_rate, 1.0 - exp(-6.0 * delta))


func installed_upgrades() -> Array[String]:
	var upgrades: Array[String] = []
	if helm.installed:
		upgrades.append("helm")
	return upgrades


func get_boarding_route(world_foot: Vector3, facing: Vector3, water_height: float) -> PackedVector3Array:
	var depth: float = water_height - world_foot.y
	if depth < 0.24 or depth > 2.15:
		return PackedVector3Array()
	var foot: Vector3 = to_local(world_foot)
	var cell_at_foot: Vector2i = deck_cell_at(foot)
	if _deck_cells.has(cell_at_foot):
		return PackedVector3Array()
	var nearest: float = INF
	var route := PackedVector3Array()
	for x in range(-1, 2):
		for z in range(-1, 2):
			var cell := cell_at_foot + Vector2i(x, z)
			if not _deck_cells.has(cell):
				continue
			for side: Vector2i in DIRECTIONS:
				if _deck_cells.has(cell + side):
					continue
				var outward := Vector3(side.x, 0.0, side.y)
				var ledge: Vector3 = _boarding_ledge(cell, foot, facing, outward)
				if not ledge.is_finite():
					continue
				var distance: float = Vector2(foot.x - ledge.x, foot.z - ledge.z).length_squared()
				var landing := ledge - outward * 0.66 + Vector3.UP * 0.14
				if distance < nearest and _has_footing(landing):
					nearest = distance
					route = PackedVector3Array([ledge, ledge + outward * 0.55 + Vector3.UP * 0.14, landing])
	return route


func _boarding_ledge(cell: Vector2i, foot: Vector3, facing: Vector3, outward: Vector3) -> Vector3:
	var ledge: Vector3 = tile_center(cell) + outward * TILE_SIZE * 0.5
	var gap: float = (foot - ledge).dot(outward)
	if gap < 0.10 or gap > BOARDING_MAX_GAP or facing.dot(global_basis * -outward) < 0.35:
		return Vector3.INF
	var tangent: Vector3 = Vector3.UP.cross(outward)
	var along_edge: float = (foot - ledge).dot(tangent)
	if absf(along_edge) > TILE_SIZE * 0.5 + 0.12:
		return Vector3.INF
	var corner: float = TILE_SIZE * 0.5 - 0.32
	return ledge + tangent * clampf(along_edge, -corner, corner)


func get_spawn_position() -> Vector3:
	var preferred := Vector3(0.0, DECK_HEIGHT + 0.15, 1.18)
	if _has_footing(preferred):
		return to_global(preferred)
	for cell: Vector2i in _deck_cells:
		var center := tile_center(cell) + Vector3.UP * 0.15
		for x in range(-1, 2):
			for z in range(-1, 2):
				var spot := center + Vector3(x, 0.0, z) * 0.65
				if _has_footing(spot):
					return to_global(spot)
	# Even a fully furnished raft has headroom above a bed or chest.
	return to_global(preferred + Vector3.UP * 0.70)


func _has_footing(point: Vector3) -> bool:
	var feet := _footprint(point, Vector2(0.80, 0.80))
	if feet.intersects(_footprint(mast.position, Vector2(0.64, 0.64))):
		return false
	if helm.installed:
		var stand := _footprint(helm.position + Vector3.BACK * 0.065, Vector2(0.48, 0.34))
		if feet.intersects(stand) or feet.intersects(TILLER_AREA):
			return false
	return not _overlaps_furniture(feet)


# A 1.90 m bed plus both margins fills a module exactly. Only snap
# against a free edge, leaving the aim unrestricted across joined tiles.
func fit_deck_position(point: Vector3, footprint: Vector2) -> Vector3:
	var cell := deck_cell_at(point)
	var center := tile_center(cell)
	var offset := Vector2(point.x - center.x, point.z - center.z)
	for axis in 2:
		if not is_equal_approx(footprint[axis] + STRUCTURE_MARGIN * 2.0, TILE_SIZE):
			continue
		var next := cell
		next[axis] += int(signf(offset[axis]))
		if absf(offset[axis]) <= 0.20 and not _deck_cells.has(next):
			point[axis * 2] = center[axis * 2]
	return point


func is_valid_structure_placement(local_pos: Vector3, footprint: Vector2 = Vector2(0.96, 0.68)) -> bool:
	var area := _footprint(local_pos, footprint).grow(STRUCTURE_MARGIN)
	var first: Vector2i = _cell_at(area.position + Vector2.ONE * 0.0001)
	var last: Vector2i = _cell_at(area.end - Vector2.ONE * 0.0001)
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			if not _deck_cells.has(Vector2i(x, z)):
				return false
	# Keep the pedestal and the operator's footing clear even before installation.
	var station := _footprint(helm.position + Vector3.BACK * 0.55, Vector2(0.98, 1.88))
	if area.intersects(_footprint(mast.position, Vector2(0.72, 0.72))):
		return false
	if area.intersects(station) or area.intersects(TILLER_AREA):
		return false
	return not _overlaps_furniture(area)


func _overlaps_furniture(area: Rect2) -> bool:
	var starter := get_node_or_null("StarterChest") as Node3D
	if starter and area.intersects(_footprint(starter.position, Vector2(0.96, 0.68))):
		return true
	for structure: Node3D in placed_structures.get_children():
		if structure.is_queued_for_deletion():
			continue
		var dimensions: Vector2 = structure.get_meta("footprint", Vector2(0.96, 0.68))
		if area.intersects(_footprint(structure.position, dimensions)):
			return true
	return false


func _footprint(center: Vector3, dimensions: Vector2) -> Rect2:
	return Rect2(Vector2(center.x, center.z) - dimensions * 0.5, dimensions)


func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point + TILE_OFFSET) / TILE_SIZE).floor())


func deck_cell_at(point: Vector3) -> Vector2i:
	return _cell_at(Vector2(point.x, point.z))


func tile_center(cell: Vector2i) -> Vector3:
	var center: Vector2 = (Vector2(cell) + Vector2.ONE * 0.5) * TILE_SIZE - TILE_OFFSET
	return Vector3(center.x, DECK_HEIGHT, center.y)


func can_add_deck_tile(cell: Vector2i) -> bool:
	if _deck_cells.has(cell):
		return false
	for side: Vector2i in DIRECTIONS:
		if _deck_cells.has(cell + side):
			return not is_instance_valid(_seafloor) or not _tile_hits_shore(cell, global_position, global_basis)
	return false


func add_deck_tile(cell: Vector2i) -> bool:
	if not can_add_deck_tile(cell):
		return false
	_deck_cells[cell] = true
	var center: Vector3 = tile_center(cell)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(TILE_SIZE, 0.30, TILE_SIZE)
	collider.shape = shape
	collider.position = center - Vector3.UP * 0.15
	add_child(collider)
	_update_rails(cell)
	Details.add_deck($Visuals, center, TILE_SIZE, 1 + posmod(cell.x + cell.y * 2, 3))
	return true


# Twice the grid position identifies one shared edge without float keys.
# Only the four edges touched by a placement can become interior joins.
func _update_rails(cell: Vector2i) -> void:
	for side in DIRECTIONS:
		var edge := cell * 2 + side
		var outward := Vector3(side.x, 0.0, side.y)
		var position_on_deck := tile_center(cell) + outward * (TILE_SIZE * 0.5)
		if _deck_cells.has(cell + side):
			if _rails.has(edge):
				_rails[edge].queue_free()
				_rails.erase(edge)
				Details.add_joint($Visuals, position_on_deck, side, TILE_SIZE)
			continue
		var rail := Art.attach($Visuals, &"Gunwale", position_on_deck)
		# The salvaged rail model spans 2.30 m. Keep its cross section and ropes intact.
		var lean := sin(edge.x * 12.21 + edge.y * 8.57)
		rail.scale.x = TILE_SIZE / 2.30
		rail.position += outward * (lean * 0.022) - Vector3.UP * 0.008
		rail.rotation = Vector3(0.0, atan2(outward.x, outward.z) + lean * 0.018, lean * 0.009)
		_rails[edge] = rail
