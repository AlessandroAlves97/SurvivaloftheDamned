extends StaticBody3D

const AXE_HITS := 3

@export var max_capacity: int = 50
@export var is_starter: bool = false
var _contents: Dictionary[String, int] = {}
var _axe_hits_left: int = AXE_HITS


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("storage_chest")


func get_interaction_prompt() -> String:
	return "Abrir baú"


func get_display_name() -> String:
	return "Baú inicial" if is_starter else "Baú de armazenamento"


func contents() -> Dictionary[String, int]:
	return _contents.duplicate()


func item_count(item_id: String) -> int:
	return _contents.get(item_id, 0)


func used_capacity() -> int:
	var total: int = 0
	for count: int in _contents.values():
		total += count
	return total


func store(item_id: String, amount: int) -> int:
	if item_id.is_empty() or amount <= 0:
		return 0
	var stored: int = clampi(amount, 0, maxi(0, max_capacity - used_capacity()))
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
	return taken


func interact(player: Node) -> void:
	if not is_queued_for_deletion() and player.has_method("open_chest_ui"):
		player.open_chest_ui(self)


func can_take_axe_hit() -> bool:
	return is_starter and _axe_hits_left > 0


func get_axe_prompt() -> String:
	return "[E] Abrir baú   |   [Clique Esq.] Quebrar baú inicial"


func hit_with_axe(player: Node) -> void:
	if not can_take_axe_hit():
		return
	_axe_hits_left -= 1
	if _axe_hits_left > 0:
		player.receive_resources({}, "Baú inicial · %d/%d golpes" % [AXE_HITS - _axe_hits_left, AXE_HITS])
		return
	var recovered: Dictionary = contents()
	_contents.clear()
	var feedback := "Baú inicial quebrado."
	if not recovered.is_empty():
		feedback += " Itens recuperados no inventário."
	player.receive_resources(recovered, feedback)
	queue_free()
