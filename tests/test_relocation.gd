extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const File := preload("res://scripts/world/voyage_file.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const CELL := Vector2i(240, 240)
const CENTER := Vector3(24, 6, 24)
const DECK := Vector3(1.22, 0.2, -0.94)
var folder := "user://test_relocation_%d" % Time.get_ticks_usec()
var checks := 0
var errors := 0
var p
var support


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ", note, " / ", p.interaction_label.text)
		errors += 1


func _settle() -> void:
	await scene_changed
	for frame in 12:
		await physics_frame
	p = current_scene.player
	p.set_physics_process(false)
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()


func _stand(at: Vector3) -> void:
	p.global_position = at + Vector3.UP * 0.02
	p.velocity = Vector3.DOWN * 3
	p.move_and_slide()
	p._update_water_state()


func _aim(point: Vector3) -> void:
	var delta: Vector3 = point - p.camera.global_position
	p.rotation.y = atan2(-delta.x, -delta.z)
	p.head.rotation.x = atan2(delta.y, Vector2(delta.x, delta.z).length())
	p.interaction_ray.force_raycast_update()
	p._update_placement_preview()
	p._update_interaction_target()


func _tap(code: int) -> void:
	for down in [true, false]:
		var event: InputEvent
		if code > 0:
			event = InputEventKey.new()
			event.physical_keycode = code
			event.keycode = code
		else:
			event = InputEventMouseButton.new()
			event.button_index = -code
		event.pressed = down
		root.push_input(event, true)


func _place() -> void:
	var event := InputEventAction.new()
	event.action = "primary"
	event.pressed = true
	p._unhandled_input(event)


func _run() -> void:
	seed(971)
	Flow.embark(self, load(Flow.WORLD), folder)
	await _settle()
	support = p.building._spawn("floor", CELL, CENTER.y, 0)
	p.receive_resources({"copper_hammer":1, "bed":1, "chest":1}, "")
	p.raft.rotation.y = 0.64
	var deck_chest = p.build_fixture("chest", DECK, 0)
	deck_chest.store("axe", 1)
	deck_chest.wear.append("axe", 0, [24])
	deck_chest._axe_hits_left = 7
	await physics_frame

	_stand(CENTER + Vector3(0, 0, 1.16))
	_tap(KEY_2)
	_aim(CENTER)
	_check(not p._placement_valid and "Girar" in p.interaction_label.text, "cama comprida bloqueada pelos pés")
	_tap(-MOUSE_BUTTON_WHEEL_UP)
	_check(p._placement_valid and (-p.placement_preview.global_basis.z).is_equal_approx(Vector3.RIGHT), "roda para cima vira à direita e libera encaixe")
	_tap(-MOUSE_BUTTON_WHEEL_DOWN)
	_check(not p._placement_valid and is_zero_approx(p._placement_local_yaw), "roda para baixo volta à esquerda")
	_place()
	_check(p.inventory.bed == 1, "clique em vermelho não consome")
	_tap(KEY_TAB)
	_tap(-MOUSE_BUTTON_WHEEL_UP)
	_tap(KEY_TAB)
	_aim(CENTER)
	_check(not p._placement_valid, "inventário não gira a cama")
	_tap(KEY_M)
	_tap(-MOUSE_BUTTON_WHEEL_UP)
	_tap(KEY_M)
	_aim(CENTER)
	_check(not p._placement_valid, "carta náutica não gira a cama")
	_tap(-MOUSE_BUTTON_WHEEL_UP)
	_aim(CENTER + Vector3(1.2, 0, 0.7))
	_check(is_equal_approx(p._placement_local_yaw, -PI / 2), "mover a câmera não desfaz o giro manual")
	_aim(CENTER)
	_place()
	await physics_frame
	var beds := Furniture.on_support(support)
	if beds.size() != 1:
		_check(false, "posiciona cama")
		quit(1)
		return
	_check(beds[0].get_meta("footprint").is_equal_approx(Vector2(1.9, 0.96)), "área da cama girada")
	_aim(CENTER + Vector3.UP * 0.1)
	_tap(KEY_R)
	_check(p.inventory.bed == 0, "sem martelo não recolhe")
	_tap(KEY_1)
	_aim(CENTER + Vector3.BACK * 3)
	_tap(KEY_R)
	_check(p.inventory.bed == 0, "sem recolha por proximidade")
	_aim(CENTER + Vector3.UP * 0.1)
	_check("[R] Recolher" in p.interaction_label.text, "dica na mira com martelo")
	_tap(KEY_R)
	_tap(KEY_R)
	_check(p.inventory.bed == 1 and p._get_equipped_item() == "bed" and Furniture.snapshot(support).is_empty(), "retira uma vez e equipa")
	_tap(KEY_1)
	_stand(p.raft.to_global(Vector3(-1.23, 0.2, 0.06)))
	var starter = p.raft.get_node("StarterChest")
	_aim(starter.global_position + Vector3.UP * 0.3)
	_tap(KEY_R)
	_check(p.interaction_ray.get_collider() == starter and not starter.is_queued_for_deletion(), "baú inicial fixo")
	_aim(deck_chest.global_position + Vector3.UP * 0.3)
	_tap(KEY_R)
	_check(p.inventory.chest == 1, "baú ao longe protegido")
	_stand(p.raft.to_global(Vector3(1.22, 0.2, 0.09)))
	_aim(deck_chest.global_position + Vector3.UP * 0.3)
	_tap(KEY_E)
	_tap(KEY_R)
	_check(p.chest_menu.visible and p.inventory.chest == 1, "baú aberto não é recolhido")
	_tap(KEY_ESCAPE)
	_tap(KEY_R)
	_check(p.inventory.chest == 2 and p.packed.stacks.has("chest") and Furniture.snapshot(p.raft.placed_structures).is_empty(), "baú do convés preservado na pilha")
	_stand(p.raft.to_global(Vector3(-1.23, 0.2, 0.06)))
	_aim(starter.global_position + Vector3.UP * 0.3)
	p.open_chest_ui(starter)
	p._transfer_chest_item("chest", true, true)
	_check(p.inventory.chest == 2 and "Esvazie" in p.chest_menu._transfer_hint.text, "baú carregado não entra em outro")
	p._close_all_submenus()
	_stand(p.raft.to_global(Vector3(1.22, 0.2, 0.09)))
	var fire = p.build_fixture("campfire", Vector3.ZERO, 0.0, support)
	fire.restore({"food":"fish", "cook":3.5, "burn":99.0, "fuel":false, "still":true})
	var furnace = p.build_fixture("furnace", DECK, 0.0)
	furnace.restore({"metal":"copper", "left":7.0})
	await physics_frame
	_tap(KEY_1)
	_aim(furnace.global_position + Vector3.UP * 0.35)
	_tap(KEY_R)
	_check(p.inventory.furnace == 1, "recolhe fornalha do convés")
	p.receive_resources({"wood":1, "fiber":1}, "")
	_stand(CENTER + Vector3.BACK * 1.25)
	_tap(KEY_1)
	_aim(CENTER + Vector3.UP * 0.15)
	_tap(KEY_R)
	_check(p.inventory.campfire == 1 and not "campfire" in p.hotbar and p._get_equipped_item() == "copper_hammer", "barra cheia mantém martelo e guarda fogueira")
	if current_scene.save_voyage() != OK or current_scene.load_voyage() != OK:
		_check(false, "salva em trânsito")
		quit(1)
		return
	await _settle()
	support = p.building.pieces[Rules.key(CELL, 0)]
	_check(p.packed.stacks.size() == 3 and Furniture.snapshot(support).is_empty() and Furniture.snapshot(p.raft.placed_structures).is_empty(), "sem duplicar após carregar")
	_stand(CENTER + Vector3.BACK * 1.25)
	_tap(KEY_3)
	_aim(CENTER)
	_tap(-MOUSE_BUTTON_WHEEL_DOWN)
	_place()
	await physics_frame
	var objects := Furniture.on_support(support)
	if objects.size() != 1:
		_check(false, "recoloca baú")
		quit(1)
		return
	var chest = objects[0]
	_check(chest.item_count("axe") == 1 and chest.wear.current("axe") == 24 and chest._axe_hits_left == 7 and p.inventory.chest == 1, "baú mantém carga, desgaste e dano")
	_check(is_equal_approx(chest.rotation.y, PI/2) and not p.packed.stacks.has("chest"), "baú mais recente sai primeiro")
	_aim(CENTER + Vector3.UP * 0.27)
	p.open_chest_ui(chest)
	p._transfer_chest_item("furnace", true, true)
	_check(p.inventory.furnace == 0 and chest.packed.stacks.has("furnace"), "fornalha guardada no baú")
	p._transfer_chest_item("furnace", false, true)
	p._close_all_submenus()
	p._assign_hotbar_item("campfire", 4)
	_stand(p.raft.to_global(Vector3(1.22, 0.2, 0.09)))
	_aim(p.raft.to_global(DECK))
	_tap(-MOUSE_BUTTON_WHEEL_UP)
	_check((-p.placement_preview.global_basis.z).is_equal_approx(p.raft.global_basis.x), "giro relativo à jangada")
	_place()
	var deck := Furniture.on_support(p.raft.placed_structures)
	_check(deck.size() == 1 and deck[0].get("_still") != null and deck[0].get("_cook_left") > 3.0, "fogueira retoma preparo e destilador na jangada")
	p._assign_hotbar_item("furnace", 3)
	_stand(CENTER + Vector3(1, 0, 1.18))
	_aim(CENTER + Vector3.RIGHT * 1.02)
	_place()
	var fixtures := Furniture.on_support(support)
	_check(fixtures.size() == 2 and fixtures[1].get("metal") == "copper" and fixtures[1].get("remaining") > 6.5 and p.packed.stacks.is_empty(), "retoma fundição em terra")
	_check(not File._valid_packed({"furnace":[{"metal":"iron", "left":1}]}, {}), "recusa carga sem item")
	if current_scene.save_voyage() == OK and current_scene.load_voyage() == OK:
		await _settle()
		support = p.building.pieces[Rules.key(CELL, 0)]
		var restored := Furniture.on_support(support)
		var raft_items := Furniture.on_support(p.raft.placed_structures)
		_check(restored.size() == 2 and is_equal_approx(restored[0].rotation.y, PI/2), "rotação salva na base")
		_check(raft_items.size() == 1 and is_equal_approx(raft_items[0].rotation.y, -PI/2), "rotação salva no convés")
	else:
		_check(false, "salva após recolocação")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path + ".bak", path, path.get_base_dir(), folder.path_join("viagens"), folder]:
		DirAccess.remove_absolute(dir)
	print("Reposicionamento — %d verificações, %d falhas" % [checks, errors])
	quit(1 if errors else 0)
