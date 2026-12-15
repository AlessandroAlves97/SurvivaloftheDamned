extends MeshInstance3D

## Wave vectors (x, z), angular speed and amplitude. CPU and shader share
## the same constants, phase and world coordinates, including across pauses.
const WAVES: Array[Vector4] = [
	Vector4(0.42, 0.24, 1.10, 0.086),
	Vector4(-0.63, 0.54, -1.43, 0.052),
	Vector4(1.32, 1.18, 1.87, 0.026),
]
const GRID_STEP := 0.5

var _elapsed := 0.0
@onready var _water := get_active_material(0) as ShaderMaterial


func _ready() -> void:
	add_to_group("ocean_surface")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_water.set_shader_parameter("waves", WAVES)
	_water.set_shader_parameter("grid_step", GRID_STEP)


func _process(delta: float) -> void:
	# The world stops calling follow() in the pause menu. Keep the water moving.
	if get_tree().paused:
		_advance_waves(delta)


func _advance_waves(delta: float) -> void:
	_elapsed = wrapf(_elapsed + delta, 0.0, TAU * 100.0)
	_water.set_shader_parameter("wave_time", _elapsed)


func follow(point: Vector3, delta: float) -> void:
	_advance_waves(delta)
	global_position = Vector3(snappedf(point.x, GRID_STEP), global_position.y, snappedf(point.z, GRID_STEP))


func height_at(point: Vector3) -> float:
	var height := global_position.y
	for wave: Vector4 in WAVES:
		height += wave.w * sin(wave.x * point.x + wave.y * point.z + wave.z * _elapsed)
	return height
