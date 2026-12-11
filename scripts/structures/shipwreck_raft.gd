extends StaticBody3D

const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const RaftHelm := preload("res://scripts/structures/raft_helm.gd")

@export var water_drag: float = 1.8
@export var angular_drag: float = 2.6
@export var max_speed: float = 5.5
@export var paddle_acceleration: float = 11.0
@export var sail_speed: float = 3.8

## Limites úteis do deck de madeira para posicionamento de estruturas (Baús, etc.)
const DECK_LIMIT_X: float = 1.80
const DECK_LIMIT_Z_MIN: float = -1.80
const DECK_LIMIT_Z_MAX: float = 1.80

const ROWING_EDGE_WIDTH: float = 0.65
const BOARDING_MAX_GAP: float = 0.60
const SHORE_CLEARANCE: float = 0.30

var linear_velocity_xz: Vector3 = Vector3.ZERO
var angular_velocity_y: float = 0.0

@onready var mast: RaftMast = $Mast
@onready var helm: RaftHelm = $Helm
@onready var _deck: CollisionShape3D = $DeckCollision
@onready var _deck_half_size: Vector3 = (_deck.shape as BoxShape3D).size * 0.5
@onready var _seafloor: Node = get_tree().get_first_node_in_group("seafloor")


func _ready() -> void:
	add_to_group("raft")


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
	for x in range(-1, 2):
		for z in range(-1, 2):
			var sample: Vector3 = next_position + basis * Vector3(x * _deck_half_size.x, 0.0, z * _deck_half_size.z)
			if float(_seafloor.call("get_seafloor_height", sample.x, sample.z)) > next_position.y - SHORE_CLEARANCE:
				return true
	return false


func is_player_on_raft(player: CharacterBody3D) -> bool:
	if player.get("is_swimming") or player.get("is_boarding"):
		return false
	var local_pos: Vector3 = to_local(player.global_position)
	return absf(local_pos.x) <= _deck_half_size.x + 0.35 and absf(local_pos.z) <= _deck_half_size.z + 0.35 and local_pos.y >= 0.05 and local_pos.y <= 3.5


func is_player_on_deck(player: CharacterBody3D) -> bool:
	if not player.is_on_floor() or player.get("is_swimming"):
		return false
	var foot: Vector3 = to_local(player.global_position) - _deck.position
	return absf(foot.y - _deck_half_size.y) <= 0.12 and absf(foot.x) <= _deck_half_size.x and absf(foot.z) <= _deck_half_size.z


func get_rowing_edge(player: CharacterBody3D) -> Vector3:
	if not is_player_on_deck(player):
		return Vector3.ZERO
	var foot: Vector3 = to_local(player.global_position) - _deck.position
	var side_gap: float = _deck_half_size.x - absf(foot.x)
	if side_gap <= ROWING_EDGE_WIDTH:
		return global_basis.x * signf(foot.x)
	return Vector3.ZERO


func get_distance_to_edge(world_position: Vector3, edge: Vector3) -> float:
	var local_out: Vector3 = global_basis.inverse() * edge
	var foot: Vector3 = to_local(world_position) - _deck.position
	var limit: float = absf(local_out.x) * _deck_half_size.x + absf(local_out.z) * _deck_half_size.z
	return maxf(0.0, limit - foot.dot(local_out))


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
	var foot: Vector3 = to_local(world_foot) - _deck.position
	var side_gap: float = absf(foot.x) - _deck_half_size.x
	var end_gap: float = absf(foot.z) - _deck_half_size.z
	var gap: float = maxf(side_gap, end_gap)
	if gap < 0.1 or gap > BOARDING_MAX_GAP:
		return PackedVector3Array()

	var side_edge: bool = side_gap >= end_gap
	var outward := Vector3(signf(foot.x), 0, 0) if side_edge else Vector3(0, 0, signf(foot.z))
	if facing.dot(global_basis * -outward) < 0.35:
		return PackedVector3Array()
	var ledge := Vector3(
		clampf(foot.x, -_deck_half_size.x + 0.58, _deck_half_size.x - 0.58),
		_deck_half_size.y,
		clampf(foot.z, -_deck_half_size.z + 0.58, _deck_half_size.z - 0.58)
	)
	if side_edge:
		ledge.x = outward.x * _deck_half_size.x
	else:
		ledge.z = outward.z * _deck_half_size.z
	ledge += _deck.position
	var raised: Vector3 = ledge + outward * 0.55 + Vector3.UP * 0.14
	var landing: Vector3 = ledge - outward * 0.66 + Vector3.UP * 0.14
	return PackedVector3Array([ledge, raised, landing])


func get_spawn_position() -> Vector3:
	return to_global(Vector3(0.0, 0.35, 1.18))


func is_valid_structure_placement(local_pos: Vector3, structure_radius: float = 0.48) -> bool:
	# 1. Verifica se está dentro dos limites das tábuas do deck do raft
	if absf(local_pos.x) > (DECK_LIMIT_X - structure_radius * 0.5):
		return false
	if local_pos.z < (DECK_LIMIT_Z_MIN + structure_radius * 0.5) or local_pos.z > (DECK_LIMIT_Z_MAX - structure_radius * 0.5):
		return false

	var pos_2d := Vector2(local_pos.x, local_pos.z)

	# 2. Reserva a base do mastro.
	var mast_center := Vector2(mast.position.x, mast.position.z)
	if pos_2d.distance_to(mast_center) < 0.38 + structure_radius:
		return false
	var helm_center := Vector2(helm.position.x, helm.position.z)
	if pos_2d.distance_to(helm_center) < 0.42 + structure_radius:
		return false

	# 3. Verifica colisão com outros baús/estruturas já colocados no raft
	for existing in get_tree().get_nodes_in_group("storage_chest"):
		if existing is Node3D:
			var ex_local: Vector3 = to_local(existing.global_position)
			if pos_2d.distance_to(Vector2(ex_local.x, ex_local.z)) < 0.52 + structure_radius:
				return false

	return true
