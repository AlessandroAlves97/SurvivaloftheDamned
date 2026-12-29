extends SceneTree

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _click(button: MouseButton, pos: Vector2, press := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = pos
	event.button_index = button
	event.pressed = press
	root.push_input(event, true)


func _hover(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion, true)


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	await process_frame
	await process_frame
	var player = current_scene.player
	var raft = player.raft
	var deck: Vector3 = raft.get_node("DeckCollision").shape.size
	_check(is_equal_approx(deck.x, 4.2) and is_equal_approx(deck.z, raft.TILE_SIZE * 2), "convés compacto")
	var start: Vector3 = raft.to_global(Vector3(raft.TILE_SIZE + 0.49, -1.1, 0.8))
	_check(not raft.get_boarding_route(start, -raft.global_basis.x, 0.0).is_empty(), "embarque na lateral")
	_check(raft.add_deck_tile(Vector2i(2, 1)), "extensão de boreste")
	_check(raft.is_valid_structure_placement(raft.tile_center(Vector2i(2, 1)), Vector2(0.96, 1.90)), "cama no módulo novo")
	_check(raft.get_boarding_route(start, -raft.global_basis.x, 0.0).is_empty(), "emenda deixa de ser borda")
	var module: Vector3 = raft.tile_center(Vector2i(2, 1))
	var bed := Vector2(.96, 1.9)
	var aim := module + Vector3(0.11, 0.0, 0.13)
	var fitted: Vector3 = raft.fit_deck_position(aim, bed)
	_check(is_equal_approx(fitted.x, aim.x) and raft.is_valid_structure_placement(fitted, bed), "encaixe da cama na ponta do módulo")
	var across := module - Vector3(0.15, 0, 0)
	_check(raft.fit_deck_position(across, Vector2(bed.y, bed.x)) == across, "mantém a mira sobre a emenda")
	_check(raft.fit_deck_position(aim, Vector2(.96, .68)) == aim, "preserva posição livre do baú")
	var chart = player.get_node_or_null("HUD/SeaChart")
	_check(chart != null and InputMap.has_action("toggle_map"), "mapa disponível pelo M")
	if chart == null:
		quit(1)
		return
	var shore := Vector2(-112, 53)
	_check(chart.logbook.known(Vector2.ZERO), "registra a saída com o mapa fechado")
	_check(not chart.logbook.known(shore), "ilhas carregadas continuam ocultas")
	_key(KEY_M)
	_check(chart.visible and not player.inventory_menu.visible, "abrir mapa")
	_check(not player.get_node("HUD/Crosshair").visible and not player.get_node("HUD/HotBarPanel").visible, "carta esconde a mira e a barra")
	var center: Vector2 = chart._sheet * .5 * chart._scale
	_click(MOUSE_BUTTON_RIGHT, center + Vector2.RIGHT * 320 * chart._scale)
	_click(MOUSE_BUTTON_RIGHT, center + Vector2.RIGHT * 320 * chart._scale, false)
	_check(chart.marks.is_empty(), "marca recusada no desconhecido")
	var pin: Vector2 = center + Vector2.RIGHT * 72 * chart._scale
	_click(MOUSE_BUTTON_RIGHT, pin)
	_click(MOUSE_BUTTON_RIGHT, pin, false)
	_check(chart.marks.size() == 1, "marca no trecho conhecido")
	var zoom: float = chart._zoom
	_click(MOUSE_BUTTON_WHEEL_UP, pin)
	_click(MOUSE_BUTTON_WHEEL_UP, pin, false)
	_check(chart._zoom > zoom, "zoom com a roda")
	_click(MOUSE_BUTTON_RIGHT, pin)
	_click(MOUSE_BUTTON_RIGHT, pin, false)
	_check(chart.marks.is_empty(), "zoom mantém o ponto sob o mouse e o segundo clique apaga a marca")
	_click(MOUSE_BUTTON_LEFT, center)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(75, -26)
	drag.position = center + drag.relative
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag, true)
	_click(MOUSE_BUTTON_LEFT, drag.position, false)
	_check(chart._center.distance_to(chart._player) > 3.0, "arrastar move o papel")
	_key(KEY_SPACE)
	_check(chart._center == chart._player and chart._follow, "Espaço retoma a posição")
	_check(chart._heading == Vector2.ZERO, "sem orientação de graça")
	player.receive_resources({"compass": 1}, "")
	await process_frame
	await process_frame
	_check(chart._heading.is_normalized(), "bússola na mochila revela o rumo")
	_key(KEY_TAB)
	_check(chart.visible and not player.inventory_menu.visible, "mapa bloqueia inventário")
	_key(KEY_ESCAPE)
	_check(not chart.visible and not paused and player.get_node("HUD/Crosshair").visible, "Esc devolve o controle")
	if DisplayServer.get_name() != "headless":
		_check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "mouse recapturado")
	_key(KEY_TAB)
	_key(KEY_M)
	_check(player.inventory_menu.visible and not chart.visible, "M não sobrepõe o inventário")
	_key(KEY_TAB)
	player.global_position = Vector3(shore.x, 10.0, shore.y)
	await process_frame
	await process_frame
	_check(chart.logbook.known(shore), "registra terra em coordenadas negativas")
	_check(chart.logbook.known(Vector2.ZERO), "área anterior mantida")
	_check(not chart.logbook.known(shore * 0.5), "saltos não descobrem trechos distantes")
	_key(KEY_M)
	_click(MOUSE_BUTTON_RIGHT, center)
	_click(MOUSE_BUTTON_RIGHT, center, false)
	_key(KEY_M)
	_check(not chart.visible and chart.logbook.known(shore), "M fecha sem apagar")
	_key(KEY_M)
	player.take_damage(1000.0, "Teste")
	_check(not chart.visible and player.is_dead, "morte fecha o mapa")
	player._respawn_player()
	_check(chart.logbook.known(shore) and chart.marks.size() == 1, "renascer conserva a carta e as marcas")
	var logbook = chart.logbook
	var atlas := Image.create_empty(logbook.ATLAS, logbook.ATLAS, false, Image.FORMAT_RG8)
	for remote in [Vector2(-2048, 640), Vector2(2048, -2048), shore]:
		logbook.survey(remote, current_scene.sea_floor.get_seafloor_height, 0.0)
		var origin: Vector2i = logbook.atlas_origin(remote)
		logbook.render_pages(atlas, origin)
		var cell := Vector2i((Vector2(remote) / logbook.STEP).round()) - origin
		_check(atlas.get_pixelv(cell).g == 1.0, "região da carta recuperada ao mover o atlas")
		_check(atlas.get_pixelv(cell + Vector2i(0, 40)).g == 0.0, "pergaminho vazio fora do levantamento")
	player.set_physics_process(false)
	# A boss outside the shark roster uses the same reveal, card and save path.
	var point := Vector2(345, 90)
	logbook.register_boss("test_boss", "Guardião", point, 12.0)
	logbook.survey(point + Vector2.RIGHT * 16, current_scene.sea_floor.get_seafloor_height, 0.0)
	_check(logbook.known(point) and not logbook.discovered.has("test_boss"), "terreno conhecido não revela o chefe fora do raio")
	logbook.restore(logbook.snapshot())
	_check(not logbook.discovered.has("test_boss"), "recarregar respeita o raio de descoberta")
	for id: String in logbook.bosses:
		var site = logbook.bosses[id]
		player.global_position = Vector3(site.center.x, 0, site.center.y)
		chart.observe(player, current_scene.sea_floor.get_seafloor_height, 0.0)
		_key(KEY_M)
		var skull: Vector2 = chart._territory_pin(site) * chart._scale
		_hover(center)
		_check(chart._hover_site().is_empty(), "ponto do jogador não abre o cartão")
		_hover(skull)
		_check(chart._hover_site() == id, "identifica a caveira deslocada de " + id)
		_click(MOUSE_BUTTON_LEFT, skull)
		_check(chart._hover_site().is_empty(), "oculta o cartão ao arrastar")
		_click(MOUSE_BUTTON_LEFT, skull, false)
		_key(KEY_SPACE)
		if id == "test_boss":
			_check(site.title == "Guardião" and not site.apex, "cartão para chefe de outra espécie")
			_key(KEY_M)
			continue
		_check(site.apex, "território Apex para " + id)
		player.global_position.z += 60
		chart.observe(player, current_scene.sea_floor.get_seafloor_height, 0.0)
		var border: Vector2 = chart._territory_pin(site) * chart._scale
		_hover(border)
		_check(chart._hover_site() == id, "identifica a caveira na borda")
		_hover(border + Vector2.RIGHT * 40 * chart._scale)
		_check(chart._hover_site().is_empty(), "sair da caveira fecha o cartão")
		_hover(border)
		_key(KEY_M)
		_check(chart._hover_site().is_empty(), "fechar a carta limpa o cartão")
	logbook.restore(logbook.snapshot())
	_check(logbook.discovered.has("test_boss"), "a viagem conserva a descoberta de outro chefe")
	print("Carta e convés — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
