extends SceneTree

const Bindings := preload("res://scripts/player/control_bindings.gd")
var player
var options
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
	for frame in count:
		await process_frame


func _send(code: int, down: bool, echo := false, shifted := false) -> void:
	var event: InputEvent
	if code > 0:
		var key := InputEventKey.new()
		key.physical_keycode = code as Key
		key.keycode = code as Key
		key.shift_pressed = shifted or (down and code == KEY_SHIFT)
		key.echo = echo
		key.pressed = down
		event = key
	else:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = -code as MouseButton
		mouse.pressed = down
		event = mouse
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tap(code: int) -> void:
	_send(code, true)
	_send(code, false)


func _click(button: Control) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.pressed = down
		event.button_index = MOUSE_BUTTON_LEFT
		root.push_input(event, true)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152, 648)
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	player = current_scene.player
	options = player.pause_options_box
	# Never overwrite the player's settings, even if this test fails.
	var controls: Bindings = player.controls
	controls.path = "user://test_atalhos_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	controls.load_settings()
	await _frames(10)
	await _hold()
	await _options(controls)
	await _toggle(controls)
	await _mouse(controls)
	if FileAccess.file_exists(controls.path):
		DirAccess.remove_absolute(controls.path)
	print("Atalhos — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _hold() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var deck := BoxShape3D.new()
	deck.size = Vector3(9, 1, 32)
	shape.shape = deck
	floor_body.add_child(shape)
	current_scene.add_child(floor_body)
	floor_body.global_position = Vector3(0, 11.5, -5)
	player.global_position = Vector3(0, 12.02, 0)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.mouse_sensitivity = 0.0
	await _frames(14)
	_send(KEY_SHIFT, true)
	_send(KEY_W, true, false, true)
	await _frames(28)
	_check(player._sprinting() and -player.velocity.z > player.walk_speed and player._stride.weight > 0.9, "Shift com W ativa corrida")
	_send(KEY_SHIFT, false)
	_check(not player._sprinting() and Input.is_action_pressed("move_forward"), "soltar Shift mantém apenas W")
	await _frames(12)
	_check(-player.velocity.z < player.walk_speed + 0.1 and player._stride.weight == 0, "volta à caminhada sem soltar W")
	_send(KEY_W, false)
	_send(KEY_SHIFT, true)
	player._open_pause_menu()
	_send(KEY_SHIFT, false)
	player._resume_game()
	_check(not player._sprinting(), "soltar durante a pausa")
	_send(KEY_SHIFT, true)
	player.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(not player._sprinting(), "perder foco solta a corrida")
	_send(KEY_SHIFT, false)
	_send(KEY_SHIFT, true)
	_send(KEY_TAB, true, false, true)
	_send(KEY_TAB, false)
	_check(player.inventory_menu.visible, "Tab durante a corrida abre a mochila")
	_send(KEY_SHIFT, false)
	_tap(KEY_TAB)
	_check(not player.inventory_menu.visible and not player._sprinting(), "soltar com mochila aberta")
	floor_body.queue_free()


func _options(controls: Bindings) -> void:
	_tap(KEY_ESCAPE)
	await _frames(3)
	_click(player.options_btn)
	await _frames(3)
	_check(options.is_visible_in_tree() and paused, "opções na pausa")
	options.tabs.current_tab = 1
	await _frames(4)
	var rect: Rect2 = player.pause_menu.get_global_rect()
	_check(root.get_visible_rect().encloses(rect), "painel cabe na janela")
	_check(options._mode.text == "Segurar", "segurar por padrão")
	_click(options._buttons.sprint[0])
	_check(options._action == "sprint", "atalho escuta após clique")
	_tap(KEY_ESCAPE)
	_check(options._action.is_empty() and paused and options.is_visible_in_tree(), "Esc cancela só a captura")
	_click(options._buttons.sprint[0])
	_tap(KEY_R)
	_check(options._conflict == KEY_R and controls.label("pickup_fixture") == "R", "R reservado para recolher")
	_tap(KEY_R)
	_check(Bindings.prompt("[R] Recolher") == "[Shift] Recolher", "dica de recolher acompanha a troca")
	_check(controls.label("sprint") == "R" and options._buttons.sprint[0].text == "R", "troca Shift por R")
	_click(options._mode)
	_check(controls.toggle_sprint and options._mode.text == "Pressionar", "botão alterna para pressionar")
	options._listen("interact", 0)
	_tap(KEY_F)
	_check(controls.label("interact") == "E" and options._conflict == KEY_F, "pede confirmação para conflito")
	_tap(KEY_F)
	_check(Bindings.prompt("[E] Abrir [F] Comer") == "[F] Abrir [E] Comer", "troca e dicas sem substituição em cascata")
	options._listen("drink_water", 0)
	_tap(KEY_K)
	var slot = player.inventory_menu._bag_slots[0]
	slot.set_item("canteen")
	var tip: Control = slot._make_custom_tooltip(slot.tooltip_text)
	_check("[K]" in tip.get_child(0).get_child(1).text, "atalho atualizado na descrição")
	tip.free()
	options._listen("toggle_inventory", 0)
	_tap(KEY_V)
	options._listen("hotbar_3", 0)
	_tap(KEY_TAB)
	_check(controls.label("hotbar_3") == "Tab" and player.inventory_menu._hotbar_slots[2]._key.text == "Tab", "captura Tab e atualiza a barra")
	var fresh := Bindings.new()
	fresh.path = controls.path
	fresh.load_settings()
	_check(fresh.toggle_sprint and fresh.keys == controls.keys, "carrega preferências gravadas")
	var old := ConfigFile.new()
	var previous := controls.keys.duplicate(true)
	previous.erase("pickup_fixture")
	old.set_value("controles", "atalhos", previous)
	old.save(controls.path)
	fresh.load_settings()
	_check(fresh.label("sprint") == "R" and fresh.label("pickup_fixture") == "H" and fresh.label("interact") == "F", "perfil antigo preserva R já usado")
	controls._commit()
	_tap(KEY_ESCAPE)
	_check(paused and player.pause_main_buttons.is_visible_in_tree(), "Esc volta à pausa")
	_tap(KEY_ESCAPE)
	await _frames(2)
	_check(not paused and "[V]" in player.mode_label.text, "HUD após sair da pausa")
	_tap(KEY_TAB)
	_check(player.selected_hotbar_slot == 2 and not player.inventory_menu.visible, "Tab seleciona novo espaço")
	_tap(KEY_V)
	_check(player.inventory_menu.visible and "[V / Esc]" in player.inventory_menu._close_button.text, "nova tecla do inventário")
	_tap(KEY_I)
	_check(not player.inventory_menu.visible, "atalho alternativo preservado")


func _toggle(controls: Bindings) -> void:
	_tap(KEY_SHIFT)
	_check(not player._sprinting(), "atalho antigo inativo")
	_send(KEY_R, true)
	_send(KEY_R, true, true)
	_send(KEY_R, false)
	_check(player._sprinting(), "pressionar alterna uma vez e ignora repetição")
	_tap(KEY_R)
	_check(not player._sprinting(), "segundo toque desliga")
	player.global_position = Vector3(21, -5, 2)
	player.velocity = Vector3.ZERO
	_send(KEY_W, true)
	_tap(KEY_R)
	await _frames(34)
	_check(player.is_swimming and player.velocity.length() > player.swim_speed and player._stride.weight > 0.8, "nado rápido por toque")
	_tap(KEY_R)
	await _frames(25)
	_check(player.velocity.length() < player.swim_speed + 0.2 and player._stride.weight == 0, "sai do nado rápido sem soltar W")
	_send(KEY_W, false)
	_tap(KEY_R)
	player._open_pause_menu()
	player._resume_game()
	_check(not player._sprinting() and controls.toggle_sprint, "pausa zera o estado e conserva a preferência")


func _mouse(controls: Bindings) -> void:
	player._open_pause_menu()
	player._open_options()
	options.tabs.current_tab = 1
	await _frames(3)
	_click(options._mode)
	_click(options._buttons.sprint[0])
	_tap(-MOUSE_BUTTON_MIDDLE)
	_check(not controls.toggle_sprint and controls.keys.sprint[0] == -MOUSE_BUTTON_MIDDLE, "captura botão do meio")
	player._close_options()
	player._resume_game()
	_send(-MOUSE_BUTTON_MIDDLE, true)
	_check(player._sprinting(), "segurar botão do mouse")
	_send(-MOUSE_BUTTON_MIDDLE, false)
	_check(not player._sprinting(), "soltar botão do mouse")
	player._open_pause_menu()
	player._open_options()
	options.tabs.current_tab = 1
	await _frames(4)
	_click(options.get_node("Shortcuts/Reset"))
	_check(controls.keys == Bindings.DEFAULTS and not controls.toggle_sprint, "restaura os padrões")
	player._close_options()
	player._resume_game()
	_send(KEY_SHIFT, true)
	_check(player._sprinting(), "Shift restaurado")
	_send(KEY_SHIFT, false)
