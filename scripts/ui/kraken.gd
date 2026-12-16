extends SubViewport

# Two orthographic views packed into one small transparent render target.
# Each station is a center and a radius in pixels of the 1672 x 941 painting.
const SKIN := preload("res://shaders/kraken_skin.gdshader")
const ART := preload("res://assets/ui/menu/abyss.png")
const SIDES := 24
const CROWN := [
	Vector3(1302,241,43), Vector3(1329,216,42), Vector3(1349,190,39),
	Vector3(1357,161,36), Vector3(1355,130,34), Vector3(1345,103,31),
	Vector3(1326,80,28), Vector3(1302,64,25), Vector3(1273,54,22),
	Vector3(1243,50,19), Vector3(1215,53,16), Vector3(1190,63,14),
	Vector3(1172,78,12), Vector3(1161,98,10), Vector3(1159,116,8.8),
	Vector3(1164,133,7.2), Vector3(1175,145,5.6), Vector3(1187,148,4.5),
	Vector3(1196,144,3.6), Vector3(1199,136,2.8), Vector3(1197,129,2.1),
	Vector3(1192,126,1.6), Vector3(1187,127,1.2), Vector3(1185,132,0.8),
	Vector3(1187,135,0.2)
]
const NEAR := [
	Vector3(1447,748,65), Vector3(1473,689,67), Vector3(1495,635,68),
	Vector3(1529,581,69), Vector3(1576,534,70), Vector3(1634,501,71),
	Vector3(1697,485,73), Vector3(1770,484,74)
]
var _clock := 0.0
var _crown: Skeleton3D
var _near: Skeleton3D


func _ready() -> void:
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	lens.size = size.y
	lens.position = Vector3(size.x * 0.5, -size.y * 0.5, 260)
	add_child(lens)
	_crown = _arm(CROWN, Vector2(1050, 0))
	_near = _arm(NEAR, Vector2(1320, 100))
	get_parent().get_node("Wreck").material.set_shader_parameter("kraken", get_texture())


func _arm(points: Array, origin: Vector2) -> Skeleton3D:
	var bones := Skeleton3D.new()
	add_child(bones)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cups := SurfaceTool.new()
	cups.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := Vector3.ZERO
	var ring := 0
	var cup_offset := 0
	# Intermediate rings keep the taper and the inside of the curl smooth.
	for i in range((points.size() - 1) * 2 + 1):
		var n := i >> 1
		var p: Vector3 = points[n]
		if i % 2 == 1:
			p = p.cubic_interpolate(points[n + 1], points[maxi(n - 1, 0)], points[mini(n + 2, points.size() - 1)], 0.5)
		var center := Vector3(p.x - origin.x, origin.y - p.y, 0.0)
		var tangent: Vector3 = points[mini(n + 1, points.size() - 1)] - points[maxi(n - 1 + i % 2, 0)]
		var side := Vector3(tangent.y, tangent.x, 0).normalized()
		bones.add_bone("Ring%d" % i)
		if i > 0:
			bones.set_bone_parent(i, i - 1)
		bones.set_bone_rest(i, Transform3D(Basis.IDENTITY, center - previous))
		bones.reset_bone_pose(i)
		previous = center
		surface.set_bones(PackedInt32Array([i, 0, 0, 0]))
		surface.set_weights(PackedFloat32Array([1, 0, 0, 0]))
		if origin.y == 0 and i >= 4 and i < 33:
			var patch := Vector2(p.x - side.x * p.z * 0.54, p.y + side.y * p.z * 0.54)
			cup_offset = _sucker(cups, i, cup_offset, center, side, p.z, patch / ART.get_size())
		for j in SIDES:
			var angle := TAU * j / SIDES
			var normal := side * cos(angle) + Vector3.BACK * sin(angle)
			var offset := normal * p.z
			# Project the original skin in the rest pose. UVs stay on the flesh as it turns.
			var uv := Vector2(p.x, p.y) + Vector2(offset.x, -offset.y) * 0.89
			if origin.y > 0:
				uv.y += 9.0 * smoothstep(1490, 1620, uv.x) + 0.40 * maxf(0, uv.x - 1668.0)
			surface.set_uv(uv / ART.get_size())
			surface.set_normal(normal)
			surface.add_vertex(center + offset)
			if i > 0:
				var a := ring + j
				var b := ring + (j + 1) % SIDES
				for index: int in [a - SIDES, b - SIDES, a, a, b - SIDES, b]:
					surface.add_index(index)
		ring += SIDES
	var body := MeshInstance3D.new()
	var tube := surface.commit()
	if cup_offset > 0:
		cups.commit(tube)
	body.mesh = tube
	var skin := ShaderMaterial.new()
	skin.shader = SKIN
	skin.set_shader_parameter("painting", ART)
	body.material_override = skin
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.skeleton = ^".."
	body.skin = bones.create_skin_from_rest_transforms()
	body.extra_cull_margin = 80.0
	bones.add_child(body)
	return bones


# Each sucker has a shallow recessed center and a raised lip. Its base follows
# one cross-section so it stays attached even when the tip coils tightly.
func _sucker(cups: SurfaceTool, bone: int, first: int, center: Vector3, side: Vector3, r: float, uv: Vector2) -> int:
	var axis := (-side + Vector3.BACK * (0.22 if bone % 2 == 0 else 0.37)).normalized()
	var along := side.cross(Vector3.BACK)
	var across := axis.cross(along)
	var base := center + axis * (r * 0.96)
	const PROFILE := [Vector2(.16, 0), Vector2(.21, .12), Vector2(.14, .16), Vector2(.09, .09), Vector2(0, .06)]
	const SLICES := 10
	cups.set_bones(PackedInt32Array([bone, 0, 0, 0]))
	cups.set_weights(PackedFloat32Array([1, 0, 0, 0]))
	cups.set_uv(uv)
	var start := first
	for k in PROFILE.size():
		var d: Vector2 = PROFILE[k]
		for j in SLICES:
			var a := TAU * j / SLICES
			var radial := across * cos(a) + along * sin(a)
			var normal: Vector3 = radial if k < 2 else (axis if k == 2 else -radial)
			cups.set_normal(normal)
			cups.add_vertex(base + (radial * d.x + axis * d.y) * r)
			if k > 0:
				var u := start + j
				var v := start + (j + 1) % SLICES
				for index: int in [u - SLICES, v - SLICES, u, u, v - SLICES, v]:
					cups.add_index(index)
		start += SLICES
	return start


func _process(delta: float) -> void:
	_clock += delta
	# Successive joints follow the root. Rotations preserve the length of each
	# segment, while the thin tip can curl much further than the thick base.
	for i in range(4, _crown.get_bone_count()):
		var t := float(i) / (_crown.get_bone_count() - 1)
		var phase := _clock * 0.70 - t * 5.3
		var bend := (0.014 + 0.068 * smoothstep(0.43, 0.95, t)) * sin(phase)
		bend += 0.033 * smoothstep(0.35, 0.6, t) * sin(_clock * 0.55 - 2.3)
		bend += 0.026 * t * t * sin(phase * 1.63 - 0.6)
		var twist := 0.021 * sin(phase + 1.7)
		_crown.set_bone_pose_rotation(i, Quaternion(Vector3.BACK, bend) * Quaternion(Vector3.UP, twist))
	for i in range(2, _near.get_bone_count()):
		var phase := _clock * 0.46 - 0.31 * i
		var lift := 0.010 * (1.0 + sin(phase))
		_near.set_bone_pose_rotation(i, Quaternion(Vector3.BACK, lift) * Quaternion(Vector3.UP, 0.024 * cos(phase)))
