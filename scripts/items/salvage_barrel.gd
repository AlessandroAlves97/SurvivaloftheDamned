extends StaticBody3D

## One starting cache. The barrel bobs in place, outside the plank respawn pool.
const OceanSurface := preload("res://scripts/world/ocean_surface.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
@onready var _ocean := get_tree().get_first_node_in_group("ocean_surface") as OceanSurface


func _ready() -> void:
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.8, 0.8, 1.0), 0.0)
	var timber := Meshes.material(Color.WHITE)
	timber.vertex_color_use_as_albedo = true
	var staves := SurfaceTool.new()
	staves.begin(Mesh.PRIMITIVE_TRIANGLES)
	staves.set_smooth_group(-1)
	for i in range(14):
		var axis := Vector3.RIGHT.rotated(Vector3.UP, (i + 0.02) * TAU / 14.0)
		var next := Vector3.RIGHT.rotated(Vector3.UP, (i + 0.98) * TAU / 14.0)
		staves.set_color(Color("824622").lerp(Color("bc8151"), ((i * 3) % 7) / 6.0))
		for side: float in [-1.0, 1.0]:
			var rim := Vector3.UP * (0.475 * side)
			var a := next if side > 0 else axis
			var b := axis if side > 0 else next
			for vertex: Vector3 in [a * 0.39, b * 0.39, rim + a * 0.32,
					rim + a * 0.32, b * 0.39, rim + b * 0.32]:
				staves.add_vertex(vertex)
	staves.generate_normals()
	Meshes.part(self, staves.commit(), timber, Vector3.ZERO).rotation.x = PI * 0.5
	var iron := Meshes.material(Color("41505a"))
	iron.metallic = 0.52
	iron.roughness = 0.48
	var oak := Meshes.material(Color("82512f"))
	_band(0.0, 0.31, 0.91, oak)
	_band(0.0, 0.404, 0.064, iron)
	for side: float in [-1.0, 1.0]:
		_band(side * 0.395, 0.352, 0.056, iron)
		_band(side * 0.444, 0.318, 0.020, oak)


func _band(z: float, radius: float, width: float, mat: Material) -> void:
	var band := CylinderMesh.new()
	band.radial_segments = 14
	band.rings = 0
	band.top_radius = radius
	band.bottom_radius = radius
	band.height = width
	Meshes.part(self, band, mat, Vector3.BACK * z).rotation.x = PI * 0.5


func _process(_delta: float) -> void:
	if _ocean:
		var bow := _ocean.height_at(global_position - Vector3.BACK * 0.46)
		var stern := _ocean.height_at(global_position + Vector3.BACK * 0.46)
		global_position.y = (bow + stern) * 0.5
		rotation.x = atan2(bow - stern, 0.92) - 0.12


func get_interaction_prompt() -> String:
	return "[E] Recuperar madeira e fibra"


func interact(player: Node) -> void:
	if not is_queued_for_deletion():
		player.receive_resources({"wood": 1, "fiber": 1}, "Barril recuperado  ·  +1 madeira   +1 fibra")
		queue_free()
