extends RefCounted

const Waters := preload("res://scripts/world/apex_waters.gd")

const Loot := preload("res://scripts/items/loot_bag.gd")
const Chest := preload("res://scripts/structures/storage_chest.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const Steak := preload("res://scripts/items/shark_meat.gd")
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
		"world_seed": world.sea_floor.world_seed,
		"generation": world.sea_floor.layout.generation,
		"player": {
			"berth": player.home_berth, "gold": player.gold,
			"pos": _xyz(player.global_position), "yaw": player.rotation.y, "pitch": player.head.rotation.x,
			"velocity": _xyz(player.velocity), "hp": player.health, "oxygen": player.oxygen,
			"hunger": player.hunger, "thirst": player.thirst, "rain": player._rain_timer, "poison": player._poison_timer,
			"shower": player.rain_left, "distiller": player.knows_distiller,
			"wear": player.wear.stacks.duplicate(true), "packed": player.packed.stacks.duplicate(true),
			"inventory": player.inventory.duplicate(), "hotbar": player.hotbar.duplicate(), "slot": player.selected_hotbar_slot,
			"crouch": player.stance.amount, "helm": player._at_helm, "sens": player.mouse_sensitivity, "fov": player.camera.fov,
			"preset": player.pause_options_box.get_node("Graphics").selected
		},
		"deposits": world.sea_floor._terrain.caverns.changes.duplicate(true),
		"chart": chart, "islands": world.sea_floor._terrain._island_population.snapshot(),
		"hour": world.day_night.time_of_day, "hunt": world.shark_hunt_timer.time_left,
		"spawn": world._spawn_timer, "barrel": false, "planks": [], "sharks": [], "spears": [],
		"bases": player.building.snapshot(), "chests": {}, "raft": _raft_state(raft)
	}
	var tree: SceneTree = world.get_tree()
	data.encounters = world.pirates.snapshot()
	data.loot = []
	for bag: Loot in tree.get_nodes_in_group("loose_loot"):
		if not bag.is_queued_for_deletion():
			data.loot.append({"pos":_xyz(bag.position),"on_raft":bag.get_parent()==raft,"items":bag.items.duplicate()})
	# Fixed chests have stable scene paths. Built ones are recorded with their support.
	for chest: Chest in tree.get_nodes_in_group("storage_chest"):
		if not chest.is_queued_for_deletion() and not chest.has_meta("item_id"):
			data.chests[str(world.get_path_to(chest))] = chest.snapshot()
	for item: Node3D in world.floating_debris_container.get_children():
		if item.is_queued_for_deletion():
			continue
		if item.name == "FloatingBarrel":
			data.barrel = true
		elif item.is_in_group("floating_wood"):
			data.planks.append({"pos": _xyz(item.position), "yaw": item.rotation.y, "drift": _xyz(item.drift_velocity)})
	data.wounds = world._fish_container.wounds.duplicate()
	data.respawns = world._fish_container.respawns.duplicate()
	data.meat = []
	for drop: Steak in tree.get_nodes_in_group("shark_meat"):
		if not drop.is_queued_for_deletion():
			data.meat.append({"pos": _xyz(drop.global_position), "count": drop.portions})
	for shark in tree.get_nodes_in_group("shark"):
		if not shark.is_queued_for_deletion():
			data.sharks.append({"pos": _xyz(shark.global_position), "rot": _xyz(shark.rotation),
				"id": shark.territory, "species": shark.species, "apex": shark.apex,
				"center": _xyz(shark.patrol_center), "cooldown": shark._bite_cooldown, "pass_left": shark._pass_left,
				"last_seen": _xyz(shark._last_seen), "lost_time": shark._lost_time, "windup": shark._windup,
				"hp": shark.health, "state": shark.state, "timer": shark._state_timer, "depth": shark.patrol_depth,
				"radius": shark.patrol_radius, "angle": shark._orbit_angle, "direction": shark._orbit_dir})
	for item: Spear in tree.get_nodes_in_group("thrown_spear"):
		if not item.is_queued_for_deletion():
			var record := {"pos": _xyz(item.global_position), "rot": _xyz(item.global_rotation),
				"raft": item.get_parent() == raft, "slot": item._original_slot, "condition": item.condition}
			if not item._settled:
				record.flight = {"tip": _xyz(item._tip), "velocity": _xyz(item._velocity), "elapsed": item._elapsed}
			data.spears.append(record)
	return data


static func _raft_state(raft) -> Dictionary:
	var data := {
		"pos": _xyz(raft.global_position), "yaw": raft.rotation.y, "velocity": _xyz(raft.linear_velocity_xz),
		"port": raft.moored_at.port if raft.moored_at else -1,
		"turn": raft.angular_velocity_y, "mast": raft.mast.repaired, "sail": raft.mast.sail_raised,
		"helm": raft.helm.installed, "tier": raft.tier, "tiles": [], "furniture": Furniture.snapshot(raft.placed_structures)
	}
	for tile in raft.connected_extensions():
		data.tiles.append([tile.cell.x, tile.cell.y, tile.hp])
	return data


