extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tests/test_nautical_art.gd

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Deck := preload("res://scripts/structures/raft_details.gd")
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
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	# Let the ocean finish its deferred spawns before switching to the studio.
	await process_frame
	var raft = current_scene.get_node("ShipwreckRaft")
	var starter = raft.get_node("StarterChest")
	var tripo = starter.get_node("NavalChestModel")
	_check(tripo.is_visible_in_tree() and tripo.scene_file_path == "res://assets/models/raft/starter_nautical_chest.glb", "modelo inicial do Tripo")
	_check(starter.max_capacity == 25 and not starter.get_node("Body").visible, "apenas o baú inicial")
	var chest = Chest.instantiate()
	raft.placed_structures.add_child(chest)
	_check(chest.max_capacity == 50 and chest.get_node("Body").is_visible_in_tree(), "baú fabricado")

	var preview = current_scene.player.placement_preview
	preview.display("chest", true, 0.88)
	_check(preview.mesh == chest.get_node("Body").mesh and preview.get_node("Cover").visible, "prévia do baú com tampa")
	_check(preview.material_override.get_shader_parameter("allowed") == true, "posição livre")
	preview.display("chest", false, 0.88)
	_check(preview.material_override.get_shader_parameter("allowed") == false, "posição bloqueada")
	for id in ["campfire", "bed", "deck_tile"]:
		preview.display(id, true, raft.TILE_SIZE)
		_check(preview.mesh != null and not preview.get_node("Cover").visible, "prévia de " + id)
	var ghost: ShaderMaterial = preview.material_override
	var boards := Deck.deck_mesh(raft.TILE_SIZE, 1)
	_check(preview.mesh == boards and ghost.get_shader_parameter("deck"), "prévia com as tábuas do módulo")
	_check(ghost.render_priority > 0 and ghost.get_shader_parameter("allowed"), "encaixe livre sobre o oceano transparente")
	preview.display("deck_tile", false, raft.TILE_SIZE)
	_check(preview.mesh == boards and preview.material_override == ghost and not ghost.get_shader_parameter("allowed"), "encaixe bloqueado mantém as tábuas translúcidas")
	_check(not preview.get_children().any(func(node): return node is MeshInstance3D and node.visible), "sem moldura nem símbolos sobre o módulo bloqueado")
	preview.display("chest", true, 0.96)
	_check(not ghost.get_shader_parameter("deck") and ghost.get_shader_parameter("allowed"), "volta à prévia do baú sem deslocamento")
	preview.hide()
	for id: String in Catalog.ITEMS:
		var icon: Texture2D = Catalog.ITEMS[id].icon
		_check(icon != null and icon.get_size() == Vector2(128, 128), "ícone de " + id)

	_check(raft._rails.size() == 8, "bordas do convés inicial")
	_check(raft.add_deck_tile(Vector2i(2, 1)) and raft._rails.size() == 10, "extensão lateral")
	_check(raft.add_deck_tile(Vector2i(2, 0)) and raft._rails.size() == 10, "fechar canto")
	_check(not raft._rails.has(Vector2i(3, 2)) and not raft._rails.has(Vector2i(4, 1)), "sem amarras entre módulos")
	_check(raft.mast.repair() and raft.mast.get_node("Sail/FurledCloth").is_visible_in_tree(), "vela recolhida")
	raft.mast.toggle_sail()
	_check(raft.mast.get_node("Sail/RaisedCloth").is_visible_in_tree(), "vela aberta")
	_check(not raft.is_valid_structure_placement(Vector3(0, 0.2, 1.94), Vector2(0.5, 0.5)), "arco do leme desimpedido")
	var player = current_scene.player
	player.receive_resources({"helm": 1, "axe": 1}, "")
	player._assign_hotbar_item("helm", 0)
	player._select_hotbar_slot(0)
	player.global_position = raft.to_global(raft.helm.position + Vector3.BACK * 1.04)
	for i in range(12):
		await physics_frame
	player.global_rotation.y = raft.global_rotation.y
	player.head.rotation.x = -1.0
	_check(player._aiming_at_helm_mount(), "suporte acessível mirando para baixo")
	player._try_install_equipped_helm()
	_check(raft.helm.installed and player.inventory.get("helm", 0) == 0, "instalar timão")
	var mount: Vector3 = raft.get_node("Visuals/HelmMount").position
	_check(Vector2(raft.helm.position.x, raft.helm.position.z).is_equal_approx(Vector2(mount.x, mount.z)), "instalação no suporte")
	var wheel: Node3D = raft.helm.get_node("Wheel")
	var rudder: Node3D = raft.helm.get_node("Rudder")
	var wheel_pos: Vector3 = raft.to_local(wheel.global_position)
	_check(raft.to_local(rudder.global_position).is_equal_approx(Vector3(0, 0.13, raft.TILE_SIZE + 0.29)), "leme na popa original")
	_check(wheel_pos.z > raft.helm.position.z, "roda no lado de pilotagem")
	var pilot: Vector3 = raft.helm.position + Vector3.BACK * 1.04
	_check(raft.deck_cell_at(pilot).y == 1 and not raft.is_valid_structure_placement(pilot), "espaço para pilotar na jangada inicial")
	player.head.rotation.x = -0.54
	await physics_frame
	player.interaction_ray.force_raycast_update()
	player._update_interaction_target()
	var use := InputEventAction.new()
	use.action = "interact"
	use.pressed = true
	player._unhandled_input(use)
	_check(player._at_helm and player.camera.global_basis.z.dot(raft.global_basis.z) > 0.92, "piloto de frente para a proa")
	raft.helm.set_turn(1.0)
	raft.helm._process(0.2)
	_check(raft.helm.get_node("Wheel").rotation.z < 0 and raft.helm.get_node("Rudder").rotation.y < 0, "timão e leme acompanham a curva")

	var map_key := InputEventAction.new()
	map_key.action = "toggle_map"
	map_key.pressed = true
	player._input(map_key)
	_check(player.sea_chart.visible and player._at_helm, "ler a carta durante a pilotagem")
	player._input(map_key)
	_check(not player.sea_chart.visible and player._at_helm, "retomar pilotagem após consultar a carta")
	player._unhandled_input(use)
	_check(not player._at_helm, "soltar timão")
	player._assign_hotbar_item("axe", 0)
	player._select_hotbar_slot(0)
	player._start_swing("axe")
	player._tool_swing_elapsed = player.TOOL_SWINGS.axe.z
	player._animate_first_person_hands(1.0 / 60.0)
	var axe: Transform3D = player.camera.global_transform.affine_inverse() * player.held_axe.global_transform
	var edge := axe * Vector3(0.197, 0.249, 0)
	_check(player.held_axe.visible and axe.basis.x.z < 0.0 and Vector2(edge.x, edge.y).length() < 0.015, "gume alinhado à mira no contato")

	change_scene_to_file("res://scenes/structures/chest_comparison.tscn")
	await scene_changed
	var studio = current_scene
	_check(studio._triangles.min() > 0 and studio._models[1].find_child("Mariner", true, false) != null, "segundo baú carregado")
	for key in [KEY_1, KEY_2, KEY_3, KEY_L, KEY_R]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		studio._unhandled_input(event)
		_check(studio._models[0].visible == (key != KEY_2) and studio._models[1].visible == (key != KEY_1), "visibilidade dos baús")
		_check(studio._twilight == (key == KEY_L), "iluminação do comparador")
	print("Estaleiro — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
