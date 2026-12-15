extends RefCounted

const LIBRARY := preload("res://assets/models/islands/island_grove.glb")
const WIND := preload("res://shaders/island_grass.gdshader")
const ISLAND_SHADER := preload("res://shaders/island_grove.gdshader")

var palm: ArrayMesh
var banana: ArrayMesh
var apple: ArrayMesh
var coastal_tree: ArrayMesh
var stump: ArrayMesh
var boulder: ArrayMesh
var mineable_boulder: ArrayMesh
var fiber: ArrayMesh
var loose_stones: ArrayMesh
var grass: ArrayMesh


func _init() -> void:
	# Blender places the specimens next to each other. Only the local meshes
	# belong in the world, rooted at their original harvest and growth pivots.
	var library := LIBRARY.instantiate()
	var paint := ShaderMaterial.new()
	paint.shader = ISLAND_SHADER
	palm = _tree(library, "Palm", paint)
	banana = _tree(library, "Banana", paint)
	apple = _tree(library, "Apple", paint)
	coastal_tree = _tree(library, "Canopy", paint)
	stump = library.get_node("Stump").mesh
	boulder = library.get_node("Boulder").mesh
	mineable_boulder = library.get_node("Veined").mesh
	fiber = library.get_node("Fiber").mesh
	loose_stones = library.get_node("Stones").mesh
	for mesh: ArrayMesh in [stump, boulder, mineable_boulder, fiber, loose_stones]:
		mesh.surface_set_material(0, paint)
	library.free()
	grass = _grass_patch()


# One shared surface per species. The renderer selects the indexed silhouette
# by projected size, so a dying tree and a sapling need no extra scene nodes.
func _tree(library: Node, species: String, paint: Material) -> ArrayMesh:
	var full: Array = library.get_node(species).mesh.surface_get_arrays(0)
	var far: Array = library.get_node(species + "Far").mesh.surface_get_arrays(0)
	var offset: int = full[Mesh.ARRAY_VERTEX].size()
	var distant: PackedInt32Array = far[Mesh.ARRAY_INDEX]
	for i in range(distant.size()):
		distant[i] += offset
	for channel: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		full[channel].append_array(far[channel])
	full[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, full, [], {0.031: distant})
	mesh.surface_set_material(0, paint)
	return mesh


# Each patch is instanced across a chunk. Use three triangles per blade.
func _grass_patch() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3013
	for i in range(20):
		var axis := Vector3.RIGHT.rotated(Vector3.UP, i * 2.39996)
		var base := axis * rng.randf_range(0.02, 0.46) - Vector3.UP * 0.06
		var side := axis.cross(Vector3.UP) * rng.randf_range(0.017, 0.039)
		var height := rng.randf_range(0.21, 0.47)
		var bend := axis * rng.randf_range(0.07, 0.25)
		var knee := base + Vector3.UP * height * 0.58 + bend * 0.33
		var tip := base + Vector3.UP * height + bend
		var color := Color("428446").lerp(Color("bdc94d"), rng.randf())
		var vertices := [base - side, base + side, knee - side * 0.64, knee + side * 0.64, tip]
		for index: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			surface.set_color(color * [0.44, 0.44, 0.85, 0.85, 1.09][index])
			surface.set_normal((Vector3.UP + axis * 0.4).normalized())
			surface.add_vertex(vertices[index])
	surface.index()
	var wind := ShaderMaterial.new()
	wind.shader = WIND
	surface.set_material(wind)
	return surface.commit()
