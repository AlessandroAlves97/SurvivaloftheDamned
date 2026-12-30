extends StaticBody3D

const Plans := preload("res://scripts/structures/ship_plans.gd")
const Art := preload("res://scripts/structures/player_ship_art.gd")
const Parts := preload("res://scripts/items/survival_meshes.gd")
const EXTERIORS := [
	"res://assets/models/raft/balandra.glb",
	"res://assets/models/raft/escuna.glb",
	"res://assets/models/raft/brigue.glb",
]
const TIMBER := preload("res://shaders/nautical.gdshader")
const CANVAS := preload("res://shaders/ship_canvas.gdshader")
var exterior: Node3D
var raised_cloth: MeshInstance3D
var furled_cloth: MeshInstance3D


class Passage extends StaticBody3D:
	var below: bool

	func get_interaction_prompt() -> String:
		return "[E] Subir ao convés" if below else "[E] Descer ao porão"

	func interact(player) -> void:
		player.interaction_ray.force_raycast_update()
		var raft = player.raft
		if player.interaction_ray.get_collider() != self or not raft.is_player_on_deck(player):
			return
		if below != raft.in_hold(player):
			return
		var y: float = raft.deck_height() if below else Plans.HOLD_Y
		player.global_position = raft.to_global(Vector3(Plans.LANDING.x, y+.065, Plans.LANDING.y))
		player.velocity = Vector3.ZERO
		player.global_rotation.y = raft.global_rotation.y + PI
		player.head.rotation.x = -.13
		player._update_water_state()
		player._show_feedback("Convés" if below else "Porão de carga")


func build(tier: int) -> void:
	var w := Plans.half(tier)
	var h := Plans.hold(tier)
	var y: float = Plans.HEIGHTS[tier]
	var floor_y := Plans.HOLD_Y
	var height := y-floor_y
	_fit_exterior(tier)
	Parts.part(self,Art.new().build(tier),null,Vector3.ZERO)
	_box(self,Vector3(0,y-.08,0),Vector3(2*w.x,.16,w.y*2))
	_box(self,Vector3(0,floor_y-.225,0),Vector3(2*w.x-.4,.45,w.y*2))
	for s in [-1,1]:
		_box(self,Vector3(s*(h.x+w.x)*.5,floor_y+height*.5,0),Vector3(w.x-h.x,height,w.y*2))
		_box(self,Vector3(0,floor_y+height*.5,s*(h.y+w.y)*.5),Vector3(h.x*2,height,w.y-h.y))
		# Low bulwarks, with a clear opening at each rope ladder.
		for end in [-1,1]:
			_box(self,Vector3(s*(w.x-.04),y+.23,end*(w.y+.84)*.5),Vector3(.12,.46,w.y-.84))
		_box(self,Vector3(0,y+.27,s*(w.y-.04)),Vector3(2*w.x,.54,.12))
	var nose := Plans.bow_length(tier)
	_box(self,Vector3(0,y*.5-.3,-w.y-nose*.27),Vector3(w.x*1.39, y+.6,nose*.54))
	_box(self,Vector3(0,y*.5-.3,-w.y-nose*.73),Vector3(w.x*.58, y+.6,nose*.38))
	if tier >= 2:
		var z := Plans.aft_z(tier)
		var high: float = Plans.MAST_HEIGHTS[tier].y
		_box(self,Vector3(0,y+high*.5,z),Vector3(.32,high,.32))
	_access(y,false)
	_access(floor_y,true)
	_lanterns(tier,h,y)


func _fit_exterior(tier: int) -> void:
	# Only the hull in use needs to be loaded. Each set of sails shares a mesh.
	var model := load(EXTERIORS[tier-1]) as PackedScene
	exterior = model.instantiate()
	add_child(exterior)
	var wood := ShaderMaterial.new()
	wood.shader = TIMBER
	for part in ["Carvel", "StandingRig", "FurledCloth", "Sheets"]:
		var mesh := exterior.get_node(part) as MeshInstance3D
		mesh.material_override = wood
	var sail := ShaderMaterial.new()
	sail.shader = CANVAS
	raised_cloth = exterior.get_node("RaisedCloth")
	raised_cloth.material_override = sail
	# The running lines disappear with the canvas. Standing rigging stays put.
	exterior.get_node("Sheets").reparent(raised_cloth, false)
	furled_cloth = exterior.get_node("FurledCloth")
	var lights := exterior.get_node("Lights") as MeshInstance3D
	var glass := Parts.material(Color("955e35"), .75)
	glass.emission = Color("ffc479")
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	lights.material_override = glass


func set_sail(raised: bool) -> void:
	raised_cloth.visible = raised
	furled_cloth.visible = not raised


func _access(y: float, below: bool) -> void:
	var part := Passage.new()
	part.below = below
	part.name = "Escada" if below else "Escotilha"
	part.collision_layer = 3 if below else 2
	add_child(part)
	part.position = Vector3(Plans.HATCH.x,y,Plans.HATCH.y)
	if below:
		_box(part,Vector3.UP*1.02,Vector3(.95,2.04,.19))
	else:
		_box(part,Vector3.UP*.078,Vector3(1.28,.156,1.24))


func _box(parent: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collider.shape = box
	parent.add_child(collider)
	collider.position = at


func _lanterns(tier: int,h: Vector2,y: float) -> void:
	var metal := Parts.material(Color("392e28"))
	var glass := Parts.material(Color("ffbe60"),2.2)
	for i in tier+1:
		var center := Vector3((1 if i%2 else -1)*(h.x-.23),y-.79,lerpf(-h.y*.7,h.y*.7,float(i)/tier))
		Parts.shaft(self,center-Vector3.UP*.13,center+Vector3.UP*.13,.092,glass)
		for s in [-1,1]:
			Parts.shaft(self,center+Vector3.UP*s*.125,center+Vector3.UP*s*.16,.127,metal)
		Parts.shaft(self,center+Vector3.UP*.15,center+Vector3.UP*.7,.02,metal)
		var light := OmniLight3D.new()
		add_child(light)
		light.position = center
		light.light_color = Color("ffb667")
		light.light_energy = 1.45
		light.omni_range = 5.6
