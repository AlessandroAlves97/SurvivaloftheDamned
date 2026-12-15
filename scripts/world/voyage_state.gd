extends RefCounted

const Chest := preload("res://scripts/structures/storage_chest.gd")
const Fire := preload("res://scripts/structures/raft_campfire.gd")
const Spear := preload("res://scripts/items/thrown_spear.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")


static func _xyz(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _vector(v: Array) -> Vector3:
	return Vector3(v[0], v[1], v[2])


static func capture(world) -> Dictionary:
	var player = world.player
	var raft = player.raft
	var chart: Dictionary = player.sea_chart.logbook.snapshot()
	chart.marks = []
	for mark: Vector2 in player.sea_chart.marks:
		chart.marks.append([mark.x, mark.y])
	var data := {
		"player": {
			"pos": _xyz(player.global_position), "yaw": player.rotation.y, "pitch": player.head.rotation.x,
			"velocity": _xyz(player.velocity), "hp": player.health, "oxygen": player.oxygen,
			"hunger": player.hunger, "thirst": player.thirst, "rain": player._rain_timer, "poison": player._poison_timer,
			"inventory": player.inventory.duplicate(), "hotbar": player.hotbar.duplicate(), "slot": player.selected_hotbar_slot,
			"crouch": player.stance.amount, "helm": player._at_helm, "sens": player.mouse_sensitivity, "fov": player.camera.fov,
			"preset": player.pause_options_box.get_node("Graphics").selected
		},
		"chart": chart, "islands": world.sea_floor._terrain._island_population.snapshot(),
		"hour": world.day_night.time_of_day, "hunt": world.shark_hunt_timer.time_left,
		"spawn": world._spawn_timer, "barrel": false, "planks": [], "sharks": [], "spears": [],
		"chests": {}, "raft": _raft_state(raft)
	}
	var tree: SceneTree = world.get_tree()
	# Fixed chests have stable scene paths. Player-built ones belong to the deck.
	for chest: Chest in tree.get_nodes_in_group("storage_chest"):
		if not chest.is_queued_for_deletion() and not raft.placed_structures.is_ancestor_of(chest):
			data.chests[str(world.get_path_to(chest))] = chest.snapshot()
	for item: Node3D in world.floating_debris_container.get_children():
		if item.is_queued_for_deletion():
			continue
		if item.name == "FloatingBarrel":
			data.barrel = true
		elif item.is_in_group("floating_wood"):
			data.planks.append({"pos": _xyz(item.position), "yaw": item.rotation.y, "drift": _xyz(item.drift_velocity)})
	for shark in tree.get_nodes_in_group("shark"):
		if not shark.is_queued_for_deletion():
			data.sharks.append({"pos": _xyz(shark.global_position), "rot": _xyz(shark.rotation),
				"hp": shark.health, "state": shark.state, "timer": shark._state_timer, "depth": shark.patrol_depth,
				"radius": shark.patrol_radius, "angle": shark._orbit_angle, "direction": shark._orbit_dir})
	for item: Spear in tree.get_nodes_in_group("recoverable"):
		if not item.is_queued_for_deletion():
			data.spears.append({"pos": _xyz(item.global_position), "rot": _xyz(item.global_rotation),
				"raft": item.get_parent() == raft, "slot": item._original_slot})
	return data


static func _raft_state(raft) -> Dictionary:
	var data := {
		"pos": _xyz(raft.global_position), "yaw": raft.rotation.y, "velocity": _xyz(raft.linear_velocity_xz),
		"turn": raft.angular_velocity_y, "mast": raft.mast.repaired, "sail": raft.mast.sail_raised,
		"helm": raft.helm.installed, "tiles": [], "furniture": []
	}
	for cell: Vector2i in raft._deck_cells:
		if not Rect2i(0, 0, 2, 2).has_point(cell):
			data.tiles.append([cell.x, cell.y])
	for node: Node3D in raft.placed_structures.get_children():
		if node.is_queued_for_deletion():
			continue
		var id: String = node.get_meta("item_id", "")
		if id.is_empty():
			continue
		var part := {"item": id, "pos": _xyz(node.position), "yaw": node.rotation.y}
		if node is Chest or node is Fire:
			part.state = node.snapshot()
		data.furniture.append(part)
	return data


static func restore(world, data: Dictionary) -> void:
	var player = world.player
	var raft = player.raft
	var boat: Dictionary = data.raft
	raft.global_position = _vector(boat.pos)
	raft.rotation.y = boat.yaw
	raft.linear_velocity_xz = _vector(boat.velocity)
	raft.angular_velocity_y = boat.turn
	for pair: Array in boat.tiles:
		raft.add_deck_tile(Vector2i(pair[0], pair[1]))
	if boat.mast:
		raft.mast.repair()
	if boat.sail:
		raft.mast.toggle_sail()
	if boat.helm:
		raft.helm.install()
	for chest: Chest in world.get_tree().get_nodes_in_group("storage_chest"):
		var id := str(world.get_path_to(chest))
		if data.chests.has(id):
			chest.restore(data.chests[id])
		else:
			chest.queue_free()
	for part: Dictionary in boat.furniture:
		var node: Node3D = player.build_fixture(part.item, _vector(part.pos), part.yaw)
		if node and part.has("state"):
			node.restore(part.state)
	world.day_night.time_of_day = data.hour
	world.day_night.advance(0.0)
	var interval: float = world.shark_hunt_timer.wait_time
	world.shark_hunt_timer.start(maxf(0.05, data.hunt))
	world.shark_hunt_timer.wait_time = interval
	world._spawn_timer = data.spawn
	_restore_sea(world, data)
	_restore_player(player, data.player)
	player.sea_chart.logbook.restore(data.chart)
	for mark: Array in data.chart.marks:
		player.sea_chart.marks.append(Vector2(mark[0], mark[1]))
	player._show_feedback("Cópia de segurança carregada." if data.get("backup", false) else "Partida carregada.")


static func _restore_player(player, data: Dictionary) -> void:
	player.global_position = _vector(data.pos)
	player.rotation.y = data.yaw
	player.head.rotation.x = data.pitch
	player.stance.set_amount(data.get("crouch", 0.0))
	player.velocity = _vector(data.velocity)
	player.health = clampf(data.hp, 0.01, player.max_health)
	player.oxygen = clampf(data.oxygen, 0.0, player.max_oxygen)
	player.hunger = clampf(data.hunger, 0.0, player.max_hunger)
	player.thirst = clampf(data.thirst, 0.0, player.max_thirst)
	player._rain_timer = data.rain
	player._poison_timer = data.poison
	for id: String in Catalog.ITEMS:
		player.inventory[id] = maxi(0, int(data.inventory.get(id, 0)))
	for i in player.hotbar.size():
		var id: String = data.hotbar[i]
		player.hotbar[i] = id if player.inventory.get(id, 0) > 0 else ""
	player.selected_hotbar_slot = clampi(int(data.slot), 0, player.hotbar.size() - 1)
	player._at_helm = data.helm and player.raft.helm.installed
	player.sens_slider.value = data.sens
	player.fov_slider.value = data.fov
	var preset := clampi(int(data.preset), 0, 2)
	player.pause_options_box.get_node("Graphics").select(preset)
	player._on_graphics_changed(preset)
	player._update_water_state()
	player._refresh_items()


static func _restore_sea(world, data: Dictionary) -> void:
	var debris: Node3D = world.floating_debris_container
	for item in debris.get_children():
		if item.name != "FloatingBarrel" or not data.barrel:
			item.queue_free()
	for plank: Dictionary in data.planks:
		var item = world.FLOATING_WOOD_SCENE.instantiate()
		item.position = _vector(plank.pos)
		item.rotation.y = plank.yaw
		item.drift_velocity = _vector(plank.drift)
		debris.add_child(item)
	for record: Dictionary in data.sharks:
		var shark = world.SHARK_SCENE.instantiate()
		world._fish_container.add_child(shark)
		shark.setup_shark(_vector(record.pos), record.radius, record.depth)
		shark.rotation = _vector(record.rot)
		shark.health = record.hp
		shark.state = int(record.state)
		shark._state_timer = record.timer
		shark._orbit_angle = record.angle
		shark._orbit_dir = record.direction
	for record: Dictionary in data.spears:
		var item := Spear.new()
		var parent: Node = world.player.raft if record.raft else world
		parent.add_child(item)
		item.global_position = _vector(record.pos)
		item.global_rotation = _vector(record.rot)
		item._original_slot = int(record.slot)
		item._settle()
