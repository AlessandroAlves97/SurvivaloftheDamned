extends RefCounted

## Saved games only contain data. The scene and every resource come from the project.
const BuildRules := preload("res://scripts/structures/build_rules.gd")
const Market := preload("res://scripts/items/market.gd")
const Items := preload("res://scripts/items/item_catalog.gd")
const Plans := preload("res://scripts/structures/ship_plans.gd")
const VERSION := 11
const Layout := preload("res://scripts/world/voyage_layout.gd")
const MAX_BYTES := 32 * 1024 * 1024
# A newer save is intact. Never roll it back to an unrelated older backup.
const UNSUPPORTED := {"unsupported": true}


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var envelope: Dictionary = json.data
	if not envelope.get("payload") is String or envelope.payload.sha256_text() != envelope.get("checksum"):
		return {}
	if json.parse(envelope.payload) != OK or not json.data is Dictionary:
		return {}
	var state: Dictionary = json.data
	if _number(state.get("version")) and state.version > VERSION:
		return UNSUPPORTED
	if _number(state.get("generation")) and state.generation > Layout.GENERATION:
		return UNSUPPORTED
	if not _supported(state.get("version"), VERSION) or not state.has_all(["stamp", "player", "raft", "islands", "chart",
			"hour", "chests", "barrel", "planks", "sharks", "hunt", "spawn", "spears"]):
		return {}
	if not BuildRules.valid_save(state.get("bases", [])):
		return {}
	for piece: Dictionary in state.get("bases", []):
		if piece.has("furniture") and (piece.kind != "floor" or not _valid_furniture(piece.furniture)):
			return {}
	if state.version == 1:
		state.world_seed = 0
		state.generation = 1
	var generation = state.get("generation")
	if not _supported(generation, Layout.GENERATION) or not _number(state.get("world_seed")):
		return {}
	if state.world_seed < 0 or state.world_seed > 0x7ffffffe or state.world_seed != int(state.world_seed):
		return {}
	if not state.player is Dictionary or not state.player.has_all(["pos", "hotbar", "inventory", "slot"]):
		return {}
	if not state.player.hotbar is Array or state.player.hotbar.size() != 6 or not state.player.inventory is Dictionary:
		return {}
	if not state.chests is Dictionary or not state.raft is Dictionary or not state.get("deposits", {}) is Dictionary:
		return {}
	var gold = state.player.get("gold",0)
	if not _number(gold) or gold < 0 or gold > Market.MAX_GOLD or gold != int(gold):
		return {}
	state.player.gold = int(gold)
	var cash = state.player.inventory.get("gold",0)
	if not _number(cash) or cash != int(cash) or cash < 0 or cash > Market.MAX_CASH:
		return {}
	if not state.player.get("berth","") is String or not _number(state.raft.get("port",-1)):
		return {}
	if not _load_tiles(state.raft.get("tiles"), state.version):
		return {}
	var tier = state.raft.get("tier",0)
	if not _number(tier) or int(tier) != tier or tier < 0 or tier > Plans.LAST:
		return {}
	if tier > 0 and (not state.raft.tiles.is_empty() or state.raft.get("helm") != true or state.raft.get("mast") != true):
		return {}
	state.raft.tier = int(tier)
	if not _valid_packed(state.player.get("packed", {}), state.player.inventory):
		return {}
	for chest in state.chests.values():
		if not chest is Dictionary or not _valid_packed(chest.get("packed", {}), chest.get("items", {}), true):
			return {}
	# Older deck chests predate hit points. Validate the new cargo separately.
	if not state.raft.get("furniture", []) is Array:
		return {}
	for part in state.raft.get("furniture", []):
		if not part is Dictionary:
			return {}
		if part.get("item") == "chest":
			var chest = part.get("state")
			if not chest is Dictionary or not _valid_packed(chest.get("packed", {}), chest.get("items"), true):
				return {}
	for record: Variant in state.get("deposits", {}).values():
		if not record is Dictionary or not _number(record.get("left")) or record.left < 0 or record.left > 6:
			return {}
		if (record.left == 0 or record.has("due")) and not _number(record.get("due")):
			return {}
	if not _valid_events(state.get("encounters",[])) or not state.get("loot",[]) is Array:
		return {}
	for bag in state.get("loot",[]):
		if not bag is Dictionary or not _valid_vector(bag.get("pos")) or not bag.get("on_raft") is bool or not _valid_goods(bag.get("items")):
			return {}
	if not state.spears is Array or not _valid_vector(state.player.pos):
		return {}
	for spear in state.spears:
		if not spear is Dictionary or not spear.has_all(["raft", "slot", "pos", "rot"]):
			return {}
		if not _valid_vector(spear.pos) or not _valid_vector(spear.rot) or not _number(spear.slot):
			return {}
		if spear.has("flight"):
			var flight = spear.flight
			if not flight is Dictionary or not _valid_vector(flight.get("tip")) or not _valid_vector(flight.get("velocity")) or not _number(flight.get("elapsed")):
				return {}
	# Version 1 only recorded settled spears. No flight field means settled.
	if state.version < 3:
		_upgrade_containers(state)
	state.version = VERSION
	return state


