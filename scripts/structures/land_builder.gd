extends Node3D

const Furniture := preload("res://scripts/structures/furniture.gd")
const Rules := preload("res://scripts/structures/build_rules.gd")
const Art := preload("res://scripts/structures/shelter_art.gd")
const Debris := preload("res://scripts/effects/harvest_debris.gd")
const Piece := preload("res://scripts/structures/base_piece.gd")
const BuildMenu := preload("res://scripts/ui/build_menu.gd")
const REACH := 5.8
const HAMMER := "copper_hammer"

var pieces: Dictionary[Vector3i,Piece] = {}
var menu := BuildMenu.new()
var mode := ""
var prompt := ""
var pending := false
var ghost := MeshInstance3D.new()
var _tint := ShaderMaterial.new()
var _leaf := MeshInstance3D.new()
var _steps := MeshInstance3D.new()
var _player
var _geography
var _point: Vector2i
var _y: float
var _side: int
var _target: Piece
var _cost: Dictionary


func setup(player) -> void:
	_player = player
	var sea = get_node_or_null("../SeaFloor")
	if sea:
		_geography = sea.layout
	_player.get_node("HUD").add_child(menu)
	menu.chosen.connect(choose)
	_tint.shader = preload("res://shaders/placement.gdshader")
	for part in [ghost, _leaf, _steps]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override = _tint
	ghost.hide()
	add_child(ghost)
	ghost.add_child(_leaf)
	ghost.add_child(_steps)


func open() -> void:
	if _player._get_equipped_item() != HAMMER:
		return
	cancel()
	_player._cancel_sprint()
	_player._swinging_tool = ""
	_player._current_interactable = null
	menu.present(_player.inventory)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func choose(id: String) -> void:
	cancel()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _player._get_equipped_item() != HAMMER or (id != "upgrade" and not Rules.COST.has(id)):
		return
	mode = id
	if mode != "upgrade":
		ghost.mesh = Art.mesh(id,0)
		_steps.hide()
		_leaf.visible = id == "door"
		if _leaf.visible:
			_leaf.mesh = Art.mesh("leaf",0)
			_steps.mesh = Art.mesh("steps",0)


func cancel() -> void:
	menu.hide()
	mode = ""
	prompt = ""
	pending = false
	_target = null
	ghost.hide()


# Resolve again on the physics tick of the click. Never spend against a stale preview.
func tick() -> void:
	if mode.is_empty():
		return
	if _player._get_equipped_item() != HAMMER or _player._is_any_menu_open() or _player._at_helm or _player.is_boarding:
		cancel()
		return
	var confirm := pending
	pending = false
	var reason := _resolve()
	if reason.is_empty():
		reason = Rules.missing(_cost, _player.inventory)
	if ghost.visible:
		_tint.set_shader_parameter("allowed",reason.is_empty())
	if not reason.is_empty():
		prompt = reason
		return
	var label: String
	if mode == "upgrade":
		label = "%s  ›  %s (%d PV)" % [Rules.NAMES[_target.kind], Rules.GRADES[_target.tier+1], Rules.HEALTH[_target.tier+1]]
	else:
		label = Rules.NAMES[mode]
	prompt = "[Clique Esq.] %s  ·  %s" % [label,Rules.price(_cost)]
	if not confirm or not _player._swinging_tool.is_empty():
		return
	for unit: String in _cost:
		_player._debit_item(unit,_cost[unit])
	if mode == "upgrade":
		_target.set_grade(_target.tier+1)
	else:
		_target = _spawn(mode,_point,_y,_side)
	ghost.hide()
	_player._start_swing(HAMMER,true)
	_player._react_to_hit("wood" if _target.tier < 2 else "rock",_target.global_position)
	_player._wear_tool(HAMMER)
	_player._refresh_items()
	if _player._get_equipped_item() != HAMMER:
		cancel()


