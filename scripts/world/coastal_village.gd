extends Node3D

const Site := preload("res://scripts/world/harbor_site.gd")
const Art := preload("res://scripts/structures/village_art.gd")
const Merchant := preload("res://scripts/structures/village_merchant.gd")
const Bed := preload("res://scripts/structures/village_bed.gd")
const Pier := preload("res://scripts/structures/village_pier.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const FLOOR := Site.GROUND + .09

var site: Site
var pier := Pier.new()
static var _glass := Meshes.material(Color("ffb459"),1.08)


func build(plan: Site, height_at: Callable) -> void:
	site = plan
	name = "Port%d" % site.id
	position = Vector3(site.origin.x,0,site.origin.y)
	rotation.y = site.yaw
	_dock(height_at)
	# The lane is wide enough for two players to pass, even under the awnings.
	var side := -1 if site.mirrored else 1
	_house("provisions",Vector3(-side*5.65,FLOOR,2.86),side*PI/2)
	_house("smithy",Vector3(side*5.65,FLOOR,2.86),-side*PI/2)
	_house("cottage",Vector3(-side*5.8,FLOOR,-2.96),side*PI/2)
	_house("cabin",Vector3(side*5.8,FLOOR,-2.96),-side*PI/2)
	_house("lodge",Vector3(0,FLOOR,-5.53),0)


func _house(kind: String, point: Vector3, heading: float) -> void:
	var body := StaticBody3D.new()
	body.name = kind
	body.position = point
	body.rotation.y = heading
	add_child(body)
	_visual(body,kind)
	_box(body,Vector3(0,-.20,0),Vector3(4.5,.40,4.49))
	_box(body,Vector3(0,1.3,-2.2),Vector3(4.5,2.6,.17))
	_box(body,Vector3(0,2.74,0),Vector3(4.5,.30,4.5))
	for x in [-2.2,2.2]:
		_box(body,Vector3(x,1.3,0),Vector3(.17,2.6,4.48))
	if kind in ["provisions","smithy"]:
		_box(body,Vector3(0,.48,2.16),Vector3(4.45,.96,.76))
		for x in [-1.97,1.97]:
			_box(body,Vector3(x,1.14,3.21),Vector3(.15,2.45,.15))
		_lantern(body,Vector3(-1.23,2.03,1.13),.235,3.6)
		var seller := Merchant.new()
		seller.name = "Merchant"
		seller.smith = kind == "smithy"
		seller.position = Vector3(0,0,1.34)
		body.add_child(seller)
		_sign(body,"MANTIMENTOS" if kind == "provisions" else "FERRARIA")
		return
	for x in [-1.48,1.48]:
		_box(body,Vector3(x,1.29,2.2),Vector3(1.52,2.58,.18))
	_box(body,Vector3(0,2.45,2.2),Vector3(1.56,.34,.21))
	_box(body,Vector3(0,-.11,2.65),Vector3(1.89,.115,.92),Basis(Vector3.RIGHT,.13))
	_box(body,Vector3(1.57,.38,-.96),Vector3(.88,.76,2))
	_box(body,Vector3(1.64,.46,1.57),Vector3(.68,.92,.68))
	var bed := Bed.new()
	bed.name = "GuestBed"
	bed.berth_id = "%d/%s" % [site.id,kind]
	bed.position = Vector3(-1.39,0,-.83)
	body.add_child(bed)
	if kind == "lodge":
		var bank := preload("res://scripts/structures/village_bank.gd").new()
		bank.name = "Bank"
		bank.position = Vector3(.12,0,-1.45)
		body.add_child(bank)
		_sign(body,"BANCO  ·  HOSPEDARIA")
		_box(body,Vector3(-1.6,.46,1.58),Vector3(.68,.92,.68))
		_lantern(body,Vector3(0,5.43,0),.53,7.0)
	_lantern(body,Vector3(1.37,1.91,2.41),.2,4.0)
	_lantern(body,Vector3(.99,1.76,-1.91),.182,3.1)


func _sign(body: StaticBody3D, title: String) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.position = Vector3(0,3.14,2.54)
	sign.font_size = 64
	sign.pixel_size = .00465
	sign.modulate = Color("ffdda0")
	sign.outline_size = 5
	sign.outline_modulate = Color("25140c")
	sign.visibility_range_end = 45.0
	body.add_child(sign)


func _lantern(body: Node3D, p: Vector3, size: float, reach: float) -> void:
	var cage := MeshInstance3D.new()
	cage.mesh = Art.design("cage")
	cage.position = p
	cage.scale = Vector3.ONE*size
	body.add_child(cage)
	var glass := Meshes.shaft(body,p-Vector3.UP*size*.65,p+Vector3.UP*size*.65,size*.48,_glass)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = p + Vector3.BACK*.23
	light.light_color = Color("ffb361")
	light.light_energy = .85
	light.omni_range = reach
	light.distance_fade_enabled = true
	light.distance_fade_begin = 22.0
	light.distance_fade_length = 8.0
	body.add_child(light)


func _dock(height_at: Callable) -> void:
	pier.port = site.id
	pier.name = "Pier"
	add_child(pier)
	_visual(pier,"pier")
	_box(pier,Vector3(0,Site.PIER_Y-.14,Pier.MIDDLE),Vector3(Site.HALF_WIDTH*2,.28,Pier.HALF_LENGTH*2))
	var landing := Vector3(0,Site.GROUND-.025,Site.LANDING_START)
	var head := Vector3(0,Site.LANDING,Site.RAMP_START)
	var slope := Basis(Vector3.RIGHT,atan2(landing.y-head.y,head.z-landing.z))
	_box(pier,(landing+head)*.5-slope.y*.07,Vector3(Site.HALF_WIDTH*2,.14,landing.distance_to(head)),slope)
	var foot := Vector3(0,Site.PIER_Y,Site.QUAY)
	var tilt := Basis(Vector3.RIGHT,atan2(head.y-foot.y,foot.z-head.z))
	_box(pier,(head+foot)*.5-tilt.y*.12,Vector3(Site.HALF_WIDTH*2,.24,head.distance_to(foot)),tilt)
	for x in [-1.28,1.28]:
		_box(pier,(head+foot)*.5+Vector3(x,.43,0),Vector3(.24,.93,head.distance_to(foot)),tilt)
		for i in 6:
			var post := Vector3(x,Site.PIER_Y,Site.QUAY+i*2.4)
			var at := transform * post
			var bottom: float = minf(-2.0,height_at.call(at.x,at.z)-.48)
			var top := post.y + (.32 if i else .95)
			_box(pier,Vector3(x,(top+bottom)*.5,post.z),Vector3(.28,top-bottom,.28))
			if bottom < post.y-2.0:
				var pile := Meshes.shaft(pier,Vector3(x,bottom,post.z),post-Vector3.UP*1.93,.143,Meshes.wood)
				pile.visibility_range_end = 52
		_lantern(pier,Vector3(x,Site.PIER_Y+1.13,Site.QUAY),.21,4.5)


func _visual(body: StaticBody3D, kind: String) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = Art.design(kind)
	visual.visibility_range_end = 125.0
	body.add_child(visual)


func _box(body: StaticBody3D, p: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(axes,p)
	body.add_child(node)
