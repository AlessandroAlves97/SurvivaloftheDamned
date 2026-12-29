extends SceneTree

var player
var world
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", label)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	world = current_scene
	player = world.player
	await _frames(24)
	await _pause()
	await _stance()
	await _food()
	await _movement()
	print("Movimento — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _pause() -> void:
	var fire = player.build_fixture("campfire", Vector3(-1.5, 0.1, 0.0), 0.0)
	fire.ignite()
	fire._cook_left = 4.0
	player._start_swing("punch")
	player._open_pause_menu()
	var origin: Vector3 = player.global_position
	var hour: float = world.day_night.time_of_day
	var hunger: float = player.hunger
	var hunt: float = world.shark_hunt_timer.time_left
	var wave: float = world.ocean_mesh._elapsed
	var arm: Vector3 = player.right_arm.global_position
	var elapsed: float = player._tool_swing_elapsed
	var burn: float = fire._burn_left
	var light: float = fire._fire_time
	await _frames(24)
	_check(world.ocean_mesh._elapsed != wave, "ondas durante a pausa")
	_check(player.right_arm.global_position.distance_to(arm) > 0.0005, "respiração na pausa")
	_check(fire._fire_time > light and fire._cook_left == 4.0 and fire._burn_left == burn, "chama viva sem cozinhar nem gastar lenha")
	_check(world.day_night.time_of_day == hour and player.hunger == hunger, "relógio e fome congelados")
	_check(world.shark_hunt_timer.time_left == hunt and player.global_position == origin, "caçada e posição congeladas")
	_check(player._swinging_tool == "punch" and player._tool_swing_elapsed == elapsed, "pausa preserva o golpe")
	player._resume_game()
	await _frames(38)


func _stance() -> void:
	var eye: float = player.head.position.y
	var collider: CollisionShape3D = player.get_node("CollisionShape3D")
	Input.action_press("crouch")
	await _frames(5)
	_check(player.head.position.y < eye and player.head.position.y > 1.05, "agacha suavemente")
	await _frames(16)
	_check(player.head.position.y < 1.15 and collider.shape.height < 1.4, "agacha corpo e cabeça")
	_check(is_zero_approx(collider.position.y - collider.shape.height * 0.5), "pés apoiados")
	var ceiling := _box(player.global_position + Vector3.UP * 1.55, Vector3(1.7, 0.2, 1.7))
	await _frames(3)
	Input.action_release("crouch")
	await _frames(18)
	_check(collider.shape.height < 1.4, "não atravessa um teto baixo ao soltar Ctrl")
	ceiling.queue_free()
	await _frames(22)
	_check(is_equal_approx(player.head.position.y, eye) and is_equal_approx(collider.shape.height, 1.8), "volta a ficar em pé")


func _food() -> void:
	player.receive_resources({"apple": 1, "banana": 3, "coconut": 1, "fish": 2, "stone": 1, "wood": 2, "fiber": 3}, "")
	_check(player.hotbar == ["apple", "banana", "coconut", "fish", "stone", "wood"], "prioridade da barra e ordem da coleta")
	_check(not player.hotbar.has("fiber") and player.inventory.fiber == 3, "excedente na mochila")
	player.add_wood(2)
	_check(player.hotbar.count("wood") == 1 and player.inventory.wood == 4, "coleta repetida na mesma pilha")
	player._assign_hotbar_item("apple", 0)
	await _frames(24)
	_check(player._held_fruit.position.y < 0, "maçã do lado da palma")
	_check_grip("maçã")
	var rest: float = player._held_fruit.global_position.distance_to(player.camera.global_position)
	player.hunger = 20
	player._consume_food("apple")
	await _frames(19)
	_check(player._held_fruit.is_visible_in_tree() and player._held_fruit.global_position.distance_to(player.camera.global_position) < rest * 0.76, "última maçã aproxima-se da boca")
	player._open_pause_menu()
	await _frames(30)
	_check(player.inventory.apple == 1 and player.hunger <= 20, "pausa antes da mordida preserva a maçã")
	player._resume_game()
	player._consume_food("apple")
	await _frames(55)
	_check(player.hunger > 21 and player.inventory.apple == 0 and player.inventory.apple_seed == 1, "come uma vez e conserva a semente")
	player._select_hotbar_slot(1)
	await _frames(24)
	_check(player._held_fruit.mesh != load("res://scripts/items/fruit_models.gd").model("banana"), "segura uma banana em vez do cacho")
	_check_grip("banana")
	player._consume_food("banana")
	player._consume_food("banana")
	await _frames(60)
	_check(player.inventory.banana == 2 and player.inventory.banana_seed == 1, "dois comandos durante a mesma mordida gastam uma banana")
	_check(player._held_fruit.visible and player._get_equipped_item() == "banana", "segura a próxima banana")
	var chest = player.raft.get_node("StarterChest")
	_check(chest.item_count("compass") == 1, "uma única bússola no baú inicial")
	player.global_position = chest.global_position + Vector3.BACK * 1.30
	player.rotation.y = 0.0
	player.head.rotation.x = -0.78
	player.open_chest_ui(chest)
	player._transfer_chest_item("compass", false, true)
	_check(player.hotbar[0] == "compass" and player.selected_hotbar_slot == 1, "saque preenche a vaga sem mudar de seleção")
	player._close_all_submenus()
	player._select_hotbar_slot(2)
	await _frames(24)
	_check_grip("coco")


func _check_grip(fruit: String) -> void:
	var wrist: Basis = player.right_hand.basis
	var palm: Vector3 = -player.right_hand.global_basis.y
	_check(player._held_fruit.visible and wrist.z.dot(Vector3.BACK) > 0.94 and absf(player.right_hand.rotation_degrees.z) < 80.0, "punho alinhado com " + fruit)
	_check(palm.dot(player.camera.global_basis.y) > 0.1 and palm.dot(player.camera.global_basis.z) > 0.45, "palma para cima e voltada à câmera com " + fruit)


func _box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	body.position = at
	world.add_child(body)
	return body


func _movement() -> void:
	# A long, level deck for uninterrupted strides, away from the helm and trees.
	var floor_body := _box(Vector3(0, 11.5, -10), Vector3(6, 1, 42))
	player.global_position = Vector3(0, 12.02, 0)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player._remove_item("compass", 1)
	player._select_hotbar_slot(0)
	await _frames(20)
	Input.action_press("sprint")
	await _frames(15)
	_check(player._stride.weight == 0, "Shift parado não anima corrida")
	Input.action_press("move_forward")
	await _frames(30)
	_check(-player.velocity.z > player.walk_speed and player._stride.weight > 0.9, "acelera correndo")
	await _alternating("corrida", 38)
	Input.action_press("crouch")
	await _frames(32)
	_check(-player.velocity.z < player.walk_speed * 0.6 and player._stride.weight == 0, "Ctrl reduz a passada mesmo com Shift")
	Input.action_release("crouch")
	Input.action_release("sprint")
	Input.action_release("move_forward")
	floor_body.queue_free()
	await _frames(22)

	player.global_position = Vector3(21, -4, 2)
	player.velocity = Vector3.ZERO
	Input.action_press("crouch")
	await _frames(18)
	_check(player.velocity.y < -1.0 and player.stance.amount == 0.0, "Ctrl mergulha sem agachar")
	Input.action_release("crouch")
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _frames(37)
	_check(-player.velocity.z > player.swim_speed and player._stride.weight > 0.9, "Shift acelera o nado")
	await _alternating("nado", 64)
	Input.action_release("sprint")
	await _frames(24)
	_check(player._stride.weight == 0.0 and absf(player.left_arm.position.z - player.right_arm.position.z) < 0.01, "volta ao nado de peito")
	Input.action_release("move_forward")


func _alternating(label: String, frames: int) -> void:
	var lead := 0.0
	var trail := 0.0
	for frame in frames:
		await process_frame
		var span: float = player.right_arm.position.z - player.left_arm.position.z
		lead = maxf(lead, span)
		trail = minf(trail, span)
	_check(lead > 0.065 and trail < -0.065, "braços alternados durante " + label)
