extends StaticBody3D

const Art := preload("res://scripts/structures/pirate_site_art.gd")
const Chest := preload("res://scenes/structures/storage_chest.tscn")
const Pirate := preload("res://scripts/creatures/pirate.gd")
const Parts := preload("res://scripts/items/survival_meshes.gd")
const DECK := .82
const PATROL := 17.0
static var _meshes := {}
var event: Dictionary
var crew: Array[Pirate] = []
var chests: Array[StaticBody3D] = []
var ship := false
var _fire: OmniLight3D
var _clock := 0.0


func build(data: Dictionary, target: CharacterBody3D) -> void:
	event = data
	ship = data.ship
	if not _meshes.has(ship):
		_meshes[ship] = Art.new().build(ship)
	Parts.part(self,_meshes[ship],null,Vector3.ZERO)
	set_pose()
	if ship:
		_build_deck()
	else:
		_build_camp()
	for member in data.crew:
		if member.hp <= 0:
			continue
		var pirate := Pirate.new()
		add_child(pirate)
		pirate.setup(member,target,ship)
		if member.has("last"):
			pirate.position = Vector3(member.last[0],member.last[1],member.last[2])
		crew.append(pirate)


func set_pose() -> void:
	position = Vector3(event.x,event.y,event.z)
	rotation.y = event.angle
	if ship:
		position += basis.x*PATROL


func _solid(at: Vector3, dimensions: Vector3) -> void:
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = dimensions
	box.position = at
	add_child(box)


func _build_deck() -> void:
	add_to_group("pirate_ship")
	_solid(Vector3(0,-.77,0),Vector3(4.39,1.58,8.64))
	_solid(Vector3(0,-.66,-4.7),Vector3(2.1,1.34,.81))
	_solid(Vector3(0,1.75,-1.55),Vector3(.31,3.5,.31))
	for i in event.chests.size():
		var chest := Chest.instantiate()
		add_child(chest)
		# The event, not a transient scene path, owns the manifest.
		chest.remove_from_group("storage_chest")
		chest.add_to_group("pirate_chest")
		chest.position = [Vector3(.02,.012,3.51),Vector3(-1.51,.012,-2.22),Vector3(1.51,.012,-2.22)][i]
		chest.rotation.y = [PI,PI/2,-PI/2][i]
		chest.restore(event.chests[i])
		chests.append(chest)


func _build_camp() -> void:
	_solid(Vector3(0,.57,0),Vector3(2.53,1.65,1.84))
	_fire = OmniLight3D.new()
	add_child(_fire)
	_fire.position = Vector3(0,.75,1.86)
	_fire.light_color = Color("ff893d")
	_fire.omni_range = 5.8
	for i in 5:
		var foot := Vector3(.142*sin(i*2.4),-.61,.142*cos(i*2.4))
		Parts.shaft(_fire,foot,foot+Vector3(.067,.34+.13*cos(i),.023),.099,
			Parts.material(Color("fa7927") if i%2 else Color("ffc134"),1.64))


func _process(delta: float) -> void:
	if not ship:
		_clock += delta
		_fire.light_energy = 1.28+.23*sin(_clock*16)+.13*sin(_clock*24)
		_fire.scale.y = 1.0+.13*sin(_clock*13)


func sync() -> void:
	for npc in crew:
		if is_instance_valid(npc) and npc.vitals.current > 0:
			npc._record.last = [npc.position.x,npc.position.y,npc.position.z]
	for i in chests.size():
		event.chests[i] = chests[i].snapshot()


func cleared() -> bool:
	if not ship:
		for person in event.crew:
			if person.hp > 0:
				return false
	for chest in chests:
		if chest.used_capacity() > 0:
			return false
	return true


func get_boarding_route(at: Vector3, heading: Vector3) -> PackedVector3Array:
	var local := to_local(at)
	var side := signf(local.x)
	if absf(local.z) > 1.14 or absf(local.x) > 2.97 or absf(local.x) < 2.19 or heading.dot(-global_basis.x*side) < .58:
		return []
	return [Vector3(side*2.21,0,local.z),Vector3(local.x,.16,local.z),Vector3(side*1.61,.16,local.z)]
