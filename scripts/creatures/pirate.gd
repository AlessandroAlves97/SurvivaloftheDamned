extends CharacterBody3D

const Art := preload("res://scripts/creatures/pirate_art.gd")
const Arms := preload("res://scripts/items/raider_arms.gd")
const Health := preload("res://scripts/creatures/creature_health.gd")
const Loot := preload("res://scripts/items/loot_bag.gd")
const TITLES := ["Capitão pirata","Corsário","Saqueador"]
const DROP_CHANCE := .09
enum Mode { GUARD, CHASE, WINDUP, RECOVER, RETURN }

var vitals: Health
var title: String
var apex := false
var gun := false
var aboard := false
var mode := Mode.GUARD
var weapon: MeshInstance3D
var home: Vector3
var player: CharacterBody3D
var _rig := Node3D.new()
var _arms: Array[MeshInstance3D] = []
var _legs: Array[MeshInstance3D] = []
var _time := 0.0
var _scan := 0.0
var _seen := false
var _memory := 0.0
var _goal: Vector3
var _aim: Vector3
var _timer := 0.0
var _stagger := 0.0
var _sidestep := 0.0
var _turn := 1.0
var _record: Dictionary


func setup(person: Dictionary, target: CharacterBody3D, ship: bool) -> void:
	_record = person
	player = target
	aboard = ship
	var style := int(person.style)
	var variant := int(person.look)
	title = TITLES[style]
	gun = person.gun
	home = Vector3(person.x,person.y,person.z)
	position = home
	_time = variant*.23
	_scan = fmod(_time,.18)
	rotation.y = _time
	vitals = Health.new([112,84,94][style])
	vitals.restore(person.hp)
	vitals.died.connect(_die)
	add_to_group("pirate")
	floor_max_angle = deg_to_rad(54)
	floor_snap_length = .35
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .321
	capsule.height = 1.84
	collider.shape = capsule
	collider.position.y = .92
	add_child(collider)
	add_child(_rig)
	_rig.scale = Vector3(1.0+.035*(variant%5),.94+.025*(variant%6),1)
	var art := Art.new()
	art.dress(style,variant)
	art.limb(_rig,"body",Vector3.UP*.865)
	art.limb(_rig,"face",Vector3.UP*1.47)
	for s in [-1,1]:
		_arms.append(art.limb(_rig,"arm",Vector3(s*.277,1.346,0)))
		_legs.append(art.limb(_rig,"leg",Vector3(s*.125,.863,0)))
	weapon = Arms.make("pistol" if gun else "iron_sword")
	_arms[0].add_child(weapon)
	weapon.position = Vector3(0,-.59,.101)
	_animate(0)


func receive_weapon_hit(damage: float, attacker: Node) -> void:
	if vitals.current <= 0:
		return
	vitals.hit(damage,attacker)
	_record.hp = vitals.current
	if vitals.current > 0:
		_stagger = .15
		_memory = 5
		_goal = player.global_position
		player.track_enemy(self)


