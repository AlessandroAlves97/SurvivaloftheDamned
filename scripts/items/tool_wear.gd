extends RefCounted

const Catalog := preload("res://scripts/items/item_catalog.gd")

# FIFO per stack. The unrecorded suffix consists of pristine tools.
var stacks: Dictionary = {}


func current(id: String) -> int:
	return stacks[id][0] if stacks.has(id) else Catalog.durability(id)


func use_once(id: String) -> bool:
	if not stacks.has(id):
		stacks[id] = [Catalog.durability(id)]
	stacks[id][0] -= 1
	return stacks[id][0] <= 0


func remove(id: String, amount: int) -> void:
	if not stacks.has(id):
		return
	if amount >= stacks[id].size():
		stacks.erase(id)
	else:
		stacks[id] = stacks[id].slice(amount)


func first(id: String, amount: int) -> Array:
	return stacks.get(id, []).slice(0, amount)


func append(id: String, previous_count: int, values: Array) -> void:
	if values.is_empty():
		return
	var queue: Array = stacks.get(id, [])
	while queue.size() < previous_count:
		queue.append(Catalog.durability(id))
	queue.append_array(values)
	stacks[id] = queue


func restore(data: Variant, counts: Dictionary) -> void:
	stacks.clear()
	if not data is Dictionary:
		return
	for id: String in counts:
		var limit := Catalog.durability(id)
		if limit == 0 or not data.get(id) is Array:
			continue
		var values: Array = []
		for value in data[id].slice(0, counts[id]):
			values.append(clampi(int(value), 1, limit) if value is float or value is int else limit)
		append(id, 0, values)
