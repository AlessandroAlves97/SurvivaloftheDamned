@tool
extends EditorScenePostImport

## Group the Sculta solids by joint. Origins are in Godot metres, snout at -Z.
const SOCKETS := {
	"reef": Vector3(0.078, -0.006, -0.104),
	"fan": Vector3(0.056, -0.003, -0.079),
	"silver": Vector3(0.074, -0.001, -0.129),
	"angler": Vector3(0.208, -0.012, -0.065),
}
const TAIL := {"reef": 0.240, "fan": 0.204, "silver": 0.339, "angler": 0.260}


func _post_import(scene: Node) -> Object:
	var species := get_source_file().get_file().get_basename()
	var deep := species == "angler"
	var result := Node3D.new()
	result.name = scene.name
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/anglerfish.gdshader") if deep else preload("res://shaders/fish_scales.gdshader")
	var socket: Vector3 = SOCKETS[species]
	var pivots := {
		"Body": Vector3.ZERO, "TailPivot": Vector3.BACK * TAIL[species],
		"Fin_L": socket, "Fin_R": socket * Vector3(-1, 1, 1),
		"Lure": Vector3(0, 0.168, -0.161),
	}
	var parts: Dictionary[String, SurfaceTool] = {}
	for item: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var joint := _joint(String(item.name).to_lower())
		if not parts.has(joint):
			parts[joint] = SurfaceTool.new()
			parts[joint].begin(Mesh.PRIMITIVE_TRIANGLES)
		var pose := item.transform
		pose.origin -= pivots[joint]
		for i in item.mesh.get_surface_count():
			_append(parts[joint], item.mesh, i, pose, deep)
	for joint: String in parts:
		var piece := MeshInstance3D.new()
		piece.name = joint
		piece.position = pivots[joint]
		parts[joint].index()
		piece.mesh = parts[joint].commit()
		piece.mesh.surface_set_material(0, skin)
		result.add_child(piece)
		piece.owner = result
	if deep:
		var glow := Marker3D.new()
		glow.name = "Glow"
		glow.position = Vector3(0, 0.285, -0.441)
		result.add_child(glow)
		glow.owner = result
	scene.free()
	return result


func _joint(id: String) -> String:
	if id.begins_with("tail"):
		return "TailPivot"
	if id.begins_with("left"):
		return "Fin_R"
	if id.begins_with("right"):
		return "Fin_L"
	if id.begins_with("lure"):
		return "Lure"
	return "Body"


# Reuse the game's fish shaders. UV.x selects a finish and COLOR carries the paint.
func _finish(id: String, deep: bool) -> float:
	match id:
		"Iris", "Glint", "Ink": return 0.48
		"Enamel": return 0.28
		"Throat": return 0.68
		"Gums": return 0.86
		"Light": return 0.98
		"Web", "Ray", "Hem": return 0.1 if deep else 0.28
		_: return 0.1


func _append(dest: SurfaceTool, mesh: Mesh, surface: int, pose: Transform3D, deep: bool) -> void:
	var data := mesh.surface_get_arrays(surface)
	var mat := mesh.surface_get_material(surface) as StandardMaterial3D
	var normal_transform := pose.basis.inverse().transposed()
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var colors: PackedColorArray = data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	dest.set_uv(Vector2(_finish(mat.resource_name, deep), 0.5))
	dest.set_color(mat.albedo_color.srgb_to_linear())
	for idx in indices:
		if not colors.is_empty():
			dest.set_color(colors[idx])
		dest.set_normal((normal_transform * normals[idx]).normalized())
		dest.add_vertex(pose * vertices[idx])
