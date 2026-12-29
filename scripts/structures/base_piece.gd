extends StaticBody3D

signal destroyed(piece: StaticBody3D)

const Rules := preload("res://scripts/structures/build_rules.gd")
const Art := preload("res://scripts/structures/shelter_art.gd")
const H := Rules.HEIGHT

var kind: String
var point: Vector2i
var side: int
var tier: int
var hp: float
var swing := 0
var _visual := MeshInstance3D.new()
var _steps: MeshInstance3D
var _ramp: CollisionShape3D
var _leaf: MeshInstance3D
var _leaf_shape: CollisionShape3D
var _angle := 0.0


func _ready() -> void:
	set_physics_process(false)


func configure(id: String, cell: Vector2i, elevation: float, orientation: int, grade := 0, opened := 0) -> void:
	kind = id
	point = cell
	side = orientation
	position = Rules.at(point, elevation)
	rotation.y = side * PI * 0.5
	collision_layer = 3
	collision_mask = 0
	_visual.visibility_range_end = 150.0
	add_child(_visual)
	match kind:
		"floor":
			add_to_group("land_foundation")
			_box(Vector3(3.2, 0.88, 3.2), Vector3.DOWN * 0.44)
		"roof":
			# Four thin slopes, leaving the attic open from below.
			for i in 4:
				var rot := Basis(Vector3.UP, i * PI * 0.5)
				var edge := rot.z * 1.6 + Vector3.UP * (H - 0.055)
				var rise := Vector3.UP * 0.18
				var a := edge - rot.x * 1.6
				var b := edge + rot.x * 1.6
				var c := Vector3.UP * (H + 1.085)
				var prism := ConvexPolygonShape3D.new()
				prism.points = PackedVector3Array([a,b,c,a+rise,b+rise,c+rise])
				var shape := CollisionShape3D.new()
				shape.shape = prism
				add_child(shape)
		"wall":
			_box(Vector3(3.2,H,0.18), Vector3.UP * H * 0.5)
		"window", "door":
			for x in [-1.13, 1.13]:
				_box(Vector3(0.95,H,0.19), Vector3(x,H*0.5,0))
			var lintel := 2.1 if kind == "window" else 2.19
			_box(Vector3(1.31,H-lintel,0.19), Vector3.UP * (H+lintel)*0.5)
			if kind == "window":
				_box(Vector3(1.31,1.05,0.19), Vector3.UP * 0.525)
			else:
				_leaf = MeshInstance3D.new()
				_leaf.visibility_range_end = _visual.visibility_range_end
				add_child(_leaf)
				_leaf_shape = _box(Vector3(1.28,2.15,0.15), Vector3.ZERO)
				swing = opened
				_turn(swing * PI * 0.5)
	set_grade(grade)


func _box(size: Vector3, center: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = center
	add_child(shape)
	return shape


func set_grade(grade: int) -> void:
	tier = grade
	hp = Rules.HEALTH[tier]
	_visual.mesh = Art.mesh(kind, tier)
	if _leaf:
		_leaf.mesh = Art.mesh("leaf", tier)
	if _steps:
		_steps.mesh = Art.mesh("steps", tier)


func set_approach(direction: int) -> void:
	if direction == 0:
		if _steps:
			_steps.hide()
			_ramp.disabled = true
		return
	if not _steps:
		_steps = MeshInstance3D.new()
		_steps.mesh = Art.mesh("steps", tier)
		_steps.visibility_range_end = _visual.visibility_range_end
		add_child(_steps)
		# A continuous slope avoids catching the capsule on the individual risers.
		var points := PackedVector3Array()
		for x in [-0.65,0.65]:
			points.append(Vector3(x,0,0))
			points.append(Vector3(x,-1.02,0))
			points.append(Vector3(x,-1.02,1.56))
		var slope := ConvexPolygonShape3D.new()
		slope.points = points
		_ramp = CollisionShape3D.new()
		_ramp.shape = slope
		add_child(_ramp)
	_steps.show()
	_ramp.disabled = false
	_steps.rotation.y = 0.0 if direction > 0 else PI
	_ramp.rotation.y = _steps.rotation.y


func get_interaction_prompt() -> String:
	var action := Rules.NAMES[kind] as String
	if kind == "door":
		action = "[E] Abrir porta" if swing == 0 else "[E] Fechar porta"
	return "%s  ·  %s  ·  %d/%d" % [action, Rules.GRADES[tier], ceili(hp), Rules.HEALTH[tier]]


func interact(player) -> void:
	if kind != "door" or is_physics_processing() or not player.can_access_container(self):
		return
	var local := to_local(player.global_position)
	var direction := 1 if local.z >= 0.0 else -1
	# The open leaf occupies the quarter circle on the opposite side of the frame.
	if absf(local.x) < 1.04 and (absf(local.z) < 0.45 or (swing == -direction and Vector2(local.x+0.65,local.z).length() < 1.7)):
		player._show_feedback("Afaste-se um pouco da porta.")
		return
	swing = direction if swing == 0 else 0
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var target := swing * PI * 0.5
	_turn(move_toward(_angle, target, delta * 5.6))
	if is_equal_approx(_angle, target):
		set_physics_process(false)


func _turn(angle: float) -> void:
	_angle = angle
	var rot := Basis(Vector3.UP, angle)
	_leaf.transform = Transform3D(rot, (rot.x - Vector3.RIGHT) * 0.65)
	_leaf_shape.transform = _leaf.transform.translated(Vector3.UP * 1.08)


func punch_penalty() -> int:
	return 2 if tier < 2 else 4


func receive_weapon_hit(damage: float, _attacker: Node) -> void:
	if hp <= 0 or damage <= 0 or not is_finite(damage):
		return
	hp = maxf(hp - damage, 0)
	if hp == 0:
		destroyed.emit(self)


func record() -> Dictionary:
	return {"kind": kind, "x": point.x, "z": point.y, "y": position.y, "side": side,
		"tier": tier, "hp": hp, "swing": swing}
