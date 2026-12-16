extends SceneTree
## godot --headless --path . --script res://tests/test_expedition.gd

const Fishing := preload("res://scripts/player/line_fishing.gd")
const Chest := preload("res://scenes/structures/storage_chest.tscn")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _run() -> void:
	var scene := preload("res://scenes/world/main_world.tscn").instantiate()
	var profile := "user://test_expedition_%d.cfg" % Time.get_ticks_usec()
	scene.get_node("Player/HUD/PauseMenu/Margin/OptionsBox").profile_path = profile
	if change_scene_to_node(scene) != OK:
		quit(1)
		return
	await scene_changed
	for frame in range(24):
		await physics_frame
	var player = current_scene.player
	var raft = player.raft
	_check(raft.is_player_on_deck(player), "início no convés")
	var barrel = current_scene.get_node("FloatingDebris/FloatingBarrel")
	var previous_pose: Transform3D = player.global_transform
	var previous_pitch: float = player.head.rotation.x
	player.global_position = barrel.global_position + Vector3.BACK * 1.25
	player.rotation.y = 0.0
	player.head.rotation.x = -0.90
	barrel.interact(player)
	player.global_transform = previous_pose
	player.head.rotation.x = previous_pitch
	barrel.interact(player)
	_check(player.inventory.wood == 1 and player.inventory.fiber == 1, "o barril só entrega recursos uma vez")
	var clock = current_scene.day_night
	clock.time_of_day = 6.0
	clock.advance(1200.0)
	_check(clock.is_night and is_equal_approx(clock.time_of_day, 18.0), "vinte minutos de dia")
	clock.advance(1200.0)
	_check(not clock.is_night and is_equal_approx(clock.time_of_day, 6.0), "vinte minutos de noite")
	var arches := 0
	for cave: Node3D in current_scene.get_node("SeaFloor/UnderwaterCaves").get_children():
		var center := Vector3.UP * 2.2
		var ray := PhysicsRayQueryParameters3D.create(cave.to_global(center + Vector3.BACK * 4.0),
			cave.to_global(center + Vector3.FORWARD * 4.0), 1)
		_check(cave.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "passagem livre em %s" % cave.name)
		arches += 1
	_check(arches == 6, "quatro cavernas e dois arcos")
	var box := Chest.instantiate() as StaticBody3D
	box.position = Vector3(0, 0.2, 0.82)
	_check(raft.is_valid_structure_placement(box.position), "baú na popa")
	raft.placed_structures.add_child(box)
	var spawn: Vector3 = raft.to_local(raft.get_spawn_position())
	_check(absf(spawn.x) > 0.85 or absf(spawn.z - box.position.z) > 0.72, "renascimento fora do baú")
	var blocked := Vector3(0.0, -1.1, raft.TILE_SIZE + 0.45)
	var route: PackedVector3Array = raft.get_boarding_route(raft.to_global(blocked), -raft.global_basis.z, 0.0)
	_check(route.is_empty(), "rota de subida não termina dentro do baú")
	player.take_damage(1000.0, "Teste")
	_check(player.is_dead and player.hud.get_node("DeathScreen").visible, "tela de morte")
	player._respawn_player()
	_check(player.inventory.wood == 0 and not player.hud.get_node("DeathScreen").visible, "renascimento limpa a mochila e a tela")
	_check(player.global_position.is_equal_approx(raft.to_global(spawn)), "renascimento usa a posição livre")
	box.queue_free()
	await physics_frame
	await physics_frame
	_check(raft.get_boarding_route(raft.to_global(blocked), -raft.global_basis.z, 0.0).size() == 3, "rota reabre quando o baú sai")
	player.global_position = raft.get_spawn_position()
	for frame in range(24):
		await physics_frame
	player.receive_resources({"wood": 3, "fish": 1}, "")
	player._open_inventory_menu()
	player._craft_item("fishing_rod")
	_check(player.hotbar[0] == "fishing_rod", "fabricação aproveita o espaço liberado pelos ingredientes")
	player._close_all_submenus()
	_check(player.inventory.fish == 0 and player.inventory.wood == 0 and player.inventory.fishing_rod == 1, "custo da vara")
	player.head.rotation.x = -1.52
	seed(1)
	for i in range(15):
		_press_g()
		await physics_frame
	await physics_frame
	await physics_frame
	var line: Fishing = player._fishing
	_check(line.phase == Fishing.Phase.IDLE, "o convés bloqueia o lançamento")
	_check(player.inventory.fish == 0, "sem pesca no piso ou por repetição de tecla")
	player.rotation.y = -1.0
	player.head.rotation.x = -0.20
	_press_g()
	await physics_frame
	await physics_frame
	_check(line.phase == Fishing.Phase.CASTING and line.visible, "G lança na água")
	_check(await _until(line, Fishing.Phase.WAITING, 55), "boia chegou à superfície")
	_press_g()
	await physics_frame
	await physics_frame
	_check(not line.visible and player.inventory.fish == 0, "recolher cedo não dá peixe")
	_press_g()
	_check(await _until(line, Fishing.Phase.BITE, 330), "há uma janela de fisgada")
	_press_g()
	await physics_frame
	await physics_frame
	_check(not line.visible and player.inventory.fish == 1, "uma fisgada dá um peixe")
	_press_g()
	_check(await _until(line, Fishing.Phase.BITE, 330), "a vara pode ser reutilizada")
	_check(await _until(line, Fishing.Phase.IDLE, 125) and player.inventory.fish == 1, "o peixe escapa se não puxar")
	_press_g()
	await physics_frame
	await physics_frame
	player._select_hotbar_slot(1)
	_check(not line.visible and line.phase == Fishing.Phase.IDLE, "troca de item recolhe a linha")
	player._select_hotbar_slot(0)
	_press_g()
	await physics_frame
	await physics_frame
	player._open_pause_menu()
	player._open_options()
	var graphics: OptionButton = player.pause_options_box.get_node("Graphics")
	_check(graphics.item_count == 3 and graphics.selected == 0, "qualidade completa por padrão")
	graphics.item_selected.emit(2)
	_check(is_equal_approx(root.scaling_3d_scale, 0.60) and not clock.shadows_enabled, "modo leve")
	graphics.item_selected.emit(0)
	_check(is_equal_approx(root.scaling_3d_scale, 1.0) and clock.shadows_enabled, "retorno à qualidade completa")
	player._close_options()
	if FileAccess.file_exists(profile):
		DirAccess.remove_absolute(profile)
	var paused_at: float = current_scene.day_night.time_of_day
	for frame in range(40):
		await physics_frame
	_check(line.phase == Fishing.Phase.CASTING and current_scene.day_night.time_of_day == paused_at, "a pausa congela lançamento e relógio")
	player._resume_game()
	player._open_inventory_menu()
	_check(not line.visible, "abrir mochila recolhe a linha")
	player._close_all_submenus()
	player.global_position = Vector3(9.0, -3.4, 0.0)
	await physics_frame
	await physics_frame
	_press_g()
	await physics_frame
	_check(not line.visible and player.inventory.fish == 1, "mergulhar impede a pesca")
	print("Expedição — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _until(line: Fishing, state: Fishing.Phase, bound: int) -> bool:
	for frame in range(bound):
		await physics_frame
		if line.phase == state:
			return true
	return false


func _press_g() -> void:
	var action := InputEventAction.new()
	action.action = "drink_water"
	action.pressed = true
	root.push_input(action, true)
	action.pressed = false
	root.push_input(action, true)
