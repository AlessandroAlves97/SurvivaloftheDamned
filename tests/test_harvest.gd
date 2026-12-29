extends SceneTree

const Population := preload("res://scripts/world/island_population.gd")
const Terrain := preload("res://scripts/world/seafloor_terrain.gd")
const KEY := Vector2i(0, -1)

var checks := 0
var failures := 0
var terrain: Terrain
var pop: Population
var player


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	await _frames(24)
	player = current_scene.player
	terrain = get_first_node_in_group("seafloor")._terrain
	pop = terrain._island_population
	var library := pop._meshes
	_check(library.apple != library.coastal_tree, "macieira com copa própria")
	for tree: ArrayMesh in [library.palm, library.banana, library.apple, library.coastal_tree]:
		var bounds := tree.get_aabb()
		_check(bounds.position.y < 0 and bounds.end.y > 3.0, "base no solo e copa acima do jogador")
		_check(tree.get_surface_count() == 1 and tree.surface_get_material(0) is ShaderMaterial, "tronco e folhas na mesma superfície")
	_check(library.mineable_boulder != library.boulder and library.fiber != library.grass, "materiais coletáveis distinguíveis")
	for island in range(3, 6):
		var types := {}
		for entries: Array in pop._layout.values():
			for entry: Dictionary in entries:
				if entry.get("island") == island and entry.kind == Population.Prop.TREE:
					types[entry.fruit] = true
		_check(types.has_all(["banana", "apple", "coconut", ""]), "frutíferas e árvores comuns na ilha %d" % island)
	_check(not terrain.plant_tree("apple", Vector3.ZERO), "sem plantio no oceano")
	await _harvest()
	await _orchard()
	await _move_between_chunks()
	print("Colheita — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _harvest() -> void:
	var props := terrain._chunks[KEY].get_node("IslandPopulation")
	var tree = props.get_node("Tree_0")
	var original: Vector3 = tree.global_position
	_check(tree._fruit == "coconut" and tree._crop.size() == 3, "coqueiro inicial")
	tree.take_tool_hit("axe", player, original)
	_check(pop._drops.get_child_count() == 1, "primeiro golpe solta um coco")
	terrain.update_focus(Vector3(560, 0, 560))
	await _frames(2)
	terrain.update_focus(original)
	await _frames(95)
	props = terrain._chunks[KEY].get_node("IslandPopulation")
	tree = props.get_node("Tree_0")
	_check(not tree._crop[0].visible and tree.remaining == tree.total_hits - 1, "a visita preserva o corte")
	var dropped := get_first_node_in_group("fallen_fruit")
	_check(dropped != null and dropped.global_position.y > 0, "coco pousa em terra")
	if dropped:
		dropped.interact(player)
		dropped.interact(player)
	_check(player.inventory.coconut == 1, "fruta recolhida apenas uma vez")
	player.hunger = 12.0
	player.thirst = 11.0
	player._assign_hotbar_item("coconut", 0)
	await _frames(2)
	_check(player._held_fruit.visible, "fruta equipada")
	var eat := InputEventAction.new()
	eat.action = "eat_item"
	eat.pressed = true
	player._unhandled_input(eat)
	_check(player.inventory.coconut == 1, "aguarda a mordida")
	await _frames(33)
	_check(player.hunger > 29 and player.thirst > 38, "coco alimenta e hidrata")
	_check(player.inventory.coconut_seed == 1 and player.hotbar[0] == "", "broto e fim da pilha")
	tree.take_tool_hit("axe", player, original)
	_check(pop._drops.get_child_count() == 0, "sem repetir o primeiro coco")
	for hit in range(tree.remaining):
		tree.take_tool_hit("axe", player, original)
	_check(pop._drops.get_child_count() == 2, "derrubada libera o resto")
	await _frames(96)
	for item in get_nodes_in_group("fallen_fruit"):
		item.interact(player)
	_check(player.inventory.coconut == 2, "duas frutas da derrubada")
	var rock = props.get_node("MineableRock_5")
	var old_rock: Vector3 = rock.global_position
	for hit in range(rock.remaining):
		rock.take_tool_hit("pickaxe", player, old_rock)
	rock.take_tool_hit("pickaxe", player, old_rock)
	_check(player.inventory.clay == (2 if rock.total_hits >= 10 else 1), "a picareta extrai argila uma só vez")
	props.get_node("LooseStone_3").interact(player)
	_check(player.inventory.clay == (2 if rock.total_hits >= 10 else 1), "pedra solta não rende argila")
	props.get_node("FiberPlant_1").interact(player)
	await _frames(45)
	_check(pop._pending.size() == 4, "quatro recursos em espera")
	pop.advance(295, terrain._chunks)
	_check(pop._pending.size() == 4, "sem renovação prematura")
	var foundation := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(10, 1, 10)
	foundation.add_child(collision)
	current_scene.add_child(foundation)
	foundation.global_position = original
	await _frames(2)
	pop.advance(625, terrain._chunks)
	_check(pop._pending.size() == 4, "uma fundação bloqueia a renovação")
	foundation.queue_free()
	await _frames(2)
	terrain.update_focus(Vector3(560, 0, 560))
	pop.advance(20, terrain._chunks)
	_check(pop._pending.size() == 4, "ilha descarregada aguarda consulta de obstáculos")
	terrain.update_focus(original)
	await _frames(3)
	for i in range(12):
		pop.advance(10, terrain._chunks)
		await _frames(2)
		if pop._pending.is_empty():
			break
	_check(pop._pending.is_empty(), "recursos voltam após a remoção da fundação")
	props = terrain._chunks[KEY].get_node("IslandPopulation")
	tree = props.get_node_or_null("Tree_0")
	rock = props.get_node_or_null("MineableRock_5")
	_check(tree != null and tree.global_position.distance_to(original) > 0.9 and tree.remaining == tree.total_hits, "árvore íntegra em outro ponto")
	_check(rock != null and rock.global_position.distance_to(old_rock) > 0.9, "rocha volta em outro ponto")
	_check(props.has_node("LooseStone_3") and props.has_node("FiberPlant_1"), "pedra solta e fibras retornam")


func _orchard() -> void:
	player.receive_resources({"apple": 1, "banana": 1}, "")
	for item in ["apple", "banana"]:
		player._open_inventory_menu()
		player._consume_inventory_item(item)
		player._consume_inventory_item(item)
		await _frames(58)
		_check(player.inventory[item + "_seed"] == 1, "uma muda ou semente por " + item)
	player._assign_hotbar_item("apple_seed", 1)
	player._plant("apple_seed")
	_check(player.inventory.apple_seed == 1, "falha não gasta semente")
	player.global_position = Vector3(-44, 6, -185.5)
	player.rotation.y = 0
	player.head.rotation.x = -0.58
	await _frames(65)
	var seedling := pop._next_id
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	if DisplayServer.get_name() == "headless":
		# The dummy display cannot capture the mouse. Exercise the same physics step.
		player._pending_seed = "apple_seed"
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		player._unhandled_input(click)
	await _frames(2)
	_check(pop._pending.has(seedling) and player.inventory.apple_seed == 0, "plantio pela mira")
	if not pop._pending.has(seedling):
		return
	var entry := pop._pending[seedling]
	var spot := terrain._chunks[entry.key].to_global(entry.position)
	_check(not terrain.plant_tree("banana", spot), "reserva do espaço da muda")
	pop.advance(62, terrain._chunks)
	var props := terrain._chunks[entry.key].get_node("IslandPopulation")
	var sapling := props.get_node("Sapling_%d" % seedling) as Node3D
	_check(sapling.scale.y > 0.35 and sapling.scale.y < 0.8, "crescimento parcial")
	terrain.update_focus(Vector3(560, 0, 560))
	await _frames(2)
	terrain.update_focus(spot)
	await _frames(3)
	pop.advance(60, terrain._chunks)
	await _frames(2)
	props = terrain._chunks[entry.key].get_node("IslandPopulation")
	var apple = props.get_node_or_null("Tree_%d" % seedling)
	_check(apple != null and apple._fruit == "apple" and apple._crop.size() == 3, "macieira adulta após nova visita")
	if apple:
		for hit in range(apple.remaining):
			apple.take_tool_hit("axe", player, spot)
		pop.advance(5, terrain._chunks)
		_check(not pop._pending.has(seedling) and not pop._layout[entry.key].has(entry), "horta cortada libera o local")


func _move_between_chunks() -> void:
	var key := Vector2i(-1, -3)
	var chunk := terrain._chunks[key]
	var tree: Dictionary
	for entry: Dictionary in pop._layout[key]:
		if entry.kind == Population.Prop.TREE and not entry.get("planted", false):
			tree = entry
			break
	_check(not tree.is_empty(), "árvore silvestre na ilha grande")
	if tree.is_empty():
		return
	var path := "IslandPopulation/Tree_%d" % tree.id
	var prop = chunk.get_node(path)
	for i in range(prop.total_hits):
		prop.take_tool_hit("axe", player, prop.global_position)
	var building := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(64, 9, 64)
	building.add_child(shape)
	current_scene.add_child(building)
	building.global_position = chunk.to_global(Vector3(32, 4, 32))
	await _frames(2)
	pop.advance(901, terrain._chunks)
	for i in range(8):
		if tree.key != key:
			break
		pop.advance(10, terrain._chunks)
	await _frames(2)
	_check(tree.key != key and not pop._layout[key].has(tree), "uma base leva a renovação para outro trecho da ilha")
	_check(not chunk.has_node(path) and terrain._chunks[tree.key].has_node(path), "sem árvore duplicada entre trechos")
	building.queue_free()
