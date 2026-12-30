extends Node3D

## Local to the ship, so even an abrupt turn or a loaded voyage keeps the same bearing.
const Plans := preload("res://scripts/structures/ship_plans.gd")
const Pilot := preload("res://scripts/player/helm_pilot.gd")
const DEFAULT_PITCH := -28.0
const RECENTER_DELAY := 2.0
const ZOOM_STEP := .08
const MIN_SCALE := .76
const MAX_SCALE := 1.80
var distance_scale := 1.0
var _base_length: float
var eye := Camera3D.new()
var arm := SpringArm3D.new()
var pilot := MeshInstance3D.new()
var _angles := Vector2.ZERO
var _goal := Vector2.ZERO
var _delay := 0.0


func board(raft, player, initial_scale: float) -> void:
	name = "HelmView"
	var heights: Vector2 = Plans.MAST_HEIGHTS[raft.tier]
	var tallest := maxf(heights.x, heights.y)
	var first_person: Camera3D = player.camera
	raft.add_child(self)
	# Pivot above the deck cargo. The spring arm tests land and structures,
	# never the ship itself or the rigging between the camera and the bow.
	add_child(arm)
	arm.position.y = raft.deck_height() + .38 * tallest
	_base_length = 2.12 * tallest + 1.0
	distance_scale = initial_scale
	_frame_hull(distance_scale)
	arm.margin = .25
	arm.collision_mask = 1
	for part: CollisionObject3D in [player, raft, raft.mast, raft.helm, raft.hull]:
		if part:
			arm.add_excluded_object(part.get_rid())
	var clearance := SphereShape3D.new()
	clearance.radius = .33
	arm.shape = clearance
	_angles = Vector2(0.0, deg_to_rad(DEFAULT_PITCH))
	_goal = _angles
	arm.rotation.x = _angles.y
	arm.add_child(eye)
	# Set the full offset before the first physics frame, including during load.
	eye.position.z = arm.spring_length
	eye.fov = 64.0
	eye.far = first_person.far
	eye.cull_mask = first_person.cull_mask
	eye.make_current()
	pilot.mesh = Pilot.at_wheel()
	pilot.position = raft.helm.position + raft.helm.PILOT_OFFSET
	pilot.rotation.y = PI
	add_child(pilot)


func orbit(motion: Vector2, sensitivity: float) -> void:
	_goal.x = wrapf(_goal.x - motion.x * sensitivity, -PI, PI)
	_goal.y = clampf(_goal.y - motion.y * sensitivity, deg_to_rad(-62), deg_to_rad(-11))
	_delay = RECENTER_DELAY


func zoom(steps: float) -> void:
	distance_scale = clampf(distance_scale + steps * ZOOM_STEP, MIN_SCALE, MAX_SCALE)


func _frame_hull(scale_factor: float) -> void:
	arm.spring_length = _base_length * scale_factor
	# Leave room ahead when cruising, but keep the stern in frame up close.
	eye.rotation.x = deg_to_rad(5.0) * smoothstep(MIN_SCALE, 1.0, scale_factor)


func follow(delta: float, underway: bool) -> void:
	# Smooth the requested distance. The arm can still retract against obstacles.
	_frame_hull(lerpf(arm.spring_length / _base_length, distance_scale, 1.0 - exp(-12.0 * delta)))
	_delay = maxf(0.0, _delay - delta)
	if _delay == 0.0 and underway:
		_goal.x = lerp_angle(_goal.x, 0.0, 1.0 - exp(-2.2 * delta))
	var weight := 1.0 - exp(-16.0 * delta)
	_angles.x = lerp_angle(_angles.x, _goal.x, weight)
	_angles.y = lerpf(_angles.y, _goal.y, weight)
	arm.rotation = Vector3(_angles.y, _angles.x, 0.0)
