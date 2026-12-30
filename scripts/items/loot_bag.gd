extends StaticBody3D

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Market := preload("res://scripts/items/market.gd")
const Parts := preload("res://scripts/items/survival_meshes.gd")
var items := {}

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("loot_container")
	add_to_group("loose_loot")
	collision_layer = 2
	Parts.collision_box(self,Vector3(.55,.46,.55),.19)
	var cloth := Parts.material(Color("96552d"))
	var brass := Parts.material(Color("ffbf4c"),.26)
	Parts.rock(self,Vector3(0,.115,0),Vector3(.35,.31,.33),.13).material_override = cloth
	Parts.shaft(self,Vector3(0,.18,0),Vector3(0,.32,0),.1,cloth)
	Parts.shaft(self,Vector3(0,.23,0),Vector3(0,.26,0),.098,Parts.fiber)
	for i in 4:
		var v := Vector3(.12*cos(i),.035+i*.019,.126)
		Parts.shaft(self,v,v+Vector3.UP*.018,.056,brass)


func get_interaction_prompt() -> String:
	var entries := PackedStringArray()
	for id in items:
		entries.append("%d %s" % [items[id],Catalog.ITEMS[id].name])
	return "[E] Recolher  ·  " + " + ".join(entries)


func interact(player) -> void:
	if is_queued_for_deletion() or not player.can_access_container(self):
		return
	var taken := {}
	for id in items.keys():
		var units := int(items[id])
		if id == "gold":
			units = mini(units,Market.MAX_CASH-player.inventory.gold)
		if units > 0:
			taken[id] = units
			items[id] -= units
			if items[id] == 0:
				items.erase(id)
	if items.is_empty():
		queue_free()
	player.receive_resources(taken,"Saque recolhido." if not taken.is_empty() else "Deposite moedas no Banco.")


static func spawn(parent: Node3D, at: Vector3, goods: Dictionary) -> void:
	var bag := new()
	bag.items = goods.duplicate()
	parent.add_child(bag)
	bag.global_position = at
