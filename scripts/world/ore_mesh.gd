extends RefCounted

const ROCK := preload("res://shaders/ore.gdshader")
# Weathered seam, fresh fracture.
const COLORS := {
	"coal": ["141217", "404453"],
	"stone": ["786f5e", "8a9091"],
	"copper": ["399976", "bb693c"],
	"tin": ["8e5e34", "d0c4a6"],
	"iron": ["d36a21", "76727b"],
	"titanium": ["535985", "a4adc4"]
}
static var _materials: Dictionary[String, ShaderMaterial] = {}
static var _rocks: Dictionary[String, ArrayMesh] = {}


static func sample(mineral: String, variant: int = 0) -> ArrayMesh:
	var key := mineral + str(variant)
	if _rocks.has(key):
		return _rocks[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	_fragment(surface, rng, Vector3.ZERO, Vector3(0.81, 0.61, 0.66), 14)
	# Breakaway fragments grow out of one inclined fracture, not a ring.
	for i in 5:
		var x := rng.randf_range(-0.55, 0.53)
		var pos := Vector3(x, 0.22 - 0.46 * x, rng.randf_range(-0.39, 0.39))
		var extent := Vector3(0.23, 0.32, 0.33) * rng.randf_range(0.68, 1.13)
		_fragment(surface, rng, pos, extent, 8)
	# Small spalls cluster on the low side of a full deposit.
	if variant != 0:
		for i in 6:
			var span := rng.randf_range(-0.49, 0.46)
			var pos := Vector3(0.65 - 0.26 * absf(span), -0.18, span)
			var extent := Vector3(0.22, 0.19, 0.16) * rng.randf_range(0.52, 1.31)
			_fragment(surface, rng, pos, extent, 6)
	surface.generate_normals()
	surface.set_material(material(mineral))
	surface.index()
	_rocks[key] = surface.commit()
	return _rocks[key]


static func material(mineral: String) -> ShaderMaterial:
	if _materials.has(mineral):
		return _materials[mineral]
	var shader_material := ShaderMaterial.new()
	shader_material.shader = ROCK
	shader_material.set_shader_parameter("oxide", Color(COLORS[mineral][0]))
	shader_material.set_shader_parameter("metal", Color(COLORS[mineral][1]))
	shader_material.set_shader_parameter("richness", 0.0 if mineral == "stone" else 1.0)
	_materials[mineral] = shader_material
	return shader_material


static func _fragment(surface: SurfaceTool, rng: RandomNumberGenerator, center: Vector3, size: Vector3, sides: int) -> void:
	var rock := SphereMesh.new()
	rock.radial_segments = sides
	rock.rings = sides >> 1
	rock.radius = 1.0
	rock.height = 2.0
	var rot := Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf_range(-0.7, 0.7)))
	var data := rock.get_mesh_arrays()
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 1.74
	for i in vertices.size():
		var p := (rot * vertices[i]).snapped(Vector3.ONE * 0.0001)
		# Cleavage planes, with the noise sampled in object space to close the seam.
		p /= maxf(0.86, maxf(absf(p.x), maxf(absf(p.z), absf(p.y))))
		p *= 1.0 + noise.get_noise_3dv(p) * 0.29
		p.y -= 0.18 * p.x
		vertices[i] = center + size * p
	for index: int in data[Mesh.ARRAY_INDEX]:
		surface.add_vertex(vertices[index])
