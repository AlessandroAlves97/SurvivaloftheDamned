extends RefCounted

const Piece := preload("res://scripts/structures/base_piece.gd")
const Raft := preload("res://scripts/structures/shipwreck_raft.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const Debris := preload("res://scripts/effects/harvest_debris.gd")
const Art := preload("res://scripts/structures/shelter_art.gd")

# Bind each swing to the specific piece under the crosshair at button down.
# A turn during the windup must not hit a different wall or deck module.
var target_id := 0
var repairing := false


static func aimed(player) -> Node3D:
	var ray: RayCast3D = player.interaction_ray
	if not ray.is_colliding() or player.camera.global_position.distance_to(ray.get_collision_point()) > player.TOOL_REACH:
		return null
	var body := ray.get_collider()
	if not is_instance_valid(body) or body.is_queued_for_deletion():
		return null
	if body is Piece and body.get_parent() == player.building:
		return body
	if body is Raft and body == player.raft:
		var owner_id: int = body.shape_find_owner(ray.get_collider_shape())
		var tile := body.shape_owner_get_owner(owner_id) as Raft.Extension
		if tile and not tile.is_queued_for_deletion():
			return tile
	return null


static func needs_repair(target: Node3D) -> bool:
	return target != null and target.hp < Rules.HEALTH[target.tier if target is Piece else 0]


static func _cost(target: Node3D) -> Dictionary:
	if target is Piece:
		return Rules.repair_cost(target.kind, target.tier, target.hp)
	return Rules.repair_cost("deck_tile", 0, target.hp)


static func prompt(target: Node3D) -> String:
	var maximum: int = Rules.HEALTH[target.tier if target is Piece else 0]
	var title: String = target.get_interaction_prompt() if target is Piece else "Extensão da jangada  ·  %d/%d" % [ceili(target.hp), maximum]
	if target.hp <= maximum * 0.25:
		title += "  ·  Último golpe"
	var cost := _cost(target)
	var right := "Construir" if cost.is_empty() else "Consertar (%s)" % Rules.price(cost)
	return "%s\n[Clique Esq.] Desmontar   ·   [Dir.] %s" % [title, right]


func begin(player, repair: bool) -> bool:
	player.interaction_ray.force_raycast_update()
	var target := aimed(player)
	target_id = target.get_instance_id() if target else 0
	repairing = repair
	return not repair or needs_repair(target)


func contact(player) -> void:
	player.interaction_ray.force_raycast_update()
	var target := aimed(player)
	if not target or target.get_instance_id() != target_id:
		return
	var point: Vector3 = player.interaction_ray.get_collision_point()
	var grade: int = target.tier if target is Piece else 0
	var maximum: int = Rules.HEALTH[grade]
	if repairing:
		var cost := _cost(target)
		if cost.is_empty():
			return
		var missing := Rules.missing(cost, player.inventory)
		if not missing.is_empty():
			player._show_feedback(missing)
			return
		for unit: String in cost:
			player._debit_item(unit, cost[unit])
		target.hp = maximum
		player._refresh_items()
		player._show_feedback("Conserto concluído  ·  " + Rules.price(cost))
	elif target.hp > maximum * 0.25:
		target.hp -= maximum * 0.25
		Debris.scatter(player.building, Art.mesh("fragment", grade), point, 4, 0.13, hash(point))
	else:
		var salvage := {}
		if target is Piece:
			salvage = player.building.dismantle(target)
		else:
			var raft: Raft = player.raft
			var center := raft.tile_center(target.cell)
			if not raft.remove_extension(target):
				player._show_feedback("Desmonte primeiro as extensões que dependem deste módulo.")
				return
			var size := Vector2.ONE * Raft.TILE_SIZE
			Furniture.pack_supported(raft.placed_structures, player, Rect2(Vector2(center.x, center.z) - size * 0.5, size))
			Rules.add_salvage(salvage, "deck_tile", 0)
			Debris.scatter(raft, Debris.wood_chip, point, 9, 0.24, hash(point))
		target.hp = 0.0
		player.interaction_ray.force_raycast_update()
		player.receive_resources(salvage, "Recuperado  ·  " + Rules.price(salvage))
	player._react_to_hit("wood" if grade < 2 else "rock", point)
	player._wear_tool(player.building.HAMMER)
