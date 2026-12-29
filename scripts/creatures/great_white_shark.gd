extends Node3D

const Waters := preload("res://scripts/world/apex_waters.gd")

const Health := preload("res://scripts/creatures/creature_health.gd")
const Steak := preload("res://scripts/items/shark_meat.gd")
const HAMMER := preload("res://assets/models/creatures/hammerhead.glb")
const ApexWake := preload("res://scripts/effects/apex_wake.gd")
const APEX_SCALE := 5.0
const AURA := preload("res://shaders/apex_aura.gdshader")
const SKIN := preload("res://shaders/shark_skin.gdshader")

signal defeated(territory: String)
signal lunging(origin: Vector3, boss: bool)

const SEARCH_SECONDS := 3.5
var _lost_time := 0.0
var _last_seen := Vector3.ZERO
var _windup := 0.0
var _pursuit_speed := 0.0
enum Species { WHITE, HAMMERHEAD }
enum SharkState {
	PATROL_DEEP,
	HUNT_PLAYER,
	RETREAT
}

@export var deep_patrol_speed: float = 3.6
@export var stalk_speed: float = 4.4
@export var hunt_speed: float = 4.5
@export var turn_speed: float = 2.4
@export var bite_damage: float = 34.0
@export var bite_range: float = 2.45
@export var water_level: float = 0.0
@export var max_health: float = 120.0
@export var species := Species.WHITE
@export var apex := false

var territory := ""
var vitals: Health
var health: float:
	get: return vitals.current
var title: String:
	get:
		var label: String = Waters.NAMES[Waters.HAMMER if species == Species.HAMMERHEAD else Waters.WHITE]
		return label + "  ·  APEX" if apex else label
var _bite_cooldown := 0.0
var _reaction := 0.0
var _floor_y := -145.0
var _step := randf_range(0.0, 0.08)
@onready var _player := get_tree().get_first_node_in_group("player") as Node3D
@onready var _seafloor := get_tree().get_first_node_in_group("seafloor")

var state: SharkState = SharkState.PATROL_DEEP
var patrol_center: Vector3 = Vector3.ZERO
var patrol_radius: float = 26.0
var patrol_depth: float = -13.5

var _orbit_angle: float = 0.0
var _orbit_dir: float = 1.0
var _current_speed: float = 3.6
var _swim_cycle: float = 0.0
var _state_timer: float = 0.0
var _bite_anim_timer: float = 0.0
var _jaw_open_amount: float = 0.0

@onready var visuals: Node3D = $Visuals
var _skin := ShaderMaterial.new()
var _aura: ShaderMaterial
var _wake: ApexWake
var _jaw_blend := 0.0
var _pass_left := 0.0


func _ready() -> void:
	var hammer := species == Species.HAMMERHEAD
	if hammer:
		$Visuals/TripoShark.free()
		visuals.add_child(HAMMER.instantiate())
		var head := CollisionShape3D.new()
		var crown := CapsuleShape3D.new()
		crown.height = 2.2
		crown.radius = 0.22
		head.shape = crown
		head.position.z = -1.95
		head.rotation.z = PI / 2.0
		$AttackTarget.add_child(head)
		hunt_speed = 5.2
		bite_damage = 28.0
		max_health = 100.0
	if apex:
		_wake = ApexWake.new(hammer)
		add_child(_wake)
		_aura = ShaderMaterial.new()
		_aura.shader = AURA
		_aura.set_shader_parameter("hammer", hammer)
		_skin.next_pass = _aura
		max_health *= 2.5
		bite_damage *= 1.35
		turn_speed = 0.64
		deep_patrol_speed = 4.1
		hunt_speed *= 1.4
		bite_range *= APEX_SCALE
		visuals.scale *= APEX_SCALE
		$AttackTarget.scale *= APEX_SCALE
	vitals = Health.new(max_health)
	vitals.damaged.connect(_wounded)
	vitals.died.connect(_die)
	var body := visuals.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_skin.shader = SKIN
	_skin.set_shader_parameter("hammer", hammer)
	_skin.set_shader_parameter("apex", apex)
	if not hammer:
		var material := body.get_active_material(0) as StandardMaterial3D
		_skin.set_shader_parameter("skin", material.albedo_texture)
	body.material_override = _skin
	body.extra_cull_margin = 0.7
	body.visibility_range_end = 125.0 if apex else 65.0
	add_to_group("shark")
	_orbit_angle = randf() * TAU
	_orbit_dir = 1.0 if randf() > 0.5 else -1.0
	_swim_cycle = randf() * TAU


func setup_shark(spawn_pos: Vector3, orbit_radius: float, depth_y: float, center := Vector3.ZERO) -> void:
	global_position = spawn_pos
	patrol_radius = orbit_radius
	patrol_depth = depth_y
	patrol_center = center
	_floor_y = _swim_floor(spawn_pos)
	_orbit_angle = atan2(spawn_pos.z - center.z, spawn_pos.x - center.x)


