extends Node3D

const STROKE_SECONDS: float = 1.12
const FirstPersonArms := preload("res://scripts/player/first_person_arms.gd")

var _phase: float = 0.0
var _direction: float = 0.0
var _edge: Vector3 = Vector3.ZERO
var _edge_distance: float = 0.0
var _posing: bool = false

@onready var _upper_grip: Marker3D = $PaddleRig/UpperGrip
@onready var _lower_grip: Marker3D = $PaddleRig/LowerGrip
@onready var _blade_tip: Marker3D = $PaddleRig/BladeTip


func is_pulling() -> bool:
	return _phase > 0.20 and _phase < 0.63


func advance_stroke(edge: Vector3, direction: float, distance: float, delta: float) -> float:
	if direction == 0.0 or edge.is_zero_approx():
		_direction = 0.0
		_phase = 0.0
		return 0.0
	if _direction != direction or _edge.dot(edge) < 0.75:
		_phase = 0.0
	_direction = direction
	_edge = edge
	_edge_distance = distance
	_phase = fposmod(_phase + delta / STROKE_SECONDS, 1.0)
	return smoothstep(0.20, 0.29, _phase) * (1.0 - smoothstep(0.52, 0.63, _phase))


func pose(camera: Camera3D, body: Node3D, arms: FirstPersonArms, bow: Vector3, water_height: float, equip_dip: float, delta: float) -> void:
	var frame: Basis = body.global_basis.orthonormalized()
	var eye: Vector3 = camera.global_position
	var side: float = 1.0
	var shaft: Vector3
	var pivot: Vector3

	if _direction == 0.0:
		var grip: Vector3 = camera.to_global(Vector3(-0.24, -0.30 - equip_dip * 0.09, -0.64))
		shaft = camera.global_basis * Vector3(0.70, -0.29, -0.65).normalized()
		pivot = grip - shaft * _upper_grip.position.y
	else:
		side = -1.0 if frame.x.dot(_edge) < -0.05 else 1.0
		var tangent: Vector3 = bow
		var progress := _blade_path(_phase)
		var tip: Vector3 = body.global_position + _edge * (_edge_distance + 0.31) + tangent * (0.48 + progress.x * _direction)
		tip.y = water_height + progress.y
		var reach: float = lerpf(0.83, 0.66, smoothstep(0.18, 0.65, _phase))
		var grip: Vector3 = eye + frame * Vector3(-0.15 * side, -0.39, -reach)
		shaft = (tip - grip).normalized()
		pivot = tip - shaft * _blade_tip.position.y

	var blade_face: Vector3 = frame.z.slide(shaft).normalized()
	if blade_face.is_zero_approx():
		blade_face = frame.x.slide(shaft).normalized()
	var target := Transform3D(Basis(shaft.cross(blade_face), shaft, blade_face), pivot)
	global_transform = global_transform.interpolate_with(target, 1.0 - exp(-22.0 * delta)) if _posing else target
	_posing = true
	visible = true

	var lower_hand: int = 1 if side > 0 else 0
	var hand_axis: Vector3 = global_basis.y * side
	arms.grip_paddle(1 - lower_hand, _upper_grip.global_position, hand_axis, eye, frame)
	arms.grip_paddle(lower_hand, _lower_grip.global_position, hand_axis, eye, frame)


func stow() -> void:
	_posing = false
	visible = false


func _blade_path(phase: float) -> Vector2:
	# Alcance e entrada, puxada submersa, saída e recuperação acima da água.
	if phase < 0.20:
		return Vector2(0.31, 0.30).lerp(Vector2(0.52, -0.26), smoothstep(0.0, 0.20, phase))
	if phase < 0.63:
		return Vector2(lerpf(0.52, -0.38, smoothstep(0.20, 0.63, phase)), -0.26)
	if phase < 0.77:
		return Vector2(-0.38, lerpf(-0.26, 0.30, smoothstep(0.63, 0.77, phase)))
	return Vector2(lerpf(-0.38, 0.31, smoothstep(0.77, 1.0, phase)), 0.30)
