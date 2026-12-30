extends "res://scripts/structures/village_art.gd"

# Common grip origin. Sabre rises along +Y, muzzle points towards -Z.
static var _arms := {}

static func make(id: String) -> MeshInstance3D:
	if not _arms.has(id):
		_arms[id] = new()._weapon(id)
	var part := MeshInstance3D.new()
	part.mesh = _arms[id]
	return part


func _weapon(id: String) -> ArrayMesh:
	_rng.seed = 413
	_s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s.set_smooth_group(-1)
	if id == "pistol":
		_pistol()
	else:
		_sabre(id == "iron_sword")
	return _finish()


func _pistol() -> void:
	var steel := Color("515965")
	_block(Vector3(0,.064,-.059),Vector3(.046,.041,.223),steel,3)
	_block(Vector3(0,.041,-.062),Vector3(.042,.018,.185),EDGE,3)
	_round(Vector3(0,.062,-.17),[Vector2(.017,0),Vector2(.016,.013),Vector2(.008,.014),Vector2(.007,.004)],IRON,3,12,Basis(Vector3.RIGHT,-PI/2))
	_block(Vector3(0,.087,-.155),Vector3(.009,.009,.018),EDGE,3)
	_block(Vector3(0,.088,.03),Vector3(.034,.012,.012),EDGE,3)
	_block(Vector3(0,-.021,.007),Vector3(.042,.134,.062),EDGE,3,Basis(Vector3.RIGHT,-.19))
	_block(Vector3(0,-.086,.019),Vector3(.046,.012,.068),IRON,3)
	for side in [-1,1]:
		_block(Vector3(.021*side,-.019,.006),Vector3(.006,.11,.048),Color("944f2c"),0,Basis(Vector3.RIGHT,-.19))
		for j in 8:
			_block(Vector3(.023*side,.065,.04-j*.005),Vector3(.002,.027,.002),EDGE,3,Basis(Vector3.RIGHT,-.23))
	_block(Vector3(0,.005,-.055),Vector3(.013,.008,.066),IRON,3)
	_beam(Vector3(0,.005,-.086),Vector3(0,.048,-.106),.013,.008,IRON,3)
	_beam(Vector3(0,.033,-.042),Vector3(0,.013,-.053),.012,.008,ROPE,3)


func _sabre(iron: bool) -> void:
	var trim := Color("c08b44") if iron else IRON
	var flat := Color("9daebb") if iron else Color("9e9680")
	_round(Vector3.ZERO,[Vector2(.002,-.12),Vector2(.031,-.106),Vector2(.021,-.09),Vector2(.019,.081)],OAK,0)
	for j in 11:
		_round(Vector3(0,-.086+.015*j,0),[Vector2(.022,0),Vector2(.022,.006)],TIMBER,0,8)
	_round(Vector3.ZERO,[Vector2(.003,-.125),Vector2(.033,-.111),Vector2(.028,-.09)],trim,3)
	_block(Vector3(0,.086,0),Vector3(.042,.023,.22),trim,3)
	_beam(Vector3(0,.08,-.1),Vector3(0,-.057,-.084),.017,.015,trim,3)
	_beam(Vector3(0,-.057,-.084),Vector3(0,-.11,0),.017,.015,trim,3)
	var last := []
	for i in 13:
		var t := i/12.0
		var mid := Vector3(0,.096+t*(.76 if iron else .60),.095*t*t*t)
		var spread := (.031+.006*t)*(1.0-smoothstep(.77,1,t))
		var ring := [mid+Vector3.FORWARD*spread,mid+Vector3.RIGHT*.008*(1-t*.9),mid+Vector3.BACK*spread,mid+Vector3.LEFT*.008*(1-t*.9)]
		if i:
			for j in 4:
				_quad(last[j-1],ring[j-1],ring[j],last[j],flat.lightened(.5) if j < 2 else flat,3)
		last = ring


static func flash(parent: Node3D, at: Vector3) -> void:
	var world := parent.get_tree().current_scene
	if world and "soundscape" in world:
		world.soundscape.shot(at)
	var light := OmniLight3D.new()
	light.light_color = Color("ffbf64")
	light.light_energy = 3.8
	light.omni_range = 3
	parent.add_child(light)
	light.global_position = at
	var flare := preload("res://scripts/items/survival_meshes.gd").rock(light, Vector3.ZERO,Vector3(.12,.12,.19),0)
	flare.material_override = preload("res://scripts/items/survival_meshes.gd").material(Color("ffb745"),3)
	var tween := light.create_tween()
	tween.tween_property(light,"light_energy",0,.085)
	tween.tween_callback(light.queue_free)
