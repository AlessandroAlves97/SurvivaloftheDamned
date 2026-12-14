extends StaticBody3D

const FruitModels := preload("res://scripts/items/fruit_models.gd")
const HarvestDebris := preload("res://scripts/effects/harvest_debris.gd")

enum Kind { TREE, FIBER, STONE, MINEABLE_ROCK }

signal fruit_dropped(item: String, start: Vector3, base: Vector3, index: int)
signal remaining_changed(remaining: int)

var kind: Kind
var amount: int
var total_hits: int = 1
var remaining: int
var standing: MeshInstance3D
var stump: MeshInstance3D
var hit_shape: CollisionShape3D
var rock_hull: ConvexPolygonShape3D
var _fruit := ""
var _crop: Array[MeshInstance3D] = []
var _shrink_tween: Tween


func grow_fruit(item: String) -> void:
	if item.is_empty() or remaining <= 0:
		return
	_fruit = item
	for point: Vector3 in FruitModels.CLUSTERS[item]:
		var fruit := MeshInstance3D.new()
		fruit.mesh = FruitModels.model(item)
		fruit.position = point
		fruit.visibility_range_end = 38.0
		fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		standing.add_child(fruit)
		_crop.append(fruit)
	# One fruit fell with the first hit, even if the island has since unloaded.
	_crop[0].visible = remaining == total_hits


func _drop_fruit() -> void:
	for i in range(_crop.size()):
		var fruit := _crop[i]
		if fruit.visible and (i == 0 or remaining == 0):
			fruit.hide()
			fruit_dropped.emit(_fruit, fruit.global_position, global_position, i)


func _ready() -> void:
	if remaining > 0:
		add_to_group("island_resource")
	if kind == Kind.MINEABLE_ROCK and remaining < total_hits:
		_shrink_rock(false)


func get_interaction_prompt() -> String:
	match kind:
		Kind.TREE:
			return "Equipe o machado para cortar a árvore"
		Kind.FIBER:
			return "[E] Colher fibras"
		Kind.STONE:
			return "[E] Recolher pedra"
		Kind.MINEABLE_ROCK:
			return "Equipe a picareta para minerar a rocha"
	return ""


func interact(player: Node) -> void:
	if remaining <= 0:
		return
	match kind:
		Kind.FIBER:
			_collect(player, "fiber", "+%d fibras vegetais" % amount)
		Kind.STONE:
			_collect(player, "stone", "+%d %s" % [amount, "pedra" if amount == 1 else "pedras"])


func _collect(player: Node, item_id: String, feedback: String) -> void:
	remaining = 0
	remaining_changed.emit(remaining)
	player.receive_resources({item_id: amount}, feedback)
	queue_free()


func can_take_tool_hit(tool: String) -> bool:
	return remaining > 0 and ((kind == Kind.TREE and tool == "axe") or (kind == Kind.MINEABLE_ROCK and tool == "pickaxe"))


func get_tool_prompt() -> String:
	return "[Clique Esq.] Cortar árvore" if kind == Kind.TREE else "[Clique Esq.] Minerar rocha"


func take_tool_hit(tool: String, player: Node3D, impact_point: Vector3) -> void:
	if not can_take_tool_hit(tool):
		return
	remaining -= 1
	remaining_changed.emit(remaining)
	var seed_value: int = hash([name, remaining])
	if kind == Kind.MINEABLE_ROCK:
		var final_blow: bool = remaining == 0
		var chip_size: float = lerpf(0.10, 0.20, scale.x / 3.2)
		if final_blow:
			impact_point = global_position + Vector3.UP * scale.y * 0.20
		HarvestDebris.scatter(self, standing.mesh, impact_point, 7 if final_blow else 3, chip_size, seed_value)
	else:
		_drop_fruit()
		HarvestDebris.scatter(self, HarvestDebris.wood_chip, impact_point, 4, 0.13, seed_value)
	if remaining > 0:
		if kind == Kind.MINEABLE_ROCK:
			_shrink_rock(true)
		return
	remove_from_group("island_resource")
	hit_shape.set_deferred("disabled", true)
	if kind == Kind.TREE:
		_fell_tree(player)
	else:
		player.receive_resources({"stone": amount}, "Rocha quebrada. +%d pedras" % amount)
		standing.hide()
		create_tween().tween_callback(queue_free).set_delay(0.47)


func _shrink_rock(animate: bool) -> void:
	var integrity: float = float(remaining) / total_hits
	var size: float = lerpf(0.38, 1.0, integrity)
	var points: PackedVector3Array = rock_hull.points
	for i in range(points.size()):
		points[i] *= size
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	if animate:
		hit_shape.set_deferred("shape", hull)
		if _shrink_tween:
			_shrink_tween.kill()
		_shrink_tween = create_tween()
		_shrink_tween.tween_property(standing, "scale", Vector3.ONE * size, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		hit_shape.shape = hull
		standing.scale = Vector3.ONE * size


func _fell_tree(player: Node3D) -> void:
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
