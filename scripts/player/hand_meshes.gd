extends RefCounted

# One left-arm skin, mirrored at the root for the right arm. The existing
# hand anchors still control held items, independently of the skin.
const MODEL := preload("res://assets/models/player/castaway_arms.glb")
const SKIN_SHADER := preload("res://shaders/castaway_skin.gdshader")
const LINEN_SHADER := preload("res://shaders/nautical.gdshader")
const FOREARM_LENGTH := 0.265
const GRIP_OFFSET := Vector3(0, -0.031, -0.061)
const GRASP := [1.14, 1.18, 1.10, 0.92]
const SPREAD := [0.066, 0.015, -0.023, -0.084]

var _model: Node3D
var _hand: Node3D
var _reflection: Basis
var _skeleton: Skeleton3D
var _elbow: int
var _radius: int
var _wrist: int
var _palm: int
var _axes: Basis
var _digits: Array[Vector3i] = []
var _thumb_rest: Quaternion


func build(arm: Node3D, hand: Node3D, sections: Array[MeshInstance3D], left: bool) -> void:
	_hand = hand
	_reflection = Basis.IDENTITY if left else Basis.FLIP_X
	_model = MODEL.instantiate() as Node3D
	_model.transform = Transform3D(_reflection, hand.position)
	_skeleton = _model.get_node("Armature/Skeleton3D")
	var skin := _skeleton.get_node("Forearm") as MeshInstance3D
	var complexion := ShaderMaterial.new()
	complexion.shader = SKIN_SHADER
	skin.material_override = complexion
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cuff and upper sleeve follow the shoulder and elbow markers directly.
	var linen := ShaderMaterial.new()
	linen.shader = LINEN_SHADER
	for i in sections.size():
		var piece := _model.get_node("Shirt" if i == 0 else "Cuff") as MeshInstance3D
		sections[i].mesh = piece.mesh
		sections[i].material_override = linen
		sections[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.free()
	arm.add_child(_model)
	_elbow = _skeleton.find_bone("Elbow")
	_radius = _skeleton.find_bone("Radius")
	_wrist = _skeleton.find_bone("Wrist")
	_palm = _skeleton.find_bone("Palm")
	_axes = _skeleton.get_bone_global_rest(_palm).basis
	for prefix in ["Digit0", "Digit1", "Digit2", "Digit3", "Thumb"]:
		_digits.append(Vector3i(_skeleton.find_bone(prefix + "A"),
				_skeleton.find_bone(prefix + "B"), _skeleton.find_bone(prefix + "C")))
	_thumb_rest = _skeleton.get_bone_rest(_digits[4].x).basis.get_rotation_quaternion()


func flex(curl: float, reach: float = 1.0, handle: Node3D = null, cupped := false, grip_angle := 0.0) -> void:
	var palm := _hand.basis
	_model.transform = Transform3D(_reflection, _hand.position)
	if handle:
		# The animation drives the item. Fit the palm across its shaft without
		# changing the item path, the camera or the position of the elbow.
		var across := -(palm * handle.basis.y).normalized()
		var back := Vector3.BACK.slide(across).normalized()
		if not back.is_zero_approx():
			palm = Basis(across, back.cross(across), back)
			# Rotate around the centre of the grasp, keeping the hilt in the palm.
			if not is_zero_approx(grip_angle):
				palm = palm.rotated(palm.y, grip_angle)
			var wrist := _hand.transform * handle.position - palm * GRIP_OFFSET
			var forearm := wrist - (_hand.position + Vector3.BACK * FOREARM_LENGTH)
			var turn := Basis(Quaternion(Vector3.FORWARD, forearm.normalized()))
			_model.transform = Transform3D(turn * _reflection, wrist)
			palm = turn.inverse() * palm
			reach = forearm.length() / FOREARM_LENGTH
	_pose_wrist(palm, reach)
	_pose_digits(curl, cupped)


func _pose_wrist(palm: Basis, reach: float) -> void:
	# The Blender skeleton uses +Y along each bone. Isolate axial rotation
	# from the wrist bend so a turned palm doesn't pinch the forearm.
	var local := _reflection * palm * _reflection
	var pose := (_axes.inverse() * local * _axes).get_rotation_quaternion()
	var twist := Quaternion(0.0, pose.y, 0.0, pose.w)
	twist = twist.normalized() if twist.length_squared() > 0.0001 else Quaternion.IDENTITY
	var bend := Quaternion.IDENTITY.slerp(twist.inverse() * pose, 0.5)
	_skeleton.set_bone_pose_position(_elbow, _skeleton.get_bone_rest(_elbow).origin * reach)
	# Translate both ends instead of scaling a parent of a rotated wrist.
	# The skin weights distribute the change in length along the forearm.
	_skeleton.set_bone_pose_position(_radius, _skeleton.get_bone_rest(_radius).origin * reach)
	var roll := Quaternion.IDENTITY.slerp(twist, 0.78)
	_skeleton.set_bone_pose_rotation(_elbow, _axes.get_rotation_quaternion() * roll)
	_skeleton.set_bone_pose_rotation(_radius, roll.inverse() * twist)
	_skeleton.set_bone_pose_rotation(_wrist, bend)
	_skeleton.set_bone_pose_rotation(_palm, bend)


func _pose_digits(curl: float, cupped: bool) -> void:
	var grip := clampf(-curl / 51.0, 0.0, 1.0)
	# Empty hands can close past the cylinder left for a tool handle.
	var fist := smoothstep(51.0, 70.0, -curl)
	for i in range(4):
		var finger := _digits[i]
		var spread: float = SPREAD[i] * (1.0 - grip)
		var bend := curl * lerpf(1.06 + 0.085 * i, GRASP[i], smoothstep(0.48, 0.84, grip))
		var base := deg_to_rad(lerpf(bend, -78.0 - 2.0 * i, fist))
		_skeleton.set_bone_pose_rotation(finger.x, Quaternion(Vector3.BACK, -spread) * Quaternion(Vector3.RIGHT, base))
		_skeleton.set_bone_pose_rotation(finger.y, Quaternion(Vector3.RIGHT, deg_to_rad(-grip * lerpf(76.0 - 3.0 * i, 102.0, fist))))
		_skeleton.set_bone_pose_rotation(finger.z, Quaternion(Vector3.RIGHT, deg_to_rad(-grip * lerpf(44.0 + 2.0 * i, 62.0, fist))))
	var thumb := _digits[4]
	var opposition := Quaternion(Vector3.BACK, 0.07 + grip * 0.62 + fist * 0.17)
	var lift := 0.48 * smoothstep(-13.0, -4.0, curl) - 0.52 * grip + fist * 0.14
	if cupped:
		# Bring the thumb around the near side, opposite the fingertips.
		lift = -0.88
		opposition = Quaternion(Vector3.BACK, 0.49)
	_skeleton.set_bone_pose_rotation(thumb.x, Quaternion(Vector3.RIGHT, lift) * opposition * _thumb_rest)
	_skeleton.set_bone_pose_rotation(thumb.y, Quaternion(Vector3.BACK, 0.05 + 0.40 * grip + 0.17 * fist))
	_skeleton.set_bone_pose_rotation(thumb.z, Quaternion(Vector3.BACK, 0.02 + 0.62 * grip))
