extends RefCounted

## Scene offsets arrange the parts for editing in Blender. Only local vertices
## belong at the gameplay pivots. All props share one shader and one mesh per part.
const LIBRARIES := [
	preload("res://assets/models/raft/castaway_kit.glb"),
	preload("res://assets/models/raft/raft_fittings.glb"),
	preload("res://assets/models/raft/stores.glb"),
]
const FINISH := preload("res://shaders/nautical.gdshader")

static var _parts: Dictionary[StringName, ArrayMesh] = {}
static var _finish := ShaderMaterial.new()


static func mesh(id: StringName) -> ArrayMesh:
	if _parts.is_empty():
		_finish.shader = FINISH
		for library: PackedScene in LIBRARIES:
			var source := library.instantiate()
			for item: MeshInstance3D in source.get_children():
				var asset := item.mesh as ArrayMesh
				asset.surface_set_material(0, _finish)
				_parts[item.name] = asset
			source.free()
	return _parts[id]


static func attach(parent: Node3D, id: StringName, offset := Vector3.ZERO) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	visual.name = id
	visual.mesh = mesh(id)
	visual.position = offset
	parent.add_child(visual)
	return visual
