extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const File := preload("res://scripts/world/voyage_file.gd")
const CENTER := Vector3(24, 6, 24)
const CELL := Vector2i(240, 240)
var floor_piece
var folder := "user://test_furniture_%d" % Time.get_ticks_usec()
var checks := 0
var errors := 0
var p
var builder


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ",note," / ",builder.prompt)
		errors += 1


func _settle() -> void:
	await scene_changed
	for frame in 12:
		await physics_frame
	p = current_scene.player
	p.set_physics_process(false)
	builder = p.building


func _stand(at: Vector3) -> void:
	p.global_position = at + Vector3.UP*0.02
	p.velocity = Vector3.DOWN*3
	p.move_and_slide()
	p._update_water_state()


func _aim(point: Vector3) -> void:
	var delta: Vector3 = point - p.camera.global_position
	p.rotation.y = atan2(-delta.x,-delta.z)
	p.head.rotation.x = atan2(delta.y,Vector2(delta.x,delta.z).length())
	p.interaction_ray.force_raycast_update()
	p.fruit_ray.force_raycast_update()
	p._update_interaction_target()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	p._unhandled_input(event)


func _place(id: String, offset: Vector3) -> Node3D:
	p._assign_hotbar_item(id, 0)
	_aim(CENTER+offset)
	p._update_placement_preview()
	_check(p.placement_preview.visible and p._placement_valid and p._placement_floor == floor_piece, "prévia de "+id)
	var before: int = p.inventory[id]
	_press("primary")
	_check(p.inventory[id] == before-1, "consumo de "+id)
	for node in Furniture.on_support(floor_piece):
		if node.get_meta("item_id") == id:
			return node
	return null


func _use(node: Node3D) -> void:
	var y: float = p.PLACEABLE_SIZES[node.get_meta("item_id")].y * 0.43
	_aim(node.global_position+Vector3.UP*y)
	_check(p._current_interactable == node, "mira em "+node.name)
	_press("interact")


