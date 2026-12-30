extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Layout := preload("res://scripts/world/voyage_layout.gd")
const Village := preload("res://scripts/world/coastal_village.gd")

var folder := "user://test_villages_%d" % Time.get_ticks_usec()
var checks := 0
var failures := 0
var p
var raft
var v: Village


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ", note)
		failures += 1


func _survey() -> void:
	var count := 0
	for value in range(1,201):
		var chart := Layout.new(value,[])
		var old := Layout.new(value,[],4)
		var same := Layout.new(value,[])
		_check(chart.harbors.size() in [1,2] and chart.harbors.size() == same.harbors.size(), "portos %d" % value)
		_check(old.harbors.is_empty() and old.islands == chart.islands, "compatibilidade %d" % value)
		var free := 0
		for island in chart.islands:
			if island.z >= 35 and not chart.village_island(Vector2(island.x,island.y)):
				free += 1
		_check(free >= 1,"ilha livre %d" % value)
		for i in chart.harbors.size():
			count += 1
			var port := chart.harbors[i]
			_check(port.origin == same.harbors[i].origin and port.yaw == same.harbors[i].yaw and port.mirrored == same.harbors[i].mirrored,"reprodução %d" % value)
			_check(chart.village_island(port.origin) and port.island.z >= 26,"ilha protegida %d" % value)
			for local in [Vector2(-8,-5),Vector2(8,4),Vector2(0,-7.8),Vector2(-8,4),Vector2(8,-5)]:
				var at: Vector2 = port.origin + local.rotated(-port.yaw)
				_check(port.reserved(at) and not chart.in_entrance(at) and chart.village_island(at),"terreno %d" % value)
			for side in [-1,1]:
				var water := port.origin + Vector2(side*4,17).rotated(-port.yaw)
				_check(port.grade(water,2) < -1.5,"canal %d" % value)
	print("200 mapas · ",count," vilas")


func _settle(near_port := true) -> void:
	await scene_changed
	p = current_scene.player
	raft = p.raft
	p.set_physics_process(false)
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()
	v = current_scene.sea_floor.villages[0]
	if near_port:
		p.global_position = v.to_global(Vector3(0,1.38,1))
		current_scene.sea_floor.update_exploration(v.position,1.0)
	for frame in 6:
		await physics_frame


func _stand(local: Vector3) -> void:
	p.global_position = v.to_global(local) + Vector3.UP*.025
	p.velocity = Vector3.DOWN*4
	p.move_and_slide()
	p._update_water_state()


func _aim(point: Vector3) -> void:
	var delta: Vector3 = point - p.camera.global_position
	p.rotation.y = atan2(-delta.x,-delta.z)
	p.head.rotation.x = atan2(delta.y,Vector2(delta.x,delta.z).length())
	p.interaction_ray.force_raycast_update()
	p.fruit_ray.force_raycast_update()
	p._update_interaction_target()


func _use() -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	p._unhandled_input(event)


# Walk with the actual standing capsule, no jump and no teleport across thresholds.
func _walk(x: float,z: float) -> bool:
	var goal := v.to_global(Vector3(x,0,z))
	for step in 410:
		var offset: Vector3 = (goal-p.global_position)*Vector3(1,0,1)
		if offset.length() < .07:
			return p.is_on_floor()
		p.velocity = offset.normalized()*3.9 + Vector3.DOWN*.42
		p.move_and_slide()
	printerr("Trajeto obstruído em ",v.to_local(p.global_position)," até ",Vector2(x,z))
	return false


