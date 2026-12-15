extends Area3D

## An individual cluster is a ray target only. Never add it to the
## proximity group, which would let players pick through the trunk.
const FruitModels := preload("res://scripts/items/fruit_models.gd")
const LAYER := 16
static var _shapes: Dictionary[String, ConvexPolygonShape3D] = {}
var item: String
var index: int
var tree: StaticBody3D


func setup(owner_tree: StaticBody3D, visual: MeshInstance3D, id: String, slot: int) -> void:
	item = id
	index = slot
	tree = owner_tree
	name = "Harvest"
	collision_mask = 0
	monitoring = false
	if not _shapes.has(item):
		_shapes[item] = visual.mesh.create_convex_shape()
	var collider := CollisionShape3D.new()
	collider.shape = _shapes[item]
	add_child(collider)
	visual.add_child(self)
	collision_layer = LAYER if visual.visible else 0


func get_interaction_prompt() -> String:
	return FruitModels.harvest_prompt("Colher", item)


func interact(player: Node) -> void:
	if not collision_layer or not tree.pick_fruit(index):
		return
	FruitModels.give_crop(player, item)