# JSON parses version counters as floats. Match numeric generations exactly.
static func _supported(value: Variant, latest: int) -> bool:
	return _number(value) and value >= 1 and value <= latest and value == int(value)


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)


static func _valid_vector(value: Variant) -> bool:
	return value is Array and value.size() == 3 and _number(value[0]) and _number(value[1]) and _number(value[2])


# Validate in reconstruction order so a disconnected or duplicate tile
# cannot silently disappear during loading. Earlier saves stored only x,z.
static func _load_tiles(tiles: Variant, version: int) -> bool:
	if not tiles is Array:
		return false
	var deck := {Vector2i.ZERO: true, Vector2i.RIGHT: true, Vector2i.DOWN: true, Vector2i.ONE: true}
	for tile in tiles:
		if not tile is Array:
			return false
		if version < 8 and tile.size() == 2:
			tile.append(BuildRules.HEALTH[0])
		if not _valid_vector(tile) or tile[2] <= 0 or tile[2] > BuildRules.HEALTH[0]:
			return false
		for axis in 2:
			if absf(tile[axis]) > tiles.size() + 1 or tile[axis] != int(tile[axis]):
				return false
		var cell := Vector2i(tile[0], tile[1])
		if deck.has(cell):
			return false
		for side: Vector2i in BuildRules.SIDES:
			if deck.has(cell + side):
				deck[cell] = true
				break
		if not deck.has(cell):
			return false
	return true


static func _valid_goods(goods: Variant) -> bool:
	if not goods is Dictionary:
		return false
	for id in goods:
		var n = goods[id]
		if not Items.ITEMS.has(id) or not _number(n) or int(n) != n or n <= 0 or n > Market.MAX_CASH:
			return false
	return true


static func _valid_events(events: Variant) -> bool:
	if not events is Array or events.size() > 4:
		return false
	for rec in events:
		if not rec is Dictionary or not rec.get("ship") is bool or not _number(rec.get("wait")):
			return false
		if not _number(rec.get("round")) or not _number(rec.get("island")):
			return false
		if not rec.has("crew"):
			continue
		if not rec.crew is Array or rec.crew.size() > 3 or not rec.get("chests") is Array or rec.chests.size() > 3:
			return false
		if not _valid_vector([rec.get("x"),rec.get("y"),rec.get("z")]) or not _number(rec.get("angle")):
			return false
		for npc in rec.crew:
			if not npc is Dictionary or not _valid_vector([npc.get("x"),npc.get("y"),npc.get("z")]):
				return false
			if npc.has("last") and not _valid_vector(npc.last):
				return false
			if not npc.get("gun") is bool or not npc.get("prize") is bool or not _number(npc.get("hp")):
				return false
			if not _supported(npc.get("coins"),9) or not _number(npc.get("look")) or npc.look < 0 or npc.look >= 100:
				return false
			if not _number(npc.get("style")) or npc.style < 0 or npc.style > 2 or int(npc.style) != npc.style:
				return false
		for chest in rec.chests:
			if not chest is Dictionary or not _valid_goods(chest.get("items")):
				return false
	return true


