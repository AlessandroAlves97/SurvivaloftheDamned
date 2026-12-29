extends StaticBody3D

const Meshes := preload("res://scripts/items/survival_meshes.gd")
const Combat := preload("res://scripts/items/survival_combat.gd")
const TIP_DISTANCE := 0.95

var _owner_player: WeakRef
var _excluded_body: RID
var _original_slot: int
var _water_level: float
var _velocity: Vector3
var _tip: Vector3
var _elapsed: float
var _settled: bool
var condition := preload("res://scripts/items/item_catalog.gd").durability("spear")


func _ready() -> void:
	add_to_group("thrown_spear")
	collision_layer = 0
	collision_mask = 0
	add_child(Meshes.weapon("spear"))
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 0.12, 2.03)
	var collider := CollisionShape3D.new()
	collider.position.z = 0.08
	collider.shape = shape
	add_child(collider)


func launch(player: CharacterBody3D, origin: Vector3, direction: Vector3, slot: int, surface: float) -> void:
	var speed := 13.0 if origin.y < surface else 18.0
	resume_flight(player, origin, direction * speed + player.velocity * 0.45, 0.0, slot, surface)


func resume_flight(player: CharacterBody3D, tip: Vector3, speed: Vector3, elapsed: float, slot: int, surface: float) -> void:
	_owner_player = weakref(player)
	_excluded_body = player.get_rid()
	_original_slot = slot
	_water_level = surface
	_velocity = speed
	_elapsed = elapsed
	_tip = tip
	_pose(tip, speed.normalized())


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _tip.y < _water_level:
		_velocity *= exp(-1.10 * delta)
		_velocity.y -= 2.7 * delta
	else:
		_velocity.y -= 9.8 * delta
	var next_tip: Vector3 = _tip + _velocity * delta
	var hit: Dictionary = Combat.cast(get_world_3d(), _tip, next_tip, _excluded_body)
	if not hit.is_empty():
		var collider: Node = hit.collider
		var struck_raft: Node = collider
		while struck_raft and not struck_raft.is_in_group("raft"):
			struck_raft = struck_raft.get_parent()
		Combat.hit(collider, Combat.SPEAR_THROW_DAMAGE, _owner_player.get_ref())
		condition -= 1
		if condition <= 0:
			var owner_player: Node = _owner_player.get_ref()
			if owner_player:
				owner_player._show_feedback("A lança se partiu no impacto.")
			queue_free()
			return
		_pose(hit.position - _velocity.normalized() * 0.025, _velocity.normalized())
		if struck_raft:
			call_deferred("reparent", struck_raft, true)
		_settle()
		return
	_tip = next_tip
	_pose(_tip, _velocity.normalized())
	if _elapsed > 3.6 and _tip.y < _water_level:
		_settle()


func _pose(tip: Vector3, heading: Vector3) -> void:
	if heading.is_zero_approx():
		return
	var up: Vector3 = Vector3.FORWARD if absf(heading.y) > 0.98 else Vector3.UP
	global_basis = Basis.looking_at(heading, up)
	global_position = tip - heading * TIP_DISTANCE


func _settle() -> void:
	_settled = true
	add_to_group("recoverable")
	set_physics_process(false)
	set_deferred("collision_layer", 2)
	add_to_group("interactable")


func get_interaction_prompt() -> String:
	return "[E] Recolher lança"


func interact(player: Node) -> void:
	if not _settled:
		return
	_settled = false
	player.collect_spear(_original_slot, condition)
	queue_free()
