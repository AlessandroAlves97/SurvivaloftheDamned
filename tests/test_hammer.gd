extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Save := preload("res://scripts/world/voyage_file.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const CENTER := Vector3(24, 6, 24)
const CELL := Vector2i(240, 240)
const EDGE := Vector2i(2, 0)
const TIP := Vector2i(3, 0)
const HAMMER := "copper_hammer"

var folder := "user://test_hammer_%d" % Time.get_ticks_usec()
var checks := 0
var failures := 0
var p
var raft


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		printerr("FALHA — ", note, " / ", p.interaction_label.text, " / ", p.feedback_label.text)
		failures += 1


func _settle() -> void:
	await scene_changed
	for frame in 12:
		await physics_frame
	p = current_scene.player
	p.set_physics_process(false)
	p.controls.path = folder.path_join("atalhos.cfg")
	p.controls.load_settings()
	raft = p.raft


func _stand(at: Vector3) -> void:
	p.global_position = at + Vector3.UP * 0.02
	p.velocity = Vector3.DOWN * 3
	p.move_and_slide()
	p._update_water_state()


func _aim(point: Vector3) -> void:
	var delta: Vector3 = point - p.camera.global_position
	p.rotation.y = atan2(-delta.x, -delta.z)
	p.head.rotation.x = atan2(delta.y, Vector2(delta.x, delta.z).length())
	p.interaction_ray.force_raycast_update()
	p.fruit_ray.force_raycast_update()
	p._update_interaction_target()


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	p._unhandled_input(event)


func _hit(action := "primary") -> void:
	_press(action)
	p._advance_tool_swing(0.65)


func _run() -> void:
	seed(739)
	Flow.embark(self, load(Flow.WORLD), folder)
	await _settle()
	p.receive_resources({HAMMER: 1, "wood": 6}, "")
	p._assign_hotbar_item(HAMMER, 0)
	var floor_piece = p.building._spawn("floor", CELL, CENTER.y, 0)
	var wall = p.building._spawn("wall", CELL + Vector2i.RIGHT * 16, CENTER.y, 1, 2)
	var roof = p.building._spawn("roof", CELL, CENTER.y, 0)
	await physics_frame
	_stand(CENTER + Vector3.BACK * 0.85)
	var floor_aim := CENTER + Vector3.FORWARD * 0.6
	var wall_aim := CENTER + Vector3(1.6, 1.2, 0.5)
	_aim(floor_aim)
	_hit("secondary")
	_check(p.building.menu.visible and p.inventory.wood == 6, "RMB em piso novo abre construção")
	p._close_all_submenus()
	_aim(floor_aim)
	var initial: int = p.wear.current(HAMMER)
	_press("primary")
	p._advance_tool_swing(0.2)
	_check(floor_piece.hp == 100 and p._swinging_tool == HAMMER, "só causa dano no contato")
	_aim(wall_aim)
	p._advance_tool_swing(0.45)
	_check(floor_piece.hp == 100 and wall.hp == 480 and p.wear.current(HAMMER) == initial, "desviar o golpe não atinge a outra peça")
	_aim(floor_aim)
	_hit()
	_aim(floor_aim)
	_check(floor_piece.hp == 75 and "Consertar" in p.interaction_label.text and "fibra" in p.interaction_label.text, "vida e preço após golpe")
	_hit("secondary")
	_check(floor_piece.hp == 75 and p.inventory.wood == 6 and p.wear.current(HAMMER) == initial - 1 and not p.building.menu.visible, "falta fibra, operação atômica")
	p.receive_resources({"fiber": 4, "stone": 8}, "")
	_press("secondary")
	p._advance_tool_swing(0.2)
	_check(p._swinging_tool == HAMMER and floor_piece.hp == 75 and p.inventory.fiber == 4, "animação antes do reparo")
	p._advance_tool_swing(0.45)
	_check(floor_piece.hp == 100 and p.inventory.wood == 5 and p.inventory.fiber == 3 and p.wear.current(HAMMER) == initial - 2, "conserto integral consome fração da receita")
	_aim(wall_aim)
	_hit()
	_hit()
	_check(wall.hp == 240, "dois golpes na pedra")
	_hit("secondary")
	_check(wall.hp == 480 and p.inventory.stone == 5 and p.inventory.wood == 5, "conserta pedra com pedra")
	_aim(CENTER + Vector3.UP * 4)
	_hit()
	_check(roof.hp == 75, "mira atinge telhado por baixo")
	_aim(wall_aim)
	for step in 3:
		_hit()
	_aim(wall_aim)
	_check("Último golpe" in p.interaction_label.text, "aviso antes de desmontar")
	_check(wall.hp == 120 and p.inventory.wood == 5, "sem devolução parcial antes de desmontar")
	_hit()
	_check(wall.is_queued_for_deletion() and roof.is_queued_for_deletion() and p.building.pieces.size() == 1, "última parede leva o telhado")
	_check(p.inventory.wood == 10 and p.inventory.fiber == 6 and p.inventory.stone == 9, "devolve graus anteriores e cobertura uma vez")
	var fire = p.build_fixture("campfire", Vector3(-0.9, 0, -0.6), 0, floor_piece)
	fire.restore({"food":"fish", "cook":4.5, "burn":35.0, "fuel":false, "still":true})
	_aim(floor_aim)
	for i in 4:
		_hit()
	_check(p.building.pieces.is_empty() and p.inventory.campfire == 1 and p.packed.stacks.campfire[0].still, "recolhe a fogueira com carga")
	_check(p.inventory.wood == 12 and p.inventory.fiber == 7, "materiais da fundação")
	var other = p.building._spawn("floor", CELL + Vector2i.UP * 32, CENTER.y, 0)
	other.receive_weapon_hit(100, p)
	_check(p.inventory.wood == 12 and p.inventory.fiber == 7, "combate comum não devolve materiais")
	raft.rotation.y = 0.61
	_check(raft.add_deck_tile(EDGE) and raft.add_deck_tile(TIP), "monta duas extensões")
	await physics_frame
	_stand(raft.to_global(Vector3(1.62, 0.2, -1.04)))
	var deck_aim: Vector3 = raft.to_global(Vector3(2.87, 0.2, -1.08))
	var edge = raft._deck_cells[EDGE]
	var before: int = p.wear.current(HAMMER)
	_aim(raft.to_global(Vector3(1.22, 0.2, -1.2)))
	_hit()
	_check(raft._deck_cells.size() == 6 and edge.hp == 100 and before == p.wear.current(HAMMER), "casco original protegido")
	_hit()
	_check(edge.hp == 100 and p.wear.current(HAMMER) == before, "nenhum desgaste no convés inicial")
	_aim(deck_aim)
	_check("Extensão" in p.interaction_label.text, "identifica colisor no convés girado")
	_hit()
	_check(edge.hp == 75 and raft._deck_cells[TIP].hp == 100, "dano por módulo")
	_hit("secondary")
	_check(edge.hp == 100 and p.inventory.wood == 11 and p.inventory.fiber == 6, "repara módulo")
	for i in 4:
		_hit()
	_check(edge.hp == 25 and raft._deck_cells.has(EDGE) and p.inventory.wood == 11 and p.wear.current(HAMMER) == before - 5, "evita soltar módulos ou cobrar golpe bloqueado")
	_check(raft.add_deck_tile(TIP+Vector2i.DOWN) and raft.add_deck_tile(EDGE+Vector2i.DOWN), "caminho alternativo")
	var chest = p.build_fixture("chest", Vector3(3.75, 0.2, -0.4), 0.0)
	chest.store("fiber", 9)
	await physics_frame
	_aim(deck_aim)
	_hit()
	_check(not raft._deck_cells.has(EDGE) and p.inventory.wood == 13 and p.inventory.fiber == 7, "recupera materiais da extensão apenas uma vez")
	_check(p.inventory.chest == 1 and p.packed.stacks.chest[0].items.fiber == 9 and Furniture.snapshot(raft.placed_structures).is_empty(), "recolhe baú sobre a emenda sem perder carga")
	await physics_frame
	_aim(deck_aim)
	_check(p.interaction_ray.get_collider() != raft and raft._rails.size() == 14 and raft._joints.size() == 3, "buraco navegável e bordas restauradas")
	_check(raft.can_add_deck_tile(EDGE) and raft.connected_extensions().size() == 3, "encaixe liberado e caminho preservado")
	_stand(raft.to_global(Vector3(1.65, 0.2, 1.1)))
	_aim(raft.to_global(Vector3(3.0, 0.2, 1.05)))
	_hit()
	_check(raft._deck_cells[EDGE + Vector2i.DOWN].hp == 75, "outro módulo danificado")
	_stand(raft.to_global(Vector3(0.0, 0.2, 0.5)))
	if current_scene.save_voyage() != OK or current_scene.load_voyage() != OK:
		_check(false, "salva e carrega")
		quit(1)
		return
	await _settle()
	_check(raft._deck_cells.has(TIP) and not raft._deck_cells.has(EDGE) and raft._deck_cells.size() == 7, "carrega em ordem de apoio")
	_check(raft._deck_cells[EDGE + Vector2i.DOWN].hp == 75 and raft._rails.size() == 14, "vida e amarras salvas")
	_check(p.packed.stacks.chest[0].items.fiber == 9 and p.inventory.chest == 1 and p.inventory.wood == 13, "carga e materiais sobreviveram à gravação")
	_check(raft.add_deck_tile(EDGE) and raft._rails.size() == 12 and raft._joints.size() == 6, "reconstrói sem duplicar juntas")
	await physics_frame
	_stand(raft.to_global(Vector3(1.62, 0.2, -1.04)))
	_aim(raft.to_global(Vector3(2.87, 0.2, -1.08)))
	var new_tile = raft._deck_cells[EDGE]
	_press("primary")
	p._select_hotbar_slot(1)
	p._advance_tool_swing(0.65)
	_check(new_tile.hp == 100, "trocar ferramenta cancela desmontagem")
	p._select_hotbar_slot(0)
	p.wear.stacks[HAMMER] = [2]
	_hit()
	_hit("secondary")
	_check(new_tile.hp == 100 and p.inventory[HAMMER] == 0, "último uso do martelo conclui o reparo")
	var legacy := [[2, 0]]
	_check(Save._load_tiles(legacy, 7) and legacy == [[2, 0, 100]], "legado recebe vida cheia")
	_check(not Save._load_tiles([[2, 0, 0]], 8) and not Save._load_tiles([[3, 0, 100]], 8), "rejeita peças sem vida ou sem conexão")
	var path: String = current_scene.voyages.path_for(1)
	for dir in [path, path.get_base_dir(), folder.path_join("viagens"), folder]:
		DirAccess.remove_absolute(dir)
	print("Martelo — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
