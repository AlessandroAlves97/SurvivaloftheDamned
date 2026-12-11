extends StaticBody3D

enum Species { REEF, FAN, SILVER, LANTERN }

# Each range is measured downwards from the water surface.
const DEPTH_RANGES: Array[Vector2] = [Vector2(1.8, 24), Vector2(3, 31), Vector2(16, 65), Vector2(42, 145)]
const NAMES: Array[String] = ["Peixe-Recife", "Peixe-Leque", "Peixe-Prateado", "Peixe-Lanterna"]
const BODY_COLORS: Array[Color] = [
	Color(0.07, 0.55, 0.83), Color(0.96, 0.34, 0.13), Color(0.67, 0.79, 0.86), Color(0.08, 0.17, 0.28),
]
const ACCENT_COLORS: Array[Color] = [
	Color(1.0, 0.82, 0.26), Color(1.0, 0.82, 0.50), Color(0.32, 0.46, 0.56), Color(0.13, 0.90, 0.81),
]
const BODY_SHAPES: Array[Vector3] = [
	Vector3(0.52, 0.78, 1.55), Vector3(0.45, 1.52, 1.18), Vector3(0.55, 0.53, 2.25), Vector3(0.85, 0.86, 1.88),
]

static var _body_materials: Dictionary[int, StandardMaterial3D] = {}
static var _accent_materials: Dictionary[int, StandardMaterial3D] = {}

@export var swim_speed: float = 2.4
@export var dart_speed: float = 4.6
@export var turn_speed: float = 3.2
@export var roam_radius: float = 12.0
@export var water_level: float = 0.0

var species_name: String = "Peixe"
var home_position: Vector3 = Vector3.ZERO
var _target_dir: Vector3 = Vector3.FORWARD
var _current_speed: float = 2.4
var _swim_cycle: float = 0.0
var _retarget_timer: float = 0.0
var species: Species = Species.REEF
var _habitat: Vector2
var _seafloor: Node
var _health: float = 24.0

@onready var visuals: Node3D = $Visuals
@onready var tail_pivot: Node3D = $Visuals/TailPivot
@onready var left_fin: Node3D = $Visuals/LeftPectoralFin
@onready var right_fin: Node3D = $Visuals/RightPectoralFin
@onready var body_mesh: MeshInstance3D = $Visuals/BodyMesh
@onready var stripe_mesh: MeshInstance3D = $Visuals/StripeMesh
@onready var dorsal_mesh: MeshInstance3D = $Visuals/DorsalFin
@onready var tail_upper: MeshInstance3D = $Visuals/TailPivot/TailUpper
@onready var tail_lower: MeshInstance3D = $Visuals/TailPivot/TailLower


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("fish")
	if home_position == Vector3.ZERO:
		home_position = global_position
	_swim_cycle = randf() * TAU
	_retarget_timer = randf_range(1.5, 4.0)
	_pick_new_direction()
	_seafloor = get_tree().get_first_node_in_group("seafloor")
	_apply_species_style()
	for mesh: MeshInstance3D in visuals.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func setup_fish(spawn_pos: Vector3, home_pos: Vector3, species_idx: int = -1) -> void:
	global_position = spawn_pos
	home_position = home_pos
	species = clampi(species_idx, 0, NAMES.size() - 1) as Species
	_apply_species_style()


static func species_for_depth(depth: float, shallow_variant: bool) -> Species:
	if depth >= 48.0:
		return Species.LANTERN
	if depth >= 24.0:
		return Species.SILVER if depth >= 31.0 or not shallow_variant else Species.FAN
	return Species.FAN if shallow_variant and depth >= 3.0 else Species.REEF


func _apply_species_style() -> void:
	species_name = NAMES[species]
	_habitat = DEPTH_RANGES[species]
	if not _body_materials.has(species):
		var body := StandardMaterial3D.new()
		body.albedo_color = BODY_COLORS[species]
		body.roughness = 0.42
		body.metallic = 0.32 if species == Species.SILVER else 0.08
		_body_materials[species] = body
		var accent := StandardMaterial3D.new()
		accent.albedo_color = ACCENT_COLORS[species]
		accent.roughness = 0.52
		if species == Species.LANTERN:
			accent.emission_enabled = true
			accent.emission = ACCENT_COLORS[species]
			accent.emission_energy_multiplier = 0.82
		_accent_materials[species] = accent
	body_mesh.material_override = _body_materials[species]
	body_mesh.scale = BODY_SHAPES[species]
	var accent: StandardMaterial3D = _accent_materials[species]
	stripe_mesh.material_override = accent
	stripe_mesh.scale = body_mesh.scale * Vector3(1.02, 1.02, 0.27)
	dorsal_mesh.material_override = accent
	$Visuals/VentralFin.material_override = accent
	$Visuals/LeftPectoralFin/Mesh.material_override = accent
	$Visuals/RightPectoralFin/Mesh.material_override = accent
	tail_upper.material_override = accent
	tail_lower.material_override = accent
	var tail_span: float = 1.0
	var dorsal_height: float = 1.0
	var fin_length: float = 1.0
	match species:
		Species.FAN:
			tail_span = 1.45
			dorsal_height = 1.90
			fin_length = 0.70
		Species.SILVER:
			tail_span = 0.88
			dorsal_height = 0.65
			fin_length = 1.50
		Species.LANTERN:
			tail_span = 0.67
			dorsal_height = 0.52
			fin_length = 0.90
	dorsal_mesh.position.y = body_mesh.scale.y * 0.16
	dorsal_mesh.scale = Vector3(1.0, dorsal_height, fin_length)
	$Visuals/VentralFin.position.y = -body_mesh.scale.y * 0.14
	tail_pivot.position.z = body_mesh.scale.z * 0.15
	tail_upper.position.y = 0.055 * tail_span
	tail_lower.position.y = -0.055 * tail_span
	tail_upper.scale = Vector3(1.0, tail_span, fin_length)
	tail_lower.scale = tail_upper.scale
	for side: int in [-1, 1]:
		var eye: MeshInstance3D = $Visuals/LeftEye if side < 0 else $Visuals/RightEye
		eye.position = Vector3(side * body_mesh.scale.x * 0.141, body_mesh.scale.y * 0.046, -body_mesh.scale.z * 0.10)
		eye.scale = Vector3.ONE * (1.37 if species == Species.LANTERN else 1.0)
	$Visuals/Lure.visible = species == Species.LANTERN
	$Visuals/Lure/Light.material_override = accent


