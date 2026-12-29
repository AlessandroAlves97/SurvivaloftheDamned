extends StaticBody3D

const MODEL := preload("res://assets/models/creatures/shark_steak.glb")
const SKIN := preload("res://shaders/steak.gdshader")
static var _mesh: Mesh
var portions := 1


static func mesh() -> Mesh:
	if not _mesh:
		var model := MODEL.instantiate()
		_mesh = model.find_children("*", "MeshInstance3D", true, false)[0].mesh
		model.free()
	return _mesh


static func skin(roast := 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SKIN
	mat.set_shader_parameter("roast", roast)
	return mat


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("shark_meat")
	collision_layer = 2
	collision_mask = 0
	var shape := SphereShape3D.new()
	shape.radius = 0.38
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)
	var material := skin()
	var bundle := Node3D.new()
	add_child(bundle)
	var drift := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(bundle, "position:y", 0.065, 1.5)
	drift.tween_property(bundle, "position:y", -0.065, 1.5)
	for i in mini(portions, 3):
		var cut := MeshInstance3D.new()
		cut.mesh = mesh()
		cut.material_override = material
		cut.position = Vector3(0.046 * i, 0.067 * i - 0.06, 0)
		cut.rotation.y = i * 0.88
		cut.visibility_range_end = 27.0
		bundle.add_child(cut)


func get_interaction_prompt() -> String:
	return "[E] Recolher carne de tubarão (×%d)" % portions


func interact(player: Node) -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	player.receive_resources({"shark_meat": portions}, "+%d carne de tubarão" % portions)
