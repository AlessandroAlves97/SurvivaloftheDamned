extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const CENTER := Vector3(24,6,24)
var folder := "user://test_bases_%d" % Time.get_ticks_usec()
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


func _build(id: String, at: Vector3) -> void:
	builder.choose(id)
	_aim(at)
	_press("primary")
	builder.tick()
	p._advance_tool_swing(0.7)


func _run() -> void:
	seed(739)
	Flow.embark(self,load(Flow.WORLD),folder)
	await _settle()
	p.receive_resources({"copper_hammer":1, "wood":60, "fiber":32, "stone":8}, "")
	p._assign_hotbar_item("copper_hammer",0)
	_press("secondary")
	_check(builder.menu.visible,"menu do martelo")
	builder.menu.chosen.emit("floor")
	_check(builder.mode == "floor" and not builder.menu.visible,"escolha da peça")
	builder.pending = true
	builder.tick()
	_check(builder.pieces.is_empty() and p.inventory.wood == 60,"convés não suporta base")
	_press("ui_cancel")
	_check(builder.mode == "" and not paused,"Esc cancela prévia")

	# Flat patch in isolation from random vegetation, using the real placement rays.
	var pad := StaticBody3D.new()
	pad.add_to_group("island_ground")
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = Vector3(18,1,18)
	pad.position = CENTER-Vector3.UP*0.5
	pad.add_child(collision)
	current_scene.add_child(pad)
	await physics_frame
	_stand(CENTER+Vector3.BACK)
	_build("floor",CENTER)
	_check(builder.pieces.is_empty() and p.inventory.wood == 60,"não constrói sobre jogador")
	_stand(CENTER+Vector3.BACK*3.2)
	var shrub := Node3D.new()
	shrub.position = CENTER
	shrub.add_to_group("saplings")
	current_scene.add_child(shrub)
	_build("floor",CENTER)
	_check(builder.pieces.is_empty() and p.inventory.wood == 60,"protege mudas em crescimento")
	shrub.free()
	var uses: int = p.wear.current("copper_hammer")
	_build("floor",CENTER)
	var cell := Rules.point_at(CENTER)
	var first = builder.pieces.get(Rules.key(cell,0))
	_check(first != null and p.inventory.wood == 55 and p.inventory.fiber == 30,"fundação e custo")
	if not first:
		quit(1)
		return
	_check(p.wear.current("copper_hammer") == uses-1 and first.hp == 100,"golpe visual sem dano")
	var top: Vector3 = first.global_position
	_build("roof",top)
	_check(builder.pieces.size() == 1,"telhado exige apoio")
	_build("floor",top+Vector3.RIGHT*1.4)
	_check(builder.pieces.has(Rules.key(cell+Vector2i.RIGHT*32,0)),"extensão alinhada")
	await physics_frame
	var population = current_scene.sea_floor._terrain._island_population
	_check(not population._vacant(CENTER,0.37,4.5),"sem regeneração dentro da fundação")
	_build("window",top+Vector3.RIGHT*1.4)
	_build("wall",top+Vector3.RIGHT*1.4)
	_check(builder.pieces.size() == 3 and p.inventory.wood == 46,"borda única")
	_build("wall",top+Vector3.FORWARD*1.4)
	_build("wall",top+Vector3.LEFT*1.4)
	_build("door",top+Vector3.BACK*1.4)
	var door_key := Rules.key(cell+Vector2i.DOWN*16,1)
	var door = builder.pieces.get(door_key)
	_check(door != null and builder.pieces.size() == 6,"paredes e porta")
	if not door:
		quit(1)
		return
	var knob: Vector3 = door.position+Vector3.UP
	_build("roof",knob)
	_check(builder.pieces.has(Rules.key(cell,2)),"telhado pela parede")
	for grade in [1,2]:
		_build("upgrade",knob)
		_check(door.tier == grade and door.hp == Rules.HEALTH[grade],"melhoria por material")
	_build("upgrade",knob)
	_check(door.tier == 2 and p.inventory.stone == 0 and builder.prompt.begins_with("Falta"),"bloqueia sem barras")
	p.receive_resources({"iron_ingot":5},"")
	_build("upgrade",knob)
	_build("upgrade",knob)
	_check(door.tier == 3 and p.inventory.iron_ingot == 1,"ferro é o último nível")
	_press("ui_cancel")
	_aim(knob)
	_press("primary")
	p._advance_tool_swing(0.61)
	_check(door.hp == 720 and first.hp == 100,"martelo remove um quarto da vida da porta de ferro")
	_press("interact")
	for frame in 21:
		await physics_frame
	p.interaction_ray.force_raycast_update()
	_check(door.swing != 0 and p.interaction_ray.get_collider() != door,"vão da porta aberto")
	_check(door._steps.visible and not door._ramp.disabled, "degraus na porta externa")
	for frame in 39:
		p.velocity = Vector3(0,-1,-4)
		p.move_and_slide()
		await physics_frame
	_check(p.global_position.z < top.z+1.0 and p.global_position.y >= top.y-0.01,"sobe pela porta sem pular")
	_stand(CENTER+Vector3.BACK*3.2)
	_aim(knob+Vector3.RIGHT)
	_press("interact")
	for frame in 21:
		await physics_frame
	_aim(knob)
	_check(door.swing == 0 and p.interaction_ray.get_collider() == door,"fechar no batente")
	_press("interact")
	_stand(CENTER+Vector3.BACK*6.3)
	_build("floor",CENTER+Vector3.BACK*3.2)
	var porch = builder.pieces.get(Rules.key(cell+Vector2i.DOWN*32,0))
	_check(porch != null and not door._steps.visible and door._ramp.disabled,"piso novo substitui degraus")
	if porch:
		porch.receive_weapon_hit(100,p)
		_check(door._steps.visible and not door._ramp.disabled,"volta a ser porta externa")
	p._select_hotbar_slot(1)
	_check(builder.mode.is_empty() and not builder.ghost.visible,"troca de ferramenta cancela obra")
	var data: Array = builder.snapshot()
	_check(Rules.valid_save(data) and not Rules.valid_save(data+[data[0]]),"validação de duplicatas")
	var expected: int = builder.pieces.size()
	p.global_position = p.raft.global_position + Vector3.UP*1.5
	if current_scene.save_voyage() != OK or current_scene.load_voyage() != OK:
		_check(false,"save e leitura da viagem")
		quit(1)
		return
	await _settle()
	door = builder.pieces.get(door_key)
	_check(builder.pieces.size() == expected and door != null and door.tier == 3 and door.hp == 720 and door.swing != 0,"restaura peças, vida e abertura")
	first = builder.pieces.get(Rules.key(cell,0))
	if first:
		first.receive_weapon_hit(100,p)
	_check(builder.pieces.size() == 2 and builder.pieces.has(Rules.key(cell+Vector2i.RIGHT*16,1)),"queda preserva parede comum")
	var second := cell+Vector2i.RIGHT*32
	var window = builder.pieces.get(Rules.key(cell+Vector2i.RIGHT*16,1))
	if window:
		builder._spawn("roof",second,top.y,0)
		window.receive_weapon_hit(100,p)
		_check(not builder.pieces.has(Rules.key(second,2)) and builder.pieces.size() == 1,"cobertura sem laterais cai")
		p._assign_hotbar_item("copper_hammer",0)
		p._select_hotbar_slot(0)
		p.wear.stacks.copper_hammer = [1]
		_stand(top+Vector3.RIGHT*3.2)
		_build("wall",top+Vector3.RIGHT*3.2+Vector3.FORWARD*1.42)
		_check(p.inventory.copper_hammer == 0 and builder.mode == "" and builder.pieces.size() == 2,"último uso conclui a obra antes de quebrar")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path,path.get_base_dir(),folder.path_join("viagens"),folder]:
		DirAccess.remove_absolute(dir)
	print("Bases: %d verificações, %d falhas" % [checks,errors])
	quit(1 if errors else 0)
