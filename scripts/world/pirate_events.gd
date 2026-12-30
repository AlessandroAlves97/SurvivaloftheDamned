extends Node3D

const Site := preload("res://scripts/structures/pirate_site.gd")
const Pirate := preload("res://scripts/creatures/pirate.gd")
const Layout := preload("res://scripts/world/voyage_layout.gd")
const CAMP_DELAY := 600.0
const SHIP_DELAY := 900.0
const CARGO := ["wood","cooked_fish","fiber","stone","coal","copper","tin","apple","coconut","shark_meat"]
var records: Array = []
var sites: Dictionary = {}
var sea
var player: CharacterBody3D
var _rng := RandomNumberGenerator.new()
var _tick := 0.0


func start(world, saved: Array) -> void:
	sea = world.sea_floor
	player = world.player
	records = saved.duplicate(true)
	if records.is_empty():
		for i in 4:
			records.append({"ship":i>=2,"island":-1,"round":0,"wait":0.0})
	for i in records.size():
		var rec: Dictionary = records[i]
		if not rec.has("crew") and rec.wait <= 0:
			_plan(i)
		if rec.has("crew"):
			_spawn(i)


func _plan(index: int) -> void:
	var rec: Dictionary = records[index]
	rec.round += 1
	_rng.seed = hash([sea.world_seed,index,int(rec.round),61591])
	if not (_patrol(rec) if rec.ship else _campsite(rec)):
		rec.wait = 25.0
		return
	rec.crew = []
	rec.chests = []
	var count := 3 if rec.ship or sea.layout.islands[rec.island].z > 15 else 2
	var first := _rng.randi_range(0,2)
	var gunner := _rng.randi_range(0,count-1)
	for i in count:
		var style := (first+i)%3
		var offset: Vector3 = [Vector3(-1,.07,1.58),Vector3(1,.07,-1.26),Vector3(0,.07,-3.26)][i] if rec.ship else [Vector3(-1.35,.12,1.56),Vector3(1.38,.12,1.55),Vector3(.12,.12,-1.65)][i]
		if not rec.ship:
			var p := Vector3(rec.x,rec.y,rec.z)+Basis(Vector3.UP,rec.angle)*offset
			offset.y = sea.get_seafloor_height(p.x,p.z)-rec.y+.15
		rec.crew.append({"style":style,"look":_rng.randi_range(0,99),"gun":i==gunner,
			"x":offset.x,"y":offset.y,"z":offset.z,"hp":[112,84,94][style],
			"coins":_rng.randi_range(2,9),"prize":_rng.randf()<Pirate.DROP_CHANCE})
	if rec.ship:
		for j in _rng.randi_range(1,3):
			var goods := {"gold":_rng.randi_range(9,32),"ammo":_rng.randi_range(3,9)}
			for k in 3:
				var id: String = CARGO[_rng.randi_range(0,CARGO.size()-1)]
				goods[id] = int(goods.get(id,0))+_rng.randi_range(1,4)
			rec.chests.append({"items":goods})


func _patrol(rec: Dictionary) -> bool:
	for attempt in 100:
		var p := Vector2.from_angle(_rng.randf()*TAU)*_rng.randf_range(85,255)
		var clear := p.distance_to(sea.layout.wreck) > 40 and p.distance_to(Vector2(player.global_position.x,player.global_position.z)) > 58
		for island in sea.layout.islands:
			if p.distance_to(Vector2(island.x,island.y)) < island.z+42:
				clear = false
		for other in records:
			if other.has("x") and p.distance_to(Vector2(other.x,other.z)) < 68:
				clear = false
		if clear:
			rec.merge({"x":p.x,"y":Site.DECK,"z":p.y,"angle":_rng.randf()*TAU},true)
			return true
	return false


