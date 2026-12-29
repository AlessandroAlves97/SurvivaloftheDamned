extends SceneTree

var checks := 0
var failures := 0
var player
var world
const Slots := preload("res://scripts/world/voyage_slots.gd")
var folder := "user://test_voyage_%d" % Time.get_ticks_usec()
var path := Slots.new(folder).path_for(1)


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	await _ticks(20)
	world = current_scene
	player = world.player
	var slot = player.chest_menu._chest_slots[0]
	slot.set_item("wood", "1")
	var filled = slot._make_custom_tooltip(slot.tooltip_text)
	_check(filled != null, "descrição da pilha")
	if filled:
		filled.free()
	slot.set_item("")
	var empty = slot._make_custom_tooltip("")
	_check(empty == null, "sem painel no espaço vazio")
	if empty:
		empty.free()
	_check(player.has_method("_punch_contact"), "soco")
	_check(player.camera.has_node("FruitRay"), "mira de colheita")
	_check(world.has_method("save_voyage"), "salvamento")
	if failures == 0:
		await _play()
	DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Viagem — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _aim(point: Vector3) -> void:
	var dir: Vector3 = point - player.camera.global_position
	player.rotation.y = atan2(-dir.x, -dir.z)
	player.head.rotation.x = atan2(dir.y, Vector2(dir.x, dir.z).length())
	player.fruit_ray.force_raycast_update()
	player.interaction_ray.force_raycast_update()
	player._update_interaction_target()


func _use() -> void:
	var use := InputEventAction.new()
	use.action = "interact"
	use.pressed = true
	player._unhandled_input(use)


func _punch() -> void:
	if DisplayServer.get_name() == "headless":
		player._start_swing("punch")
	else:
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		player._unhandled_input(click)
	player._advance_tool_swing(0.12)
	player._animate_first_person_hands(0.02)
	_check(player.right_fingers.rotation_degrees.x < -45.0, "fecha a mão antes do impacto")
	player._advance_tool_swing(0.13)
	player._advance_tool_swing(0.32)


func _check_access() -> void:
	var start: Transform3D = player.global_transform
	var chest = player.raft.get_node("StarterChest")
	var center: Vector3 = chest.global_position + Vector3.UP * 0.28
	player.global_position = chest.global_position + Vector3(0, -2.15, 0.32)
	_aim(center)
	_use()
	_check(not player.chest_menu.visible and not "Abrir baú" in player.interaction_label.text, "convés bloqueia o baú visto de baixo")
	player._close_all_submenus()
	player.global_position = chest.global_position + Vector3.BACK * 2.9
	_aim(center)
	_use()
	_check(not player.chest_menu.visible, "sem acesso à distância")
	player._close_all_submenus()
	player.global_position = chest.global_position + Vector3.BACK * 1.3
	_aim(center + Vector3.LEFT * 0.94)
	_use()
	_check(not player.chest_menu.visible, "mirar ao lado não abre o baú")
	player._close_all_submenus()
	_aim(center)
	player.rotation.y += PI
	_use()
	_check(not player.chest_menu.visible, "revalida a mira ao apertar E")
	player._close_all_submenus()
	_aim(center)
	_use()
	_check(player.chest_menu.visible, "mira direta e próxima abre o baú")
	chest.store("wood", 1)
	player.global_position += Vector3.BACK * 4
	player._transfer_chest_item("wood", false, true)
	_check(chest.item_count("wood") == 1 and not player.chest_menu.visible, "afastar-se impede transferência")
	chest.withdraw("wood", 1)
	player._close_all_submenus()

	var wreck = world.find_child("Baú do naufrágio", true, false)
	_check(is_instance_valid(wreck), "baú do naufrágio presente")
	if wreck:
		player.global_position = wreck.global_position + Vector3.BACK * 1.15
		_aim(wreck.global_position + Vector3.UP * 0.27)
		_use()
		_check(player.chest_menu.visible and player._active_chest == wreck, "baú submerso visível continua acessível")
		_check(player.knows_distiller, "descobre o projeto ao abrir o baú")
		player._close_all_submenus()
	player.global_transform = start
	player.head.rotation.x = 0.0


