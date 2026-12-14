extends Node

@export_range(1.0, 3600.0, 1.0, "or_greater") var day_length_seconds: float = 2400.0
@export_range(0.0, 24.0, 0.25) var day_start_hour: float = 6.0
@export var sun: DirectionalLight3D
@export var moon: DirectionalLight3D
@export var world_environment: WorldEnvironment

var time_of_day: float = 6.0
var night_factor: float = 0.0
var is_night: bool = false
var shadows_enabled := true
var _sky_material: ShaderMaterial
var _sky_hour := -1.0
var _wind := 0.0


func _ready() -> void:
	time_of_day = wrapf(day_start_hour, 0.0, 24.0)
	if world_environment and world_environment.environment and world_environment.environment.sky:
		_sky_material = world_environment.environment.sky.sky_material as ShaderMaterial
	advance(0.0)


func advance(delta: float) -> void:
	time_of_day = wrapf(time_of_day + delta * 24.0 / maxf(day_length_seconds, 1.0), 0.0, 24.0)
	var angle: float = (time_of_day - 6.0) * TAU / 24.0
	var sun_height: float = sin(angle)
	night_factor = 1.0 - smoothstep(-0.25, 0.25, sun_height)
	is_night = time_of_day < 6.0 or time_of_day >= 18.0

	var sun_direction := Vector3(cos(angle), sun_height, -0.3).normalized()
	if sun:
		sun.look_at(sun.global_position - sun_direction, Vector3.UP)
		sun.light_energy = 1.18 * smoothstep(-0.12, 0.41, sun_height)
		sun.shadow_enabled = shadows_enabled and sun_height > 0.02
		sun.light_color = Color("ffac71").lerp(Color("fff2da"), smoothstep(0.0, 0.48, sun_height))

	var moon_direction := Vector3(-cos(angle), -sun_height * 0.50, -0.92).normalized()
	if moon:
		moon.look_at(moon.global_position - moon_direction, Vector3.UP)
		moon.shadow_enabled = shadows_enabled and sun_height < -0.02
		moon.light_energy = 0.44 * smoothstep(0.0, 0.5, -sun_height)

	# Updating the reflection cubemap every frame is expensive on Compatibility.
	_wind = wrapf(_wind + delta, 0.0, 10000.0)
	if _sky_material and absf(_sky_hour - time_of_day) >= 0.005:
		_sky_hour = time_of_day
		_sky_material.set_shader_parameter("wind_time", _wind)
		_sky_material.set_shader_parameter("night_factor", night_factor)
		_sky_material.set_shader_parameter("sun_direction", sun_direction)
		_sky_material.set_shader_parameter("moon_direction", moon_direction)
