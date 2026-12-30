extends RefCounted

## Furniture is stored in local coordinates on either a deck or a single foundation.
const Chest := preload("res://scenes/structures/storage_chest.tscn")
const Bed := preload("res://scripts/structures/raft_bed.gd")
const Fire := preload("res://scripts/structures/raft_campfire.gd")
const Furnace := preload("res://scripts/structures/raft_furnace.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const Raft := preload("res://scripts/structures/shipwreck_raft.gd")
const SIZES: Dictionary[String, Vector3] = {
	"furnace": Vector3(1.02, 1.05, 1.02),
	"chest": Vector3(0.96, 0.56, 0.68),
	"bed": Vector3(0.96, 0.34, 1.90),
	"campfire": Vector3(0.90, 0.40, 0.90),
	"deck_tile": Vector3(Raft.TILE_SIZE, 0.17, Raft.TILE_SIZE),
}


static func footprint(item: String, yaw: float) -> Vector2:
	var size := SIZES[item]
	return Vector2(size.z, size.x) if absf(sin(yaw)) > 0.5 else Vector2(size.x, size.z)


static func attach(parent: Node3D, item: String, at: Vector3, yaw: float) -> Node3D:
	var structure: Node3D
	match item:
		"chest": structure = Chest.instantiate()
		"bed": structure = Bed.new()
		"furnace": structure = Furnace.new()
		"campfire": structure = Fire.new()
		_: return null
	structure.name = Catalog.ITEMS[item].name
	structure.position = at
	structure.rotation.y = yaw
	structure.set_meta("footprint", footprint(item, yaw))
	structure.set_meta("item_id", item)
	parent.add_child(structure, true)
	return structure


static func on_support(parent: Node3D) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for child in parent.get_children():
		if child.has_meta("item_id") and not child.is_queued_for_deletion():
			result.append(child)
	return result


static func pack(node: StaticBody3D, player) -> void:
	var item: String = node.get_meta("item_id")
	player.packed.pack(item, node)
	node.collision_layer = 0
	node.queue_free()
	player._credit_pickup(item, 1)


# Manual dismantling keeps contents and work in progress just like R.
# A bed can straddle two deck modules, so check its full rotated footprint.
static func pack_supported(parent: Node3D, player, area := Rect2()) -> void:
	for node in on_support(parent):
		if area.has_area():
			var size: Vector2 = node.get_meta("footprint")
			var center := Vector2(node.position.x, node.position.z)
			if not area.intersects(Rect2(center - size * 0.5, size)):
				continue
		pack(node, player)


static func snapshot(parent: Node3D) -> Array:
	var records := []
	for node in on_support(parent):
		var p := node.position
		var part := {"item": node.get_meta("item_id"), "pos": [p.x, p.y, p.z], "yaw": node.rotation.y}
		if node.has_method("snapshot"):
			part.state = node.snapshot()
		records.append(part)
	return records


static func restore(parent: Node3D, records: Array) -> void:
	for part: Dictionary in records:
		var at := Vector3(part.pos[0], part.pos[1], part.pos[2])
		var node := attach(parent, part.item, at, part.yaw)
		if node and part.has("state") and node.has_method("restore"):
			node.restore(part.state)


# Collect each surviving stack once, preserving tool condition. Return the input
# of an unfinished job or its finished product, never both.
static func recover(parent: Node3D, player) -> void:
	var recovered := {}
	for node in on_support(parent):
		var item: String = node.get_meta("item_id")
		recovered[item] = recovered.get(item, 0) + 1
		var cargo := {}
		match item:
			"chest":
				cargo = node.contents()
				node.packed.recover_into(player.packed)
				for id: String in node.wear.stacks:
					player.wear.append(id, player.inventory.get(id, 0)+recovered.get(id, 0), node.wear.stacks[id])
			"campfire":
				var fire: Dictionary = node.snapshot()
				if fire.still:
					cargo.distiller = 1
				if not fire.food.is_empty():
					var food: String = fire.food
					if fire.cook <= 0:
						food = "canteen" if food == "salt_canteen" else Catalog.ROASTS[food]
					cargo[food] = 1
			"furnace":
				if not node.metal.is_empty():
					cargo[node.metal if node.remaining > 0 else node.metal + "_ingot"] = 1
		for id: String in cargo:
			recovered[id] = recovered.get(id, 0) + cargo[id]
		node.queue_free()
	if not recovered.is_empty():
		player.receive_resources(recovered, "Fundação destruída. Mobília e conteúdo recuperados.")
