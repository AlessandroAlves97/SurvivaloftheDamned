extends SceneTree

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Flow := preload("res://scripts/world/voyage_flow.gd")
var failures := 0
var checks := 0
var folder := "user://test_water_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FALHA — ", message)


func _use(p) -> void:
	var action := InputEventAction.new()
	action.action = "drink_water"
	action.pressed = true
	p._unhandled_input(action)


func _run() -> void:
	Flow.embark(self, load(Flow.WORLD), folder)
	await scene_changed
	await physics_frame
	var p = current_scene.player
	p.set_physics_process(false)
	var audio = current_scene.soundscape
	audio.playback = true
	audio._waves.play()
	var bus := AudioServer.get_bus_index("Partida")
	_check(bus > 0 and audio._waves.playing and audio._waves.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "ambiente em loop")
	p.pause_options_box.get_node("WorldVolume").value = 0.0
	_check(AudioServer.is_bus_mute(bus), "volume independente")
	p.pause_options_box.get_node("WorldVolume").value = 60.0
	p.pause_options_box._dirty = false
	p.inventory.wood = 10
	p.inventory.fiber = 4
	p.inventory.stone = 5
	var starter = p.raft.get_node("StarterChest")
	_check(starter.contents() == {"canteen": 1, "compass": 1, "fiber": 2}, "saque inicial da jangada")
	p.receive_resources({"canteen": starter.withdraw("canteen", 1)}, "")
	p._select_hotbar_slot(p.hotbar.find("canteen"))
	_use(p)
	p._open_inventory_menu()
	p._craft_item("empty_canteen")
	_check(p.inventory.empty_canteen == 1 and p.inventory.canteen == 0 and not Catalog.RECIPES.has("empty_canteen"), "cantil sem receita")
	_check(not Catalog.can_craft("distiller", p.inventory, [], true), "pedra solta não substitui argila")
	p.receive_resources({"clay": 2}, "")
	_check(not Catalog.can_craft("distiller", p.inventory, []), "exige o projeto do naufrágio")
	p.knows_distiller = true
	p._craft_item("distiller")
	p._close_all_submenus()
	_check(p.inventory.distiller == 1 and p.inventory.clay == 0 and p.inventory.stone == 5, "destilador fabricado")
	p.thirst = 50
	p._rain_timer = 0.1
	p._process_survival(0.2)
	_check(p.thirst < 50 and p.rain_left > 0, "chuva não hidrata sozinha")
	p._select_hotbar_slot(p.hotbar.find("empty_canteen"))
	_use(p)
	_check(p.inventory.canteen == 1 and p.inventory.empty_canteen == 0, "capta chuva")
	_use(p)
	_check(p.inventory.canteen == 0 and p.inventory.empty_canteen == 1 and p.thirst > 89, "cantil reutilizável")
	p.is_head_underwater = true
	p.is_swimming = true
	_use(p)
	_check(p.inventory.salt_canteen == 1, "submerso só recolhe água do mar")
	p.global_position.y = -49.5
	p.oxygen = 15
	audio._process(0.5)
	_check(audio._under == 1.0 and audio._filter.cutoff_hz < 2000, "mergulho abafa o ambiente")
	p._update_hud()
	_check(p.status_bars.ascent_warning and "SUBA" in p.mode_label.text, "aviso antecipado em profundidade")
	p.global_position.y = -4
	audio.playback = false
	for source in audio.get_children():
		source.stop()
	await create_timer(0.12, true, false, true).timeout
	p._update_hud()
	_check(not p.status_bars.ascent_warning, "sem alerta prematuro em águas rasas")
	p.global_position = p.raft.get_spawn_position()
	p._update_water_state()
	var fire = p.build_fixture("campfire", Vector3(-1.0, 0.2, 0.6), 0)
	p.global_position = fire.global_position + Vector3.DOWN * 3
	p.head.rotation.x = 1.35
	p._update_water_state()
	p.interaction_ray.force_raycast_update()
	p._find_interaction()
	_check(p.is_head_underwater and p._current_interactable != fire, "sem acesso à fogueira pelo fundo da jangada")
	p.global_position = p.raft.get_spawn_position()
	p.head.rotation.x = 0
	p._update_water_state()
	p._select_hotbar_slot(p.hotbar.find("distiller"))
	fire.interact(p)
	_check(fire._still != null and p.inventory.distiller == 0, "instala uma vez")
	fire.ignite()
	p._select_hotbar_slot(p.hotbar.find("salt_canteen"))
	fire.interact(p)
	paused = true
	fire._process(2)
	_check(fire._cook_left == fire.DISTILL_SECONDS and fire._burn_left == fire.BURN_SECONDS, "pausa conserva o combustível e a destilação")
	paused = false
	fire._advance_cooking(6)
	_check(fire._food == "salt_canteen" and p.inventory.salt_canteen == 0, "inicia a destilação")
	var path: String = current_scene.voyages.path_for(1)
	_check(current_scene.save_voyage() == OK, "salva durante a destilação")
	if current_scene.load_voyage() != OK:
		quit(1)
		return
	await scene_changed
	p = current_scene.player
	fire = p.raft.placed_structures.get_child(0)
	_check(fire._still and fire._cook_left > 11 and p.rain_left > 0, "retoma destilação e chuva")
	fire._advance_cooking(13)
	fire.interact(p)
	fire.interact(p)
	_check(p.inventory.canteen == 1 and p.inventory.empty_canteen == 0, "recupera o cantil com água potável")
	_check(p.raft.get_node("StarterChest").item_count("canteen") == 0, "sem duplicar cantil após carregar")
	p._trigger_death("teste")
	p._respawn_player()
	_check(p.inventory.canteen == 1, "o cantil que estava com o náufrago sobrevive")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Sobrevivência — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
