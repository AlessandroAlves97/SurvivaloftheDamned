extends SceneTree

const Layout := preload("res://scripts/world/voyage_layout.gd")
const Floor := preload("res://scripts/world/seafloor_generator.gd")
const Flow := preload("res://scripts/world/voyage_flow.gd")
const State := preload("res://scripts/world/voyage_state.gd")
const File := preload("res://scripts/world/voyage_file.gd")
const Waters := preload("res://scripts/world/apex_waters.gd")
var checks := 0
var failures := 0
var folder := "user://test_geography_%d" % OS.get_process_id()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", label)


func _safe(layout: Layout) -> bool:
	if layout.sites[Waters.WHITE].distance_to(layout.sites[Waters.HAMMER]) < 500.0:
		return false
	for i in layout.islands.size():
		var a := layout.islands[i]
		var center := Vector2(a.x, a.y)
		var r := maxf(a.z, a.w)
		if sqrt(Waters.nearest_squared(center, layout.sites)) < Waters.CLEAR_RADIUS + 2 * r:
			return false
		if center.distance_to(layout.wreck) < r + 14 or center.length() < r + 45:
			return false
		for j in range(i):
			var b := layout.islands[j]
			if center.distance_to(Vector2(b.x, b.y)) < r + maxf(b.z, b.w) + 4.0:
				return false
	return true