func _resolve() -> String:
	_target = null
	ghost.hide()
	if _player.is_swimming or not _player.is_on_floor() or (_player.raft and _player.raft.is_player_on_deck(_player)):
		return "Fique em terra firme para construir"
	var camera: Camera3D = _player.camera
	var eye := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(eye, eye-camera.global_basis.z*REACH,3,[_player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if _geography and not hit.is_empty() and _geography.village_island(Vector2(hit.position.x,hit.position.z)):
		return "Ilha da vila · Construção de bases proibida"
	var piece := hit.get("collider") as Piece
	if mode == "upgrade":
		if not piece or eye.distance_to(hit.position) > 4.5:
			return "Mire na estrutura que deseja melhorar"
		if piece.tier >= Rules.GRADES.size()-1:
			return "%s de ferro  ·  Nível máximo  ·  %d/%d" % [Rules.NAMES[piece.kind],ceili(piece.hp),Rules.HEALTH.back()]
		_target = piece
		_cost = Rules.UPGRADES[piece.tier]
		return ""
	_cost = Rules.COST[mode]
	_side = 0
	if mode == "floor":
		if hit.is_empty() or (not piece and not hit.collider.is_in_group("island_ground")):
			return "Mire em solo livre ou na borda de uma fundação"
		return _floor_site(hit.position,piece)
	if not piece:
		return "Mire na fundação ou na parede de apoio" if mode == "roof" else "Mire na borda de uma fundação"
	_y = piece.position.y
	if mode == "roof":
		if piece.kind == "roof":
			return "Já existe um telhado aqui"
		var support := piece if piece.kind == "floor" else _supported_floor(piece,eye)
		if not support:
			return "Falta uma fundação"
		_point = support.point
		_preview()
		if pieces.has(Rules.key(_point,2)):
			return "Já existe um telhado aqui"
		if not _has_wall(_point):
			return "Encaixe uma parede ou porta primeiro"
		if _blocked(Vector3(3.17,1.28,3.17),Vector3.UP*3.26):
			return "Espaço acima da fundação ocupado"
	else:
		if piece.kind != "floor":
			return "Mire em uma borda livre da fundação"
		_side = Rules.side_of(hit.position-piece.position)
		_point = piece.point + Rules.SIDES[_side]*Rules.HALF
		_steps.visible = mode == "door" and not pieces.has(Rules.key(piece.point+Rules.SIDES[_side]*Rules.SPAN,0))
		_preview()
		if pieces.has(Rules.key(_point,1)):
			return "Borda ocupada"
		if mode == "door" and not _door_swing_clear():
			return "Deixe espaço para a porta abrir"
		if _blocked(Vector3(3.14,2.62,0.25),Vector3.UP*1.34):
			return "Libere a borda antes de construir"
	return ""


func _preview() -> void:
	ghost.transform = Transform3D(Basis(Vector3.UP,_side*PI*0.5),Rules.at(_point,_y))
	ghost.show()


func _floor_site(aim: Vector3, piece: Piece) -> String:
	_point = Rules.point_at(aim)
	_y = aim.y + 0.19
	var snapped := false
	if piece:
		if piece.kind != "floor":
			return "Mire no solo ou na borda de uma fundação"
		var relative := aim-piece.position
		if maxf(absf(relative.x),absf(relative.z)) < 0.68:
			return "Mire mais perto da borda para ampliar"
		_point = piece.point + Rules.SIDES[Rules.side_of(relative)] * Rules.SPAN
		_y = piece.position.y
		snapped = true
	else:
		# A ground hit near an edge also acquires its free socket.
		var nearest := 17.0
		var anchor := _point
		for existing: Piece in pieces.values():
			if existing.kind != "floor" or existing.point.distance_squared_to(anchor) > 2601:
				continue
			for dir: Vector2i in Rules.SIDES:
				var socket := existing.point + dir * Rules.SPAN
				var distance := socket.distance_to(anchor)
				if distance < nearest:
					nearest = distance
					_point = socket
					_y = existing.position.y
					snapped = true
	_preview()
	if pieces.has(Rules.key(_point,0)):
		return "Fundação já ocupada"
	if _player.camera.global_position.distance_to(ghost.position) > REACH + 0.6:
		return "Aproxime-se do encaixe"
	var low := INF
	var high := -INF
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1,[_player.get_rid()])
	for x in [-1.56,0.0,1.56]:
		for z in [-1.56,0.0,1.56]:
			var sample := ghost.position+Vector3(x,0,z)
			if _geography and _geography.village_island(Vector2(sample.x,sample.z)):
				return "Ilha da vila · Construção de bases proibida"
			if _geography and _geography.in_entrance(Vector2(sample.x,sample.z)):
				return "Mantenha a entrada da caverna livre"
			ray.from = sample + Vector3.UP*1.35
			ray.to = sample - Vector3.UP*1.8
			# An existing wall or doorstep may overhang this edge.
			ray.exclude = [_player.get_rid()]
			var land := space.intersect_ray(ray)
			while not land.is_empty() and land.collider is Piece:
				var ignore := ray.exclude
				ignore.append(land.collider.get_rid())
				ray.exclude = ignore
				land = space.intersect_ray(ray)
			if land.is_empty() or not land.collider.is_in_group("island_ground") or land.position.y < 0.30:
				return "Procure solo seco e desocupado"
			if land.collider.get_parent().has_method("has_chunk_at") and not land.collider.get_parent().has_chunk_at(Vector2(sample.x,sample.z)):
				return "Aguarde a ilha terminar de carregar"
			if land.normal.y < 0.76:
				return "Terreno muito inclinado"
			low = minf(low,land.position.y)
			high = maxf(high,land.position.y)
	if not snapped:
		_y = high + 0.19
		_preview()
	if _y - low > 0.84 or _y - high < 0.08:
		return "Terreno muito irregular para essa fundação"
	if _blocked(Vector3(3.18,3.62,3.18),Vector3.UP*0.98):
		return "Afaste-se ou limpe a área da fundação"
	return ""


# Keep the whole footprint on the selected floor, including space for future walls.
func fit_fixture(aim: Vector3, size: Vector2) -> Vector3:
	var limit := Vector2.ONE * (Rules.WIDTH * 0.5 - 0.17) - size * 0.5
	return Vector3(clampf(aim.x, -limit.x, limit.x), 0, clampf(aim.z, -limit.y, limit.y))


func fixture_obstacle(support: Piece, at: Vector3, size: Vector2) -> String:
	var area := Rect2(Vector2(at.x, at.z) - size * 0.5, size)
	var feet := support.to_local(_player.global_position)
	if area.grow(0.38).has_point(Vector2(feet.x, feet.z)):
		return "Afaste-se para posicionar"
	for other in Furniture.on_support(support):
		var extent: Vector2 = other.get_meta("footprint")
		var center := Vector2(other.position.x, other.position.z)
		if area.grow(0.06).intersects(Rect2(center - extent * 0.5, extent)):
			return "Espaço ocupado"
	for dir: Vector2i in Rules.SIDES:
		var edge: Piece = pieces.get(Rules.key(support.point + dir * Rules.HALF, 1))
		if edge and edge.kind == "door" and _in_swing(edge, support.to_global(at), size):
			return "Deixe espaço para a porta abrir"
	return ""


# Check both sides of the hinge even when the door is closed. The same test
# applies if furniture predates the doorway.
func _in_swing(door: Node3D, center: Vector3, size: Vector2) -> bool:
	var local := door.to_local(center)
	var half := (Vector2(size.y, size.x) if absf(door.global_basis.x.z) > 0.5 else size) * 0.5
	var hinge_x := local.x + 0.65
	if hinge_x + half.x < -0.12:
		return false
	var nearest := Vector2(maxf(hinge_x - half.x, 0), maxf(absf(local.z) - half.y, 0))
	return nearest.length() < 1.42


func _door_swing_clear() -> bool:
	for sign_dir in [-1, 1]:
		var center: Vector2i = _point + Rules.SIDES[_side] * Rules.HALF * sign_dir
		var support: Piece = pieces.get(Rules.key(center, 0))
		if support:
			for obj in Furniture.on_support(support):
				if _in_swing(ghost, obj.global_position, obj.get_meta("footprint")):
					return false
	return true


func _blocked(size: Vector3, offset: Vector3) -> bool:
	# Character motion may precede the broadphase update by one tick.
	var local := ghost.to_local(_player.global_position) - offset
	if absf(local.x) < size.x*0.5+0.38 and absf(local.z) < size.z*0.5+0.38 and local.y+1.85 > -size.y*0.5 and local.y < size.y*0.5:
		return true
	var test := PhysicsShapeQueryParameters3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	test.shape = volume
	test.transform = ghost.transform.translated(offset)
	test.collision_mask = 3
	var excluded: Array[RID] = [_player.get_rid()]
	for ground: StaticBody3D in get_tree().get_nodes_in_group("island_ground"):
		excluded.append(ground.get_rid())
	test.exclude = excluded
	for obstacle in get_world_3d().direct_space_state.intersect_shape(test,64):
		var other := obstacle.collider as Piece
		if other:
			# Bases own shared edges, while adjacent parts may touch at the corners.
			if mode == "floor" and other.kind == "floor":
				return true
			continue
		return true
	if mode == "floor":
		for deposit: Node3D in get_tree().get_nodes_in_group("shore_deposit"):
			var offset_to_ore := deposit.global_position-ghost.position
			if maxf(absf(offset_to_ore.x),absf(offset_to_ore.z)) < 2.29:
				return true
		for sapling: Node3D in get_tree().get_nodes_in_group("saplings"):
			var delta := sapling.global_position-ghost.position
			if maxf(absf(delta.x),absf(delta.z)) < 1.72:
				return true
	return false


func _supported_floor(edge: Piece, eye: Vector3) -> Piece:
	var delta: Vector2i = Rules.SIDES[edge.side]*Rules.HALF
	var facing := 1 if edge.to_local(eye).z > 0 else -1
	var near := Rules.key(edge.point + delta*facing,0)
	var far := Rules.key(edge.point - delta*facing,0)
	return pieces.get(near,pieces.get(far))


func _has_wall(center: Vector2i) -> bool:
	for dir: Vector2i in Rules.SIDES:
		if pieces.has(Rules.key(center+dir*Rules.HALF,1)):
			return true
	return false


func _spawn(kind: String, point: Vector2i, y: float, side: int, tier := 0, swing := 0) -> Piece:
	var piece := Piece.new()
	piece.configure(kind,point,y,side,tier,swing)
	piece.destroyed.connect(_remove)
	pieces[Rules.key(point,Rules.layer(kind))] = piece
	add_child(piece)
	if kind == "door":
		_update_steps(point)
	elif kind == "floor":
		for dir: Vector2i in Rules.SIDES:
			_update_steps(point+dir*Rules.HALF)
	return piece


func _update_steps(point: Vector2i) -> void:
	var door: Piece = pieces.get(Rules.key(point,1))
	if not door or door.kind != "door":
		return
	var delta: Vector2i = Rules.SIDES[door.side] * Rules.HALF
	var inside := pieces.has(Rules.key(point-delta,0))
	var outside := pieces.has(Rules.key(point+delta,0))
	door.set_approach(int(inside)-int(outside))


func dismantle(piece: Piece) -> Dictionary:
	var salvage := {}
	_remove(piece, salvage)
	return salvage


func _remove(piece: Piece, salvage: Variant = null) -> void:
	if piece.is_queued_for_deletion():
		return
	if salvage != null:
		Rules.add_salvage(salvage, piece.kind, piece.tier)
	var height: float = [0.05, Rules.HEIGHT*0.55, Rules.HEIGHT+0.4][Rules.layer(piece.kind)]
	var impact := piece.global_position + Vector3.UP*height
	Debris.scatter(self, Art.mesh("fragment",piece.tier), impact, 9, 0.31, hash(piece.point))
	pieces.erase(Rules.key(piece.point,Rules.layer(piece.kind)))
	piece.collision_layer = 0
	piece.queue_free()
	if piece.kind == "floor":
		if salvage == null:
			Furniture.recover(piece, _player)
		else:
			Furniture.pack_supported(piece, _player)
		var roof: Piece = pieces.get(Rules.key(piece.point,2))
		if roof:
			_remove(roof, salvage)
		for dir: Vector2i in Rules.SIDES:
			var wall: Piece = pieces.get(Rules.key(piece.point+dir*Rules.HALF,1))
			if wall and not pieces.has(Rules.key(piece.point+dir*Rules.SPAN,0)):
				_remove(wall, salvage)
			elif wall:
				_update_steps(wall.point)
	elif Rules.layer(piece.kind) == 1:
		for facing in [-1,1]:
			var center: Vector2i = piece.point + Rules.SIDES[piece.side]*Rules.HALF*facing
			var roof: Piece = pieces.get(Rules.key(center,2))
			if roof and not _has_wall(center):
				_remove(roof, salvage)


func snapshot() -> Array:
	var result := []
	for piece: Piece in pieces.values():
		var record := piece.record()
		if piece.kind == "floor":
			record.furniture = Furniture.snapshot(piece)
		result.append(record)
	return result


func restore(records: Array) -> void:
	cancel()
	for piece: Piece in pieces.values():
		piece.free()
	pieces.clear()
	for data: Dictionary in records:
		var point := Vector2i(int(data.x),int(data.z))
		var piece := _spawn(data.kind,point,data.y,int(data.side),int(data.tier),int(data.swing))
		piece.hp = data.hp
		if piece.kind == "floor":
			Furniture.restore(piece, data.get("furniture", []))