func _run() -> void:
	seed(742)
	Flow.embark(self,load(Flow.WORLD),folder)
	await _settle()
	var deck_chest = p.build_fixture("chest", Vector3(1.2, 0.2, -0.4), 0.0)
	deck_chest.store("fiber", 7)
	p.receive_resources({"chest":2, "bed":1, "campfire":1, "furnace":1, "coal":1, "copper":1,
		"stone":2, "fish":1, "wood":12, "copper_hammer":1, "distiller":1, "axe":1, "deck_tile":1},"")
	floor_piece = builder._spawn("floor", CELL, CENTER.y, 0)
	var second = builder._spawn("floor", CELL+Vector2i.RIGHT*32, CENTER.y, 0)
	builder._spawn("door",second.point+Vector2i.DOWN*16, CENTER.y, 0)
	await physics_frame

	_stand(second.position+Vector3.FORWARD)
	p._assign_hotbar_item("chest",0)
	_aim(second.position+Vector3.BACK*1.1)
	p._update_placement_preview()
	_check(p.placement_preview.visible and not p._placement_valid and "porta" in p._placement_reason, "porta reservada")
	_press("primary")
	_check(p.inventory.chest == 2, "tentativa bloqueada não gasta")
	_stand(CENTER+Vector3(-0.75,0,1.1))
	p._assign_hotbar_item("deck_tile",0)
	_aim(CENTER)
	_press("primary")
	_check(not p.placement_preview.visible and p.inventory.deck_tile == 1, "sem convés em terra")
	var bed := _place("bed",Vector3(-1.31,0,-0.44))
	_stand(CENTER+Vector3(0.52,0,0.43))
	var chest := _place("chest",Vector3(0.94,0,-1.24))
	await physics_frame
	if not bed or not chest:
		quit(1)
		return
	_check(bed.position.x >= -0.96 and chest.position.z >= -1.1, "margem interna para paredes")
	p._assign_hotbar_item("chest",0)
	_aim(chest.global_position+Vector3.UP*0.25)
	_press("primary")
	_check(not p._placement_valid and p.inventory.chest == 1, "impede empilhar móveis")
	_use(chest)
	_check(p.chest_menu.visible, "abre o primeiro baú mesmo com um segundo equipado")
	p._close_all_submenus()
	_stand(CENTER+Vector3(0,0,0.04))
	var fire := _place("campfire",Vector3(0.94,0,-0.19))
	var furnace := _place("furnace",Vector3(0.94,0,1.02))
	if not fire or not furnace:
		quit(1)
		return
	await physics_frame
	_check(Furniture.on_support(floor_piece).size() == 4, "quatro objetos na mesma fundação")
	p._assign_hotbar_item("copper_hammer",0)
	builder.choose("door")
	_aim(CENTER+Vector3.FORWARD*1.45)
	builder.tick()
	_check("porta" in builder.prompt and not builder.prompt.begins_with("[Clique"), "porta nova respeita móveis existentes")
	builder.choose("upgrade")
	_aim(CENTER+Vector3(0,0,-0.91))
	_press("primary")
	builder.tick()
	p._advance_tool_swing(0.7)
	builder.cancel()
	_check(floor_piece.tier == 1 and bed.get_parent() == floor_piece, "melhoria mantém mobília")
	current_scene.day_night.time_of_day = 22
	current_scene.day_night.advance(0)
	p.health = 55
	_use(bed)
	_check(not current_scene.day_night.is_night and p.health == 85, "descanso em terra")
	p._wear_tool("axe")
	_use(chest)
	_check(p.chest_menu.visible, "abre baú terrestre")
	p._transfer_chest_item("axe",true,true)
	p._close_all_submenus()
	_check(chest.item_count("axe")==1 and p.inventory.axe==0, "guarda ferramenta")
	p._assign_hotbar_item("distiller",0)
	_use(fire)
	p._assign_hotbar_item("fish",0)
	_use(fire)
	p._advance_ignition(1.2)
	_check(fire.is_lit() and fire._still != null, "acende com pedras e instala destilador")
	_use(fire)
	fire._advance_cooking(1.5)
	p._assign_hotbar_item("copper",0)
	_use(furnace)
	furnace._physics_process(2.5)
	_check(furnace.metal == "copper" and p.inventory.coal==0 and p.inventory.copper==0, "inicia fundição")
	_aim(CENTER+Vector3.UP*5)
	furnace._physics_process(1.0)
	fire.interact(p)
	_check(not p.can_use_fixture(furnace) and not p.can_use_fixture(fire), "sem uso fora da mira")

	if current_scene.save_voyage() != OK or current_scene.load_voyage() != OK:
		_check(false, "salva e recarrega")
		quit(1)
		return
	await _settle()
	floor_piece = builder.pieces[Rules.key(CELL,0)]
	var items := {}
	for node in Furniture.on_support(floor_piece):
		items[node.get_meta("item_id")] = node
	_check(items.size()==4 and floor_piece.tier==1, "restaura quatro móveis no piso correto")
	if items.size()!=4:
		quit(1)
		return
	_check(items.chest.item_count("axe")==1 and items.chest.wear.current("axe")==59, "preserva desgaste no baú")
	_check(p.raft.placed_structures.get_child_count()==1 and p.raft.placed_structures.get_child(0).item_count("fiber")==7, "baú da jangada independente")
	_check(items.campfire._still != null and items.campfire._food == "fish" and items.campfire._cook_left > 3 and items.campfire._cook_left <= 3.5, "retoma cozimento")
	_check(items.furnace.metal == "copper" and items.furnace.remaining > 6 and items.furnace.remaining <= 6.5, "retoma fundição")
	items.furnace._physics_process(9)
	items.campfire._advance_cooking(5)
	_use(items.furnace)
	_use(items.campfire)
	_check(p.inventory.cooked_fish == 1 and p.inventory.copper_ingot == 1, "recolhe peixe e barra após carregar")
	floor_piece.receive_weapon_hit(500,p)
	_check(p.inventory.axe==1 and p.wear.current("axe")==59 and p.inventory.chest==2, "recupera baú e carga uma vez")
	_check(p.inventory.bed==1 and p.inventory.furnace==1 and p.inventory.campfire==1 and p.inventory.distiller==1, "sem móveis flutuantes")
	_check(p.inventory.cooked_fish==1 and p.inventory.copper_ingot==1, "sem duplicação de produto")
	var legacy: Dictionary = builder.pieces[Rules.key(CELL+Vector2i.RIGHT*32,0)].record()
	builder.restore([legacy])
	_check(builder.pieces.size() == 1 and Furniture.on_support(builder.pieces.values()[0]).is_empty(), "fundação anterior sem campo de mobília")
	_check(not File._valid_furniture([{"item":"chest","pos":[0,0,0],"yaw":0}]), "recusa carga incompleta")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path,path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Mobília: %d verificações, %d falhas" % [checks,errors])
	quit(1 if errors else 0)
