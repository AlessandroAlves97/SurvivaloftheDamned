extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Market := preload("res://scripts/items/market.gd")
const Combat := preload("res://scripts/items/survival_combat.gd")
var folder := "user://test_raids_%d" % Time.get_ticks_usec()
var checks := 0
var failures := 0
var p
var raids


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
	p.set_physics_process(false)
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()
	raids = current_scene.pirates
	raids.set_physics_process(false)
	for npc in get_nodes_in_group("pirate"):
		npc.set_physics_process(false)
	await physics_frame
	await physics_frame


func _aim(point: Vector3) -> void:
	var dir: Vector3 = point - p.camera.global_position
	p.rotation.y = atan2(-dir.x,-dir.z)
	p.head.rotation.x = atan2(dir.y,Vector2(dir.x,dir.z).length())
	p.interaction_ray.force_raycast_update()
	p._update_water_state()
	p._update_interaction_target()


func _money() -> void:
	p.receive_resources({"gold":2158},"")
	var inv = p.inventory_menu
	p._open_inventory_menu()
	_check(inv._hotbar_slots[0].units == 999 and inv._bag_slots[0].units == 999 and inv._bag_slots[1].units == 160,"pilhas limitadas")
	inv._bag_slots[1].secondary_pressed.emit("gold")
	_check(p.inventory.gold == 1998 and get_nodes_in_group("loose_loot").size()==1,"largar pilha parcial")
	p._close_all_submenus()
	await physics_frame
	var bag = get_first_node_in_group("loose_loot")
	_aim(bag.global_position+Vector3.UP*.13)
	bag.interact(p)
	_check(p.inventory.gold == 2158,"recuperar moedas")
	var chest = p.raft.get_node("StarterChest")
	p.global_position = chest.global_position + p.raft.global_basis.z*1.23
	_aim(chest.global_position + Vector3.UP*.25)
	var n: int = chest.used_capacity()
	p.open_chest_ui(chest)
	p.chest_menu._bag_slots[2].pressed.emit()
	p.chest_menu._deposit_one.pressed.emit()
	_check(p.chest_menu.stack_size(true)==159,"a pilha selecionada acompanha retiradas individuais")
	p.chest_menu._deposit_stack.pressed.emit()
	_check(chest.item_count("gold") == 160 and chest.used_capacity()==n+1,"mover a pilha parcial para o baú")
	p.chest_menu._bag_slots[0].storage_double_clicked.emit("gold")
	_check(chest.item_count("gold") == 1159 and chest.used_capacity()==n+2,"ocupa dois espaços")
	p.chest_menu._chest_slots[0].storage_double_clicked.emit("gold")
	p.chest_menu._chest_slots[0].storage_double_clicked.emit("gold")
	_check(chest.item_count("gold")==0 and p.inventory.gold == 2158,"retirar sem duplicar")
	p._close_all_submenus()
	var bank = current_scene.sea_floor.villages[0].get_node("lodge/Bank")
	p.global_position = bank.to_global(Vector3(0,.02,1.7))
	current_scene.sea_floor.update_exploration(p.global_position,1.0)
	_aim(bank.to_global(Vector3(0,.9,0)))
	bank.interact(p)
	var menu = p.trade_menu
	_check(menu.visible and menu._bank.visible,"acesso ao Banco")
	menu._amount.value = 2158
	menu._deposit.pressed.emit()
	_check(p.gold == 2158 and p.inventory.gold == 0 and not "gold" in p.hotbar,"depositar tudo")
	menu._amount.value = 3
	menu._withdraw.pressed.emit()
	_check(p.gold == 2155 and p.inventory.gold == 3 and "gold" in p.hotbar,"saque parcial")
	p._close_all_submenus()
	_check(not Market.bank(p,false,3000) and not Market.bank(p,true,-1),"saque ou depósito inválido")
	_check(Market.exchange(p,false,true,"apple",1) and p.gold==2154 and p.inventory.gold==0,"pagar primeiro com moedas")
	_check(Market.exchange(p,false,false,"apple",1) and p.gold==2154 and p.inventory.gold==2,"receber moedas")
	p.take_damage(500,"teste")
	p._respawn_player()
	_check(p.gold==2154 and p.inventory.gold==0,"morte e depósito")
	await process_frame
	_check(get_nodes_in_group("loose_loot").size()==1,"moedas da morte ficam no mundo")