func _die(_attacker: Node) -> void:
	set_physics_process(false)
	set_deferred("collision_layer",0)
	var goods := {"gold":int(_record.coins)}
	if _record.prize:
		goods["pistol" if gun else "iron_sword"] = 1
	if gun:
		goods.ammo = 3
	var pos := global_position
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
		pos+Vector3.UP*.32,pos-Vector3.UP*2,1,[get_rid(),player.get_rid()]))
	if floor_hit:
		pos = floor_hit.position
	pos.y = maxf(pos.y,.02)
	Loot.spawn(get_tree().current_scene,pos,goods)
	var fall := create_tween()
	fall.tween_property(_rig,"rotation:x",-1.46,.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_interval(.46)
	fall.tween_callback(queue_free)


func _visible_target(point: Vector3) -> bool:
	var start := global_position+Vector3.UP*1.41
	var ray := PhysicsRayQueryParameters3D.create(start,point,1,[get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.get("collider") == player


func _sense(dt: float, dist: float) -> void:
	_scan -= dt
	_memory = maxf(0,_memory-dt)
	if _scan > 0:
		return
	_scan = .17
	_seen = false
	if player.is_dead or dist > (29 if gun else 17) or player.camera.global_position.y < -.08:
		return
	_seen = _visible_target(player.camera.global_position)
	if _seen:
		_memory = 3.2
		_goal = player.global_position


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or vitals.current <= 0:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist > 33 or (not aboard and not get_tree().current_scene.sea_floor.has_terrain_at(Vector2(global_position.x,global_position.z))):
		return
	_time += delta
	_timer -= delta
	_sidestep -= delta
	_stagger = maxf(0,_stagger-delta)
	_sense(delta,dist)
	var heading := Vector3.ZERO
	var reach := 22.0 if gun else 2.04
	if mode == Mode.WINDUP:
		if _timer <= 0:
			_strike(dist)
			mode = Mode.RECOVER
			_timer = 2.9 if gun else 1.35
	elif mode == Mode.RECOVER:
		if _timer <= 0:
			mode = Mode.GUARD
	elif _seen and dist < reach:
		mode = Mode.WINDUP
		_timer = 1.12 if gun else .56
		_aim = player.camera.global_position-Vector3.UP*.22
	elif _memory > 0 and (aboard or position.distance_to(home) < 18):
		mode = Mode.CHASE
		heading = (_goal-global_position).slide(Vector3.UP)
	elif position.distance_to(home) > 1.2:
		mode = Mode.RETURN
		heading = get_parent_node_3d().global_basis*(home-position)
	else:
		mode = Mode.GUARD
	var facing := heading
	if _seen:
		facing = player.global_position-global_position
	if facing.length_squared() > .03:
		global_rotation.y = lerp_angle(global_rotation.y,atan2(facing.x,facing.z),1-exp(-delta*10))
	var wish := heading.slide(Vector3.UP).normalized()*2.72 if heading.length() > .42 else Vector3.ZERO
	if _sidestep > 0:
		wish = wish.rotated(Vector3.UP,_turn*1.13)
	if _stagger > 0:
		wish = Vector3.ZERO
	if aboard:
		var local := get_parent_node_3d().global_basis.inverse()*wish
		if (player.global_position.y < .3 or player.is_boarding) and absf(position.z) < 1.06:
			if absf(position.x) > .72:
				local.x = -signf(position.x)*2.1
			elif absf(position.x) > .61 and local.x*position.x > 0:
				local.x = 0
		if absf(position.x+local.x*delta) > 1.66 and position.x*local.x > 0:
			local.x = 0
		if absf(position.z+local.z*delta) > 3.76 and position.z*local.z > 0:
			local.z = 0
		wish = get_parent_node_3d().global_basis*local
	elif wish.length_squared() > 0:
		var step := global_position+wish*.21
		var height: float = get_tree().current_scene.sea_floor.get_seafloor_height(step.x,step.z)
		if height < .05 or absf(height-global_position.y) > 1.15:
			wish = Vector3.ZERO
			_memory = 0
	velocity = wish + Vector3.UP*maxf(-9,velocity.y-18*delta)
	move_and_slide()
	if is_on_wall() and _sidestep <= 0 and wish.length_squared() > .1:
		_turn = -_turn
		_sidestep = .52
	_animate(wish.length())


func _strike(dist: float) -> void:
	if player.is_dead or player.camera.global_position.y < -.08:
		return
	if gun:
		Arms.flash(self,weapon.to_global(Vector3(0,.062,-.19)))
		# Commit to a shot before firing so sprinting sideways can dodge it.
		if dist < 24 and _aim.distance_to(player.camera.global_position) < 1.24 and _visible_target(_aim):
			player.take_damage(14,"Disparo de pirata")
	elif dist <= 2.36 and _visible_target(player.camera.global_position):
		player.take_damage(16,"Sabre de pirata")


func _animate(speed: float) -> void:
	var stride := sin(_time*8)*minf(speed*.15,.47)
	_rig.position.y = .008*sin(_time*2.9)+absf(stride)*.058
	_rig.rotation.x = -_stagger*1.6
	_legs[0].rotation.x = stride-.11
	_legs[1].rotation.x = -stride+.11
	_arms[1].rotation = Vector3(stride-.22,0,.17)
	var ready := mode == Mode.WINDUP
	var strike := maxf(0,(_timer-1.06)/.29) if mode == Mode.RECOVER and not gun else 0.0
	var arm := _arms[0]
	if gun:
		arm.rotation.x = lerpf(arm.rotation.x,-1.43 if ready else -.63,.18)
		weapon.rotation = Vector3(-arm.rotation.x if ready else .07,PI,0)
	else:
		arm.rotation.x = (-2.26 if ready else -.48-stride*.4) - strike*.88
		arm.rotation.z = -.22+strike*.56
		weapon.rotation = Vector3(.95 if ready else 1.76+.98*strike,0,.32)
