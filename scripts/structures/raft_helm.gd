extends StaticBody3D

var installed: bool = false
var _turn: float = 0.0
var _angle: float = 0.0

@onready var _wheel: Node3D = $Wheel
@onready var _rudder: Node3D = $Rudder


func install() -> bool:
	if installed:
		return false
	installed = true
	collision_layer = 3
	add_to_group("interactable")
	show()
	return true


func get_interaction_prompt() -> String:
	return "[E] Assumir o timão"


func set_turn(turn: float) -> void:
	_turn = turn


func _process(delta: float) -> void:
	if not installed:
		return
	_angle = move_toward(_angle, _turn, delta * 3.5)
	_wheel.rotation.z = -_angle * 1.1
	_rudder.rotation.y = -_angle * 0.46
