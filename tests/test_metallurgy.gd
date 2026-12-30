extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const Furnace := preload("res://scripts/structures/raft_furnace.gd")
const Deposit := preload("res://scripts/world/marine_deposit.gd")
const Wear := preload("res://scripts/items/tool_wear.gd")
var folder := "user://test_metal_%d" % Time.get_ticks_usec()
var failures := 0
var checks := 0
var player


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _aim(point: Vector3) -> void:
	var dir: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-dir.x, -dir.z)
	player.head.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	player.fruit_ray.force_raycast_update()
	player.interaction_ray.force_raycast_update()
	player._update_interaction_target()


func _settle() -> void:
	await scene_changed
	for frame in 24:
		await physics_frame
	player = current_scene.player
	player.set_physics_process(false)
	_check(player.raft.is_player_on_deck(player), "jogador no convés")


func _run() -> void:
	seed(739)
	Flow.embark(self, load(Flow.WORLD), folder)
	await _settle()
	var p = player
	p.receive_resources({"stone": 6, "coal": 2, "copper": 3, "wood": 4, "fiber": 2, "axe": 1}, "")
	p._open_inventory_menu()
	p._craft_item("furnace")
	p._close_all_submenus()
	_check(p.inventory.furnace == 1 and p.inventory.stone == 0 and p.inventory.coal == 0, "receita")
	p._assign_hotbar_item("furnace", 0)
	_aim(p.raft.to_global(Vector3(1.24, p.raft.DECK_HEIGHT, -0.48)))
	p._try_place_equipped_item("furnace")
	var fixtures: Node3D = p.raft.placed_structures
	_check(fixtures.get_child_count() == 1 and p.inventory.furnace == 0, "colocação real")
	if not fixtures.get_child_count():
		quit(1)
		return
	var fire := fixtures.get_child(0) as Furnace
	p._assign_hotbar_item("copper", 0)
	_aim(fire.global_position + Vector3.UP*0.45)
	_check(p._current_interactable == fire and "Fundir" in p._find_interaction(), "mira na fornalha")
	fire.interact(p)
	_check(fire.metal == "" and p.inventory.copper == 3, "não gasta minério sem carvão")
	p.receive_resources({"coal": 3}, "")
	fire.interact(p)
	fire.interact(p)
	_check(fire.metal == "copper" and p.inventory.coal == 2 and p.inventory.copper == 2, "uma única carga")
	fire._physics_process(3.0)
	paused = true
	await physics_frame
	await physics_frame
	_check(fire.remaining == 7, "pausa congela o processo")
	paused = false
	p._wear_tool("axe")
	var deck_spot: Vector3 = p.global_position
	var chest = p.raft.get_node("StarterChest")
	p.global_position = chest.global_position + p.raft.global_basis.z*1.25
	_aim(chest.global_position + Vector3.UP*0.25)
	p.open_chest_ui(chest)
	p._transfer_chest_item("axe", true, true)
	_check(chest.wear.current("axe") == 59 and p.inventory.axe == 0, "guarda ferramenta usada")
	p._close_all_submenus()
	p.global_position = deck_spot
	if current_scene.save_voyage() != OK or current_scene.load_voyage() != OK:
		_check(false, "viagem salva")
		quit(1)
		return
	await _settle()
	p = player
	fire = p.raft.placed_structures.get_child(0)
	_check(fire.remaining > 6 and fire.remaining <= 7 and fire.metal == "copper", "retoma a carga")
	chest = p.raft.get_node("StarterChest")
	deck_spot = p.global_position
	p.global_position = chest.global_position + p.raft.global_basis.z*1.25
	_aim(chest.global_position + Vector3.UP*0.25)
	p.open_chest_ui(chest)
	p._transfer_chest_item("axe", false, true)
	p._close_all_submenus()
	p.global_position = deck_spot
	_check(p.wear.current("axe") == 59 and p.inventory.axe == 1, "recupera ferramenta usada")
	p._assign_hotbar_item("copper", 0)
	_aim(fire.global_position + Vector3.UP*0.45)
	for i in 3:
		if i > 0:
			fire.interact(p)
		fire._physics_process(11)
		_check(fire._bar.visible, "barra visível")
		fire.interact(p)
	fire.interact(p)
	_check(p.inventory.copper_ingot == 3 and p.inventory.coal == 0 and p.inventory.copper == 0, "sem duplicação")
	p.receive_resources({"tin_ingot":2, "wood":1},"")
	p._assign_hotbar_item("tin_ingot",0)
	fire.interact(p)
	_check(fire.metal.is_empty() and p.inventory.tin_ingot == 2, "espada requer combustível")
	p.receive_resources({"coal":1},"")
	fire.interact(p)
	_check(fire.metal == "tin_sword" and p.inventory.tin_ingot == 0 and p.inventory.coal == 0, "forja da espada")
	fire.restore(fire.snapshot())
	fire._physics_process(16)
	fire.interact(p)
	_check(p.inventory.tin_sword == 1 and fire.metal.is_empty(),"entrega da espada na fornalha")
	p._open_inventory_menu()
	p._craft_item("copper_pickaxe")
	p._close_all_submenus()
	_check(p.inventory.copper_pickaxe == 1 and p.inventory.copper_ingot == 0, "fabrica picareta com as barras")
	p._assign_hotbar_item("copper_pickaxe", 0)
	p._animate_first_person_hands(0.3)
	_check(p.held_pickaxe.visible, "picareta equipada")
	_aim(p.camera.global_position + Vector3(0, 6, -2))
	p._start_swing("copper_pickaxe")
	p._advance_tool_swing(0.8)
	_check(p.wear.current("copper_pickaxe") == 120, "golpe no ar não gasta")
	await _check_land()
	_check_tools()
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path, path.get_base_dir(), folder.path_join("viagens"), folder]:
		DirAccess.remove_absolute(dir)
	print("Metalurgia — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _check_land() -> void:
	var sea = current_scene.sea_floor
	var terrain = sea._terrain
	var coal_by_tile: Dictionary = terrain._island_population._coal_by_tile
	_check(not coal_by_tile.is_empty(), "jazidas nas ilhas")
	for cave: Dictionary in sea.layout.land_caves:
		var key: Vector2i = terrain._chunk_at(cave.pos)
		var center := Vector3(key.x + 0.5, 0, key.y + 0.5) * 64.0
		player.global_position = Vector3(cave.pos.x, cave.floor_y + 1.0, cave.pos.y)
		terrain.update_focus(center)
		while not terrain._pending.is_empty() and (terrain._pending.front() - key).abs().length_squared() <= 2:
			terrain.update_focus(center)
		await physics_frame
		var passage: Node3D = terrain._chunks[key].get_node("Cavern_%d" % cave.id)
		var space := passage.get_world_3d().direct_space_state
		var mid := passage.to_global(Vector3.UP*1.6)
		for side in [-1,1]:
			var end := passage.to_global(Vector3(0,1.6,side*(cave.length*0.5+3.5)))
			var across := PhysicsRayQueryParameters3D.create(mid,end,1,[player.get_rid()])
			_check(space.intersect_ray(across).is_empty(), "passagem livre")
			var entry := PhysicsRayQueryParameters3D.create(end + Vector3.UP*11,end,1,[player.get_rid()])
			_check(space.intersect_ray(entry).is_empty(), "entrada aberta")
			var vertical := PhysicsRayQueryParameters3D.create(mid,mid+Vector3.UP*side*8.0,1,[player.get_rid()])
			_check(not space.intersect_ray(vertical).is_empty(), "piso e teto sólidos")
		for ore: Deposit in passage.get_children():
			var dir := -signf(ore.position.x) * passage.global_basis.x
			player.global_position = ore.global_position + dir*1.9 - Vector3.UP*0.8
			player._update_water_state()
			_aim(ore.global_position)
			var before: int = player.wear.current("copper_pickaxe")
			var hits := ore.remaining
			for i in hits:
				player._start_swing("copper_pickaxe")
				player._advance_tool_swing(0.8)
			_check(player.wear.current("copper_pickaxe") == before-hits and not ore.visible, "mineração " + ore.key)
	_check(player.inventory.coal >= 20 and player.inventory.copper >= 4, "saque das galerias terrestres")


func _check_tools() -> void:
	var p = player
	var ore := Deposit.new()
	ore.setup("test", "iron", {}, func(): return 0)
	p.get_parent().add_child(ore)
	_check(not ore.can_take_tool_hit("pickaxe") and ore.can_take_tool_hit("copper_pickaxe"), "ferro")
	ore.mineral = "titanium"
	_check(not ore.can_take_tool_hit("tin_pickaxe") and ore.can_take_tool_hit("iron_pickaxe"), "titânio")
	ore.free()
	for tool: String in ["pickaxe","copper_pickaxe","tin_pickaxe","iron_pickaxe","titanium_pickaxe"]:
		var sample := Deposit.new()
		sample.setup("target", "tin", {}, func(): return 0)
		p.get_parent().add_child(sample)
		var before: int = p.inventory.tin
		var hits := 0
		while sample.visible and hits < 7:
			sample.take_tool_hit(tool,p,sample.global_position)
			hits += 1
		_check(hits == [6,6,6,3,2][Catalog.grade(tool)], "golpes " + tool)
		_check(p.inventory.tin - before in [2,3], "saque " + tool)
		sample.free()
	for kind in ["pickaxe", "axe"]:
		var previous := Catalog.durability(kind)
		for metal: String in Catalog.METALS:
			var id: String = metal+"_"+kind
			_check(Catalog.durability(id) > previous and Catalog.power(id) == [1,1,2,3][Catalog.METALS.find(metal)], id)
			previous = Catalog.durability(id)
	p._add_item("axe", 1)
	p.wear.stacks.axe = [1,35]
	p._wear_tool("axe")
	_check(p.inventory.axe == 1 and p.wear.current("axe") == 35, "quebra só a primeira ferramenta")
	p._wear_tool("copper_pickaxe")
	var restored := Wear.new()
	var legacy := Wear.new()
	legacy.restore(null, {"axe": 1})
	_check(legacy.current("axe") == Catalog.durability("axe"), "item anterior ao desgaste")
	var source := Wear.new()
	source.append("axe",1,[18,24])
	var target := Wear.new()
	target.append("axe",0,source.first("axe",2))
	source.remove("axe",2)
	_check(source.current("axe") == 24 and target.stacks.axe == [60,18], "transferência parcial da pilha")
	p.receive_resources({"wood": 20, "fiber": 10, "copper_ingot": 4}, "")
	p._open_inventory_menu()
	p._craft_item("copper_axe")
	p._craft_item("copper_hammer")
	p._close_all_submenus()
	for id in ["copper_axe", "copper_hammer", "axe"]:
		p._assign_hotbar_item(id,0)
		p._animate_first_person_hands(0.3)
		_check(p.held_axe.visible and p.held_axe.get_node("Metal").visible == (id != "axe"), "troca " + id)
	restored.restore(p.wear.stacks, p.inventory)
	_check(restored.current("copper_pickaxe") == p.wear.current("copper_pickaxe"), "restaura desgaste")
