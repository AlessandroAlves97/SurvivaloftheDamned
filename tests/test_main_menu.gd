extends SceneTree

const Menu := preload("res://scenes/ui/main_menu.tscn")
const Screen := preload("res://scripts/ui/main_menu.gd").Screen
const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
var folder := "user://test_title_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var path := Slots.new(folder).path_for(1)
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _key(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		root.push_input(event, true)


func _click(button: Control) -> void:
	var pos := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	root.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _title(skip: bool) -> void:
	var menu := Menu.instantiate()
	menu.voyages = Slots.new(folder)
	menu.skip_intro = skip
	menu.controls.path = folder + ".keys"
	menu.get_node("Panel/Margin/OptionsBox").profile_path = folder + ".cfg"
	change_scene_to_node(menu)
	await scene_changed
	await _frames(4)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152, 648)
	_check(ProjectSettings.get_setting("application/run/main_scene") == Flow.MENU, "F5 inicia a abertura")
	await _title(false)
	var menu = current_scene
	_check(menu._screen == Screen.OPENING and not get_first_node_in_group("player"), "sem partida rodando durante a abertura")
	var ambience: AudioStreamWAV = menu.get_node("Ocean").stream
	_check(ambience.loop_mode == AudioStreamWAV.LOOP_FORWARD and ambience.loop_end > ambience.loop_begin, "ambiente do mar se repete")
	var kraken = menu.get_node("Kraken")
	for arm: Skeleton3D in [kraken._crown, kraken._near]:
		var tip := arm.get_bone_count() - 1
		var start := arm.get_bone_global_pose(tip).origin
		var base := arm.get_bone_global_pose(0).origin
		kraken._process(2.0)
		_check(arm.get_child(0).get_skin_reference() != null, "malha vinculada ao braço do Kraken")
		_check(start.distance_to(arm.get_bone_global_pose(tip).origin) > 1.0 and base.is_equal_approx(arm.get_bone_global_pose(0).origin), "tentáculo articulado com base fixa")
	_key(KEY_ENTER)
	await _frames(4)
	_check(menu._screen == Screen.HOME and root.gui_get_focus_owner() == menu._choices.get_node("NewGame"), "pula sem iniciar uma viagem")
	_check(menu._continue.disabled and menu._choices.get_node("Multiplayer").disabled, "sem save e multiplayer futuro")
	_key(KEY_DOWN)
	_check(root.gui_get_focus_owner() == menu._choices.get_node("Options"), "navegação pula ações desativadas")
	_key(KEY_ENTER)
	await _frames(3)
	var options = menu._options
	_check(options.is_visible_in_tree(), "Enter abre opções")
	options.tabs.current_tab = 1
	await _frames(4)
	_check(root.get_visible_rect().encloses(menu.get_node("Panel").get_global_rect()), "atalhos cabem na tela")
	_click(options._buttons.sprint[0])
	_key(KEY_ESCAPE)
	_check(options._action.is_empty() and options.is_visible_in_tree(), "Esc cancela a captura sem sair")
	options.tabs.current_tab = 0
	options.get_node("SensSlider").value = 0.003
	options.get_node("FovSlider").value = 81
	options.get_node("Volume").value = 0
	_check(is_zero_approx(menu.get_node("Ocean").volume_linear) and is_zero_approx(menu.get_node("Bell").volume_linear), "silencia o mar e o sino")
	options.get_node("Graphics").item_selected.emit(2)
	_key(KEY_ESCAPE)
	_check(menu._screen == Screen.HOME and FileAccess.file_exists(folder + ".cfg"), "salva preferências ao voltar")
	_key(KEY_ESCAPE)
	await _frames(4)
	_check(menu._screen == Screen.QUIT, "confirmação de saída")
	_key(KEY_ESCAPE)
	_check(menu._screen == Screen.HOME, "cancelar saída")
	await _title(true)
	menu = current_scene
	options = menu._options
	_check(is_zero_approx(options.get_node("Volume").value), "volume persiste")
	_check(options.get_node("Graphics").selected == 2 and options.get_node("FovSlider").value == 81 and is_equal_approx(options.get_node("SensSlider").value, 0.003), "opções gerais persistem entre sessões")
	_click(menu._choices.get_node("NewGame"))
	await scene_changed
	await _frames(6)
	var world = current_scene
	_check(world.scene_file_path == Flow.WORLD and world.voyages.root == folder and world.voyages.current == 0 and not paused, "novo jogo")
	var player = world.player
	player.add_wood(12)
	player._open_pause_menu()
	_check(world.save_voyage() == OK, "salvar no mundo aberto pelo menu")
	var digest := FileAccess.get_sha256(path)
	await _frames(4)
	_click(player.pause_main_buttons.get_node("MenuBtn"))
	await _frames(3)
	_check(paused and player.leave_box.visible, "aviso antes de abandonar a partida")
	_key(KEY_ESCAPE)
	_check(player.pause_main_buttons.visible and paused, "cancelar mantém a partida")
	_click(player.pause_main_buttons.get_node("MenuBtn"))
	await _frames(3)
	_click(player.leave_box.get_node("Accept"))
	await scene_changed
	await _frames(5)
	menu = current_scene
	_check(menu._screen == Screen.HOME and not paused and not get_first_node_in_group("player"), "voltar à abertura sem repetir intro")
	_check(not menu._continue.disabled and menu._continue.has_focus() and "Última viagem" in menu._summary, "destaque e data da gravação")
	_click(menu._choices.get_node("NewGame"))
	await _frames(4)
	_check(menu._screen == Screen.NEW_GAME, "nova viagem pede confirmação quando há save")
	_click(menu._dialog.get_node("Actions/Back"))
	_check(menu._screen == Screen.HOME and FileAccess.get_sha256(path) == digest, "cancelar preserva o save")
	_click(menu._continue)
	await scene_changed
	await _frames(4)
	world = current_scene
	_check(world.player.inventory.wood == 12 and not paused, "Continuar restaura a viagem")
	_check(world.save_voyage() == OK, "cria reserva")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{")
	file.close()
	await _title(true)
	menu = current_scene
	_check(not menu._continue.disabled and "segurança" in menu._summary, "detecta a reserva")
	_key(KEY_ENTER)
	await scene_changed
	await _frames(3)
	_check(current_scene.player.inventory.wood == 12, "Continuar recupera a reserva")
	await _title(true)
	menu = current_scene
	DirAccess.remove_absolute(path + ".bak")
	_click(menu._continue)
	await _frames(60)
	_check(current_scene == menu and menu._screen == Screen.HOME and menu._continue.disabled, "falha ao reabrir mantém o menu")
	await menu._fade_out()
	_check(not menu.get_node("Ocean").playing and not menu.get_node("Bell").playing, "encerra o áudio na saída")
	for file_path in [path, folder + ".cfg", folder + ".keys", path + ".bak"]:
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Menu principal — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