func _play() -> void:
	world.voyages = Slots.new(folder)
	player.set_physics_process(false)
	player.mouse_sensitivity = 0.0
	_check_access()
	_aim(player.camera.global_position + Vector3.UP)
	_punch()
	_check(player.health == 100.0, "socar o ar")
	var fish = world.FISH_SCENE.instantiate()
	world.add_child(fish)
	fish.position = player.camera.global_position + Vector3.UP * 0.90
	fish.set_process(false)
	fish.set_physics_process(false)
	await _ticks(2)
	_aim(fish.global_position)
	_punch()
	_check(not fish.has_method("receive_weapon_hit") and player.health == 100.0, "peixes são coleta e não entram em combate")
	fish.queue_free()
	var raft = player.raft
	player.global_position = Vector3(0, 0.2, 0.2)
	_aim(player.camera.global_position + Vector3.FORWARD)
	_punch()
	_check(player.health == 98.0, "mastro desconta só dois pontos")
	player._start_swing("punch")
	player._open_inventory_menu()
	player._advance_tool_swing(0.22)
	_check(player.health == 98.0, "inventário interrompe a animação")
	player._close_all_submenus()

	var terrain = world.sea_floor._terrain
	var pop = terrain._island_population
	var props = terrain._chunks[Vector2i(0, -1)].get_node("IslandPopulation")
	var tree = props.get_node("Tree_0")
	player.global_position = tree.global_position + Vector3(0, 0, 0.95)
	_aim(tree.global_position + Vector3.UP * 1.4)
	_punch()
	_check(player.health == 95.0 and tree.remaining == tree.total_hits, "soco não é machado")
	var coconut = tree._crop[0]
	player.global_position = tree.to_global(Vector3(2.2, 0, 0.2))
	_aim(coconut.global_position)
	_use()
	_check(player.inventory.coconut == 1 and not coconut.visible, "coco na copa")
	player._select_hotbar_slot(5) # Keep a free hand after picking the coconut.
	var rock = props.get_node("MineableRock_5")
	player.global_position = rock.global_position + Vector3(0, -.60, .60)
	_aim(rock.global_position + Vector3.UP * 0.10)
	_punch()
	_check(player.health == 90.0 and rock.remaining == rock.total_hits, "rocha desconta cinco pontos")
	rock.take_tool_hit("pickaxe", player, rock.global_position)
	props.get_node("LooseStone_3").interact(player)
	props.get_node("FiberPlant_1").interact(player)
	player.global_position = Vector3(-44, 6, -184)
	await _ticks(28)
	var orchard := Vector3(-44, 0, -188)
	var id: int = pop._next_id
	_check(terrain.plant_tree("banana", orchard), "bananeira plantada")
	if not pop._pending.has(id):
		return
	var key: Vector2i = pop._pending[id].key
	pop.advance(125, terrain._chunks)
	await _ticks(3)
	var tree_path := "IslandPopulation/Tree_%d" % id
	var banana = terrain._chunks[key].get_node(tree_path)
	player.global_position = banana.to_global(Vector3(1.0, 0, 8.1))
	_aim(banana._crop[0].global_position)
	_use()
	_check(player.inventory.banana == 0, "não colhe de longe")
	player.global_position = banana.to_global(Vector3(1.0, 0, 1.1))
	_aim(banana._crop[0].global_position)
	_check(player.interaction_label.text.contains("3 bananas"), "mira identifica o cacho")
	_use()
	_use()
	_check(player.inventory.banana == 3 and banana._crop[1].visible and banana._crop[2].visible, "só o primeiro cacho, uma vez")
	_aim(banana._crop[2].global_position)
	_use()
	_check(player.inventory.banana == 6 and banana.remaining == banana.total_hits, "segundo cacho sem cortar")
	_check(terrain.plant_tree("apple", orchard + Vector3(3, 0, 0)), "segunda muda")
	var starter = raft.get_node("StarterChest")
	starter.store("wood", 5)
	starter.take_tool_hit("axe", player, starter.global_position)
	var cache = get_first_node_in_group("island_cache")
	var cache_path: NodePath = world.get_path_to(cache)
	cache.withdraw("compass", 1)
	var barrel = world.get_node("FloatingDebris/FloatingBarrel")
	var previous_pose: Transform3D = player.global_transform
	var previous_pitch: float = player.head.rotation.x
	player.global_position = barrel.global_position + Vector3.BACK * 1.25
	player.rotation.y = 0.0
	player.head.rotation.x = -0.90
	barrel.interact(player)
	player.global_transform = previous_pose
	player.head.rotation.x = previous_pitch
	raft.mast.repair()
	raft.helm.install()
	raft.add_deck_tile(Vector2i(2, 1))
	raft.position = Vector3(9, 0, -14)
	raft.rotation.y = 0.62
	var chest = player.build_fixture("chest", Vector3(3.2, .2, 1.12), PI / 2)
	chest.store("apple_seed", 4)
	player.build_fixture("bed", Vector3(-1.35, .2, .74), 0.0)
	var fire = player.build_fixture("campfire", Vector3(-.1, .2, .62), .0)
	fire.ignite()
	fire._food = "fish"
	fire._cook_left = 3.6
	player._assign_hotbar_item("banana", 4)
	player.sea_chart.marks.append(Vector2(-44, -187))
	player.thirst = 63
	world.day_night.time_of_day = 21
	var saved_pos: Vector3 = player.global_position
	await _ticks(3)
	player._open_pause_menu()
	var buttons = player.pause_main_buttons.get_node("Voyage/Buttons")
	_check(buttons.get_node("Load").disabled, "sem partida anterior")
	buttons.get_node("Save").pressed.emit()
	_check(FileAccess.file_exists(path) and not buttons.get_node("Load").disabled, "salvou na pausa")
	if not FileAccess.file_exists(path):
		paused = false
		return
	buttons.get_node("Save").pressed.emit()
	_check(buttons.get_node("Load").text == "Cancelar", "confirmação de substituição")
	buttons.get_node("Load").pressed.emit()
	_check(world.save_voyage() == OK and FileAccess.file_exists(path + ".bak"), "segunda gravação cria reserva")
	_check(world.save_voyage() == OK, "rotação da cópia")
	player.inventory.banana = 1000
	player.health = 2
	player.global_position = Vector3.ZERO
	var corrupt := FileAccess.open(path, FileAccess.WRITE)
	corrupt.store_string("{")
	corrupt.close()
	buttons.get_node("Load").pressed.emit()
	_check(buttons.get_node("Save").text == "Confirmar", "confirmação de carregamento")
	buttons.get_node("Save").pressed.emit()
	await scene_changed
	world = current_scene
	player = world.player
	player.set_physics_process(false)
	_check(not paused and player.global_position.distance_to(saved_pos) < 0.001, "restaura a posição da cópia de segurança")
	_check(player.inventory.banana == 6 and player.hotbar[4] == "banana" and player.selected_hotbar_slot == 4, "mochila e atalhos")
	_check(player.health == 90 and player.thirst == 63 and world.day_night.is_night, "atributos e ciclo")
	_check(player.knows_distiller, "viagem preserva o projeto do naufrágio")
	_check(player.sea_chart.logbook.known(Vector2.ZERO) and player.sea_chart.logbook.known(Vector2(-44,-187)) and player.sea_chart.marks.size() == 1, "carta e marcas")
	raft = player.raft
	_check(raft.position.distance_to(Vector3(9, 0, -14)) < .001 and raft.helm.installed and raft.mast.repaired and raft._deck_cells.size() == 5, "jangada")
	starter = raft.get_node("StarterChest")
	_check(starter.item_count("wood") == 5 and starter._axe_hits_left == 7, "conteúdo e dano no baú inicial")
	_check(raft.placed_structures.get_child_count() == 3 and raft.placed_structures.get_child(0).item_count("apple_seed") == 4, "construções e baú")
	fire = raft.placed_structures.get_child(2)
	_check(fire.is_lit() and fire._cook_left > 3.0 and fire._fish_visual.visible, "comida em preparo")
	_check(world.get_node(cache_path).item_count("compass") == 0, "baú de ilha já saqueado")
	terrain = world.sea_floor._terrain
	pop = terrain._island_population
	banana = terrain._chunks[key].get_node(tree_path)
	_check(not banana._crop[0].visible and banana._crop[1].visible and not banana._crop[2].visible, "colheita preservada")
	_check(pop._pending.has(id + 1) and pop._pending.has(3) and pop._remaining_by_id.has(5), "muda, pedra solta e rocha")
	await _ticks(3)
	_check(not world.has_node("FloatingDebris/FloatingBarrel"), "barril único")
	banana.take_tool_hit("axe", player, banana.global_position)
	for hit in banana.remaining:
		banana.take_tool_hit("axe", player, banana.global_position)
	_check(pop._drops.get_child_count() == 1, "machado derruba somente o cacho restante")
	pop.advance(610, terrain._chunks)
	_check(not pop._ripening.has(0), "frutos voltam em árvore de pé")
	var apple = terrain._chunks[key].get_node("IslandPopulation/Tree_%d" % (id + 1))
	player.global_position = apple.to_global(Vector3(1.0, 0, 2.3))
	await _ticks(3)
	_aim(apple._crop[0].global_position)
	_use()
	_check(player.inventory.apple == 1 and not apple._crop[0].visible, "colhe uma maçã pelo E")
	pop.advance(601, terrain._chunks)
	_check(apple._crop[0].visible, "a maçã volta sem precisar cortar a árvore")
	DirAccess.remove_absolute(path + ".bak")
	_check(world.load_voyage() == ERR_FILE_CORRUPT and current_scene == world, "erro mantém a cena atual")
	DirAccess.remove_absolute(path)
	await _resume_piloting()
	await _spear_autosave()


