extends StaticBody3D

const Models := preload("res://scripts/creatures/fish_models.gd")
const Species := Models.Species

# Each range is measured downwards from the water surface.
const DEPTH_RANGES: Array[Vector2] = [Vector2(1.8, 24), Vector2(3, 31), Vector2(16, 65), Vector2(42, 145)]
const NAMES: Array[String] = ["Peixe-Recife", "Peixe-Leque", "Peixe-Prateado", "Peixe-Lanterna"]

@export var use_blender_model := true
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
var _bottom: float
var _step := randf_range(0.0, 0.12)
var _lure_light: OmniLight3D

@onready var _player := get_tree().get_first_node_in_group("player") as Node3D
@onready var visuals: Node3D = $Visuals
@onready var tail_pivot: Node3D = $Visuals/TailPivot
@onready var left_fin: Node3D = $Visuals/LeftPectoralFin
@onready var right_fin: Node3D = $Visuals/RightPectoralFin
@onready var lure: MeshInstance3D = $Visuals/Lure
@onready var body_mesh: MeshInstance3D = $Visuals/BodyMesh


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
		mesh.visibility_range_end = 42.0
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
	_bottom = _floor_at(global_position)
	var glow_offset := Vector3.ZERO
	lure.visible = species == Species.LANTERN
	lure.transform = Transform3D.IDENTITY
	lure.mesh = null
	body_mesh.lod_bias = 0.72 if lure.visible and use_blender_model else 1.0
	if use_blender_model:
		glow_offset = Models.BlenderFish.model(species).fit(visuals)
	else:
		for part: MeshInstance3D in visuals.get_children():
			part.material_override = null
		var parts := Models.parts(species)
		var size: Vector3 = Models.FORM[species]
		body_mesh.mesh = parts[0]
		$Visuals/TailPivot.mesh = parts[1]
		tail_pivot.position.z = size.z * 0.88
		$Visuals/LeftPectoralFin.mesh = parts[2]
		$Visuals/RightPectoralFin.mesh = parts[2]
		left_fin.scale.x = -1.0
		left_fin.position = Vector3(-size.x * 0.91, -size.y * 0.16, -size.z * 0.29)
		right_fin.position = left_fin.position * Vector3(-1, 1, 1)
		lure.mesh = parts[3] if lure.visible else null
		if lure.visible:
			glow_offset = lure.mesh.get_aabb().get_center()
	if not lure.visible:
		return
	if not _lure_light:
		_lure_light = OmniLight3D.new()
		_lure_light.light_color = Color("58eaff")
		_lure_light.omni_range = 0.93
		_lure_light.omni_attenuation = 1.6
		_lure_light.distance_fade_enabled = true
		_lure_light.distance_fade_begin = 5.0
		_lure_light.distance_fade_length = 3.0
		lure.add_child(_lure_light)
		_lure_light.light_energy = 0.43
	_lure_light.position = glow_offset


func _floor_at(point: Vector3) -> float:
	return float(_seafloor.call("get_swim_floor", point.x, point.z)) if is_instance_valid(_seafloor) else -145.0


func _process(delta: float) -> void:
	if _player:
		var d2 := global_position.distance_squared_to(_player.global_position)
		if d2 > 12.0 * 12.0:
			_step += delta
			if _step < (0.15 if d2 > 24.0 * 24.0 else 0.05):
				return
			delta = _step
			_step = 0.0
	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_retarget_timer = randf_range(2.2, 5.0)
		_pick_new_direction()

	var target_spd: float = swim_speed
	if is_instance_valid(_player):
		var dist_to_player: float = global_position.distance_to(_player.global_position)
		if dist_to_player < 2.2:
			# Reage sutilmente à aproximação rápida, mas permite ser alcançado pelo jogador
			var away: Vector3 = (global_position - _player.global_position).normalized()
			_target_dir = (_target_dir.lerp(away, 0.35)).normalized()
			target_spd = dart_speed

	var min_y: float = maxf(water_level - _habitat.y, _bottom + 0.85)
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
		_target_dir = _target_dir.lerp(to_home.normalized(), 1.0 - exp(-1.8 * delta)).normalized()

	_current_speed = lerpf(_current_speed, target_spd, 1.0 - exp(-3.5 * delta))

	var current_forward: Vector3 = -global_transform.basis.z
	var new_forward: Vector3 = current_forward.lerp(_target_dir, clampf(turn_speed * delta, 0.0, 1.0)).normalized()
	new_forward.y = clampf(new_forward.y, -0.45, 0.45)
	new_forward = new_forward.normalized()

	var next: Vector3 = global_position + new_forward * _current_speed * delta
	var bottom := _floor_at(next)
	var next_floor: float = maxf(water_level - _habitat.y, bottom + 0.85)
	if next_floor <= max_y and next_floor <= global_position.y + 0.55:
		next.y = clampf(next.y, next_floor, max_y)
		global_position = next
		_bottom = bottom
	else:
		# Turn back before reaching a beach or swimming through a rock shelf.
		_target_dir = to_home.normalized() if to_home.length_squared() > 0.4 else -new_forward
		_retarget_timer = maxf(_retarget_timer, 0.8)

	if new_forward.length_squared() > 0.001 and absf(new_forward.dot(Vector3.UP)) < 0.98:
		look_at(global_position + new_forward, Vector3.UP)

	animate_swim(delta)


func animate_swim(delta: float) -> void:
	var wag_freq: float = lerpf(6.5, 13.5, clampf((_current_speed - swim_speed) / maxf(dart_speed - swim_speed, 0.1), 0.0, 1.0))
	_swim_cycle = wrapf(_swim_cycle + delta * wag_freq, 0.0, TAU)
	var s: float = sin(_swim_cycle)
	var c: float = cos(_swim_cycle)

	if _lure_light and species == Species.LANTERN:
		_lure_light.light_energy = 0.43 + 0.09 * s
		if use_blender_model:
			lure.rotation.x = 0.038 * sin(_swim_cycle - 0.9)
			lure.rotation.y = 0.054 * c
	if tail_pivot:
		tail_pivot.rotation.y = sin(_swim_cycle - 0.58) * 0.48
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