func _outside_home(point: Vector3) -> bool:
	var offset := point - patrol_center
	return apex and Vector2(offset.x, offset.z).length_squared() > Waters.TERRITORY * Waters.TERRITORY


func trigger_player_hunt() -> void:
	if health <= 0.0 or state != SharkState.PATROL_DEEP or not _player or _player.is_dead or _outside_home(_player.global_position):
		return
	state = SharkState.HUNT_PLAYER
	_pass_left = 0.0
	_state_timer = 28.0
	_lost_time = 0.0
	_windup = 0.0
	_last_seen = _player.global_position + Vector3.UP * 0.35
	if apex:
		_player.track_enemy(self)


func receive_weapon_hit(damage: float, attacker: Node) -> void:
	vitals.hit(damage, attacker)


func _wounded(_amount: float, attacker: Node) -> void:
	_reaction = 0.25
	if not apex and health <= max_health * 0.20:
		state = SharkState.RETREAT
		_windup = 0.0
		_state_timer = 6.0
		if attacker and attacker.has_method("track_enemy"):
			attacker.track_enemy(self)
		return
	if state == SharkState.RETREAT:
		reset_to_deep_patrol()
	trigger_player_hunt()
	if attacker and attacker.has_method("track_enemy"):
		attacker.track_enemy(self)


