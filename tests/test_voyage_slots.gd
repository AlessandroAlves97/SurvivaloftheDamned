extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const VoyageFile := preload("res://scripts/world/voyage_file.gd")
const State := preload("res://scripts/world/voyage_state.gd")
var folder := "user://test_slots_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var slots := Slots.new(folder)
var world
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _frames(count := 4) -> void:
	for i in count:
		await process_frame


func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _escape() -> void:
	for down: bool in [true, false]:
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = down
		root.push_input(key, true)


func _start() -> void:
	_check(Flow.embark(self, load(Flow.WORLD), folder) == OK, "abre viagem independente")
	await scene_changed
	await _frames()
	world = current_scene


func _fingerprints() -> Array:
	var hashes := []
	for slot in range(1, Slots.LIMIT + 1):
		var path := slots.path_for(slot)
		hashes.append([FileAccess.get_sha256(path), FileAccess.get_sha256(path + ".bak") if FileAccess.file_exists(path + ".bak") else ""])
	return hashes


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152, 648)
	await _start()
	var legacy := folder.path_join("viagem.json")
	world.player.add_wood(10)
	_check(VoyageFile.write(legacy, State.capture(world)) == OK, "salva no formato anterior")
	world.player.add_wood(1)
	_check(VoyageFile.write(legacy, State.capture(world)) == OK, "cria reserva antiga")
	var digest := FileAccess.get_sha256(legacy)
	_check(slots.entries().size() == 1 and slots.read(1).player.inventory.wood == 11, "importa o save legado")
	_check(FileAccess.get_sha256(slots.path_for(1) + ".bak") == FileAccess.get_sha256(legacy + ".bak"), "importa a reserva")
	_check(FileAccess.get_sha256(legacy) == digest and slots.entries().size() == 1, "importação idempotente preserva o original")

	await _start()
	world.player.add_wood(22)
	world._since_save = 0.0
	world._tick_autosave(299.0)
	world.player._open_pause_menu()
	await _frames()
	world._tick_autosave(410.0)
	_check(world._since_save == 299.0 and slots.entries().size() == 1, "pausa não conta")
	world.player._resume_game()
	world.player.is_dead = true
	world._tick_autosave(4.0)
	world.player.is_dead = false
	_check(world._since_save == 299.0, "morte não conta")
	world.player.is_boarding = true
	world._tick_autosave(1.0)
	world.player.is_boarding = false
	_check(world.voyages.current == 0 and world.load_voyage() == ERR_DOES_NOT_EXIST, "embarque adia o save e nova viagem não carrega outra")
	world._tick_autosave(0.01)
	var spinner := world.player.get_node("HUD/SaveSpinner") as Control
	_check(world.voyages.current == 2 and slots.read(2).player.inventory.wood == 22 and spinner.visible, "primeiro automático com indicador")
	var first := FileAccess.get_sha256(slots.path_for(2))
	await _frames(85)
	_check(not spinner.visible, "indicador termina")
	world.player.add_wood(1)
	world._tick_autosave(300.0)
	_check(slots.read(2).player.inventory.wood == 23 and FileAccess.get_sha256(slots.path_for(2) + ".bak") == first, "segundo automático rotaciona apenas a reserva desta viagem")
	_check(FileAccess.get_sha256(slots.path_for(1)) == digest, "viagem anterior intacta")
	for slot in [3, 4]:
		await _start()
		world.player.add_wood(slot * 11)
		world.player._open_pause_menu()
		await _frames()
		_click(world.player.pause_main_buttons.get_node("Voyage/Buttons/Save"))
		_check(world.voyages.current == slot and slots.read(slot).player.inventory.wood == slot * 11, "gravação manual independente %d" % slot)
		_check(world.save_voyage(1) == ERR_INVALID_PARAMETER, "viagem vinculada não pode substituir outra")
	_check(slots.entries().size() == 4 and slots.first_free() == 0, "limite de quatro")
	var before := _fingerprints()
	var moved := slots.path_for(4).get_base_dir()
	_check(DirAccess.rename_absolute(moved, moved + ".anterior") == OK, "simula interrupção durante a troca")
	_check(slots.entries().size() == 4 and before == _fingerprints(), "recupera a pasta antes de oferecer as vagas")
	_check(Flow.main_menu(self, folder) == OK, "abre menu")
	await scene_changed
	await _frames()
	var menu = current_scene
	_click(menu._continue)
	await _frames()
	_check(menu._picker.visible and menu._picker.get_node("Rows").get_child_count() == 4, "diário de bordo")
	_check(root.gui_get_focus_owner().name == &"Voyage4", "mais recente primeiro")
	_escape()
	await _frames()
	_click(menu._choices.get_node("NewGame"))
	await _frames()
	_check("quatro" in menu._dialog.get_node("Message").text, "avisa antes da quinta viagem")
	_click(menu._dialog.get_node("Actions/Accept"))
	await scene_changed
	await _frames()
	world = current_scene
	world.player.add_wood(55)
	_check(world.voyages.current == 0 and _fingerprints() == before, "começar a quinta não apaga")
	world.player._open_inventory_menu()
	world._tick_autosave(300.0)
	_check(not paused and world.player.inventory_menu.visible, "não interrompe a mochila para escolher uma vaga")
	world.player._close_all_submenus()
	world._tick_autosave(1.0)
	await _frames()
	var picker := world.player.get_node("HUD/PauseMenu/Margin/VoyagePicker") as Control
	_check(paused and picker.is_visible_in_tree() and _fingerprints() == before, "autosave cheio pede escolha em pausa")
	_click(picker.get_node("Rows/Voyage2"))
	await _frames()
	_check(picker.get_node("Actions/Replace").visible and not picker.get_node("Actions/Replace").has_focus(), "confirmação sem foco destrutivo")
	_escape()
	await _frames()
	_escape()
	await _frames()
	_check(not picker.visible and paused and _fingerprints() == before, "cancelar mantém todas as viagens")
	_check(world.voyages.save({}, 2) != OK and _fingerprints() == before, "gravação inválida preserva o destino")
	_click(world.player.pause_main_buttons.get_node("Voyage/Buttons/Save"))
	await _frames()
	_click(picker.get_node("Rows/Voyage2"))
	await _frames()
	_click(picker.get_node("Actions/Replace"))
	await _frames()
	_check(world.voyages.current == 2 and not picker.visible and slots.read(2).player.inventory.wood == 55, "grava na pasta escolhida")
	var after := _fingerprints()
	_check(after[1][1].is_empty() and slots.entries().size() == 4, "reserva antiga não atravessa viagens")
	for index in [0, 2, 3]:
		_check(before[index] == after[index], "demais pastas permanecem intactas")
	_check(world.save_voyage(1) == ERR_INVALID_PARAMETER and _fingerprints() == after, "vínculo sobrevive à troca")
	world.player._resume_game()
	world.player.add_wood(1)
	world._tick_autosave(300.0)
	_check(not paused and slots.read(2).player.inventory.wood == 56, "automático retoma na vaga substituída")
	_check(Flow.main_menu(self, folder) == OK, "reabre menu")
	await scene_changed
	await _frames()
	menu = current_scene
	_click(menu._continue)
	await _frames()
	_click(menu._picker.get_node("Rows/Voyage3"))
	await scene_changed
	await _frames()
	world = current_scene
	_check(world.voyages.current == 3 and world.player.inventory.wood == 33, "retoma viagem mais antiga pelo diário")
	world.player.add_wood(3)
	world._tick_autosave(300.0)
	_check(slots.read(3).player.inventory.wood == 36 and slots.read(2).player.inventory.wood == 56, "automático após carregar respeita o vínculo")
	for slot in range(1, 5):
		var path := slots.path_for(slot)
		for suffix in ["", ".bak"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(path + suffix)
		DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(legacy)
	DirAccess.remove_absolute(legacy + ".bak")
	DirAccess.remove_absolute(folder.path_join("viagens"))
	_check(DirAccess.remove_absolute(folder) == OK, "sem arquivos residuais")
	print("Viagens independentes — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
