@tool
extends EditorScenePostImport

## Sculta exports each stave, nail and dial marking as a node. Combine rigid parts
## on import, keeping only the hinge and needle pivots. The GLBs stay untouched.
const FINISH := preload("res://shaders/nautical.gdshader")
const SWATCH := {
	"Haft": 0, "Oak": 1, "Pine": 1, "Heartwood": 1, "Walnut": 1, "Pitch": 1,
	"Iron": 2, "Pewter": 2, "Brass": 2, "Highlight": 2, "Steel": 2,
	"Flax": 3, "Twine": 3, "Hemp": 3, "Bark": 3, "Rush": 3,
	"Basalt": 4, "Flint": 4,
}


func _post_import(scene: Node) -> Object:
	var result := Node3D.new()
	result.name = scene.name
	var finish := ShaderMaterial.new()
	finish.shader = FINISH
	var compass := get_source_file().ends_with("compass.glb")
	var pivots := {"Body": Vector3.ZERO, "Needle": Vector3(0, 0.004, 0),
		"Lid": Vector3(0, 0.003, -0.066) if compass else Vector3(0, 0.331, -0.265)}
	var parts: Dictionary[String, SurfaceTool] = {}
	for item: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var id := String(item.name).to_lower()
		var group := "Lid" if id.begins_with("lid") else "Needle" if id.begins_with("needle") else "Body"
		if not parts.has(group):
			parts[group] = SurfaceTool.new()
			parts[group].begin(Mesh.PRIMITIVE_TRIANGLES)
		var local := item.transform
		local.origin -= pivots[group]
		for i in item.mesh.get_surface_count():
			_append(parts[group], item.mesh, i, local)
	for group: String in parts:
		var piece := MeshInstance3D.new()
		piece.name = group
		piece.position = pivots[group]
		parts[group].index()
		piece.mesh = parts[group].commit()
		piece.mesh.surface_set_material(0, finish)
		result.add_child(piece)
		piece.owner = result
	scene.free()
	return result


func _append(dest: SurfaceTool, mesh: Mesh, surface: int, pose: Transform3D) -> void:
	var data := mesh.surface_get_arrays(surface)
	var mat := mesh.surface_get_material(surface) as StandardMaterial3D
	var pigment := mat.albedo_color.srgb_to_linear()
	var swatch: int = SWATCH.get(mat.resource_name, 6)
	if mat.resource_name == "Walnut":
		swatch = 0
	elif swatch == 1 and mesh.get_aabb().size.z > mesh.get_aabb().size.x:
		swatch = 8
	# Flush dial markings only need their printed face. Don't draw the hidden
	# backs or the flanks of the tiny raised solids from the CAD export.
	var print_only := mat.resource_name in ["Ink", "Ochre", "Ivory"]
	var normal_transform := pose.basis.inverse().transposed()
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	dest.set_uv(Vector2((swatch + 0.5) / 5.0, 0.5))
	dest.set_color(pigment)
	for triangle in range(0, indices.size(), 3):
		if print_only and (normal_transform * normals[indices[triangle]]).y < 0.9:
			continue
		for corner in 3:
			var idx := indices[triangle + corner]
			dest.set_normal((normal_transform * normals[idx]).normalized())
			dest.add_vertex(pose * vertices[idx])