func _die(attacker: Node) -> void:
	set_process(false)
	remove_from_group("shark")
	$AttackTarget.set_deferred("collision_layer", 0)
	defeated.emit(territory)
	var meat := Steak.new()
	meat.portions = 6 if apex else 3
	get_parent().add_child(meat)
	meat.global_position = global_position
	if attacker and attacker.has_method("receive_resources") and not attacker.get("is_dead"):
		attacker.receive_resources({}, title + " abatido. Recolha a carne.")
	# Roll and sink away from the pickup. The carcass cannot bite or drop loot again.
	_skin.set_shader_parameter("wound", 0.0)
	var fall := create_tween().set_parallel()
	if _wake:
		fall.tween_property(_wake.material_override, "shader_parameter/strength", 0.0, 0.65)
	fall.tween_property(visuals, "rotation:z", _orbit_dir * 2.45, 1.05).set_trans(Tween.TRANS_SINE)
	fall.tween_property(visuals, "position", Vector3(0, -1.45, -0.85), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(visuals, "scale", Vector3.ZERO, 0.52).set_delay(0.78)
	fall.chain().tween_callback(queue_free)


func reset_to_deep_patrol() -> void:
	state = SharkState.PATROL_DEEP
	_state_timer = 0.0
	_lost_time = 0.0
	_windup = 0.0
	_jaw_open_amount = 0.0


func _process(delta: float) -> void:
	var player := _player
	var far := 85.0 if apex else 28.0
	if state == SharkState.PATROL_DEEP and player and global_position.distance_squared_to(player.global_position) > far * far:
		_step += delta
		if _step < 0.10:
			return
		delta = _step
		_step = 0.0
	_bite_cooldown = maxf(_bite_cooldown - delta, 0.0)
	if _reaction > 0.0:
		_reaction = maxf(0.0, _reaction - delta)
		_skin.set_shader_parameter("wound", _reaction * 4.0)
	var player_dead: bool = player != null and player.is_dead
	var player_in_water: bool = player != null and player.is_swimming

	if state != SharkState.PATROL_DEEP and (player_dead or (player and _outside_home(player.global_position))):
		reset_to_deep_patrol()

	var target_pos: Vector3 = global_position
	var desired_speed: float = deep_patrol_speed

	match state:
		SharkState.PATROL_DEEP:
			_orbit_angle = wrapf(_orbit_angle + _orbit_dir * (deep_patrol_speed / maxf(patrol_radius, 8.0)) * delta, 0.0, TAU)
			var lead := _orbit_angle + (0.24 * _orbit_dir if apex else 0.0)
			var tx: float = patrol_center.x + cos(lead) * patrol_radius
			var tz: float = patrol_center.z + sin(lead) * patrol_radius
			var ty: float = patrol_depth + sin(_orbit_angle * 2.0) * 2.2
			target_pos = Vector3(tx, ty, tz)
			desired_speed = deep_patrol_speed
			_jaw_open_amount = move_toward(_jaw_open_amount, 0.08, delta * 2.0)

		SharkState.HUNT_PLAYER:
			_state_timer -= delta
			if _state_timer <= 0.0 or not player or player_dead:
				state = SharkState.PATROL_DEEP
			elif player_in_water:
				target_pos = _pursue(player, delta)
				desired_speed = _pursuit_speed
			else:
				_windup = 0.0
				# Jogador está em cima da jangada: o tubarão sobe perto da superfície e rodeia a jangada (estilo Raft!)
				var orbit := 29.0 if apex else 10.5
				_orbit_angle = wrapf(_orbit_angle + _orbit_dir * (stalk_speed / orbit) * delta, 0.0, TAU)
				var anchor: Vector3 = player.global_position
				if apex:
					anchor = patrol_center + (anchor - patrol_center).limit_length(Waters.TERRITORY - orbit)
				target_pos = anchor + Vector3(cos(_orbit_angle), 0, sin(_orbit_angle)) * orbit
				target_pos.y = water_level - (4.0 if apex else 0.95)
				desired_speed = stalk_speed
				_jaw_open_amount = move_toward(_jaw_open_amount, 0.18, delta * 2.5)

		SharkState.RETREAT:
			_state_timer -= delta
			_orbit_angle = wrapf(_orbit_angle + _orbit_dir * 0.45 * delta, 0.0, TAU)
			var cx: float = patrol_center.x + cos(_orbit_angle) * (patrol_radius if apex else 13.0)
			var cz: float = patrol_center.z + sin(_orbit_angle) * (patrol_radius if apex else 13.0)
			target_pos = Vector3(cx, minf(global_position.y - 0.5, water_level - 2.2), cz)
			desired_speed = deep_patrol_speed
			if not apex and health <= max_health * 0.20 and player:
				target_pos = global_position + player.global_position.direction_to(global_position) * 14.0 + Vector3.DOWN * 3.0
				desired_speed = hunt_speed
			_jaw_open_amount = move_toward(_jaw_open_amount, 0.1, delta * 3.0)
			if _state_timer <= 0.0:
				reset_to_deep_patrol()

	# Respeita o relevo do fundo do mar e o nível da água
	var swim_ceiling: float = water_level - (2.35 if apex else 0.75)
	target_pos.y = clampf(target_pos.y, minf(_floor_y, swim_ceiling), swim_ceiling)

	var to_target: Vector3 = target_pos - global_position
	var desired_dir: Vector3 = to_target.normalized() if to_target.length_squared() > 0.01 else -global_transform.basis.z
	desired_dir.y = clampf(desired_dir.y, -0.55, 0.55)
	desired_dir = desired_dir.normalized()

	_current_speed = move_toward(_current_speed, desired_speed, delta * 3.0)
	var current_forward: Vector3 = -global_transform.basis.z
	# Steer sideways when the swimmer passes directly behind the animal.
	if current_forward.dot(desired_dir) < -0.85:
		desired_dir = global_basis.x * _orbit_dir
	var new_forward: Vector3 = current_forward.lerp(desired_dir, clampf(turn_speed * delta, 0.0, 1.0)).normalized()

	var next: Vector3 = global_position + new_forward * _current_speed * delta
	var next_floor: float = _swim_floor(next)
	if next_floor > swim_ceiling:
		var alongshore: Vector3 = new_forward.rotated(Vector3.UP, _orbit_dir * PI * 0.5)
		var alternative: Vector3 = global_position + alongshore * _current_speed * delta
		if _swim_floor(alternative) > swim_ceiling:
			alongshore = new_forward.rotated(Vector3.UP, -_orbit_dir * PI * 0.5)
			alternative = global_position + alongshore * _current_speed * delta
		new_forward = alongshore
		next = alternative
		next_floor = _swim_floor(next)
	if state == SharkState.HUNT_PLAYER and _lost_time > 0.0 and player and not _clear_view(player, next + new_forward * 1.2):
		new_forward = global_basis.x * _orbit_dir
	elif next_floor <= swim_ceiling:
		next.y = clampf(next.y, next_floor, swim_ceiling)
		global_position = next
		_floor_y = next_floor

	if new_forward.length_squared() > 0.001 and absf(new_forward.dot(Vector3.UP)) < 0.98:
		look_at(global_position + new_forward, Vector3.UP)

	_animate_shark_body(delta)


func _pursue(player: Node3D, delta: float) -> Vector3:
	var point := player.global_position + Vector3.UP * 0.35
	if not _clear_view(player, point):
		_lost_time += delta
		_windup = 0.0
		_jaw_open_amount = move_toward(_jaw_open_amount, 0.1, delta * 3.0)
		_pursuit_speed = deep_patrol_speed * 0.7
		if _lost_time >= SEARCH_SECONDS:
			reset_to_deep_patrol()
		return _last_seen

	_last_seen = point
	_lost_time = 0.0
	var distance := global_position.distance_to(point)
	var forward := -global_basis.z
	var toward := global_position.direction_to(point)
	var closing := bite_range + (9.0 if apex else 3.8)
	var aligned := forward.dot(toward) > 0.60
	_pursuit_speed = hunt_speed
	if distance < closing and aligned and _bite_cooldown <= 0.0 and _pass_left <= 0.0:
		if _windup == 0.0:
			lunging.emit(global_position, apex)
		_windup += delta
		var ready := _windup >= (0.60 if apex else 0.32)
		_jaw_open_amount = move_toward(_jaw_open_amount, 1.1, delta * 3.8)
		_pursuit_speed *= (1.55 if species == Species.WHITE else 1.30) if ready else 0.62
		if ready and distance <= bite_range and _can_bite(player, point):
			_perform_bite_on_player(player)
			return point
	else:
		_windup = 0.0
		_jaw_open_amount = move_toward(_jaw_open_amount, 0.18, delta * 3.8)
	if apex:
		point = _aim_pass(point, distance, delta)
	if species == Species.HAMMERHEAD and _pass_left <= 0.0 and distance > closing:
		var arc := smoothstep(closing, closing * 2.4, distance)
		point += toward.cross(Vector3.UP) * _orbit_dir * arc * (16.0 if apex else 5.0)
	return point


# Carry through a missed strike before turning for another pass.
# A 23 m shark cannot pivot in place around a diver at its flank.
func _aim_pass(target: Vector3, distance: float, delta: float) -> Vector3:
	if distance < bite_range - 2.5 and _pass_left <= 0.0:
		_pass_left = 3.5
	if _pass_left <= 0.0:
		return target
	_pass_left = maxf(0.0, _pass_left - delta)
	var ahead := global_position - global_basis.z * 22.0
	var offset := ahead - patrol_center
	var flat := Vector2(offset.x, offset.z).limit_length(Waters.TERRITORY)
	return Vector3(patrol_center.x + flat.x, ahead.y, patrol_center.z + flat.y)


func _swim_floor(point: Vector3) -> float:
	if is_instance_valid(_seafloor):
		return float(_seafloor.get_swim_floor(point.x, point.z)) + (8.5 if apex else 1.5)
	return -28.0


func _can_bite(player: Node3D, point: Vector3) -> bool:
	# A tail sweeping past the swimmer is not a bite. The deck and terrain block it.
	if apex:
		var mouth := visuals.to_global(Vector3(0, -0.14, -1.98))
		if mouth.distance_squared_to(point) > 3.1 * 3.1:
			return false
	if (-global_basis.z).dot(global_position.direction_to(point)) < 0.72:
		return false
	return _clear_view(player, point)


func _clear_view(player: Node3D, point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position, point, 1, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _perform_bite_on_player(player: Node3D) -> void:
	_windup = 0.0
	_bite_anim_timer = 0.45
	_bite_cooldown = 4.2
	if apex:
		player.track_enemy(self)
	_jaw_open_amount = 1.25
	if player.has_method("take_damage"):
		var push_dir: Vector3 = (player.global_position - global_position).normalized()
		push_dir.y = clampf(push_dir.y + 0.2, -0.3, 0.5)
		player.call("take_damage", bite_damage, "Mordida de " + title, push_dir * 7.5)

	# Após uma mordida, afasta-se e volta à patrulha.
	state = SharkState.RETREAT
	_state_timer = 4.2
	_orbit_angle = atan2(global_position.z - patrol_center.z, global_position.x - patrol_center.x) + _orbit_dir * 0.9


func _animate_shark_body(delta: float) -> void:
	var speed_ratio: float = clampf(_current_speed / deep_patrol_speed, 0.6, 2.2)
	_swim_cycle = wrapf(_swim_cycle + delta * (1.55 if apex else 4.4) * speed_ratio, 0.0, TAU)
	var s: float = sin(_swim_cycle)
	var s_lag: float = sin(_swim_cycle - 0.85)
	var c: float = cos(_swim_cycle)

	if visuals:
		visuals.rotation.y = -s * 0.085
		visuals.rotation.z = c * 0.035 + _orbit_dir * (0.16 * sin(minf(1.0, _windup / (0.60 if apex else 0.32)) * PI) - _reaction * 0.52)

	var sweep := Vector2(s * 0.11, s_lag * 0.29)

	_jaw_blend = lerpf(_jaw_blend, _jaw_open_amount, 1.0 - exp(-10.0 * delta))
	if _bite_anim_timer > 0.0:
		_bite_anim_timer = maxf(0.0, _bite_anim_timer - delta)
		_jaw_blend = sin((_bite_anim_timer / 0.45) * PI)
	_swim_pose(_skin, sweep, c * 0.07)
	if _aura:
		_swim_pose(_aura, sweep, c * 0.07)
		_wake.advance(delta, visuals.global_transform, sweep, water_level)


func _swim_pose(mat: ShaderMaterial, sweep: Vector2, lift: float) -> void:
	mat.set_shader_parameter("sweep", sweep)
	mat.set_shader_parameter("jaw", _jaw_blend)
	mat.set_shader_parameter("fin_lift", lift)
