extends StaticBody3D

const Catalog := preload("res://scripts/items/item_catalog.gd")
var wear := preload("res://scripts/items/tool_wear.gd").new()
var packed := preload("res://scripts/items/packed_furniture.gd").new()
const HarvestDebris := preload("res://scripts/effects/harvest_debris.gd")
const STARTER_AXE_HITS := 8
const CHEST_AXE_HITS := 12

@export var max_capacity: int = 50
@export var is_starter: bool = false
var _contents: Dictionary[String, int] = {}
var _axe_hits_left: int


func _ready() -> void:
	_axe_hits_left = STARTER_AXE_HITS if is_starter else CHEST_AXE_HITS
	add_to_group("interactable")
	add_to_group("storage_chest")
	add_to_group("loot_container")


func get_interaction_prompt() -> String:
	return "Saquear baú pirata" if is_in_group("pirate_chest") else "Abrir baú"


func get_display_name() -> String:
	if is_in_group("pirate_chest"):
		return "Baú pirata"
	if is_in_group("island_cache"):
		return "Baú de náufrago"
	return "Baú inicial" if is_starter else "Baú de armazenamento"


func contents() -> Dictionary[String, int]:
	return _contents.duplicate()


func item_count(item_id: String) -> int:
	return _contents.get(item_id, 0)


func used_capacity() -> int:
	var total: int = 0
	for id in _contents:
		total += ceili(float(_contents[id])/Catalog.COIN_STACK) if id == "gold" else _contents[id]
	return total


func space_for(id: String) -> int:
	var free := maxi(0,max_capacity-used_capacity())
	if id != "gold":
		return free
	var partial := item_count(id)%Catalog.COIN_STACK
	return free*Catalog.COIN_STACK + (Catalog.COIN_STACK-partial if partial > 0 else 0)


func store(item_id: String, amount: int) -> int:
	if item_id.is_empty() or amount <= 0:
		return 0
	var stored: int = clampi(amount, 0, space_for(item_id))
	if stored > 0:
		_contents[item_id] = item_count(item_id) + stored
	return stored


func withdraw(item_id: String, amount: int) -> int:
	var available: int = item_count(item_id)
	var taken: int = clampi(amount, 0, available)
	if taken == available:
		_contents.erase(item_id)
	else:
		_contents[item_id] = available - taken
	wear.remove(item_id, taken)
	packed.remove(item_id, taken)
	return taken


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and player.has_method("open_chest_ui"):
		player.open_chest_ui(self)


func can_take_tool_hit(tool: String) -> bool:
	return not is_in_group("pirate_chest") and Catalog.kind(tool) == "axe" and _axe_hits_left > 0


func get_tool_prompt() -> String:
	return "[E] Abrir baú   |   [Clique Esq.] Quebrar baú"


func take_tool_hit(tool: String, player: Node, impact_point: Vector3) -> void:
	if not can_take_tool_hit(tool):
		return
	_axe_hits_left = maxi(0, _axe_hits_left - Catalog.power(tool))
	var final_blow: bool = _axe_hits_left == 0
	HarvestDebris.scatter(get_parent(), HarvestDebris.wood_chip, impact_point,
		9 if final_blow else 3, 0.26 if final_blow else 0.12, hash([name, _axe_hits_left]))
	if _axe_hits_left > 0:
		return
	var recovered: Dictionary = contents()
	_contents.clear()
	var feedback := "%s quebrado." % get_display_name()
	if not recovered.is_empty():
		feedback += " Itens recuperados no inventário."
	for id: String in wear.stacks:
		player.wear.append(id, player.inventory.get(id, 0), wear.stacks[id])
	packed.recover_into(player.packed)
	player.receive_resources(recovered, feedback)
	queue_free()


func snapshot() -> Dictionary:
	return {"items": contents(), "wear": wear.stacks.duplicate(true), "hits": _axe_hits_left, "packed": packed.stacks.duplicate(true)}


func restore(data: Dictionary) -> void:
	_contents.clear()
	for item: String in data.items:
		store(item, int(data.items[item]))
	wear.restore(data.get("wear"), _contents)
	packed.stacks = data.get("packed", {}).duplicate(true)
	_axe_hits_left = int(data.get("hits", _axe_hits_left))
