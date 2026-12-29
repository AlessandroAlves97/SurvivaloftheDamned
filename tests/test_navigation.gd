extends SceneTree

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Models := preload("res://scripts/creatures/fish_models.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _wait_for_wrist() -> void:
	# Wrist movement is time-based. Resume before the next input update.
	await create_timer(0.36).timeout
	await process_frame


func _run() -> void:
	if change_scene_to_file("res://scenes/world/main_world.tscn") != OK:
		quit(1)
		return
	await scene_changed
	for i in range(20):
		await process_frame
	var player = current_scene.player
	var instruments = player._instruments
	var terrain = get_first_node_in_group("seafloor")._terrain
	var watch = player.left_arm.get_node("Wristwatch")
	_check(watch.is_visible_in_tree() and not player.hud.has_node("NavigationStrip"), "relógio no pulso sem painel")
	_check(player.inventory.compass == 0 and not instruments.compass.visible, "sem bússola inicial")
	_check(not Catalog.can_craft("compass", player.inventory, []), "sem receita de bússola")
	_check(InputMap.has_action("check_watch"), "ação para consultar o relógio")
	current_scene.day_night.time_of_day = 23.5
	Input.action_press("check_watch")
	await _wait_for_wrist()
	_check(player.left_arm.position.y > -0.11, "ergue o pulso")
	_check(instruments._display.text == "23:30", "hora do mundo em formato de 24 horas")
	_check(is_equal_approx(cos(instruments._minute.rotation.z), -1.0), "ponteiro de minutos")
	_check(is_equal_approx(cos(instruments._hour.rotation.z), cos(PI / 12.0)), "ponteiro de horas")
	Input.action_release("check_watch")
	current_scene.day_night.time_of_day = 0.0
	await _wait_for_wrist()
	_check(player.left_arm.position.y < -0.23 and instruments._display.text == "00:00", "recolhe o pulso e vira o dia")

	player.receive_resources({"paddle": 1}, "")
	player._assign_hotbar_item("paddle", 4)
	await process_frame
	_check(player.paddle_holder.visible, "segura o remo")
	Input.action_press("check_watch")
	await _wait_for_wrist()
	_check(not player.paddle_holder.visible and player.left_arm.position.y > -0.11, "libera o pulso ao consultar o relógio")
	Input.action_release("check_watch")
	await process_frame
	_check(player.paddle_holder.visible, "retoma a pegada do remo")
	player._select_hotbar_slot(0)
	var mast = player.raft.mast
	var timber = mast.get_node("BrokenMast/Stump").get_active_material(0)
	_check(timber is ShaderMaterial and timber.get_shader_parameter("spar"), "madeira do mastro quebrado")
	mast.repair()
	_check(mast.get_node("Pole").visible and mast.get_node("Pole").get_active_material(0).get_shader_parameter("spar"), "madeira do mastro consertado")

	var sites := get_nodes_in_group("island_cache")
	_check(sites.size() == 5, "cinco baús em ilhas")
	for site in sites:
		_check(site.global_position.y > 0.4 and not site.is_starter, "baú em terra firme")
		_check(site.item_count("compass") <= 1 and site.item_count("canteen") == 0 and site.item_count("stone") == 1, "conteúdo inicial")
	_check(terrain.get_child_count() == 25, "os acampamentos ficam fora dos blocos de terreno")
	var chest = current_scene.sea_floor.get_node("CastawayCamps/CastawayCamp1/IslandChest")
	_check(chest.item_count("compass") == 0, "a bússola garantida foi para a jangada")
	chest.store("compass", player.raft.get_node("StarterChest").withdraw("compass", 1))
	player.global_position = chest.global_position + Vector3.BACK * 1.30
	player.rotation.y = 0.0
	player.head.rotation.x = -0.78
	chest.interact(player)
	_check(not player.get_node("HUD/HotBarPanel").visible, "baú ocupa a tela sem cobrir a barra")
	player._transfer_chest_item("compass", false, true)
	player._close_all_submenus()
	player._assign_hotbar_item("compass", 0)
	await process_frame
	_check(player.get_node("HUD/HotBarPanel").visible, "barra volta após fechar o baú")
	_check(player.inventory.compass == 1 and instruments.compass.visible, "saque e equipamento")
	for step in range(4):
		player.rotation.y = -PI * step / 2.0
		player.head.rotation.x = 1.48 if step % 2 == 0 else -1.48
		await process_frame
		var north: Vector3 = instruments._card.basis.y
		var expected := Vector3.UP.rotated(Vector3.BACK, step * PI / 2.0)
		_check(north.is_equal_approx(expected), "norte com câmera inclinada, quarto de volta %d" % step)
	player._at_helm = true
	player._animate_first_person_hands(0.1)
	_check(instruments.compass.visible, "a bússola equipada continua visível no timão")
	player._at_helm = false
	player.global_position = chest.global_position + Vector3.BACK * 1.30
	player.rotation.y = 0.0
	player.head.rotation.x = -0.78
	chest.interact(player)
	player._transfer_chest_item("compass", true, true)
	player._close_all_submenus()
	await process_frame
	_check(not instruments.compass.visible and chest.item_count("compass") == 1, "guardar retira da mão")
	chest.withdraw("compass", 1)
	chest.store("wood", 4)
	terrain.update_focus(Vector3(550, 0, 580))
	await process_frame
	terrain.update_focus(chest.global_position)
	_check(get_nodes_in_group("island_cache").size() == 5 and is_instance_valid(chest), "descarregar e revisitar conserva o baú")
	_check(chest.item_count("compass") == 0 and chest.item_count("wood") == 4, "sem duplicação ou perda de itens")
	player.take_damage(1000.0, "Teste")
	player._respawn_player()
	_check(watch.is_visible_in_tree() and player.inventory.compass == 0, "o relógio permanece após renascer")
	for species in range(4):
		var parts := Models.parts(species)
		_check(parts[0] == Models.parts(species)[0] and parts[0].get_aabb().size.z > 0.4, "malha compartilhada da espécie %d" % species)
	_check(Models.parts(Models.Species.LANTERN).size() == 4, "isca luminosa")
	var fish = load("res://scenes/creatures/fish.tscn").instantiate()
	fish.species = Models.Species.LANTERN
	current_scene.add_child(fish)
	_check(fish._lure_light.is_visible_in_tree() and fish._lure_light.omni_range < 1.0, "luz local na isca")
	var original := Models.parts(Models.Species.LANTERN)
	var imported: Mesh = fish.body_mesh.mesh
	var lantern := preload("res://assets/models/sculta/fish/angler.glb").instantiate()
	_check(imported == lantern.get_node("Body").mesh and fish.body_mesh.material_override is ShaderMaterial, "peixe-lanterna do Sculta por padrão")
	_check(fish.lure.mesh == lantern.get_node("Lure").mesh, "isca do Sculta")
	_check(fish.left_fin.position.x < 0.0 and fish.right_fin.position.x > 0.0 and is_equal_approx(fish.tail_pivot.position.z, 0.26), "encaixes das nadadeiras e da cauda")
	_check((fish.lure.position + fish._lure_light.position).is_equal_approx(lantern.get_node("Glow").position), "luz no bulbo do modelo")
	lantern.free()
	var before: Vector3 = fish._lure_light.global_position
	fish.animate_swim(0.2)
	_check(fish.lure.rotation.length() > 0 and not before.is_equal_approx(fish._lure_light.global_position), "balanço da isca com a luz")
	fish.use_blender_model = false
	fish.setup_fish(Vector3.DOWN * 60, Vector3.DOWN * 60, Models.Species.LANTERN)
	_check(fish.body_mesh.mesh == original[0] and fish.body_mesh.material_override == null, "modelo procedural disponível")
	_check(fish.lure.transform == Transform3D.IDENTITY and fish._lure_light.position.is_equal_approx(fish.lure.mesh.get_aabb().get_center()), "isca original restaurada")
	fish.use_blender_model = true
	fish.setup_fish(Vector3.DOWN * 60, Vector3.DOWN * 60, Models.Species.LANTERN)
	_check(fish.body_mesh.mesh == imported and fish.lure.get_child_count() == 1, "reutiliza a malha e a luz")
	fish.setup_fish(Vector3.DOWN * 8, Vector3.DOWN * 8, Models.Species.REEF)
	_check(not fish._lure_light.is_visible_in_tree(), "peixe de recife sem luz")
	_check(fish.lure.mesh == null and fish.body_mesh.lod_bias == 1.0, "recife sem a haste do abismo")
	var shallow := [
		preload("res://assets/models/creatures/reef_fish.glb"),
		preload("res://assets/models/creatures/fan_fish.glb"),
		preload("res://assets/models/creatures/silver_fish.glb"),
	]
	for species in range(Models.Species.LANTERN):
		var depth: Vector3 = Vector3.DOWN * [9.0, 15.0, 35.0][species]
		fish.setup_fish(depth, depth, species)
		var skin: Mesh = fish.body_mesh.mesh
		var reference: Node = shallow[species].instantiate()
		_check(skin == reference.get_node("Body").mesh, "mantém o peixe do Blender %d" % species)
		reference.free()
		_check(skin != Models.parts(species)[0] and skin.get_aabb().size.z > 0.4, "nova malha na escala original %d" % species)
		_check(fish.left_fin.mesh != fish.right_fin.mesh and fish.left_fin.position.x < 0 and fish.right_fin.position.x > 0, "nadadeiras independentes %d" % species)
		_check(not fish.lure.visible and fish.tail_pivot.position.z > 0.19, "cauda sem luz %d" % species)
		fish.use_blender_model = false
		fish.setup_fish(depth, depth, species)
		_check(fish.body_mesh.mesh == Models.parts(species)[0] and fish.left_fin.scale.x < 0 and fish.body_mesh.material_override == null, "modelo antigo %d" % species)
		fish.use_blender_model = true
		fish.setup_fish(depth, depth, species)
		_check(fish.body_mesh.mesh == skin, "malha compartilhada %d" % species)
	fish.setup_fish(Vector3.DOWN * 8, Vector3.DOWN * 8, Models.Species.REEF)
	var catch_mesh := player.held_fish.get_node("BodyMesh") as MeshInstance3D
	_check(catch_mesh.mesh == fish.body_mesh.mesh and catch_mesh.get_active_material(0) is ShaderMaterial, "mesma espécie para o peixe na mão")
	var shark = get_first_node_in_group("shark")
	var model := shark.get_node("Visuals/TripoShark") as Node3D
	var body := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var capsule := shark.get_node("AttackTarget/CollisionShape3D").shape as CapsuleShape3D
	_check(absf(body.mesh.get_aabb().size.z - capsule.height) < 0.01, "tubarão na escala da colisão")
	_check(shark._skin.get_shader_parameter("skin") is Texture2D, "textura do modelo vinculada à animação")
	await _check_gallery()
	print("Navegação — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _check_gallery() -> void:
	if change_scene_to_file("res://scenes/creatures/anglerfish_comparison.tscn") != OK:
		_check(false, "carrega a galeria")
		return
	await scene_changed
	var gallery = current_scene
	for kind in range(4):
		var original = gallery._models[0]
		var updated = gallery._models[1]
		_check(original.species == kind and updated.species == kind, "mesma espécie na comparação %d" % kind)
		_check(original.body_mesh.mesh != updated.body_mesh.mesh, "malhas distintas na comparação %d" % kind)
		_key(KEY_RIGHT)
	_key(KEY_4)
	_check(gallery._models.size() == 4, "quatro espécies na galeria")
	_key(KEY_SPACE)
	var cycle: float = gallery._models[0]._swim_cycle
	await process_frame
	await process_frame
	_check(gallery._models[0]._swim_cycle == cycle, "pausa o nado da galeria")
	_key(KEY_LEFT)
	_check(gallery._models.size() == 2 and gallery._models[1].species == Models.Species.LANTERN, "volta ao comparativo do peixe-lanterna")
	_key(KEY_2)
	_check(not gallery._models[0].is_visible_in_tree() and gallery._models[1].is_visible_in_tree(), "isola a nova versão")
	_key(KEY_R)
	_check(gallery._models[0].is_visible_in_tree() and not gallery._frozen, "restaura a comparação")


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)
