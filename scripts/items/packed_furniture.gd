extends RefCounted

# Counts live in the normal inventory. A stack uses its most recently packed
# fixtures first, then fresh copies. A packed state never runs a simulation.
var stacks := {}


func pack(item: String, fixture: Node3D) -> void:
	if fixture.has_method("snapshot"):
		if not stacks.has(item):
			stacks[item] = []
		stacks[item].push_front(fixture.snapshot())


func unpack(item: String, fixture: Node3D) -> void:
	if stacks.has(item):
		fixture.restore(stacks[item][0])


func remove(item: String, amount: int) -> void:
	if not stacks.has(item) or amount <= 0:
		return
	if amount >= stacks[item].size():
		stacks.erase(item)
	else:
		stacks[item] = stacks[item].slice(amount)


# The caller debits the source only after the destination accepts the items.
func copy_to(destination: RefCounted, item: String, amount: int) -> void:
	if stacks.has(item) and amount > 0:
		destination.stacks[item] = stacks[item].slice(0, amount) + destination.stacks.get(item, [])


func recover_into(destination: RefCounted) -> void:
	for item: String in stacks:
		copy_to(destination, item, stacks[item].size())


# No nested cargo. Empty chests (including damaged ones) can still be stored.
func can_store(item: String, amount: int) -> bool:
	if item == "chest":
		for state: Dictionary in stacks.get(item, []).slice(0, amount):
			if not state.items.is_empty():
				return false
	return true
