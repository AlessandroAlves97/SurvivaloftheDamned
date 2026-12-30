extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Plans := preload("res://scripts/structures/ship_plans.gd")
const Yard := preload("res://scripts/structures/shipyard.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
var folder := "user://test_shipyard_%d" % Time.get_ticks_usec()
var p
var r
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ",note)
		failures += 1


func _settle() -> void:
	await scene_changed
	p = current_scene.player
	r = p.raft
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()
	for i in 20:
		await physics_frame


func _aim(at: Vector3) -> void:
	var offset: Vector3 = r.to_global(at)-p.camera.global_position
	p.rotation.y = atan2(-offset.x,-offset.z)
	p.head.rotation.x = atan2(offset.y,Vector2(offset.x,offset.z).length())
	p.interaction_ray.force_raycast_update()
	p._update_interaction_target()


func _passage(down: bool) -> void:
	_aim(Vector3(Plans.HATCH.x,r.deck_height()+.08 if down else .43,Plans.HATCH.y))
	var part = p._current_interactable
	_check(part != null and part.name == ("Escotilha" if down else "Escada"),"mira na passagem")
	if part:
		part.interact(p)
	for j in 12:
		await physics_frame
	_check(r.in_hold(p)==down and not p.is_swimming and r.is_player_on_deck(p),"travessia entre pisos")


func _upgrade(level: int) -> void:
	var before: Dictionary = p.inventory.duplicate()
	p._open_inventory_menu()
	p.inventory_menu._tabs.current_tab = 2
	await process_frame
	var panel = p.inventory_menu.shipyard
	panel.refresh()
	_check(not panel.build.disabled,"liberação do casco %d (%s)" % [level,panel.note.text])
	panel.build.pressed.emit()
	for i in 15:
		await physics_frame
	_check(r.tier == level and not p.inventory_menu.visible,"evolução confirmada")
	if r.hull:
		var hull_mesh: MeshInstance3D = r.hull.exterior.get_node("Carvel")
		var bounds := hull_mesh.get_aabb()
		_check(bounds.position.z < -Plans.half(level).y and bounds.end.z > Plans.half(level).y, "casco cobre proa e popa")
		_check(not r.mast.get_node("Sail").is_visible_in_tree() and not r.mast.get_node("Pole").is_visible_in_tree(),"sem sobreposição do mastro da jangada")
		_check(r.hull.furled_cloth.is_visible_in_tree() and not r.hull.raised_cloth.get_node("Sheets").is_visible_in_tree(), "velas recolhidas no estaleiro")
		r.mast.toggle_sail()
		_check(r.hull.raised_cloth.get_node("Sheets").is_visible_in_tree() and not r.hull.furled_cloth.visible, "pano aberto em todos os mastros")
		r.mast.toggle_sail()
	for item in Plans.COSTS[level]:
		_check(before[item]-p.inventory[item]==Plans.COSTS[level][item],"custo de "+item)
	_check(r.is_player_on_deck(p) and r.is_player_on_raft(p),"novo convés sólido")
	_check(not r.can_add_deck_tile(Vector2i(0,-1)) and r.connected_extensions().is_empty(),"casco sem módulos avulsos")
	_check(Plans.half(level).x > Plans.half(level-1).x and Plans.half(level).y > Plans.half(level-1).y and r.deck_height() > Plans.HEIGHTS[level-1],"crescimento nos três eixos")


func _moor_and_steer() -> void:
	var v = current_scene.sea_floor.villages[0]
	r.global_transform = v.global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(6.91,-.05,22))
	p.global_position = r.to_global(Vector3(Plans.half(3).x-.47,r.deck_height()+.04,0))
	current_scene.sea_floor.update_exploration(p.global_position,1.0)
	for i in 12:
		await physics_frame
	_check(not r._hits_shore(r.global_position,0),"calado no cais")
	_aim(r.to_local(v.to_global(Vector3(.94,.15,22))))
	_check(p._current_interactable==v.pier,"mira do navio no cais")
	v.pier.interact(p)
	_check(r.moored_at==v.pier,"amarras alcançam o novo convés")
	r.release_mooring()
	p.global_position = r.helm.to_global(r.helm.PILOT_OFFSET)+Vector3.UP*.04
	for i in 10:
		await physics_frame
	_aim(r.helm.position+Vector3.UP*1.07)
	_check(p._can_use_helm() and p._current_interactable==r.helm,"timão acessível no brigue")
	r.mast.toggle_sail()
	var from: Vector3 = r.global_position
	for i in 24:
		await physics_frame
	_check(from.distance_to(r.global_position) > .1 and r.is_player_on_deck(p),"vela move o brigue ao longo do cais")
	r.mast.toggle_sail()


