extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const State := preload("res://scripts/world/voyage_state.gd")
const File := preload("res://scripts/world/voyage_file.gd")
const Deposit := preload("res://scripts/world/marine_deposit.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
var checks := 0
var failures := 0
var folder := "user://test_caverns_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", label)


func _approach(cave: Dictionary) -> StaticBody3D:
	var p = current_scene.player
	p.set_physics_process(false)
	var terrain = current_scene.sea_floor._terrain
	var key: Vector2i = terrain._chunk_at(cave.pos)
	var center := Vector3(key.x + 0.5, 0, key.y + 0.5) * 64.0
	p.global_position = Vector3(cave.pos.x, cave.floor_y + 1, cave.pos.y)
	terrain.update_focus(center)
	# Simulate the neighbours loaded during normal approach, even on teleport.
	while not terrain._pending.is_empty() and (terrain._pending.front() - key).abs().length_squared() <= 2:
		terrain.update_focus(center)
	return terrain._chunks[key].get_node("Cavern_%d" % cave.id)


func _check_tunnel(cave: Dictionary, passage: StaticBody3D) -> void:
	var sea = current_scene.sea_floor
	_check(sea.get_seafloor_height(cave.pos.x, cave.pos.y) > cave.floor_y + cave.height, "galeria abaixo do fundo")
	_check(sea.get_swim_floor(cave.pos.x, cave.pos.y) > cave.floor_y + cave.height, "cardumes e tubarões passam acima do teto")
	var space := passage.get_world_3d().direct_space_state
	var p = current_scene.player
	var middle := Vector3(cave.bend, 2, 0)
	var roof := PhysicsRayQueryParameters3D.create(passage.to_global(middle),
		passage.to_global(middle + Vector3.UP * 8.0), 1, [p.get_rid()])
	var overhead := space.intersect_ray(roof)
	_check(not overhead.is_empty() and overhead.collider.is_in_group("island_ground") and overhead.normal.y < 0, "teto integrado ao terreno")
	var bed := PhysicsRayQueryParameters3D.create(passage.to_global(middle),
		passage.to_global(middle - Vector3.UP * 4.0), 1, [p.get_rid()])
	var hit := space.intersect_ray(bed)
	_check(not hit.is_empty() and absf(hit.position.y - cave.floor_y) < 0.55, "fundo da galeria")
	var above := PhysicsRayQueryParameters3D.create(passage.to_global(middle + Vector3.UP * 16),
		passage.to_global(middle), 1, [p.get_rid()])
	var crust := space.intersect_ray(above)
	_check(not crust.is_empty() and not overhead.is_empty() and crust.position.y > overhead.position.y + 0.4, "camada sólida entre a galeria e o mar")
	for sign_z in [-1, 1]:
		var tip := Vector3(0, 2, (cave.length * 0.5 + 1.0) * sign_z)
		var entrance := Vector3(0, 2, cave.length * 0.5 * sign_z)
		var dive := PhysicsRayQueryParameters3D.create(passage.to_global(entrance + Vector3.UP * 16),
			passage.to_global(entrance), 1, [p.get_rid()])
		_check(space.intersect_ray(dive).is_empty(), "mergulho pelo buraco no solo")
		var query := PhysicsRayQueryParameters3D.create(passage.to_global(middle), passage.to_global(tip), 1, [p.get_rid()])
		_check(space.intersect_ray(query).is_empty(), "passagem aberta nos dois lados")
	_check(passage.get_node_or_null("Medusa1" if cave.tier else "Arraia0") != null, "fauna por profundidade")


func _check_seam(node: Deposit) -> void:
	var space := node.get_world_3d().direct_space_state
	var seam := node.seam
	var tangent := seam._wall_point(0.18, 0.5) - seam._wall_point(-0.18, 0.5)
	var inward := (node.global_basis * tangent).cross(Vector3.DOWN).normalized()
	var player_rid: RID = current_scene.player.get_rid()
	var aim := PhysicsRayQueryParameters3D.create(node.global_position + inward,
		node.global_position - inward * 0.45, 1, [player_rid])
	var ore := space.intersect_ray(aim)
	_check(ore.get("collider") == node, "veio exposto " + node.key)
	aim.exclude = [player_rid, node.get_rid()]
	var wall := space.intersect_ray(aim)
	_check(not wall.is_empty() and wall.collider.is_in_group("island_ground")
		and wall.position.distance_to(node.global_position) < 0.01, "base na parede real " + node.key)
	aim.exclude = [player_rid]
	var bare: Vector3 = node.get_parent().to_global(seam._wall_point(0.0, 0.09))
	aim.from = bare + inward * 0.55
	aim.to = bare - inward * 0.40
	var stone := space.intersect_ray(aim)
	_check(not stone.is_empty() and stone.collider.is_in_group("island_ground"), "rocha acima do veio")
	# Aim at a visible portion outside the old sphere collider.
	var reached_tip := false
	for s: float in [-1.1, 1.1, -0.86, 0.86]:
		for depth in range(5, 16):
			var tip: Vector3 = node.get_parent().to_global(seam._wall_point(s, depth * 0.05))
			if tip.distance_to(node.global_position) < 0.75:
				continue
			aim.from = tip + inward * 0.65
			aim.to = tip - inward * 0.05
			if space.intersect_ray(aim).get("collider") == node:
				reached_tip = true
				break
		if reached_tip:
			break
	_check(reached_tip, "mira na ponta do veio " + node.key)


