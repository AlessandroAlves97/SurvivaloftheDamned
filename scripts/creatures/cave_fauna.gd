extends MeshInstance3D

## Ambient animals share two meshes across all loaded tiles. Only their paths
## move on the CPU. The vertex shader animates fins, bells and tentacles.
const SKIN := preload("res://shaders/cave_fauna.gdshader")
const RAY := preload("res://assets/models/creatures/eagle_ray.glb")
const NETTLE := preload("res://assets/models/creatures/sea_nettle.glb")
var _jelly := false
var _phase := 0.0
var _bend := 0.0
var _length := 0.0
var _origin: Vector3
var _bob := 0.0


static func populate(passage: Node3D, cave: Dictionary, meshes: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = cave.seed ^ 2773
	for i in (1 if cave.tier == 0 else 4):
		var animal := new()
		animal._jelly = i > 0 or cave.tier == 2
		animal.name = ("Medusa" if animal._jelly else "Arraia") + str(i)
		animal._bend = cave.bend
		animal._length = cave.length
		animal._phase = rng.randf_range(0.0, TAU)
		var kind := "jelly" if animal._jelly else "ray"
		if not meshes.has(kind):
			meshes[kind] = _model(animal._jelly)
		animal.mesh = meshes[kind]
		animal.scale = Vector3.ONE * rng.randf_range(0.66, 1.0)
		animal._origin = Vector3((-1 if i % 2 else 1) * 1.24, rng.randf_range(2.12, 3.05),
			(-1 if i < 2 else 1) * (cave.length * 0.5 - 0.4))
		animal._bob = rng.randf_range(0.5, 1.9)
		animal.extra_cull_margin = 0.8
		animal.visibility_range_end = 46.0
		animal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		animal.add_to_group("cave_fauna")
		passage.add_child(animal)
		animal._process(0.0)


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * (0.56 if _jelly else 0.21), TAU)
	if _jelly:
		position = _origin + Vector3(0.21 * cos(_phase), 0.26 * sin(_phase) + 0.065 * sin(_phase * 4.0 + _bob), 0.22 * sin(_phase))
	else:
		var t := 0.5 + 0.49 * cos(_phase)
		position = Vector3(_bend * sin(t * PI) + 1.1 * sin(_phase), 2.13 + 0.22 * cos(_phase),
			(t - 0.5) * _length)
		var dt := -0.49 * sin(_phase)
		var dx := _bend * PI * cos(t * PI) * dt + 1.1 * cos(_phase)
		rotation.y = atan2(-dx, -dt * _length)
		rotation.z = 0.28 * cos(_phase)
		rotation.x = 0.035 * dt


static func _model(jelly: bool) -> ArrayMesh:
	var source := (NETTLE if jelly else RAY).instantiate()
	var mesh := (source.get_node("Body") as MeshInstance3D).mesh.duplicate() as ArrayMesh
	var material := ShaderMaterial.new()
	material.shader = SKIN
	material.set_shader_parameter("jelly", jelly)
	mesh.surface_set_material(0, material)
	if jelly:
		# Draw the translucent hood last so it tints the organs underneath.
		var bell := (source.get_node("Bell") as MeshInstance3D).mesh
		var glass := material.duplicate() as ShaderMaterial
		glass.render_priority = 1
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bell.surface_get_arrays(0))
		mesh.surface_set_material(1, glass)
	source.free()
	return mesh