func _run() -> void:
	_survey()
	var world = load(Flow.WORLD).instantiate()
	world.voyages = Slots.new(folder)
	world.get_node("SeaFloor").world_seed = 739
	change_scene_to_node(world)
	await _settle()
	_check(get_nodes_in_group("village_bed").size() == current_scene.sea_floor.villages.size()*3,"camas nas casas")
	var clear := true
	var resources: Dictionary = current_scene.sea_floor._terrain._island_population._layout
	for key: Vector2i in resources:
		for entry in resources[key]:
			if v.site.reserved(Vector2(key)*Layout.CHUNK_SIZE+Vector2(entry.position.x,entry.position.z)):
				clear = false
	_check(clear,"rua livre de recursos")
	_check(not raft.moor(v.pier),"sem amarração a distância")
	raft.global_transform = v.global_transform*Transform3D(Basis.IDENTITY,Vector3(3.69,-.05,17))
	raft.mast.repair()
	raft.mast.toggle_sail()
	raft.set_physics_process(false)
	await physics_frame
	_check(not raft._hits_shore(raft.global_position,0) and raft._hits_shore(v.to_global(Vector3(3.41,-.05,17)),0) and raft._hits_shore(raft.global_position,.45),"aproximação lateral e colisão")
	_check(not raft.can_add_deck_tile(Vector2i(-1,0)), "sem extensão sobre o píer")
	_stand(Vector3(2.11,.15,17))
	_aim(v.to_global(Vector3(.56,.15,17)))
	_check(p._current_interactable == v.pier and "Atracar" in p.interaction_label.text,"interação da jangada")
	raft.linear_velocity_xz = Vector3.RIGHT*2.5
	raft.angular_velocity_y = .3
	_use()
	raft.apply_paddle_stroke(raft.global_basis.x,1,1,.1)
	_check(raft.moored_at == v.pier and not raft.mast.sail_raised and raft.linear_velocity_xz == Vector3.ZERO and raft.angular_velocity_y == 0,"amarras bloqueiam vela e remo")
	_check(_walk(0,17) and _walk(0,0),"do convés à rua")
	p.receive_resources({"copper_hammer":1,"wood":10,"fiber":8},"")
	p._assign_hotbar_item("copper_hammer",0)
	p.building.choose("floor")
	_aim(v.to_global(Vector3(0,1.34,2)))
	p.building.pending = true
	p.building.tick()
	_check("vila" in p.building.prompt and p.building.pieces.is_empty() and p.inventory.wood == 10,"bloqueio sem custo")
	p.building.cancel()
	for x in [-5.8,5.8]:
		_check(_walk(0,-2.96) and _walk(x,-2.96) and _walk(0,-2.96),"acesso às casas laterais")
	_check(_walk(0,-5.53),"acesso ao alojamento")
	var bed = v.get_node("lodge/GuestBed")
	_aim(bed.global_position)
	_check(p._current_interactable == bed and not p._pickup_target(),"cama pública fixa")
	_use()
	_check(p.home_berth == bed.berth_id,"retorno salvo de dia")
	p.day_night.time_of_day = 23
	p.day_night.advance(0)
	p.health = 42
	_aim(bed.global_position)
	_use()
	_check(p.day_night.time_of_day == 6 and p.health == 72 and p.home_berth == bed.berth_id,"dormir até amanhecer")
	var berth: String = bed.berth_id
	p.global_position = Vector3(0,1,0)
	current_scene.sea_floor.update_exploration(p.global_position,1.0)
	_check(current_scene.save_voyage() == OK and current_scene.load_voyage() == OK,"salvar e carregar longe da ilha")
	await _settle(false)
	_check(not current_scene.sea_floor.has_terrain_at(v.site.origin),"ilha distante descarregada")
	_check(p.home_berth == berth and raft.moored_at == v.pier and is_instance_valid(v.pier._line),"amarras e cama persistem")
	p.take_damage(200,"Teste")
	p._respawn_player()
	for frame in 4:
		await physics_frame
	_check(p.global_position.distance_to(v.get_node("lodge").global_position) < .18,"renasceu junto à cama")
	_aim(v.get_node("lodge/GuestBed").global_position)
	_use()
	_check(p.home_berth.is_empty(),"retorno opcional à jangada")
	_check(_walk(0,17) and _walk(2.25,17),"da casa ao convés")
	_aim(v.to_global(Vector3(.56,.15,17)))
	_use()
	_check(not raft.moored_at,"soltar amarras")
	raft.global_transform = v.global_transform*Transform3D(Basis.IDENTITY,Vector3(-5.78,-.05,17))
	var extension := Vector2i(2,0)
	_check(raft.add_deck_tile(extension) and raft.moor(v.pier),"atracar por uma extensão")
	_check(raft.remove_extension(raft._deck_cells[extension]) and not raft.moored_at,"ao retirar o apoio, soltar a corda")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path,path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Vilas — %d verificações, %d falhas" % [checks,failures])
	quit(1 if failures else 0)