func _mine(node: Deposit) -> void:
	var p = current_scene.player
	var toward_center: Vector3 = node.get_parent().global_basis.x * -signf(node.position.x)
	p.global_position = node.global_position + toward_center * 1.9 - Vector3.UP * 0.39
	p.rotation.y = atan2(toward_center.x, toward_center.z)
	p.head.rotation.x = -atan2(p.camera.global_position.y - node.global_position.y, 1.9)
	p._update_water_state()
	p.interaction_ray.force_raycast_update()
	_check(p.is_head_underwater and p.interaction_ray.get_collider() == node, "mirando na jazida submersa")
	_check(p._get_tool_target("axe") == null, "machado não minera")
	var prompt: String = p._find_interaction()
	_check(prompt.contains("Minerar") if node.can_take_tool_hit("pickaxe") else prompt.contains("avançado"), "dica na mira " + prompt)
	p._start_swing("pickaxe")
	p._advance_tool_swing(0.74)


func _run() -> void:
	seed(739)
	_check(Flow.embark(self, load(Flow.WORLD), folder) == OK, "nova partida")
	await scene_changed
	var sea = current_scene.sea_floor
	var caves: Array = sea.layout.caves
	var p = current_scene.player
	p.receive_resources({"pickaxe": 1}, "")
	p._select_hotbar_slot(p.hotbar.find("pickaxe"))
	for index in [7, 3, 0]:
		var cave: Dictionary = caves[index]
		var passage := _approach(cave)
		await physics_frame
		_check_tunnel(cave, passage)
		var seams := 0
		var loose := 0
		for child in passage.get_children():
			if not child is Deposit:
				continue
			var node := child as Deposit
			if node.seam != null:
				seams += 1
				_check_seam(node)
			elif node.mineral not in ["stone", "coal"]:
				loose += 1
			_check(Catalog.ITEMS.has(node.mineral), "item de minério válido")
			if node.mineral in ["iron", "titanium"]:
				_mine(node)
				_check(node.remaining == Deposit.HITS[node.mineral] and p.inventory.get(node.mineral, 0) == 0, "minério avançado preservado")
			elif node.mineral == "tin" or (index == 0 and node.mineral == "copper"):
				var before: int = p.inventory.get(node.mineral, 0)
				var width := node._visual.mesh.get_aabb().get_longest_axis_size()
				for i in node.remaining:
					_mine(node)
				if node.seam != null:
					_check(node._visual.mesh.get_aabb().get_longest_axis_size() < width, "veio recua com os golpes")
				_check(not node.visible and node.collision_layer == 0, "remoção da rocha esgotada")
				var count: int = p.inventory.get(node.mineral, 0)
				node.take_tool_hit("pickaxe", p, node.global_position)
				_check(count > before and p.inventory.get(node.mineral, 0) == count, "uma recompensa por veio")
			elif node.mineral == "coal":
				var before: int = p.inventory.coal
				for i in 3:
					_mine(node)
				_check(not node.visible and p.inventory.coal >= before+5, "carvão perto da entrada")
			elif index == 0 and node.mineral == "stone":
				_mine(node)
				_check(node.remaining == 3 and node._visual.scale.x < 1.0, "desgaste progressivo")

		_check(seams > 0 and loose == 1, "veios e minério no chão na gruta " + str(index))

	sea._terrain.update_focus(Vector3(712, 0, 480))
	var restored := _approach(caves[0])
	_check(restored.get_node("Deposit_0_0").remaining == 3 and not restored.get_node("Deposit_0_1").visible, "descarregar e revisitar não repõe veios")
	_check(current_scene.save_voyage() == OK, "salvou dentro da caverna")
	_check(current_scene.load_voyage() == OK, "carregou a viagem")
	await scene_changed
	sea = current_scene.sea_floor
	_check(sea.layout.caves == caves, "galerias reproduzíveis")
	restored = _approach(caves[0])
	var copper = restored.get_node("Deposit_0_1")
	_check(restored.get_node("Deposit_0_0").remaining == 3 and not copper.visible, "saque e desgaste persistem")
	sea._terrain._island_population._clock += Deposit.RENEW_SECONDS + 1
	await physics_frame
	await physics_frame
	_check_seam(copper)
	_check(copper.visible and copper.remaining == 5 and copper.collision_layer == 3, "renovação após dez minutos ativos")
	var path: String = current_scene.voyages.path_for(1)
	var previous := State.capture(current_scene)
	previous.generation = 2
	var saved: Vector2 = caves[0].pos
	previous.player.pos = [saved.x, caves[0].floor_y + 0.7, saved.y]
	_check(File.write(path, previous) == OK, "preparou partida anterior")
	_check(current_scene.load_voyage() == OK, "abriu mapa de geração 2")
	await scene_changed
	sea = current_scene.sea_floor
	_check(sea.layout.generation == 3 and sea.layout.caves == caves, "mesmas posições de grutas após migração")
	_check(current_scene.player.global_position.y > sea.get_seafloor_height(saved.x, saved.y), "mergulhador fora da rocha antiga")
	_check(_approach(caves[0]).get_node("Deposit_0_0").remaining == 3, "migração mantém a mineração")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Cavernas — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
