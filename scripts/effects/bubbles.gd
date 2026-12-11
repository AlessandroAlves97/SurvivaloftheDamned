extends CPUParticles3D


func _ready() -> void:
	var bubble_material := StandardMaterial3D.new()
	bubble_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bubble_material.vertex_color_use_as_albedo = true
	bubble_material.albedo_color = Color(0.72, 0.91, 1.0, 0.48)

	var bubble_mesh := SphereMesh.new()
	bubble_mesh.radius = 0.02
	bubble_mesh.height = 0.04
	bubble_mesh.radial_segments = 8
	bubble_mesh.rings = 4
	bubble_mesh.material = bubble_material
	mesh = bubble_mesh

	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	color_ramp = fade
	amount = 12
	lifetime = 1.5
	gravity = Vector3(0.0, 1.6, 0.0)
	emission_shape = EMISSION_SHAPE_SPHERE
	emission_sphere_radius = 0.12
	scale_amount_min = 0.55
	scale_amount_max = 1.0


func set_submerged(submerged: bool) -> void:
	if emitting == submerged:
		return
	visible = submerged
	if submerged:
		restart()
	else:
		emitting = false
