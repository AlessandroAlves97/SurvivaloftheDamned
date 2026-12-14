extends Node3D

## The float stays in world space. Only the rod tip follows the player.
signal caught
signal message(text: String)

enum Phase { IDLE, CASTING, WAITING, BITE }
const OceanSurface := preload("res://scripts/world/ocean_surface.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const Kit := preload("res://scripts/items/fishing_kit.gd")
const CAST_SECONDS := 0.53
const BITE_SECONDS := 1.65
const RANGE := 10.0
const SEGMENTS := 12

var phase := Phase.IDLE
var _point := Vector3.ZERO
var _origin := Vector3.ZERO
var _elapsed := 0.0
var _delay := 0.0
var _requested := false
var _float := Node3D.new()
var _strand := MultiMesh.new()
var _ring: MeshInstance3D
@onready var _ocean := get_tree().get_first_node_in_group("ocean_surface") as OceanSurface


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	hide()
	add_child(_float)
	var cork := SphereMesh.new()
	cork.radius = 0.083
	cork.height = 0.20
	cork.radial_segments = 10
	cork.rings = 4
	var red := Meshes.material(Color("ff5932"), 0.44)
	var ivory := Meshes.material(Color("ffedb8"), 0.24)
	Meshes.part(_float, cork, red, Vector3.ZERO)
	Meshes.shaft(_float, Vector3.UP * 0.046, Vector3.UP * 0.083, 0.080, ivory)
	Meshes.shaft(_float, Vector3.UP * 0.08, Vector3.UP * 0.20, 0.016, red)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.30
	ring.outer_radius = 0.33
	ring.rings = 24
	ring.ring_segments = 4
	_ring = Meshes.part(self, ring, ivory, Vector3.ZERO)
	var thread := CylinderMesh.new()
	thread.radial_segments = 4
	thread.rings = 0
	thread.height = 1.0
	thread.top_radius = 0.006
	thread.bottom_radius = 0.006
	thread.material = ivory
	_strand.transform_format = MultiMesh.TRANSFORM_3D
	_strand.mesh = thread
	_strand.instance_count = SEGMENTS
	var line := MultiMeshInstance3D.new()
	line.multimesh = _strand
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)


func request_action() -> void:
	_requested = true


func cancel() -> void:
	if not _requested and phase == Phase.IDLE:
		return
	_requested = false
	phase = Phase.IDLE
	hide()


func advance(delta: float, camera: Camera3D, body: CharacterBody3D, rod: Node3D, night: bool) -> void:
	if phase == Phase.IDLE and not _requested:
		return
	var pressed := _requested
	_requested = false
	if phase == Phase.IDLE:
		_cast(camera, body, rod, night)
		return
	if camera.global_position.distance_to(_point) > RANGE + 2.0:
		cancel()
		message.emit("A linha ficou esticada demais.")
		return

	_elapsed += delta
	match phase:
		Phase.CASTING:
			if _elapsed >= CAST_SECONDS:
				_elapsed -= CAST_SECONDS
				phase = Phase.WAITING
		Phase.WAITING:
			if _elapsed >= _delay:
				_elapsed = 0.0
				phase = Phase.BITE
			elif pressed:
				cancel()
				message.emit("Linha recolhida antes da fisgada.")
		Phase.BITE:
			if _elapsed > BITE_SECONDS:
				cancel()
				message.emit("O peixe escapou.")
			elif pressed:
				cancel()
				caught.emit()


func _cast(camera: Camera3D, body: CharacterBody3D, rod: Node3D, night: bool) -> void:
	if not _ocean:
		return
	var eye := camera.global_position
	var heading := -camera.global_basis.z
	var height := eye.y - _ocean.global_position.y
	if height <= 0.0 or heading.y > 0.28:
		message.emit("Na superfície, mire na água para pescar.")
		return
	var distance := minf(RANGE, height / maxf(-heading.y, 0.001))
	_point = eye + heading * distance
	_point.y = _ocean.global_position.y
	# Check line of sight and minimum depth. Aiming through the deck, a mast
	# or an island cannot produce a bite. Floating pickups are on layer 2.
	var space := body.get_world_3d().direct_space_state
	var sight := PhysicsRayQueryParameters3D.create(eye, _point, 1, [body.get_rid()])
	var depth := PhysicsRayQueryParameters3D.create(_point + Vector3.UP * 0.45, _point + Vector3.DOWN, 1, [body.get_rid()])
	if eye.distance_squared_to(_point) < 2.25 or not space.intersect_ray(sight).is_empty() or not space.intersect_ray(depth).is_empty():
		message.emit("Mire em água livre, além da margem ou do convés.")
		return
	_origin = rod.to_global(Kit.TIP)
	_elapsed = 0.0
	_delay = randf_range(1.9, 4.3) * (0.68 if night else 1.0)
	phase = Phase.CASTING
	message.emit("")
	show()
	update_line(rod)


func prompt() -> String:
	match phase:
		Phase.CASTING: return "Lançando…"
		Phase.WAITING: return "Aguarde a fisgada   ·   [G] Recolher"
		Phase.BITE: return "[G] Puxe agora!"
		_: return ""


func rod_lift() -> float:
	match phase:
		Phase.CASTING: return 0.48 * sin(TAU * _elapsed / CAST_SECONDS) * (1.0 - _elapsed / CAST_SECONDS)
		Phase.BITE: return -0.16 + 0.035 * sin(_elapsed * 26.0)
		_: return 0.0


func update_line(rod: Node3D) -> void:
	if phase == Phase.IDLE:
		return
	var bob := _point
	bob.y = _ocean.height_at(_point) + 0.04
	_ring.visible = phase == Phase.BITE or (phase == Phase.WAITING and _elapsed < 0.5)
	if _ring.visible:
		_ring.position = bob
		_ring.scale = Vector3.ONE * (0.35 + fmod(_elapsed, 0.50) * 2.3)
	if phase == Phase.CASTING:
		var t := clampf(_elapsed / CAST_SECONDS, 0.0, 1.0)
		bob = _origin.lerp(bob, t) + Vector3.UP * 3.8 * t * (1.0 - t)
	elif phase == Phase.BITE:
		bob.y += -0.135 + 0.047 * sin(_elapsed * 24.0)
	_float.position = bob
	var tip := rod.to_global(Kit.TIP)
	var last := tip
	var slack := 0.08 if phase == Phase.BITE else 0.40
	for i in range(SEGMENTS):
		var t := float(i + 1) / SEGMENTS
		var end := tip.lerp(bob + Vector3.UP * 0.20, t) + Vector3.DOWN * slack * t * (1.0 - t)
		var axis := end - last
		var frame := Basis(Quaternion(Vector3.UP, axis.normalized())) if axis.length_squared() > 0.000001 else Basis.IDENTITY
		frame.y *= axis.length()
		_strand.set_instance_transform(i, Transform3D(frame, last.lerp(end, 0.5)))
		last = end
