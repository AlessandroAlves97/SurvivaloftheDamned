extends StaticBody3D

const Art := preload("res://scripts/structures/merchant_art.gd")
const RANGE := 3.6

var smith := false
var title: String
var occupation: String
var _torso: MeshInstance3D
var _head: MeshInstance3D
var _eyes: MeshInstance3D
var _arm: MeshInstance3D
var _clock := 0.0
var _thanks := 0.0


func _ready() -> void:
	collision_layer = 3
	add_to_group("merchant")
	title = "Bento" if smith else "Rosa"
	occupation = "Ferreiro" if smith else "Comerciante de mantimentos"
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.94 if smith else 1.83
	capsule.radius = .33
	collider.shape = capsule
	collider.position.y = capsule.height*.5
	add_child(collider)
	_torso = _part(self,"body",Vector3.ZERO)
	if smith:
		_torso.scale = Vector3(1.14,1.071,1.07)
	_head = _part(_torso,"face",Vector3(0,1.469,.005))
	_eyes = _part(_head,"eyes",Vector3.UP*.155)
	_arm = _part(_torso,"arm",Vector3(.314,1.053,.083))
	_clock = 2.6 if smith else 0.0


func _part(parent: Node3D, id: String, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = Art.part(smith,id)
	part.position = at
	parent.add_child(part)
	return part


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if not eye or not is_visible_in_tree() or eye.global_position.distance_squared_to(global_position) > 22*22:
		return
	_clock += delta
	_thanks = maxf(0.0,_thanks-delta)
	var local_eye := to_local(eye.global_position)
	var yaw := clampf(atan2(local_eye.x,local_eye.z),-.72,.72) if local_eye.z > 0 and local_eye.length() < 6 else 0.0
	_head.rotation.y = lerp_angle(_head.rotation.y,yaw,1-exp(-5*delta))
	var nod := sin(_thanks*PI/.62)
	_head.rotation.x = .021*sin(1.4*_clock)+.17*nod
	_head.rotation.z = .018*sin(_clock) if smith else .047*cos(_clock)
	_eyes.scale.y = clampf(absf(fmod(_clock,4.3)-2.6)*14,.09,1.0)
	_torso.position.y = .006*sin(_clock*2.4)
	_arm.rotation.x = -.07*sin(_clock*1.93)-.24*nod if smith else -.12-.12*sin(_clock*1.53)-.32*nod


func greeting() -> String:
	return "Traga minério ou ferramentas. Pago conforme o estado da peça." if smith else "Chegou do mar? Compro peixe, frutas e fibras frescas."


func react(buying: bool) -> String:
	_thanks = .62
	if smith:
		return "Que dure muitas viagens." if buying else "Ainda dá para aproveitar isso."
	return "Boa viagem e bom apetite!" if buying else "Vai fazer sucesso na feira!"


func reachable(player) -> bool:
	return is_visible_in_tree() and not is_queued_for_deletion() and not player.is_dead \
		and not player.is_swimming and not player.is_boarding and not player._at_helm \
		and player.interaction_ray.get_collider() == self \
		and player.camera.global_position.distance_to(player.interaction_ray.get_collision_point()) <= RANGE


func prompt(player) -> String:
	return "[E] Negociar com %s  ·  %s" % [title,occupation] if reachable(player) else ""


func interact(player) -> void:
	player.open_trade(self)
