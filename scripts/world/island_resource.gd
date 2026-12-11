extends StaticBody3D

enum Kind { TREE, FIBER, STONE }

signal remaining_changed(remaining: int)

const TREE_HITS := 3

var kind: Kind
var amount: int
var remaining: int
var standing: MeshInstance3D
var stump: MeshInstance3D
var hit_shape: CollisionShape3D


func _ready() -> void:
	if remaining > 0:
		add_to_group("island_resource")


func get_interaction_prompt() -> String:
	match kind:
		Kind.TREE:
			return "Equipe o machado para cortar a árvore"
		Kind.FIBER:
			return "[E] Colher fibras"
		Kind.STONE:
			return "[E] Recolher pedra"
	return ""


func interact(player: Node) -> void:
	if remaining <= 0:
		return
	match kind:
		Kind.FIBER:
			_collect(player, "fiber", "+%d fibras vegetais" % amount)
		Kind.STONE:
			_collect(player, "stone", "+%d pedra" % amount)


func _collect(player: Node, item_id: String, feedback: String) -> void:
	remaining = 0
	remaining_changed.emit(remaining)
	player.receive_resources({item_id: amount}, feedback)
	queue_free()


func can_take_axe_hit() -> bool:
	return kind == Kind.TREE and remaining > 0


func get_axe_prompt() -> String:
	return "[Clique Esq.] Cortar árvore · %d/%d golpes" % [TREE_HITS - remaining, TREE_HITS]


func hit_with_axe(player: Node3D) -> void:
	if not can_take_axe_hit():
		return
	remaining -= 1
	remaining_changed.emit(remaining)
	if remaining > 0:
		player.receive_resources({}, "Árvore · %d/%d golpes" % [TREE_HITS - remaining, TREE_HITS])
		return
	remove_from_group("island_resource")
	hit_shape.set_deferred("disabled", true)
	stump.show()
	player.receive_resources({"wood": amount}, "Árvore cortada. +%d madeiras" % amount)
	var away: Vector3 = global_position - player.global_position
	away.y = 0.0
	var local_away: Vector3 = global_basis.inverse() * away.normalized() if not away.is_zero_approx() else Vector3.FORWARD
	var axis: Vector3 = Vector3.UP.cross(local_away).normalized()
	var fall := create_tween()
	fall.tween_property(standing, "quaternion", Quaternion(axis, deg_to_rad(95.0)), 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_interval(0.65)
	fall.tween_callback(standing.hide)
