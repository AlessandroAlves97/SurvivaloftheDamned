extends CPUParticles3D

func _ready() -> void:
	emitting = false
	amount = 380
	lifetime = 0.76
	local_coords = false
	emission_shape = EMISSION_SHAPE_BOX
	emission_box_extents = Vector3(6, 0.3, 6)
	direction = Vector3.DOWN
	spread = 3.0
	gravity = Vector3(0, -3, 0)
	initial_velocity_min = 13.0
	initial_velocity_max = 15.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.73, 0.86, 0.94, 0.38)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.009, 0.23, 0.009)
	drop.material = mat
	mesh = drop
	position = Vector3.UP * 6.0
