extends SceneTree

const Waters := preload("res://scripts/world/apex_waters.gd")

const Shark := preload("res://scripts/creatures/great_white_shark.gd")
const Health := preload("res://scripts/creatures/creature_health.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Fire := preload("res://scripts/structures/raft_campfire.gd")
var failures := 0
var checks := 0
var world
var player
var sea
var folder := "user://test_marine_%d" % Time.get_ticks_usec()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", label)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _run() -> void:
	var pool := Health.new(40)
	var deaths := []
	pool.died.connect(func(who): deaths.append(who))
	pool.hit(-12, null)
	_check(pool.current == 40, "dano negativo não cura")
	pool.hit(52, null)
	pool.hit(12, null)
	_check(pool.current == 0 and deaths.size() == 1, "um abate por criatura")
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	await _ticks(10)
	world = current_scene
	world.voyages = Slots.new(folder)
	player = world.player
	sea = world._fish_container
	player.set_physics_process(false)
	player.global_position = Vector3(4, -7, 4)
	player.rotation = Vector3.ZERO
	player.head.rotation = Vector3.ZERO
	player._update_water_state()
	_check(sea.active.size() > 3 and sea.active.size() <= world.shark_count, "mais tubarões, com limite local")
	_check(get_nodes_in_group("fish").size() > 28, "mais peixes próximos")
	var white = sea.active[str(Vector3i.ZERO)]
	var hammer = sea.active[str(Vector3i(0, 0, -1))]
	_check(hammer.species == Shark.Species.HAMMERHEAD and not hammer.apex, "martelo perto do início")
	_check(not sea.active.values().any(func(a): return a.apex), "sem Apex na partida inicial")
	_check(player.sea_chart.logbook.discovered.is_empty(), "carta não antecipa territórios")
	await _strike(white)
	await _hunt(hammer)
	await _voyage()
	var path := Slots.new(folder).path_for(1)
	for file in [path, path + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Mar — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)


func _action(id: String) -> void:
	var event := InputEventAction.new()
	event.action = id
	event.pressed = true
	player._unhandled_input(event)


func _swing(id: String, secondary := false) -> void:
	player.selected_hotbar_slot = player.hotbar.find(id)
	_action("secondary" if secondary else "primary")
	player._advance_tool_swing(0.12)
	player._advance_tool_swing(0.28)
	player._advance_tool_swing(0.5)


func _strike(white) -> void:
	white.set_process(false)
	white.rotation = Vector3(0, PI / 2, 0)
	white.global_position = player.camera.global_position + Vector3.FORWARD * 1.60
	await _ticks(2)
	player.receive_resources({"axe": 1, "pickaxe": 1, "dagger": 1, "spear": 1}, "")
	var barrier := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(2, 4, 0.08)
	barrier.add_child(shape)
	world.add_child(barrier)
	barrier.global_position = player.camera.global_position + Vector3.FORWARD * 0.6
	await _ticks(2)
	_swing("dagger")
	_check(white.health == 120 and white.state == Shark.SharkState.PATROL_DEEP, "parede impede golpe e provocação")
	white.rotation.y = PI
	_check(not white._can_bite(player, player.camera.global_position), "mordida bloqueada por obstáculo")
	white.trigger_player_hunt()
	var seen: Vector3 = white._last_seen
	player.global_position.x += 0.3
	white._pursue(player, 0.25)
	_check(white._lost_time > 0 and white._last_seen == seen and white._windup == 0, "perde contato atrás do casco")
	white._pursue(player, 3.5)
	_check(white.state == Shark.SharkState.PATROL_DEEP, "encerra a busca sem visão")
	player.global_position.x -= 0.3
	white.rotation.y = PI / 2
	barrier.queue_free()
	await _ticks(2)
	_swing("")
	_check(white.health == 112 and white.state == Shark.SharkState.HUNT_PLAYER, "soco provoca a caça")
	_swing("pickaxe")
	_check(white.health == 98, "picareta submersa")
	_swing("axe")
	_check(white.health == 80, "machado submerso")
	_swing("spear")
	_check(white.health == 56, "estocada")
	_swing("dagger")
	_check(white.state == Shark.SharkState.RETREAT, "ferimento grave provoca fuga")
	_check(white.health == 16 and player._enemy_bar.visible, "dano da adaga e barra do alvo")
	_swing("dagger")
	_check(white.health == 0 and not white.is_in_group("shark"), "nunca fica com vida negativa")
	white.receive_weapon_hit(80, player)
	await _ticks(2)
	_check(get_nodes_in_group("shark_meat").size() == 1 and player.inventory.fish == 0, "uma pilha, sem peixes bônus")
	player.interaction_ray.force_raycast_update()
	player._update_interaction_target()
	_action("interact")
	_action("interact")
	_check(player.inventory.shark_meat == 3 and "shark_meat" in player.hotbar, "E coleta três postas uma vez")
	_check(not player._enemy_bar.visible, "barra some ao derrotar")


func _hunt(hammer) -> void:
	hammer.set_process(false)
	hammer.rotation = Vector3(0, PI, 0)
	hammer.global_position = player.camera.global_position + Vector3.FORWARD * 5.20
	await _ticks(2)
	_swing("dagger")
	_check(hammer.health == 100, "adaga fora do alcance")
	_swing("spear")
	_check(hammer.health == 76, "alcance da lança")
	_swing("spear", true)
	await _ticks(28)
	_check(hammer.health == 45 and player.inventory.spear == 0, "arremesso acerta uma vez")
	var thrown = get_first_node_in_group("recoverable")
	if thrown:
		thrown.interact(player)
	_check(player.inventory.spear == 1, "lança recuperável")
	var aim: Vector3 = player.global_position + Vector3.UP * 0.35
	hammer.global_position = aim + Vector3.FORWARD * 2.3
	hammer.rotation = Vector3.ZERO
	hammer._process(0.01)
	_check(player.health == 100, "passar de costas não é mordida")
	hammer.rotation.y = PI
	hammer._process(0.01)
	_check(player.health == 100 and hammer._windup > 0, "anuncia a investida antes de morder")
	for frame in 22:
		hammer._process(1.0 / 60.0)
	_check(player.health == 72, "mordida frontal")
	hammer.receive_weapon_hit(8, player)
	hammer._process(0.01)
	_check(player.health == 72 and hammer._bite_cooldown > 0, "provocar outra vez não elimina o intervalo")
	hammer.reset_to_deep_patrol()
	var start: Vector3 = player.global_position
	player.global_position += Vector3.RIGHT * 240
	world.sea_floor.update_exploration(player.global_position, 1.0)
	sea.refresh()
	world._process_fish_spawner(1.0)
	await _ticks(3)
	_check(not is_instance_valid(hammer) and not sea.wounds.is_empty(), "descarrega a patrulha ferida")
	var near := true
	for fish in get_nodes_in_group("fish"):
		if fish.global_position.distance_to(player.global_position) >= 50.0:
			near = false
	_check(near, "cardume antigo descarregado")
	player.global_position = start
	world.sea_floor.update_exploration(start, 1.0)
	await _ticks(12)
	sea.refresh()
	var resident = sea.active.get(str(Vector3i(0, 0, -1)))
	_check(resident != null and resident.health == 37, "ferimento mantido ao retornar")
	_check(not sea.active.has(str(Vector3i.ZERO)), "mudar de setor não ressuscita o branco")


func _voyage() -> void:
	var chart = player.sea_chart.logbook
	_check(Waters.NORTH_EAST.distance_to(Waters.SOUTH_WEST) > 500, "territórios separados")
	for site: String in Waters.CENTERS:
		var center: Vector2 = Waters.CENTERS[site]
		for r in [0, 36, 66, 90]:
			var clear := true
			for i in 16:
				var pos: Vector2 = center + Vector2.from_angle(i * TAU / 16) * r
				if world.sea_floor.get_seafloor_height(pos.x, pos.y) > -130:
					clear = false
			_check(clear, "fundo livre em %s, raio %d" % [site, r])
		player.global_position = Vector3(center.x, -13, center.y)
		world.sea_floor.update_exploration(player.global_position, 1.0)
		sea.refresh()
		await _ticks(5)
		var resident = sea.active.get(site)
		_check(resident != null and resident.apex and sea.active.size() == 1, "único predador no centro de " + site)
		if not resident:
			return
		_check(chart.discovered.has(site), "caveira descoberta ao navegar")
		var mesh = resident.visuals.find_children("*", "MeshInstance3D", true, false)[0]
		var length_m: float = mesh.get_aabb().size.z * mesh.global_basis.z.length()
		_check(length_m >= 20 and length_m <= 25, "comprimento real de %.2f m" % length_m)
		_check(resident.visuals.scale == resident.get_node("AttackTarget").scale, "área de impacto ampliada")
		_check(resident._skin.next_pass != null and resident._wake.mesh.get_surface_count() == 1, "aura e rastro ativos")
		var ribbon: Array = resident._wake.mesh.surface_get_arrays(0)
		var root_points: PackedVector3Array = ribbon[Mesh.ARRAY_VERTEX]
		var notch: Vector3 = resident.visuals.to_local(root_points[0])
		var root_height := 0.14 if site == Waters.WHITE else -0.04
		_check(absf(notch.y - root_height) < 0.02 and notch.z < 1.87, "rastro nasce dentro do recorte da cauda")
		if site == Waters.WHITE:
			_check(resident.health == 300 and chart.discovered.size() == 1, "branco sem revelar martelo")
			var head: Vector3 = resident._wake._last
			for tick in 100:
				resident._process(1.0 / 30.0)
			_check(resident._wake._points.size() == 54 and resident._wake._last.distance_to(head) > 6, "rastro limitado acompanha a cauda")
			_check(resident._wake._points[-1].distance_to(resident._wake._last) > 5.0, "rastro preserva a trajetória")
			resident.receive_weapon_hit(40, player)
			player.global_position.x += 80
			resident._process(0.1)
			_check(resident.state == Shark.SharkState.PATROL_DEEP, "não persegue além do território")
			player.global_position.x += 70
			sea.refresh()
			_check(not sea.active.has(site) and sea.wounds.get(site) == 260, "Apex descarregado com ferimento")
			player.global_position.x -= 150
			sea.refresh()
			_check(sea.active[site].health == 260, "mesmo boss ao retornar")
			sea.active[site].receive_weapon_hit(350, player)
			sea.refresh()
			_check(not sea.active.has(site), "sem novo boss durante o prazo")
	var boss = sea.active[Waters.HAMMER]
	boss.set_process(false)
	boss.global_position = player.camera.global_position + Vector3.FORWARD * 42
	boss.rotation.y = PI
	await _ticks(2)
	player._check_apex_sight()
	_check(player._enemy_bar.visible and player._enemy_bar._target == boss, "mirar no Apex a distância identifica o alvo")
	_check(not boss._can_bite(player, boss.to_global(Vector3(0, 0, -3))), "não morde com o corpo")
	_check(boss._can_bite(player, boss.to_global(Vector3(0, 0, -10))), "morde na altura da boca")
	boss.receive_weapon_hit(40, player)
	var fire = player.build_fixture("campfire", Vector3(-0.1, 0.2, 0.62), 0.0)
	player.add_fish(1)
	player._assign_hotbar_item("shark_meat", 0)
	fire.ignite()
	fire.interact(player)
	_check(fire._food == "shark_meat" and player.inventory.fish == 1 and player.inventory.shark_meat == 2, "assa o que está na mão")
	fire._advance_cooking(2.5)
	_check(is_equal_approx(fire._steak_skin.get_shader_parameter("roast"), 0.5), "carne doura na brasa")
	_check(world.save_voyage() == OK, "salva combate e fogueira")
	_check(world.load_voyage() == OK, "lê partida temporária")
	await scene_changed
	world = current_scene
	player = world.player
	player.set_physics_process(false)
	sea = world._fish_container
	boss = sea.active.get(Waters.HAMMER)
	_check(player.sea_chart.logbook.discovered.size() == 2 and sea.respawns.has(Waters.WHITE), "caveiras e abate persistem")
	_check(boss != null and boss.apex and boss.health == 210 and boss.state == Shark.SharkState.HUNT_PLAYER, "restaura espécie, vida e ataque")
	_check(sea.respawns.has(str(Vector3i.ZERO)) and not sea.active.has(str(Vector3i.ZERO)), "prazo do abate persiste")
	var loot = get_first_node_in_group("shark_meat")
	_check(loot and loot.portions == 6 and get_nodes_in_group("shark_meat").size() == 1, "pilha de Apex preservada")
	fire = player.raft.placed_structures.get_child(0)
	_check(fire._food == "shark_meat" and fire._steak.visible and fire._cook_left > 2, "preparo restaurado")
	fire._advance_cooking(3)
	fire.interact(player)
	_check(player.inventory.cooked_shark_meat == 1 and fire._food.is_empty(), "recolhe carne assada")
	player.hunger = 10
	player.health = 65
	player._consume_food("cooked_shark_meat")
	player._finish_bite(player._meal.advance(0.5))
	_check(player.inventory.cooked_shark_meat == 0 and player.hunger == 80 and player.health == 77, "consumo pela animação de refeição")
	fire.restore({"fish": true, "cook": 0.0, "burn": 8.0, "fuel": false})
	fire.interact(player)
	_check(player.inventory.cooked_fish == 1, "fogueira de viagem antiga")
	player.global_position = Vector3.ZERO
	world.sea_floor.update_exploration(Vector3.ZERO, 1.0)
	await _ticks(16)
	world.elapsed += sea.RETURN_SECONDS + 1
	sea.refresh()
	_check(sea.active.has(str(Vector3i.ZERO)), "nova patrulha depois do intervalo")
	player.global_position = Vector3(Waters.NORTH_EAST.x, -14, Waters.NORTH_EAST.y)
	sea.refresh()
	_check(sea.active.has(Waters.WHITE) and sea.active[Waters.WHITE].health == 300, "boss retorna ao próprio território")
