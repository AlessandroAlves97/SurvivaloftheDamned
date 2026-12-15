extends RefCounted

# The player's origin stays on the deck. Only the capsule's top and the eyes move.
const LOWER_BY := 0.56
const TRANSITION := 0.23

var amount := 0.0
var _body: CharacterBody3D
var _collider: CollisionShape3D
var _head: Node3D
var _standing_height: float
var _eye_height: float


func _init(body: CharacterBody3D, collider: CollisionShape3D, head: Node3D) -> void:
	_body = body
	_collider = collider
	_head = head
	_collider.shape = collider.shape.duplicate()
	_standing_height = _collider.shape.height
	_eye_height = head.position.y


func advance(delta: float, requested: bool) -> void:
	var target := 1.0 if requested else 0.0
	if amount == target:
		return
	# Sweep the current capsule to standing height before raising the head.
	var space: float = _standing_height - _collider.shape.height
	if not requested and _body.test_move(_body.global_transform, Vector3.UP * space):
		return
	set_amount(move_toward(amount, target, delta / TRANSITION))


func set_amount(value: float) -> void:
	amount = clampf(value, 0.0, 1.0)
	var offset := LOWER_BY * smoothstep(0.0, 1.0, amount)
	_collider.shape.height = _standing_height - offset
	_collider.position.y = _collider.shape.height * 0.5
	_head.position.y = _eye_height - offset
