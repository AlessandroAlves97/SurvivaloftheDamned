extends StaticBody3D

const Rules := preload("res://scripts/structures/build_rules.gd")
const Pier := preload("res://scripts/structures/village_pier.gd")
const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const RaftHelm := preload("res://scripts/structures/raft_helm.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Details := preload("res://scripts/structures/raft_details.gd")

@export var water_drag: float = 1.8
@export var angular_drag: float = 2.6
@export var max_speed: float = 5.5
@export var paddle_acceleration: float = 11.0
@export var sail_speed: float = 3.8

const Plans := preload("res://scripts/structures/ship_plans.gd")
const Ship := preload("res://scripts/structures/player_ship.gd")
var tier := 0
var hull: Ship

const TILE_SIZE := Plans.PITCH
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

class Extension extends CollisionShape3D:
	var cell: Vector2i
	var hp: float = Rules.HEALTH[0]
	var planks: MeshInstance3D


var moored_at: Pier
var linear_velocity_xz: Vector3 = Vector3.ZERO
var angular_velocity_y: float = 0.0
var _rails: Dictionary[Vector2i, MeshInstance3D] = {}
var _joints: Dictionary[Vector2i, MeshInstance3D] = {}
# The original deck uses one shared hull shape and cannot be dismantled.
var _deck_cells: Dictionary[Vector2i, Extension] = {
	Vector2i(0, 0): null, Vector2i(0, 1): null, Vector2i(1, 0): null, Vector2i(1, 1): null,
}

@onready var _piers := get_tree().get_nodes_in_group("village_pier")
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


func moor(pier: Pier) -> bool:
	if moored_at:
		return false
	var pair := pier.tie_points(self)
	if pair.is_empty():
		return false
	moored_at = pier
	linear_velocity_xz = Vector3.ZERO
	angular_velocity_y = 0.0
	if mast.sail_raised:
		mast.toggle_sail()
	pier.set_line(pair)
	return true


func release_mooring() -> void:
	if moored_at:
		moored_at.set_line([])
		moored_at = null


func _physics_process(delta: float) -> void:
	if moored_at:
		return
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
	if tier:
		return ship_blocked(tier, next_position, basis)
	for cell: Vector2i in _deck_cells:
		if _tile_hits_shore(cell, next_position, basis):
			return true
	return false


func _tile_hits_shore(cell: Vector2i, origin: Vector3, basis: Basis) -> bool:
	var center: Vector3 = origin + basis * tile_center(cell)
	for ship in get_tree().get_nodes_in_group("pirate_ship"):
		if ship.global_position.distance_squared_to(center) < 72:
			var local: Vector3 = ship.to_local(center)
			if absf(local.x) < 3.29 and absf(local.z) < 5.56:
				return true
	for pier: Pier in _piers:
		if pier.blocks(center,basis,TILE_SIZE*.5):
			return true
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
	if tier:
		if local_pos.y < deck_height()-.1:
			return in_hold(player)
		return local_pos.y < deck_height()+3.2 and contains_xz(local_pos,Plans.half(tier)+Vector2(.24,.24))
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
	if tier:
		return (absf(foot.y - deck_height()) <= .12 and contains_xz(foot, Plans.half(tier))) or (in_hold(player) and absf(foot.y-Plans.HOLD_Y) <= .12)
	return absf(foot.y - DECK_HEIGHT) <= 0.12 and _deck_cells.has(deck_cell_at(foot))


func get_rowing_edge(player: CharacterBody3D) -> Vector3:
	if tier or not is_player_on_deck(player):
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
	if moored_at:
		return
	var side: float = signf(edge.dot(global_basis.x))
	var forward: Vector3 = -global_basis.z
	var force: Vector3 = (forward + edge * 0.28) * direction * paddle_acceleration * effort
	linear_velocity_xz = (linear_velocity_xz + force * delta).limit_length(max_speed)
	# No Godot, yaw negativo leva a proa para boreste (+X).
	angular_velocity_y = clampf(angular_velocity_y - side * direction * effort * delta * 3.0, -1.05, 1.05)


func steer_helm(input_turn: float, delta: float) -> void:
	if moored_at:
		return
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
	if tier:
		return _ship_boarding(to_local(world_foot),facing)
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
	if tier:
		return to_global(Vector3(Plans.LANDING.x,deck_height()+.08,Plans.LANDING.y))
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
	if tier:
		return point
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
	if tier:
		var below := local_pos.y < 0
		var extent := Plans.hold(tier) - Vector2(.19,.19) if below else Plans.half(tier) - Vector2(.17,.17)
		return Rect2(-extent,2*extent).encloses(area) and not Plans.reserved(tier,area,below) and not _overlaps_furniture(area,below)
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


func _overlaps_furniture(area: Rect2, below := false) -> bool:
	var starter := get_node_or_null("StarterChest") as Node3D
	if starter and not below and area.intersects(_footprint(starter.position, Vector2(0.96, 0.68))):
		return true
	for structure: Node3D in placed_structures.get_children():
		if structure.is_queued_for_deletion() or (structure.position.y < 0) != below:
			continue
		var dimensions: Vector2 = structure.get_meta("footprint", Vector2(0.96, 0.68))
		if area.intersects(_footprint(structure.position, dimensions)):
			return true
	return false


func _footprint(center: Vector3, dimensions: Vector2) -> Rect2:
	return Rect2(Vector2(center.x, center.z) - dimensions * 0.5, dimensions)


func _cell_at(point: Vector2) -> Vector2i:
	if tier:
		return Vector2i(((point + Plans.half(tier)) / TILE_SIZE).floor())
	return Vector2i(((point + TILE_OFFSET) / TILE_SIZE).floor())


func deck_cell_at(point: Vector3) -> Vector2i:
	return _cell_at(Vector2(point.x, point.z))


func tile_center(cell: Vector2i) -> Vector3:
	var center: Vector2 = (Vector2(cell) + Vector2.ONE * 0.5) * TILE_SIZE - TILE_OFFSET
	if tier:
		center += TILE_OFFSET - Plans.half(tier)
	return Vector3(center.x, deck_height(), center.y)


func can_add_deck_tile(cell: Vector2i) -> bool:
	if tier or module_count() >= Plans.EXTRA_LIMIT or _deck_cells.has(cell):
		return false
	for side: Vector2i in DIRECTIONS:
		if _deck_cells.has(cell + side):
			return not is_instance_valid(_seafloor) or not _tile_hits_shore(cell, global_position, global_basis)
	return false


func add_deck_tile(cell: Vector2i, hp: float = Rules.HEALTH[0]) -> bool:
	if not can_add_deck_tile(cell):
		return false
	_restore_tile(cell,hp)
	return true


# Only the validated save loader may rebuild an oversized legacy raft.
func _restore_tile(cell: Vector2i, hp: float) -> void:
	var center: Vector3 = tile_center(cell)
	var collider := Extension.new()
	collider.cell = cell
	collider.hp = hp
	_deck_cells[cell] = collider
	var shape := BoxShape3D.new()
	shape.size = Vector3(TILE_SIZE, 0.30, TILE_SIZE)
	collider.shape = shape
	collider.position = center - Vector3.UP * 0.15
	add_child(collider)
	_update_rails(cell)
	collider.planks = Details.add_deck($Visuals, center, TILE_SIZE, 1 + posmod(cell.x + cell.y * 2, 3))


# Traverse from the hull instead of relying on construction order. After
# removing a shortcut, the remaining path may run through newer modules.
func connected_extensions(skip: Extension = null) -> Array[Extension]:
	var result: Array[Extension] = []
	if tier:
		return result
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := {Vector2i.ZERO: true}
	var i := 0
	while i < queue.size():
		var here := queue[i]
		i += 1
		for side: Vector2i in DIRECTIONS:
			var next := here + side
			if seen.has(next) or not _deck_cells.has(next):
				continue
			var tile := _deck_cells[next]
			if skip and tile == skip:
				continue
			seen[next] = true
			queue.append(next)
			if tile:
				result.append(tile)
	return result


func remove_extension(tile: Extension) -> bool:
	if not is_instance_valid(tile) or _deck_cells.get(tile.cell) != tile:
		return false
	# Keep every other extension connected to the four original cells.
	if connected_extensions(tile).size() != _deck_cells.size() - 4 - 1:
		return false
	_deck_cells.erase(tile.cell)
	if moored_at:
		var pair := moored_at.tie_points(self)
		if pair.is_empty():
			release_mooring()
		else:
			moored_at.set_line(pair)
	tile.disabled = true
	tile.planks.queue_free()
	tile.queue_free()
	_update_rails(tile.cell)
	return true


# Twice the grid position identifies a shared edge. Replace only the four
# affected rails or joints, with the outward normal of the surviving tile.
func _update_rails(cell: Vector2i) -> void:
	var occupied := _deck_cells.has(cell)
	for side: Vector2i in DIRECTIONS:
		var edge := cell * 2 + side
		var outward := Vector3(side.x, 0.0, side.y)
		var position_on_deck := tile_center(cell) + outward * (TILE_SIZE * 0.5)
		var neighbor := _deck_cells.has(cell + side)
		if _rails.has(edge):
			_rails[edge].queue_free()
			_rails.erase(edge)
		if _joints.has(edge):
			_joints[edge].queue_free()
			_joints.erase(edge)
		if occupied == neighbor:
			if occupied and (_deck_cells[cell] or _deck_cells[cell + side]):
				_joints[edge] = Details.add_joint($Visuals, position_on_deck, side, TILE_SIZE)
			continue
		if not occupied:
			outward = -outward
		var rail := Art.attach($Visuals, &"Gunwale", position_on_deck)
		# The salvaged rail model spans 2.30 m. Keep its cross section and ropes intact.
		var lean := sin(edge.x * 12.21 + edge.y * 8.57)
		rail.scale.x = TILE_SIZE / 2.30
		rail.position += outward * (lean * 0.022) - Vector3.UP * 0.008
		rail.rotation = Vector3(0.0, atan2(outward.x, outward.z) + lean * 0.018, lean * 0.009)
		_rails[edge] = rail


func module_count() -> int:
	return 0 if tier else _deck_cells.size() - 4


func deck_height() -> float:
	return Plans.HEIGHTS[tier]


func contains_xz(at: Vector3, extent: Vector2) -> bool:
	return absf(at.x) <= extent.x and absf(at.z) <= extent.y


func in_hold(player: CharacterBody3D) -> bool:
	if tier == 0:
		return false
	var at := to_local(player.global_position)
	return at.y >= Plans.HOLD_Y-.1 and at.y < deck_height()-.1 and contains_xz(at, Plans.hold(tier))


func _ship_boarding(foot: Vector3, facing: Vector3) -> PackedVector3Array:
	var side := signf(foot.x)
	var edge := Plans.half(tier).x
	var gap := absf(foot.x)-edge
	if foot.y < -2.15 or foot.y > .45 or gap < .12 or gap > .69 or facing.dot(-side*global_basis.x) < .48:
		return []
	if absf(foot.z) > .87:
		return []
	var ledge := Vector3(edge*side,deck_height(),0)
	var high := Vector3(foot.x,deck_height()+.15,foot.z)
	return [ledge, high, ledge+Vector3(-.88*side,.15,0)]


func ship_blocked(level: int, origin: Vector3, axes: Basis, full := false) -> bool:
	var size: Vector2i = Plans.CELLS[level]
	var half := Plans.half(level)
	var ships := get_tree().get_nodes_in_group("pirate_ship")
	# Sweep the waterline during movement, and the entire footprint on conversion.
	for z in range(-2,size.y):
		for x in size.x:
			if z == -2 and absf((x+.5)*TILE_SIZE-half.x) > half.x*.32:
				continue
			if z == -1 and absf((x+.5)*TILE_SIZE-half.x) > half.x*.62:
				continue
			if not full and z > 0 and z < size.y-1 and x > 0 and x < size.x-1:
				continue
			var center := origin + axes*Vector3((x+.5)*TILE_SIZE-half.x,0,(z+.5)*TILE_SIZE-half.y)
			if z == -2:
				center += axes.z*(TILE_SIZE*2 - Plans.bow_length(level))
			for pier: Pier in _piers:
				if pier.blocks(center,axes,TILE_SIZE*.5):
					return true
			for ship in ships:
				if ship.global_position.distance_squared_to(center) < 72:
					var local: Vector3 = ship.to_local(center)
					if absf(local.x)<3.4 and absf(local.z)<6.4:
						return true
			if is_instance_valid(_seafloor):
				for dx in [-.96,.96]:
					for dz in [-.96,.96]:
						var p := center + axes * Vector3(dx,0,dz)
						if _seafloor.get_seafloor_height(p.x,p.z) > origin.y - 1.28:
							return true
	return false


func fit_hull(level: int) -> void:
	if hull:
		remove_child(hull)
		hull.queue_free()
	else:
		$Visuals.hide()
		for shape in [$DeckCollision,$BeamFrontCollision,$BeamBackCollision]:
			shape.disabled = true
		for tile in connected_extensions():
			tile.disabled = true
			tile.queue_free()
		_rails.clear()
		_joints.clear()
	tier = level
	_deck_cells.clear()
	var size: Vector2i = Plans.CELLS[level]
	for x in size.x:
		for z in size.y:
			_deck_cells[Vector2i(x,z)] = null
	hull = Ship.new()
	add_child(hull)
	hull.build(level)
	hull.set_sail(mast.sail_raised)
	if not mast.canvas_changed.is_connected(_trim_sails):
		mast.canvas_changed.connect(_trim_sails)
	var top := deck_height()
	mast.position = Vector3(0,top,Plans.mast_z(level))
	# Keep the interaction and wind state on the original mast.
	mast.get_node("Pole").hide()
	mast.get_node("Sail").hide()
	var high: float = Plans.MAST_HEIGHTS[level].x
	var mast_shape := mast.get_node("MastCollision") as CollisionShape3D
	mast_shape.shape = mast_shape.shape.duplicate()
	mast_shape.shape.height = high
	mast_shape.position.y = high*.5
	helm.position = Plans.helm_at(tier)
	helm.get_node("Transom").hide()
	var rudder := helm.get_node("Rudder") as Node3D
	rudder.position = Vector3(-helm.position.x,-top+.39,1.86)
	rudder.scale = Vector3(1.4,1.76,1.25)
	var starter := get_node_or_null("StarterChest") as Node3D
	if starter:
		starter.position.y = top
	sail_speed = 3.8+.56*level
	max_speed = sail_speed+1.0


func _trim_sails(raised: bool) -> void:
	hull.set_sail(raised)