func _run() -> void:
	for value in range(1, 201):
		var layout := Layout.new(value, Floor.CAVE_DEFINITIONS)
		_check(layout.islands.size() >= 7 and layout.islands[0] != Layout.Relief.ISLANDS[0] and layout.caves.size() >= 10, "variedade na semente %d" % value)
		_check(_safe(layout), "distâncias seguras na semente %d" % value)
		var again := Layout.new(value, Floor.CAVE_DEFINITIONS)
		_check(layout.sites == again.sites and layout.islands == again.islands and layout.caves == again.caves and layout.wreck == again.wreck and layout.kelp_bank == again.kelp_bank, "semente reproduzível")
	var scene := load(Flow.WORLD) as PackedScene
	var previous := 0
	for i in range(2):
		_check(Flow.embark(self, scene, folder) == OK, "nova viagem")
		await scene_changed
		var sea = current_scene.sea_floor
		_check(sea.world_seed != previous and sea.world_seed > 0, "viagens independentes")
		previous = sea.world_seed
		_check(sea.get_node("CastawayCamps").get_child_count() == sea.layout.islands.size() - 1, "acampamentos nas ilhas")
		_check(sea.get_node("CastawayCamps/CastawayCamp1/IslandChest").item_count("compass") == 0, "sem duplicar o saque da jangada")
		var layout: Layout = sea.layout
		var barrel: Vector3 = current_scene.get_node("FloatingDebris/FloatingBarrel").position
		_check(Vector2(barrel.x, barrel.z).normalized().dot(layout.wreck.normalized()) > 0.999, "barril indica o rumo do casco")
		_check(absf(sea.get_seafloor_height(layout.wreck.x, layout.wreck.y) + 23) < 0.01, "casco sobre terreno plano")
		for id: String in layout.sites:
			var center: Vector2 = layout.sites[id]
			_check(current_scene.player.sea_chart.logbook.bosses[id].center == center, "carta corresponde à arena")
			_check(sea.get_seafloor_height(center.x, center.y) < -130, "arena profunda")
		var shore := Vector3(layout.islands[0].x, 0, layout.islands[0].y)
		sea._terrain.update_focus(shore)
		var key: Vector2i
		for k in sea._terrain._island_population._layout:
			for entry in sea._terrain._island_population._layout[k]:
				if entry.id == 0:
					key = k
		var tile_center := Vector3(key.x + 0.5, 0, key.y + 0.5) * 64.0
		sea._terrain.update_focus(tile_center)
		var tree = sea._terrain._chunks[key].get_node("IslandPopulation/Tree_0")
		tree.take_tool_hit("axe", current_scene.player, tree.global_position)
		var remaining: int = tree.remaining
		_check(current_scene.save_voyage() == OK, "gravou mapa")
		_check(current_scene.load_voyage() == OK, "reabriu mapa")
		await scene_changed
		sea = current_scene.sea_floor
		var reloaded: Vector3 = current_scene.get_node("FloatingDebris/FloatingBarrel").position
		_check(Vector2(barrel.x, barrel.z) == Vector2(reloaded.x, reloaded.z), "mesmo barril ao carregar")
		_check(sea.layout.sites == layout.sites and sea.layout.islands == layout.islands and sea.layout.wreck == layout.wreck and sea.layout.kelp_bank == layout.kelp_bank, "mesmo mapa ao carregar")
		sea._terrain.update_focus(tile_center)
		_check(sea._terrain._chunks[key].get_node("IslandPopulation/Tree_0").remaining == remaining, "mesma árvore danificada")

	change_scene_to_packed(scene)
	await scene_changed
	var old := State.capture(current_scene)
	old.version = 1
	old.stamp = "2026-12-01 12:00:00"
	old.erase("world_seed")
	old.erase("generation")
	old.player.erase("distiller")
	old.player.erase("shower")
	var path: String = folder.path_join("viagens/03/viagem.json")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	var payload := JSON.stringify(old)
	file.store_string(JSON.stringify({"checksum": payload.sha256_text(), "payload": payload}))
	file.close()
	_check(File.read(path).get("world_seed", -1) == 0, "v1 migra para geografia clássica")
	if Flow.embark(self, scene, folder, 3) != OK:
		quit(1)
		return
	await scene_changed
	_check(current_scene.sea_floor.layout.islands.size() == 6 and get_nodes_in_group("island_cache").size() == 5, "geografia clássica restaurada")
	# A real format-2 envelope, including a flask left in the still.
	old.version = 2
	old.world_seed = 8731
	old.generation = 1
	old.player.inventory = {"water_bottle": 2, "wood": 1}
	old.player.hotbar[2] = "water_bottle"
	old.chests = {"old_chest": {"items": {"empty_bottle": 1}}}
	old.raft.furniture = [{"item": "chest", "state": {"items": {"salt_bottle": 2}}},
		{"item": "campfire", "state": {"food": "salt_bottle"}}]
	payload = JSON.stringify(old)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"checksum": payload.sha256_text(), "payload": payload}))
	file.close()
	var upgraded := File.read(path)
	_check(upgraded.world_seed == 8731 and upgraded.generation == 1, "v2 mantém o mapa original")
	_check(upgraded.player.inventory.canteen == 2 and upgraded.player.inventory.wood == 1 and not upgraded.player.inventory.has("water_bottle") and upgraded.player.hotbar[2] == "canteen", "v2 conserva a pilha na barra")
	_check(upgraded.chests.old_chest.items == {"empty_canteen": 1}, "v2 conserva o cantil do baú")
	_check(upgraded.raft.furniture[0].state.items == {"salt_canteen": 2} and upgraded.raft.furniture[1].state.food == "salt_canteen", "v2 conserva mobília e destilação")
	# A current backup must not hide the presence of a newer primary.
	DirAccess.copy_absolute(path, path + ".bak")
	var v3 := State.capture(current_scene)
	v3.version = 3
	v3.stamp = "2026-12-01 12:00:00"
	v3.generation = 3
	v3.world_seed = 739
	v3.player.erase("wear")
	payload = JSON.stringify(v3)
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"checksum": payload.sha256_text(), "payload": payload}))
	file.close()
	var retained := File.read(path)
	_check(retained.get("generation") == 3 and retained.get("world_seed") == 739, "formato 3 mantém a geografia")
	for future in [{"version": File.VERSION + 1}, {"version": File.VERSION, "generation": Layout.GENERATION + 1}]:
		old.merge(future, true)
		payload = JSON.stringify(old)
		file = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"checksum": payload.sha256_text(), "payload": payload}))
		file.close()
		var before := FileAccess.get_sha256(path)
		_check(File.read(path).is_empty(), "uma viagem mais nova não volta para a reserva")
		_check(File.write(path, State.capture(current_scene)) == ERR_UNAVAILABLE and FileAccess.get_sha256(path) == before, "protege a versão mais nova de gravações")
	DirAccess.remove_absolute(path + ".bak")
	for slot in range(1, 4):
		path = current_scene.voyages.path_for(slot)
		DirAccess.remove_absolute(path)
		DirAccess.remove_absolute(path.get_base_dir())
	DirAccess.remove_absolute(folder.path_join("viagens"))
	DirAccess.remove_absolute(folder)
	print("Geografia — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
