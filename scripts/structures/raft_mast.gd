extends StaticBody3D

signal canvas_changed(raised: bool)

const REPAIR_COST: int = 8

var repaired: bool = false
var sail_raised: bool = false

@onready var _broken_mast: Node3D = $BrokenMast
@onready var _broken_collision: CollisionShape3D = $BrokenMastCollision
@onready var _pole: MeshInstance3D = $Pole
@onready var _pole_collision: CollisionShape3D = $MastCollision
@onready var _sail: Node3D = $Sail
@onready var _raised_cloth: MeshInstance3D = $Sail/RaisedCloth
@onready var _furled_cloth: MeshInstance3D = $Sail/FurledCloth


func _ready() -> void:
	add_to_group("interactable")


func get_interaction_prompt() -> String:
	if not repaired:
		return "Consertar Mastro (%d madeiras)" % REPAIR_COST
	return "[E] Recolher vela" if sail_raised else "[E] Abrir vela"


func interact(player: Node) -> void:
	if player.has_method("use_raft_mast"):
		player.use_raft_mast(self)


func repair() -> bool:
	if repaired:
		return false
	repaired = true
	_broken_mast.hide()
	_broken_collision.set_deferred("disabled", true)
	_pole.show()
	_pole_collision.set_deferred("disabled", false)
	_sail.show()
	_raised_cloth.hide()
	_furled_cloth.show()
	return true


func toggle_sail() -> void:
	if repaired:
		sail_raised = not sail_raised
		_raised_cloth.visible = sail_raised
		_furled_cloth.visible = not sail_raised
		canvas_changed.emit(sail_raised)