func _spear_autosave() -> void:
	player._at_helm = false
	player.inventory.spear = 1
	player._assign_hotbar_item("spear", 2)
	player.global_position = Vector3(0, -4, 0)
	_aim(player.camera.global_position + Vector3.FORWARD)
	player._throw_spear()
	await _ticks(3)
	world._tick_autosave(301.0)
	var data: Dictionary = world.voyages.read(world.voyages.current)
	_check(data.spears.size() == 1 and data.player.inventory.spear == 0, "automático preserva a lança em voo")
	if data.spears.is_empty() or world.load_voyage() != OK:
		DirAccess.remove_absolute(path)
		return
	await scene_changed
	var spear = get_first_node_in_group("thrown_spear")
	_check(spear != null and not spear._settled and spear._elapsed > 0, "lança retoma a trajetória")
	await _ticks(225)
	_check(get_nodes_in_group("recoverable").size() == 1, "uma lança ao final da trajetória")
	if spear:
		spear.interact(current_scene.player)
		spear.interact(current_scene.player)
		_check(current_scene.player.inventory.spear == 1, "uma única devolução ao inventário")
	DirAccess.remove_absolute(path)


func _resume_piloting() -> void:
	var boat = player.raft
	player.global_position = boat.helm.to_global(boat.helm.PILOT_OFFSET)
	player.rotation.y = boat.rotation.y
	player.velocity = Vector3.ZERO
	player._at_helm = true
	boat.mast.toggle_sail()
	boat.get_node("StarterChest").queue_free()
	_check(world.save_voyage() == OK, "gravar ao timão")
	_check(world.load_voyage() == OK, "reabrir a partida em movimento")
	await scene_changed
	world = current_scene
	player = world.player
	var origin: Vector3 = player.raft.position
	await _ticks(12)
	_check(player._at_helm and player.raft.is_player_on_deck(player), "mantém contato com o timão")
	_check(player.raft.mast.sail_raised and player.raft.position.distance_to(origin) > .04, "vela e movimento")
	_check(not player.raft.has_node("StarterChest"), "baú destruído não reaparece")
	DirAccess.remove_absolute(path)