func _floor_at(point: Vector3) -> float:
	return float(_seafloor.call("get_seafloor_height", point.x, point.z)) if is_instance_valid(_seafloor) else -145.0


func _process(delta: float) -> void:
	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_retarget_timer = randf_range(2.2, 5.0)
		_pick_new_direction()

	var target_spd: float = swim_speed
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var dist_to_player: float = global_position.distance_to(player.global_position)
		if dist_to_player < 2.2:
			# Reage sutilmente à aproximação rápida, mas permite ser alcançado pelo jogador
			var away: Vector3 = (global_position - player.global_position).normalized()
			_target_dir = (_target_dir.lerp(away, 0.35)).normalized()
			target_spd = dart_speed

	var min_y: float = maxf(water_level - _habitat.y, _floor_at(global_position) + 0.85)
	var max_y: float = water_level - _habitat.x
	if global_position.y > max_y:
		_target_dir.y = -absf(_target_dir.y) - 0.35
		_target_dir = _target_dir.normalized()
	elif global_position.y < min_y:
		_target_dir.y = absf(_target_dir.y) + 0.45
		_target_dir = _target_dir.normalized()

	# Se afastar demais do ponto de origem (recife/caverna), volta suavemente
	var to_home: Vector3 = home_position - global_position
	if to_home.length() > roam_radius:
		_target_dir = _target_dir.lerp(to_home.normalized(), delta * 1.8).normalized()

	_current_speed = lerpf(_current_speed, target_spd, delta * 3.5)

	var current_forward: Vector3 = -global_transform.basis.z
	var new_forward: Vector3 = current_forward.lerp(_target_dir, clampf(turn_speed * delta, 0.0, 1.0)).normalized()
	new_forward.y = clampf(new_forward.y, -0.45, 0.45)
	new_forward = new_forward.normalized()

	var next: Vector3 = global_position + new_forward * _current_speed * delta
	var next_floor: float = maxf(water_level - _habitat.y, _floor_at(next) + 0.85)
	if next_floor <= max_y and next_floor <= global_position.y + 0.55:
		next.y = clampf(next.y, next_floor, max_y)
		global_position = next
	else:
		# Turn back before reaching a beach or swimming through a rock shelf.
		_target_dir = to_home.normalized() if to_home.length_squared() > 0.4 else -new_forward
		_retarget_timer = maxf(_retarget_timer, 0.8)

	if new_forward.length_squared() > 0.001 and absf(new_forward.dot(Vector3.UP)) < 0.98:
		look_at(global_position + new_forward, Vector3.UP)

	# Animação de nado da cauda e nadadeiras
	var wag_freq: float = lerpf(6.5, 13.5, clampf((_current_speed - swim_speed) / maxf(dart_speed - swim_speed, 0.1), 0.0, 1.0))
	_swim_cycle = wrapf(_swim_cycle + delta * wag_freq, 0.0, TAU)
	var s: float = sin(_swim_cycle)
	var c: float = cos(_swim_cycle)

	if tail_pivot:
		tail_pivot.rotation.y = s * 0.42
	if visuals:
		visuals.rotation.y = -s * 0.09
		visuals.rotation.z = c * 0.05
	if left_fin:
		left_fin.rotation.z = 0.25 + s * 0.22
	if right_fin:
		right_fin.rotation.z = -0.25 - s * 0.22


func _pick_new_direction() -> void:
	var rand_angle: float = randf() * TAU
	var vertical_bias: float = randf_range(-0.22, 0.22)
	var dir := Vector3(cos(rand_angle), vertical_bias, sin(rand_angle)).normalized()
	var to_home: Vector3 = home_position - global_position
	if to_home.length() > roam_radius * 0.65:
		dir = dir.lerp(to_home.normalized(), 0.55).normalized()
	_target_dir = dir


func get_interaction_prompt() -> String:
	return "[E] Coletar %s (+1 Peixe)" % species_name


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and is_instance_valid(player) and player.has_method("add_fish"):
		player.add_fish(1)
		queue_free()


func receive_weapon_hit(damage: float, player: Node) -> void:
	_health -= damage
	if _health <= 0.0:
		if is_instance_valid(player) and not player.get("is_dead"):
			interact(player)
		else:
			queue_free()