func _run() -> void:
	var world = load(Flow.WORLD).instantiate()
	world.voyages = Slots.new(folder)
	world.get_node("SeaFloor").world_seed = 739
	change_scene_to_node(world)
	await _settle()
	r.mast.repair()
	r.helm.install()
	p.receive_resources({"wood":200,"fiber":64,"copper_ingot":15,"tin_ingot":10},"")
	_check(Yard.upgrade(p,1).is_empty() and p.inventory.wood==200,"sem custo antes do limite")
	for cell in [Vector2i(-1,0),Vector2i(2,0),Vector2i(2,1),Vector2i(3,1)]:
		_check(r.add_deck_tile(cell),"encaixe de módulo")
	_check(not r.add_deck_tile(Vector2i(-1,1)) and not p.can_make_module(),"bloqueia o quinto")
	var outlier = Furniture.attach(r.placed_structures,"chest",r.tile_center(Vector2i(3,1)),0)
	outlier.store("gold",1201)
	var bed = Furniture.attach(r.placed_structures,"bed",Vector3(1.06,.2,-1),0)
	r.mast.toggle_sail()
	_check(Yard.upgrade(p,1).is_empty() and p.inventory.wood==200,"vela impede conversão em movimento")
	r.mast.toggle_sail()
	await _upgrade(1)
	if r.tier == 0:
		quit(1)
		return
	_check(is_instance_valid(bed) and is_equal_approx(bed.position.y,r.deck_height()) and r.get_node("StarterChest").item_count("canteen")==1,"mobília e baú original")
	_check(p.inventory.chest==1 and p.packed.stacks.has("chest"),"móvel externo na mochila")
	_check(not r.is_valid_structure_placement(Vector3(Plans.LANDING.x,Plans.HOLD_Y,Plans.LANDING.y)),"saída protegida")
	await _passage(true)
	_check(Yard.upgrade(p,2).is_empty(),"não alterar o teto de dentro")
	p._assign_hotbar_item("chest",0)
	_aim(Vector3(.65,Plans.HOLD_Y,1.91))
	p._try_place_equipped_item("chest")
	var cargo = Furniture.on_support(r.placed_structures).back()
	_check(is_equal_approx(cargo.position.y,Plans.HOLD_Y) and cargo.item_count("gold")==1201,"recolocação no porão com carga")
	_check(r.is_valid_structure_placement(Vector3(.65,r.deck_height(),1.91)),"pisos independentes")
	p._select_hotbar_slot(5)
	var rel: Vector3 = r.to_local(p.global_position)
	r.linear_velocity_xz = Vector3(1.8,0,0)
	r.angular_velocity_y = .36
	for k in 13:
		await physics_frame
	_check(r.to_local(p.global_position).distance_to(rel)<.05,"acompanha curva no porão")
	r.linear_velocity_xz = Vector3.ZERO
	r.angular_velocity_y = 0
	_check(current_scene.save_voyage()==OK and current_scene.load_voyage()==OK,"salvar e continuar")
	await _settle()
	_check(r.tier==1 and r.in_hold(p) and not p.is_swimming,"carrega dentro do porão")
	_check(Furniture.on_support(r.placed_structures).back().item_count("gold")==1201,"carga preservada")
	await _passage(false)
	await _upgrade(2)
	var wood: int = p.inventory.wood
	_check(Yard.upgrade(p,3).is_empty() and p.inventory.wood==wood,"sem ferro, sem cobrança")
	p.receive_resources({"iron_ingot":4},"")
	await _upgrade(3)
	_check(Yard.upgrade(p,4).is_empty() and r.tier==Plans.LAST,"limite final")
	_check(Furniture.on_support(r.placed_structures).size()==5,"um baú novo por nível")
	p.global_position = r.to_global(Vector3(Plans.half(3).x+.48,-1.55,0))
	p.velocity = Vector3.ZERO
	_aim(Vector3(0,0,0))
	p._try_auto_board(Vector2.UP)
	_check(p.is_boarding,"pega a escada externa")
	for k in 105:
		await physics_frame
	_check(r.is_player_on_deck(p) and not r.in_hold(p),"retorno da água")
	await _moor_and_steer()
	var path: String = current_scene.voyages.path_for(1)
	var file := preload("res://scripts/world/voyage_file.gd")
	var data := file.read(path)
	data.raft.tier = Plans.LAST+1
	_check(file.write(path,data)!=OK and file.read(path).raft.tier==1,"nível inválido não substitui uma viagem")
	# Version 10 allowed long strings of modules. Keep the whole support graph.
	data.version = 10
	data.raft.erase("tier")
	data.raft.tiles = [[2,1,100],[3,1,100],[4,1,75],[5,1,50],[6,1,25]]
	data.raft.furniture = [{"item":"bed","pos":[11.55,.2,1.05],"yaw":0}]
	data.player.pos = [0,1,0]
	var payload := JSON.stringify(data,"",true,true)
	var legacy := FileAccess.open(path,FileAccess.WRITE)
	legacy.store_string(JSON.stringify({"payload":payload,"checksum":payload.sha256_text()}))
	legacy.close()
	_check(current_scene.load_voyage()==OK,"abrir versão 10 sem porte")
	await _settle()
	_check(r.tier==0 and r.module_count()==5 and r._deck_cells[Vector2i(6,1)].hp==25,"mantém cinco extensões antigas e seus danos")
	_check(Furniture.on_support(r.placed_structures).size()==1 and not r.can_add_deck_tile(Vector2i(7,1)),"preserva a cama sem ampliar o limite")
	for dir in [path,path+".bak",path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Estaleiro e porão — %d verificações, %d falhas" % [checks,failures])
	quit(1 if failures else 0)