func _crew_attacks(ship) -> void:
	var gunner
	var fighter
	for npc in ship.crew:
		npc.set_physics_process(false)
		npc.position = Vector3(-1.2,.03,-3.3)
		if npc.gun:
			gunner = npc
		else:
			fighter = npc
	p.global_position = ship.to_global(Vector3(.1,.04,1.5))
	gunner.position = Vector3(.1,.04,-.8)
	fighter.position = Vector3(-1.4,.04,1.5)
	await physics_frame
	var life: float = p.health
	gunner._aim = p.camera.global_position - Vector3.UP*.22
	gunner._strike(2.3)
	_check(p.health == life-14,"tiro com linha de visão")
	gunner._aim += Vector3.RIGHT*2
	gunner._strike(2.3)
	_check(p.health == life-14,"desviar do disparo")
	fighter._strike(1.5)
	_check(p.health == life-30,"espada do pirata")
	gunner._record.prize = true
	fighter._record.prize = true
	var count := get_nodes_in_group("loose_loot").size()
	for npc in [gunner,fighter]:
		npc.receive_weapon_hit(500,p)
		npc.receive_weapon_hit(500,p)
	var bags := get_nodes_in_group("loose_loot")
	_check(bags.size()==count+2 and bags[-2].items.has("pistol") and bags[-2].items.ammo == 3 and bags[-1].items.has("iron_sword"),"saque único de cada arma")


func _run() -> void:
	var world = load(Flow.WORLD).instantiate()
	world.voyages = Slots.new(folder)
	world.get_node("SeaFloor").world_seed = 739
	change_scene_to_node(world)
	await _settle()
	await _money()
	_check(raids.sites.size()==4 and raids.records[0].island!=raids.records[1].island,"acampamentos distintos")
	var ship = raids.sites[2]
	var start: Vector3 = ship.position
	raids._physics_process(.5)
	_check(start.distance_to(ship.position)>.3,"navio em movimento")
	p.global_position=ship.to_global(Vector3(2.68,-1.95,0))
	raids._physics_process(.51)
	await physics_frame
	_aim(ship.to_global(Vector3(0,.15,0)))
	p._try_auto_board(Vector2.UP)
	_check(p.is_boarding and p._boarding_support==ship,"abordagem pela escada")
	for i in 70:
		if p.is_boarding:
			p._move_through_boarding(.02)
	_check(absf(ship.to_local(p.global_position).x)<1.9 and p.global_position.y > .8,"chegou ao convés")
	p.velocity=Vector3.ZERO
	p.receive_resources({"pistol":1,"ammo":3,"tin_sword":1,"iron_sword":1},"")
	p._assign_hotbar_item("pistol",0)
	p._select_hotbar_slot(0)
	var enemy = ship.crew[0]
	enemy.position = Vector3(-1,.04,0)
	_aim(enemy.global_position+Vector3.UP*1.2)
	await physics_frame
	p._start_swing("pistol")
	p._advance_tool_swing(.51)
	_check(enemy.vitals.current==enemy.vitals.maximum-64 and p.inventory.ammo==2,"disparo com consumo")
	_check(Combat.MELEE.iron_sword.y>Combat.MELEE.tin_sword.y,"dano das espadas")
	var chest = ship.chests[0]
	_check(ship.chests.size() in [1,2,3] and not chest.can_take_tool_hit("axe"),"baús protegidos")
	p.global_position=chest.global_position-ship.global_basis.z*1.19
	_aim(chest.global_position+Vector3.UP*.2)
	p.open_chest_ui(chest)
	_check(p.chest_menu.visible,"saquear no convés")
	var coins: int = chest.item_count("gold")
	p._transfer_chest_item("gold",false,false)
	p._transfer_chest_item("gold",true,false)
	p._close_all_submenus()
	_check(p.inventory.gold==1 and chest.item_count("gold")==coins-1,"saque sem depósito")
	var hp: float = enemy.vitals.current
	var old: int = raids.records[0].island
	for npc in raids.sites[0].crew:
		npc.receive_weapon_hit(500,p)
	raids._physics_process(.5)
	_check(not raids.sites.has(0) and raids.records[0].wait==600,"intervalo da incursão")
	_check(current_scene.save_voyage() == OK and current_scene.load_voyage()==OK,"salvar e continuar")
	await _settle()
	ship = raids.sites[2]
	_check(p.inventory.gold==1 and p.gold==2154 and get_nodes_in_group("loose_loot").size()>=3,"saque e banco persistem")
	_check(ship.crew[0].vitals.current==hp and ship.chests[0].item_count("gold")==coins-1,"tripulação e carga persistem")
	_check(not raids.sites.has(0),"recarga não recria os piratas")
	raids._physics_process(601)
	_check(raids.sites.has(0) and raids.records[0].island != old,"novo acampamento em outra ilha")
	await _crew_attacks(ship)
	p.global_position = Vector3(0,1,0)
	raids._physics_process(.5)
	_check(raids.sites.has(2),"saque parcial preserva navio")
	for c in ship.chests:
		for id in c.contents():
			c.withdraw(id,999)
	p.global_position = ship.to_global(Vector3(1,.04,.2))
	raids._physics_process(.5)
	_check(raids.sites.has(2),"desembarque seguro após o último baú")
	p.global_position = Vector3(0,1,0)
	raids._physics_process(.5)
	_check(not raids.sites.has(2) and raids.records[2].wait==900,"saque completo encerra o evento")
	raids._physics_process(901)
	_check(raids.sites.has(2) and raids.sites[2].position.distance_to(start)>25,"nova patrulha em outro lugar")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path,path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Piratas e banco — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
