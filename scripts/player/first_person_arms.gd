extends Node3D

const HandMeshes := preload("res://scripts/player/hand_meshes.gd")
const GRIP_OFFSET := Vector3(0.0, -0.025, -0.071)

var _anatomy: Array[HandMeshes] = []
var _posed: bool = false
var _arms: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _fingers: Array[Node3D] = []
var _arm_sections: Array[Array] = []
var _rest_sections: Dictionary[MeshInstance3D, Transform3D] = {}


func _ready() -> void:
	for prefix: String in ["Left", "Right"]:
		var arm := get_node(prefix + "Arm") as Node3D
		var hand := arm.get_node(prefix + "Hand") as Node3D
		_arms.append(arm)
		_hands.append(hand)
		_fingers.append(hand.get_node(prefix + "Fingers") as Node3D)
		var sections: Array[MeshInstance3D] = []
		for suffix: String in ["UpperArm", "Sleeve"]:
			var section := arm.get_node(prefix + suffix) as MeshInstance3D
			sections.append(section)
			_rest_sections[section] = section.transform
		var anatomy := HandMeshes.new()
		var forearm := anatomy.build(arm, hand, _fingers.back(), 1.0 if prefix == "Left" else -1.0)
		_anatomy.append(anatomy)
		sections.append(forearm)
		_rest_sections[forearm] = forearm.transform
		_arm_sections.append(sections)


func flex_digits() -> void:
	for index in range(2):
		_anatomy[index].flex(_fingers[index].rotation_degrees.x)


func grip_paddle(index: int, grip: Vector3, shaft_axis: Vector3, eye: Vector3, frame: Basis) -> void:
	var hand_back: Vector3 = (_shoulder(index, eye, frame) - grip).slide(shaft_axis).normalized()
	if hand_back.is_zero_approx():
		hand_back = frame.z.slide(shaft_axis).normalized()
	var hand_basis := Basis(shaft_axis, hand_back.cross(shaft_axis), hand_back)
	_place_wrist(index, grip - hand_basis * GRIP_OFFSET, hand_basis, eye, frame, -51.0)


func climb(ledge: Vector3, eye: Vector3, frame: Basis, progress: float) -> void:
	var reach_weight: float = smoothstep(0.0, 0.19, progress)
	for index in range(2):
		var side: float = -1.0 if index == 0 else 1.0
		var release_delay: float = float(index) * 0.08
		var support: float = reach_weight * (1.0 - smoothstep(0.36 + release_delay, 0.58 + release_delay, progress))
		var reaching: Vector3 = eye + frame * Vector3(0.27 * side, -0.27, -0.43)
		var planted: Vector3 = ledge + frame * Vector3(0.22 * side, 0.06, 0.035)
		_place_wrist(index, reaching.lerp(planted, support), frame, eye, frame, lerpf(-8.0, -34.0, support))


func reset_sections() -> void:
	if _posed:
		for section: MeshInstance3D in _rest_sections:
			section.transform = _rest_sections[section]
	_posed = false


func _shoulder(index: int, eye: Vector3, frame: Basis) -> Vector3:
	var side: float = -1.0 if index == 0 else 1.0
	return eye + frame * Vector3(0.27 * side, -0.33, 0.13)


func _place_wrist(index: int, wrist: Vector3, hand_basis: Basis, eye: Vector3, frame: Basis, curl: float) -> void:
	_posed = true
	var shoulder: Vector3 = _shoulder(index, eye, frame)
	var side: float = -1.0 if index == 0 else 1.0
	var reach: Vector3 = wrist - shoulder
	var bend: Vector3 = (Vector3.DOWN + frame.x * (side * 0.34)).slide(reach.normalized()).normalized()
	var elbow: Vector3 = shoulder.lerp(wrist, 0.53) + bend * clampf(0.16 - reach.length() * 0.18, 0.04, 0.13)
	var forearm: Vector3 = wrist - elbow
	var arm_up: Vector3 = frame.y if absf(forearm.normalized().dot(frame.y)) < 0.95 else frame.z
	var arm_basis := Basis.looking_at(forearm, arm_up)
	_arms[index].global_transform = Transform3D(arm_basis, wrist - arm_basis * _hands[index].position)
	_hands[index].global_basis = hand_basis
	_fingers[index].rotation_degrees.x = curl
	_anatomy[index].flex(curl)

	var sections: Array = _arm_sections[index]
	var elbow_join: Vector3 = elbow.lerp(wrist, 0.10)
	_fit_section(sections[0], shoulder, elbow_join, frame, 0.25)
	_fit_section(sections[1], elbow.lerp(shoulder, 0.12), elbow.lerp(wrist, 0.29), frame, 0.09)
	sections[2].scale.z = forearm.length() / 0.265


func _fit_section(mesh: MeshInstance3D, start: Vector3, finish: Vector3, frame: Basis, mesh_height: float) -> void:
	var segment: Vector3 = finish - start
	var axis: Vector3 = segment.normalized()
	var right: Vector3 = frame.x.slide(axis).normalized()
	if right.is_zero_approx():
		right = frame.z.slide(axis).normalized()
	var section_basis := Basis(right, segment / mesh_height, right.cross(axis))
	mesh.global_transform = Transform3D(section_basis, start.lerp(finish, 0.5))