static func restore(world, data: Dictionary) -> void:
	var player = world.player
	var raft = player.raft
	var boat: Dictionary = data.raft
	player.building.restore(data.get("bases", []))
	raft.global_position = _vector(boat.pos)
	raft.rotation.y = boat.yaw
	raft.linear_velocity_xz = _vector(boat.velocity)
	raft.angular_velocity_y = boat.turn
	for tile: Array in boat.tiles:
		raft._restore_tile(Vector2i(tile[0], tile[1]), tile[2])
	if boat.mast:
		raft.mast.repair()
	if boat.sail:
		raft.mast.toggle_sail()
	if boat.helm:
		raft.helm.install()
	if boat.get("tier",0) > 0:
		raft.fit_hull(int(boat.tier))
	for village in world.sea_floor.villages:
		if village.site.id == boat.get("port",-1):
			raft.moor(village.pier)
			break
	for chest: Chest in world.get_tree().get_nodes_in_group("storage_chest"):
		if chest.has_meta("item_id"):
			continue
		var id := str(world.get_path_to(chest))
		if data.chests.has(id):
			chest.restore(data.chests[id])
		else:
			chest.queue_free()
	Furniture.restore(raft.placed_structures, boat.furniture)
	for bag in data.get("loot",[]):
		var parent: Node3D = raft if bag.on_raft else world
		Loot.spawn(parent,parent.to_global(_vector(bag.pos)),bag.items)
	world.day_night.time_of_day = data.hour
	world.day_night.advance(0.0)
	var interval: float = world.shark_hunt_timer.wait_time
	world.shark_hunt_timer.start(maxf(0.05, data.hunt))
	world.shark_hunt_timer.wait_time = interval
	world._spawn_timer = data.spawn
	_restore_sea(world, data)
	_restore_player(player, data.player)
	# Map 2 placed arches on flat shelves. A diver saved below the new
	# terrain near a gallery must not resume inside its solid roof.
	if data.get("generation") == 2:
		var at: Vector3 = player.global_position
		var point := Vector2(at.x, at.z)
		for cave: Dictionary in world.sea_floor.layout.caves:
			if point.distance_to(cave.pos) < cave.reach + 9.0:
				var lip: float = world.sea_floor.get_seafloor_height(at.x, at.z)
				if at.y < lip + 0.25:
					player.global_position.y = lip + 0.75
				break
	player.sea_chart.logbook.restore(data.chart)
	for mark: Array in data.chart.marks:
		player.sea_chart.marks.append(Vector2(mark[0], mark[1]))
	player._show_feedback("Cópia de segurança carregada." if data.get("backup", false) else "Partida carregada.")


static func _restore_player(player, data: Dictionary) -> void:
	var home = player.find_home(data.get("berth",""))
	player.home_berth = home.berth_id if home else ""
	player.gold = int(data.get("gold",0))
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
	player.rain_left = data.get("shower", 0.0)
	player.knows_distiller = data.get("distiller", false)
	player._poison_timer = data.poison
	for id: String in Catalog.ITEMS:
		player.inventory[id] = maxi(0, int(data.inventory.get(id, 0)))
	player.wear.restore(data.get("wear"), player.inventory)
	player.packed.stacks = data.get("packed", {}).duplicate(true)
	for i in player.hotbar.size():
		var id: String = data.hotbar[i]
		player.hotbar[i] = id if player.inventory.get(id, 0) > 0 else ""
	player.selected_hotbar_slot = clampi(int(data.slot), 0, player.hotbar.size() - 1)
	player._at_helm = data.helm and player.raft.helm.installed
	# Old saves still supply the defaults until the user saves general preferences.
	if not player.pause_options_box.has_profile:
		player.pause_options_box.apply_general(data.sens, data.fov, int(data.preset))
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
	for record: Dictionary in data.get("meat", []):
		var drop := Steak.new()
		drop.portions = record.count
		world._fish_container.add_child(drop)
		drop.global_position = _vector(record.pos)
	var sea = world._fish_container
	sea.wounds = data.get("wounds", {}).duplicate()
	sea.respawns = data.get("respawns", {}).duplicate()
	for record: Dictionary in data.sharks:
		# Pre-territory saves contain three whites orbiting the raft.
		var id: String = record.get("id", "legacy-%d" % sea.active.size())
		# Older random Apex patrols must not grow into bosses among the islands.
		if record.get("apex", false) and not Waters.CENTERS.has(id):
			var site := Waters.HAMMER if int(record.get("species", 0)) == 1 else Waters.WHITE
			sea.wounds[site] = minf(sea.wounds.get(site, INF), record.hp)
			continue
		var shark = sea.create(id, int(record.get("species", 0)), record.get("apex", false))
		var center: Vector3 = _vector(record.center) if record.has("center") else world.player.raft.global_position
		shark.setup_shark(_vector(record.pos), record.radius, record.depth, center)
		shark.rotation = _vector(record.rot)
		shark.vitals.restore(record.hp)
		shark._bite_cooldown = record.get("cooldown", 0.0)
		shark._pass_left = record.get("pass_left", 0.0)
		shark._last_seen = _vector(record.get("last_seen", data.player.pos))
		shark._lost_time = record.get("lost_time", 0.0)
		shark._windup = record.get("windup", 0.0)
		shark.state = int(record.state)
		shark._state_timer = record.timer
		shark._orbit_angle = record.angle
		shark._orbit_dir = record.direction
	for record: Dictionary in data.spears:
		var item := Spear.new()
		item.condition = clampi(int(record.get("condition", item.condition)), 1, item.condition)
		var parent: Node = world.player.raft if record.raft else world
		parent.add_child(item)
		if record.has("flight"):
			var flight: Dictionary = record.flight
			item.resume_flight(world.player, _vector(flight.tip), _vector(flight.velocity),
				flight.elapsed, int(record.slot), world.player.water_level)
			continue
		item.global_position = _vector(record.pos)
		item.global_rotation = _vector(record.rot)
		item._original_slot = int(record.slot)
		item._settle()
