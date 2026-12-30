extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Save := preload("res://scripts/world/voyage_file.gd")
const Market := preload("res://scripts/items/market.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")

var folder := "user://test_trade_%d" % Time.get_ticks_usec()
var checks := 0
var failures := 0
var p


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ", note)
		failures += 1


func _visit(seller: Node3D) -> void:
	p.global_position = seller.to_global(Vector3(0,-.06,2.75))
	p.velocity = Vector3.ZERO
	current_scene.sea_floor.update_exploration(p.global_position,1.0)
	for frame in 6:
		await physics_frame
	var dir: Vector3 = seller.to_global(Vector3(0,1.49,0)) - p.camera.global_position
	p.rotation.y = atan2(-dir.x,-dir.z)
	p.head.rotation.x = atan2(dir.y,Vector2(dir.x,dir.z).length())
	p.interaction_ray.force_raycast_update()
	p._update_interaction_target()
	_check(p._current_interactable == seller,"mira no vendedor")
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	p._unhandled_input(event)
	for frame in 4:
		await process_frame
	_check(p.trade_menu.visible and p.trade_menu.merchant == seller and not p.camera.current,"interação abre o balcão")
	_check(p.trade_menu._panel.size.y < 590,"altura do primeiro painel")


func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = point
	root.push_input(move, true)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _choose(id: String) -> void:
	for slot in p.trade_menu._grid.get_children():
		if slot.item_id == id:
			_click(slot)
			return
	_check(false,"oferta ausente " + id)


func _check_file(state: Dictionary) -> void:
	var path := folder.path_join("test.json")
	state.version = 8
	state.player.erase("gold")
	for value in [null,-1,2.5,"1",Market.MAX_GOLD+1]:
		if value != null:
			state.player.gold = value
		var payload := JSON.stringify(state)
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify({"payload":payload,"checksum":payload.sha256_text()}))
		file.close()
		var decoded := Save._read(path)
		if value == null:
			_check(not decoded.is_empty() and decoded.player.gold == 0,"carteira de viagem antiga")
		else:
			_check(decoded.is_empty(),"rejeita saldo inválido")
	DirAccess.remove_absolute(path)


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1152,648)
	for smith in [false,true]:
		for sale in [false,true]:
			for id in Market.prices(smith,sale):
				_check(Catalog.ITEMS.has(id) and Market.prices(smith,sale)[id] > 0,"catálogo " + id)
				for other in [false,true]:
					if sale:
						_check(Market.prices(other,false).get(id,0) < Market.prices(smith,true)[id],"sem lucro por revenda " + id)
	var world = load(Flow.WORLD).instantiate()
	world.voyages = Slots.new(folder)
	world.get_node("SeaFloor").world_seed = 739
	change_scene_to_node(world)
	await scene_changed
	p = current_scene.player
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()
	var village = current_scene.sea_floor.villages[0]
	var rosa = village.get_node("provisions/Merchant")
	var bento = village.get_node("smithy/Merchant")
	var menu = p.trade_menu
	_check(get_nodes_in_group("merchant").size() == current_scene.sea_floor.villages.size()*2,"dois por vila")
	p.open_trade(rosa)
	_check(not menu.visible and p.gold == 0,"não é possível abrir de longe")
	p.receive_resources({"fish":6,"wood":2,"spear":2},"")
	p.wear.stacks.spear = [15]
	await _visit(rosa)
	_check(menu.buying and menu._confirm.disabled and not Market.exchange(p,false,true,"apple",1),"sem saldo")
	_check(p.inventory.apple == 0 and p.gold == 0,"compra rejeitada sem custo")
	for id in ["wood","spear","canteen","invalid"]:
		_check(not Market.exchange(p,false,false,id,1),"Rosa não aceita " + id)
	for amount in [-2,0,7,100]:
		_check(not Market.exchange(p,false,false,"fish",amount),"quantidade inválida")
	_check(p.inventory.fish == 6 and p.gold == 0,"venda rejeitada sem custo")
	_click(menu._sell)
	await process_frame
	await process_frame
	_choose("fish")
	_click(menu._maximum)
	await process_frame
	_check(menu.count == 6 and not menu._confirm.disabled,"pilha inteira")
	_click(menu._confirm)
	await process_frame
	_check(p.inventory.fish == 0 and not "fish" in p.hotbar and p.inventory.gold == 24 and menu._confirm.disabled,"venda pela interface")
	_click(menu._buy)
	await process_frame
	await process_frame
	_choose("apple")
	_click(menu._plus)
	await process_frame
	await process_frame
	_click(menu._confirm)
	await process_frame
	_check(p.inventory.gold == 16 and p.inventory.apple == 2 and "apple" in p.hotbar,"compra em lote e barra")
	for down: bool in [true, false]:
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = down
		root.push_input(esc,true)
	_check(not menu.visible and p.camera.current and p.first_person_rig.visible,"sair e devolver a câmera")
	menu.trade_requested.emit("apple",true,1)
	_check(p.inventory.gold == 16 and p.inventory.apple == 2,"não confirma com menu fechado")
	await _visit(bento)
	_click(menu._sell)
	await process_frame
	await process_frame
	_choose("spear")
	_check(Market.total(p,true,false,"spear",2) == 9,"pilha com durabilidades diferentes")
	_click(menu._confirm)
	await process_frame
	_check(p.inventory.gold == 18 and p.inventory.spear == 1 and p.wear.current("spear") == 45,"desgaste e ordem da pilha")
	_click(menu._confirm)
	await process_frame
	_check(p.inventory.gold == 25 and p.inventory.spear == 0 and not "spear" in p.hotbar,"paga o preço cheio da segunda lança")
	_click(menu._buy)
	await process_frame
	await process_frame
	_choose("axe")
	_check(Market.limit(p,true,true,"axe") == 1,"limite de ferramenta")
	_click(menu._confirm)
	await process_frame
	_check(p.inventory.axe == 1 and p.inventory.gold == 11 and menu._confirm.disabled,"machado comprado")
	_choose("wood")
	p.rotation.y += PI
	menu._confirm.pressed.emit()
	await process_frame
	_check(not menu.visible and p.inventory.wood == 2 and p.inventory.gold == 11,"revalida a mira antes da troca")
	p.inventory.gold = Market.MAX_CASH
	_check(not Market.exchange(p,true,false,"wood",1) and p.inventory.wood == 2,"protege contra estouro da carteira")
	_check(not Market.exchange(p,true,true,"axe",1) and p.inventory.gold == Market.MAX_CASH,"ferramenta única")
	p.inventory.gold = 11
	_check(Market.bank(p,true,7),"depósito")
	_check(current_scene.save_voyage() == OK,"salvar")
	_check_file(current_scene.voyages.read(1))
	p.gold = 0
	_check(current_scene.load_voyage() == OK,"carregar")
	await scene_changed
	p = current_scene.player
	for frame in 4:
		await physics_frame
	_check(p.inventory.gold == 4 and p.gold == 7 and p.inventory.apple == 2 and p.inventory.axe == 1,"saldo e compras persistem")
	p.take_damage(200,"Teste")
	p._respawn_player()
	_check(p.gold == 7 and p.inventory.gold == 0,"protege apenas o depósito ao renascer")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path,path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Comércio — %d verificações, %d falhas" % [checks,failures])
	quit(1 if failures else 0)
