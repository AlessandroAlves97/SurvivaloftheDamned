extends MeshInstance3D

## Wave vectors (x, z), angular speed and amplitude. CPU and shader share
## the same constants, phase and world coordinates, including across pauses.
const WAVES: Array[Vector4] = [
	Vector4(0.42, 0.24, 1.10, 0.086),
	Vector4(-0.63, 0.54, -1.43, 0.052),
	Vector4(1.32, 1.18, 1.87, 0.026),
]
const GRID_STEP := 0.5

var vessel: Node3D
var _elapsed := 0.0
@onready var _water := get_active_material(0) as ShaderMaterial


func _ready() -> void:
	add_to_group("ocean_surface")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_water.set_shader_parameter("waves", WAVES)
	_water.set_shader_parameter("grid_step", GRID_STEP)
	_water.set_shader_parameter("hold_half", Vector2.ZERO)


func _process(delta: float) -> void:
	# The world stops calling follow() in the pause menu. Keep the water moving.
	if get_tree().paused:
		_advance_waves(delta)


func _advance_waves(delta: float) -> void:
	_elapsed = wrapf(_elapsed + delta, 0.0, TAU * 100.0)
	_water.set_shader_parameter("wave_time", _elapsed)


func follow(point: Vector3, delta: float) -> void:
	_advance_waves(delta)
	if vessel and vessel.tier:
		var p := vessel.global_position
		var right := vessel.global_basis.x
		_water.set_shader_parameter("hold_half",vessel.Plans.hold(vessel.tier)+Vector2(.1,.1))
		_water.set_shader_parameter("ship_frame",Vector4(p.x,p.z,right.x,right.z))
	global_position = Vector3(snappedf(point.x, GRID_STEP), global_position.y, snappedf(point.z, GRID_STEP))


func height_at(point: Vector3) -> float:
	var height := global_position.y
	for wave: Vector4 in WAVES:
		height += wave.w * sin(wave.x * point.x + wave.y * point.z + wave.z * _elapsed)
	return height


# Drifting salvage slides along the outside of the hull instead of crossing the hold.
func outside_hull(at: Vector3, radius: float) -> Vector3:
	if not vessel or not vessel.tier or at.distance_squared_to(vessel.global_position) > 256:
		return at
	var local := vessel.to_local(at)
	var limit: Vector2 = vessel.Plans.half(vessel.tier)+Vector2.ONE*radius
	if absf(local.x) < limit.x and absf(local.z) < limit.y:
		local.x = limit.x if local.x >= 0 else -limit.x
	return vessel.to_global(local)
