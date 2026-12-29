extends MeshInstance3D

## A short history of the moving tail in world space, independent of the
## parent's yaw. Fixed-rate samples keep the same decay at low frame rates.
const WAKE := preload("res://shaders/apex_wake.gdshader")
const INTERVAL := 1.0 / 20.0
const SEGMENTS := 54
# Local YZ profiles measured on both GLBs. The outer points include a
# soft margin and the middle point sits just inside the fork of the fin.
const WHITE := [Vector2(-0.57, 2.08), Vector2(0.14, 1.76), Vector2(1.19, 2.30)]
const HAMMER := [Vector2(-0.79, 2.04), Vector2(-0.04, 1.69), Vector2(1.09, 2.28)]
var _profile: Array
var _ribbon := ImmediateMesh.new()
var _points := PackedVector3Array()
var _spans := PackedVector3Array()
var _last := Vector3.ZERO
var _last_span := Vector3.ZERO
var _elapsed := 0.0


func _init(hammer: bool) -> void:
	_profile = HAMMER if hammer else WHITE


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = WAKE
	mat.set_shader_parameter("strength", 1.0)
	material_override = mat
	mesh = _ribbon


# Same displacement as swim() in shark_motion.gdshaderinc, at the fin's midplane.
func _fin(yz: Vector2, sweep: Vector2) -> Vector3:
	var u := yz.y - 0.35
	var fin := maxf(0.0, yz.y - 1.81)
	var x := sweep.x * u * minf(u, 1.46) + sweep.y * fin
	var slope := sweep.x * 2.0 * minf(u, 1.46) + sweep.y * smoothstep(0.0, 0.19, fin)
	return Vector3(x, yz.x, yz.y - x * slope * 0.45)


func advance(delta: float, frame: Transform3D, sweep: Vector2, sea_level: float) -> void:
	var lower := frame * _fin(_profile[0], sweep)
	var upper := frame * _fin(_profile[2], sweep)
	var tail := (lower + upper) * 0.5
	var span := (upper - lower) * 0.5
	_ribbon.clear_surfaces()
	if _points.is_empty() or tail.distance_squared_to(_last) > 144.0:
		_points = PackedVector3Array([tail])
		_spans = PackedVector3Array([span])
		_last_span = span
		_elapsed = 0.0
		_last = tail
		return
	_elapsed += delta
	while _elapsed >= INTERVAL:
		_elapsed -= INTERVAL
		_points.insert(0, tail.lerp(_last, _elapsed / delta))
		_spans.insert(0, span.lerp(_last_span, _elapsed / delta))
		if _points.size() > SEGMENTS:
			_points.resize(SEGMENTS)
			_spans.resize(SEGMENTS)
	_last = tail
	_last_span = span
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(tail) > 95.0 * 95.0:
		return
	# Water writes depth. Draw below it before the surface pass when viewed from above.
	var priority := 1 if camera.global_position.y < sea_level else -1
	if material_override.render_priority != priority:
		material_override.render_priority = priority
	# Cap the strip with a triangle following the curved cutout. Depth testing
	# hides its overlap with the skin. Only the older wake turns toward the view.
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	_ribbon.surface_set_uv(Vector2(0, 0.5))
	_ribbon.surface_add_vertex(frame * _fin(_profile[1], sweep))
	_ribbon.surface_set_uv(Vector2(0, 0))
	_ribbon.surface_add_vertex(lower)
	_ribbon.surface_set_uv(Vector2(0, 1))
	_ribbon.surface_add_vertex(upper)
	var view := tail.direction_to(camera.global_position)
	var side := (tail - _points[-1]).cross(view).normalized()
	if side.dot(span) < 0.0:
		side = -side
	var overhead := smoothstep(0.72, 1.0, absf(view.dot(span.normalized())))
	# Avoid a nearly zero-area triangle at a sample boundary.
	var first := 1 if _elapsed < 0.1 * INTERVAL else 0
	for i in range(first, _points.size()):
		var age := (i + _elapsed / INTERVAL) / SEGMENTS
		var point := _points[i]
		var spread := _spans[i].lerp(side * span.length(), overhead * smoothstep(0.0, 0.28, age))
		spread *= lerpf(1.0, 0.16, age)
		_ribbon.surface_set_uv(Vector2(age, 0))
		_ribbon.surface_add_vertex(point - spread)
		_ribbon.surface_set_uv(Vector2(age, 1))
		_ribbon.surface_add_vertex(point + spread)
	_ribbon.surface_end()