static func _valid_furniture(records: Variant) -> bool:
	if not records is Array:
		return false
	for record in records:
		if not record is Dictionary or not _valid_vector(record.get("pos")) or not _number(record.get("yaw")):
			return false
		if record.pos[1] != 0 or maxf(absf(record.pos[0]), absf(record.pos[2])) >= BuildRules.WIDTH * 0.5:
			return false
		if not _valid_fixture_state(record.get("item"), record.get("state", {})):
			return false
	return true


static func _valid_packed(packed: Variant, counts: Variant, in_chest := false) -> bool:
	if not packed is Dictionary or not counts is Dictionary:
		return false
	for item in packed:
		var states = packed[item]
		var count = counts.get(item)
		if item not in ["chest", "campfire", "furnace"] or not states is Array or states.is_empty():
			return false
		if not _number(count) or count != int(count) or states.size() > count:
			return false
		for state in states:
			if not _valid_fixture_state(item, state, in_chest):
				return false
	return true


static func _valid_fixture_state(item: Variant, state: Variant, in_chest := false) -> bool:
	if not state is Dictionary:
		return false
	match item:
		"bed":
			return true
		"chest":
			if not state.get("items") is Dictionary or not _number(state.get("hits")):
				return false
			for count in state.items.values():
				if not _number(count) or count < 1 or count != int(count):
					return false
			if in_chest and not state.items.is_empty():
				return false
			return _valid_packed(state.get("packed", {}), state.items, true)
		"campfire":
			if not _number(state.get("burn")) or not _number(state.get("cook")) or not state.get("fuel") is bool:
				return false
			if not state.get("still") is bool or state.get("food") not in ["", "fish", "shark_meat", "salt_canteen"]:
				return false
			return state.food != "salt_canteen" or state.still
		"furnace":
			return _number(state.get("left")) and state.get("metal") in ["", "copper", "tin", "iron", "titanium", "tin_sword"]
	return false


static func read(path: String) -> Dictionary:
	var data := _read(path)
	if data.is_empty():
		data = _read(path + ".bak")
		if not data.is_empty() and data != UNSUPPORTED:
			data.backup = true
	return {} if data == UNSUPPORTED else data


static func write(path: String, state: Dictionary) -> Error:
	state.version = VERSION
	state.saved_at = Time.get_unix_time_from_system()
	state.stamp = Time.get_datetime_string_from_system(false, true)
	var payload := JSON.stringify(state, "", true, true)
	var contents := JSON.stringify({"checksum": payload.sha256_text(), "payload": payload})
	if contents.to_utf8_buffer().size() > MAX_BYTES:
		return ERR_OUT_OF_MEMORY
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(contents)
	file.flush()
	error = file.get_error()
	file.close()
	var verified := _read(temp)
	if error != OK or verified.is_empty() or verified == UNSUPPORTED:
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CANT_WRITE

	# Only rotate verified files. Never replace a healthy backup with a broken primary.
	var previous := _read(path)
	if previous == UNSUPPORTED:
		DirAccess.remove_absolute(temp)
		return ERR_UNAVAILABLE
	if not previous.is_empty():
		error = DirAccess.rename_absolute(path, path + ".bak")
	elif FileAccess.file_exists(path):
		error = DirAccess.remove_absolute(path)
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error


# Old inventories may hold more than one flask. Preserve their contents and
# positions, including the one currently being distilled, without issuing extras.
const LEGACY_FLASKS := {"water_bottle": "canteen", "empty_bottle": "empty_canteen", "salt_bottle": "salt_canteen"}


static func _upgrade_containers(state: Dictionary) -> void:
	var stacks := [state.player.inventory]
	for chest in state.chests.values():
		stacks.append(chest.items)
	for part in state.raft.get("furniture", []):
		if part.item == "chest" and part.has("state"):
			stacks.append(part.state.items)
		elif part.item == "campfire" and part.get("state", {}).get("food") == "salt_bottle":
			part.state.food = "salt_canteen"
	for items in stacks:
		for old: String in LEGACY_FLASKS:
			if items.has(old):
				var id: String = LEGACY_FLASKS[old]
				items[id] = int(items.get(id, 0)) + int(items[old])
				items.erase(old)
	for i in state.player.hotbar.size():
		var item = state.player.hotbar[i]
		state.player.hotbar[i] = LEGACY_FLASKS.get(item, item)
