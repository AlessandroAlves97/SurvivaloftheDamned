extends RefCounted

# Shared rig for Blender and Sculta, in FishModels.Species order. Metres, nose toward -Z.
const SOURCES := [
	preload("res://assets/models/creatures/reef_fish.glb"),
	preload("res://assets/models/creatures/fan_fish.glb"),
	preload("res://assets/models/creatures/silver_fish.glb"),
	preload("res://assets/models/sculta/fish/angler.glb"),
]
const MOUNTS := {
	"BodyMesh": "Body",
	"TailPivot": "TailPivot",
	"LeftPectoralFin": "Fin_R",
	"RightPectoralFin": "Fin_L",
	"Lure": "Lure",
}
static var _cache: Dictionary = {}

var _parts: Dictionary[String, Mesh] = {}
var _pivots: Dictionary[String, Vector3] = {}
var _skin := ShaderMaterial.new()
var _glow_offset := Vector3.ZERO


static func model(species: int) -> RefCounted:
	if not _cache.has(species):
		_cache[species] = new(SOURCES[species])
	return _cache[species]


func _init(source: PackedScene) -> void:
	var scene := source.instantiate()
	var glow := scene.get_node_or_null("Glow") as Node3D
	for mount: String in MOUNTS:
		if mount == "Lure" and not glow:
			continue
		var piece := scene.get_node(MOUNTS[mount]) as MeshInstance3D
		_parts[mount] = piece.mesh
		_pivots[mount] = piece.position
	if glow:
		_skin.shader = preload("res://shaders/anglerfish.gdshader")
		_glow_offset = glow.position - _pivots["Lure"]
	else:
		_skin.shader = preload("res://shaders/fish_scales.gdshader")
	scene.free()


func fit(visuals: Node3D) -> Vector3:
	for mount: String in _parts:
		var part := visuals.get_node(mount) as MeshInstance3D
		part.mesh = _parts[mount]
		part.material_override = _skin
		part.position = _pivots[mount]
		part.scale = Vector3.ONE
	return _glow_offset


func catch_model() -> Node3D:
	var fish := Node3D.new()
	for mount: String in _parts:
		var part := MeshInstance3D.new()
		part.name = mount
		part.mesh = _parts[mount]
		part.position = _pivots[mount]
		# The campfire and cooked item can still override this material.
		part.set_surface_override_material(0, _skin)
		fish.add_child(part)
	return fish