func _campsite(rec: Dictionary) -> bool:
	var ids := []
	for i in sea.layout.islands.size():
		var free: bool = i != rec.island
		for other in records:
			if other.has("crew") and other.island == i:
				free = false
		if free:
			ids.append(i)
	while not ids.is_empty():
		var index: int = ids.pop_at(_rng.randi_range(0,ids.size()-1))
		var island: Vector4 = sea.layout.islands[index]
		for attempt in 70:
			var p := Vector2(island.x,island.y) + Vector2.from_angle(_rng.randf()*TAU)*Vector2(island.z,island.w)*_rng.randf_range(.04,.78)
			var y: float = sea.get_seafloor_height(p.x,p.y)
			if y < .49 or not _clear(p,y):
				continue
			rec.merge({"x":p.x,"y":y,"z":p.y,"island":index,"angle":_rng.randf()*TAU},true)
			return true
	return false


func _clear(p: Vector2,y: float) -> bool:
	if sea.layout.reserved(p) or player.global_position.distance_to(Vector3(p.x,y,p.y)) < 25:
		return false
	for port in sea.layout.harbors:
		if port.origin.distance_to(p) < 27:
			return false
	for cache: Node3D in get_tree().get_nodes_in_group("island_cache"):
		if Vector2(cache.global_position.x,cache.global_position.z).distance_to(p) < 4.5:
			return false
	for part in player.building.pieces.values():
		if part.global_position.distance_to(Vector3(p.x,y,p.y)) < 6:
			return false
	for i in 8:
		var q := p+Vector2.from_angle(TAU*i/8)*2.25
		var h: float = sea.get_seafloor_height(q.x,q.y)
		if h < .14 or absf(h-y) > .58 or sea.layout.reserved(q):
			return false
	# Check the resource plan even if the actual island is currently streamed out.
	var props: Dictionary = sea._terrain._island_population._layout
	var key := Vector2i((p/Layout.CHUNK_SIZE).floor())
	for dx in range(-1,2):
		for dz in range(-1,2):
			var cell := key+Vector2i(dx,dz)
			for entry in props.get(cell,[]):
				if entry.kind not in [0,3,5]:
					continue
				var v: Vector3 = entry.position
				if p.distance_squared_to(Vector2(cell)*Layout.CHUNK_SIZE+Vector2(v.x,v.z)) < 7.84:
					return false
	return true


func _spawn(index: int) -> void:
	var site := Site.new()
	add_child(site)
	site.build(records[index],player)
	sites[index] = site


func _physics_process(delta: float) -> void:
	_tick -= delta
	var audit := _tick <= 0
	if audit:
		_tick = .35
	for i in records.size():
		var rec: Dictionary = records[i]
		if not sites.has(i):
			rec.wait = maxf(0.0,rec.wait-delta)
			if rec.wait <= 0 and audit:
				_plan(i)
				if rec.has("crew"):
					_spawn(i)
			continue
		var site: Site = sites[i]
		var dist := player.global_position.distance_to(site.position)
		if rec.ship and dist > 34 and player.raft.global_position.distance_to(site.position) > 23:
			rec.angle = wrapf(rec.angle+delta*.068,-PI,PI)
			site.set_pose()
		if not audit:
			continue
		site.visible = dist < (165.0 if rec.ship else 90.0)
		site.set_process(site.visible and not rec.ship)
		for npc in site.crew:
			if is_instance_valid(npc) and npc.vitals.current > 0:
				npc.set_physics_process(dist < 36)
		if not site.cleared():
			continue
		# Let the player close the last chest and step off before retiring the hull.
		if rec.ship and (dist < 6.9 or player._active_chest in site.chests):
			if not site.has_meta("cleared") and not player.chest_menu.visible:
				site.set_meta("cleared",true)
				player._show_feedback("Navio saqueado. Volte à jangada.")
			continue
		if rec.ship:
			for bag: Node3D in get_tree().get_nodes_in_group("loose_loot"):
				var local := site.to_local(bag.global_position)
				if absf(local.x) < 2.6 and absf(local.z) < 5.5:
					bag.global_position.y = .02
		site.queue_free()
		sites.erase(i)
		rec.erase("crew")
		rec.erase("chests")
		rec.wait = SHIP_DELAY if rec.ship else CAMP_DELAY


func snapshot() -> Array:
	for site: Site in sites.values():
		site.sync()
	return records.duplicate(true)
