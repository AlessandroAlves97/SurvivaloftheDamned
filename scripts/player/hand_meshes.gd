extends RefCounted

# Sections are measured in mm along local Z (wrist to elbow).
# Each ring stores z, half-width, half-height and vertical offset.
var _skin := StandardMaterial3D.new()
var _joints: Array[Node3D] = []
var _thumb: Node3D
var _side: float


func build(arm: Node3D, hand: Node3D, fingers: Node3D, side: float) -> MeshInstance3D:
	_side = side
	_skin.vertex_color_use_as_albedo = true
	_skin.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	_skin.roughness = 0.68
	_skin.metallic_specular = 0.16
	var forearm := _shape(arm, [
		Vector4(-18, 24, 16, 0), Vector4(-10, 30, 18, 0), Vector4(0, 32, 20, 0), Vector4(13, 33, 22, 0),
		Vector4(27, 33, 22, 0), Vector4(48, 35, 24, 0), Vector4(98, 40, 31, -2),
		Vector4(161, 47, 40, -4), Vector4(199, 48, 42, -4), Vector4(229, 45, 41, -3),
		Vector4(263, 40, 38, -1), Vector4(275, 31, 30, 0)])
	forearm.position = hand.position
	_shape(hand, [
		Vector4(-84, 25, 8, -3), Vector4(-75, 39, 15, -1), Vector4(-64, 42, 17, -1),
		Vector4(-43, 41, 19, -1), Vector4(-26, 37, 20, -2), Vector4(-11, 33, 20, 0),
		Vector4(0, 32, 20, 0), Vector4(6, 30, 19, 0), Vector4(11, 24, 15, 0)])
	_thumb = _shape(hand, [
		Vector4(-63, 3, 4, -5), Vector4(-60, 9, 8, -4), Vector4(-49, 10, 9, -2),
		Vector4(-38, 11, 10, 0), Vector4(-28, 12, 11, -1),
		Vector4(-13, 16, 14, -2), Vector4(5, 18, 15, -2), Vector4(17, 11, 10, 0)], true)
	_thumb.position = Vector3(side * 0.027, -0.006, -0.035)
	fingers.position.z = -0.072
	for i in range(4):
		var length: float = [0.97, 1.04, 0.96, 0.76][i]
		var width: float = [1.04, 1.0, 0.95, 0.84][i]
		var proximal := _shape(fingers, [
			Vector4(-41, 7, 7, -1), Vector4(-36, 10, 10, 0), Vector4(-22, 9, 9, -1),
			Vector4(-8, 10, 11, 0), Vector4(1, 10, 13, 0), Vector4(8, 7, 9, 0), Vector4(12, 3, 4, -2)])
		proximal.position = Vector3((0.027 - i * 0.018) * side, -0.001, 0.004 if i == 3 else -0.002)
		proximal.scale = Vector3(width, width, length)
		proximal.rotation.y = (i - 1.25) * 0.012 * side
		var tip := _shape(proximal, [
			Vector4(-43, 3, 4, -8), Vector4(-40, 7, 7, -7), Vector4(-34, 8, 8, -6),
			Vector4(-22, 8, 8, -2), Vector4(-18, 9, 9, -1), Vector4(-7, 8, 9, 0),
			Vector4(0, 9, 9, 0), Vector4(6, 5, 5, 0)], true)
		tip.position.z = -0.035
		_joints.append(tip)
	return forearm


func flex(curl: float) -> void:
	var grip := clampf(-curl / 51.0, 0.0, 1.0)
	for i in range(4):
		_joints[i].rotation_degrees.x = -4.0 - grip * (68.0 + i * 5.0)
	_thumb.rotation_degrees = Vector3(-8.0 - grip * 30.0, _side * lerpf(-40, 12, grip), _side * 20.0)


func _shape(parent: Node3D, rings: Array[Vector4], nail := false) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	const SIDES := 16
	for i in range(rings.size()):
		var ring: Vector4 = rings[i]
		var points := PackedVector3Array()
		for j in range(SIDES):
			var angle := j * TAU / SIDES
			points.append(Vector3(cos(angle) * ring.y, sin(angle) * ring.z + ring.w, ring.x) * 0.001)
		if i > 0:
			for j in range(SIDES):
				var k := (j + 1) % SIDES
				var tone := Color("a6674b")
				if nail and i == 2 and j in [2, 3, 4, 5]:
					tone = Color("cb9075")
				surface.set_color(tone)
				for p: Vector3 in [previous[j], points[j], points[k], previous[j], points[k], previous[k]]:
					surface.add_vertex(p)
		if i == 0 or i == rings.size() - 1:
			surface.set_color(Color("a9694c"))
			for j in range(1, SIDES - 1):
				surface.add_vertex(points[0])
				surface.add_vertex(points[j if i == 0 else j + 1])
				surface.add_vertex(points[j + 1 if i == 0 else j])
		previous = points
	surface.generate_normals()
	surface.index()
	surface.set_material(_skin)
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh
