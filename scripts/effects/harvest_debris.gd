extends RefCounted

static var wood_chip: BoxMesh = _make_wood_chip()


static func scatter(parent: Node3D, mesh: Mesh, impact: Vector3, count: int, size: float, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var debris := Node3D.new()
	parent.add_child(debris)
	debris.global_position = impact
	var motion := debris.create_tween().set_parallel()
	for i in range(count):
		var azimuth: float = rng.randf_range(0.0, TAU)
		var outward := Vector3(cos(azimuth), 0.0, sin(azimuth))
		var distance: float = rng.randf_range(0.25, 0.85)
		var chip := MeshInstance3D.new()
		chip.mesh = mesh
		chip.position = outward * size * 0.3
		chip.rotation = Vector3(azimuth, azimuth * 0.6, -azimuth)
		chip.scale = Vector3.ONE * size * rng.randf_range(0.6, 1.3)
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		debris.add_child(chip)
		var flight: Vector3 = outward * distance + Vector3.UP * rng.randf_range(0.10, 0.28)
		motion.tween_property(chip, "position", chip.position + flight, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_property(chip, "rotation", chip.rotation + Vector3(4.0, azimuth, -2.0), 0.40)
		motion.tween_property(chip, "position:y", -0.65, 0.24).set_delay(0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		motion.tween_property(chip, "scale", Vector3.ZERO, 0.17).set_delay(0.28)
	motion.chain().tween_callback(debris.queue_free)


static func _make_wood_chip() -> BoxMesh:
	var chip := BoxMesh.new()
	chip.size = Vector3(0.38, 0.17, 1.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("b58858")
	material.roughness = 0.91
	chip.material = material
	return chip
