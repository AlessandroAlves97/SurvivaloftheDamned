extends RefCounted

const Deposit := preload("res://scripts/world/marine_deposit.gd")
const Seam := preload("res://scripts/world/ore_seam.gd")
const Fauna := preload("res://scripts/creatures/cave_fauna.gd")
const Cut := preload("res://scripts/world/cavern_cut.gd")
const Reef := preload("res://scripts/world/reef_meshes.gd")
const LIMESTONE := preload("res://shaders/limestone.gdshader")
const VEINS := [
	["stone", "copper", "stone", "copper"],
	["stone", "tin", "iron", "copper", "tin"],
	["stone", "iron", "titanium", "tin", "copper", "iron"]
]
var changes: Dictionary = {}
var _meshes: Dictionary = {}


func build(chunk: StaticBody3D, cave: Dictionary, clock: Callable, cut: Cut, step: float, height_at: Callable) -> void:
	var passage := StaticBody3D.new()
	passage.name = "Cavern_%d" % cave.id
	passage.add_to_group("land_cavern" if cave.get("dry", false) else "marine_cavern")
	passage.position = Vector3(cave.pos.x, cave.floor_y, cave.pos.y) - chunk.position
	passage.rotation.y = cave.yaw
	chunk.add_child(passage)
	var rng := RandomNumberGenerator.new()
	rng.seed = cave.seed
	var veins: Array = VEINS[cave.tier] if not cave.get("dry", false) else ["coal","copper","coal"]
	# Redistribute the existing ore without changing deposit keys or loot.
	# One metal sample stays on the floor alongside the loose stone.
	var wall := cut.wall_loop(cave, step, height_at)
	if cave.get("dry", false):
		for i in veins.size():
			var vein := Deposit.new()
			var aim := Vector3(-3.6 if i == 1 else 3.6, 1.55, (i-1)*2.8)
			vein.seam = Seam.new(wall, aim, veins[i], hash([cave.seed,i]))
			vein.position = vein.seam.anchor
			vein.setup("land_%d_%d" % [cave.id,i], veins[i], changes, clock)
			passage.add_child(vein)
		return
	var loose := 3 if cave.tier == 0 else 1 + int(cave.seed) % (veins.size() - 1)
	var first_side := -1 if rng.randf() < 0.5 else 1
	for i in veins.size():
		var t := lerpf(0.08, 0.92, float(i) / (veins.size() - 1)) + rng.randf_range(-0.075, 0.075)
		var side := first_side if i % 2 == 0 else -first_side
		var node := Deposit.new()
		var axis := _axis(cave, t)
		var across: float = side * (cave.width * 0.45 + rng.randf_range(-0.48, 0.26))
		var offset := Vector2(axis + across, (t - 0.5) * cave.length)
		node.rotation.y = rng.randf() * TAU
		if i != loose and veins[i] != "stone" and not wall.is_empty():
			var target := Vector3(offset.x, cave.height * 0.5, offset.y)
			node.seam = Seam.new(wall, target, veins[i], hash([cave.seed, i]))
			node.position = node.seam.anchor
		else:
			for attempt in 4:
				var section := cut.section(cave, cave.pos + offset.rotated(-cave.yaw), step)
				if section.chamber > 1.0 or attempt == 3:
					node.position = Vector3(offset.x, section.bed - cave.floor_y + 0.17, offset.y)
					break
				offset.x = move_toward(offset.x, axis, 0.35)
		node.setup("%d_%d" % [cave.id, i], veins[i], changes, clock)
		passage.add_child(node)

	var coal := Deposit.new()
	var offset := Vector2(-first_side*2.1, -cave.length*0.5-1.1)
	var floor_sample := cut.section(cave, cave.pos + offset.rotated(-cave.yaw), step)
	coal.position = Vector3(offset.x, floor_sample.bed - cave.floor_y + 0.18, offset.y)
	coal.setup("%d_coal" % cave.id, "coal", changes, clock)
	passage.add_child(coal)

	# Low, local fill under the vault. No shadow maps or distant lights.
	var glow := OmniLight3D.new()
	glow.position = Vector3(cave.bend, cave.height * 0.62, 0)
	glow.light_color = Color("c4e6ea")
	glow.light_energy = 1.65
	glow.omni_range = cave.length * 0.78
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 30.0
	glow.distance_fade_length = 10.0
	passage.add_child(glow)
	Fauna.populate(passage, cave, _meshes)


static func _axis(cave: Dictionary, t: float) -> float:
	return cave.bend * sin(PI * t)


func add_scree(chunk: Node3D, rocks: Array[Transform3D]) -> void:
	if rocks.is_empty():
		return
	if not _meshes.has("scree"):
		var rock := ShaderMaterial.new()
		rock.shader = LIMESTONE
		rock.set_shader_parameter("deep", true)
		rock.set_shader_parameter("stone", Color("444e4a"))
		_meshes.scree = Reef.limestone(Vector3.ONE, 74839, rock)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _meshes.scree
	batch.instance_count = rocks.size()
	for i in rocks.size():
		batch.set_instance_transform(i, rocks[i])
	var mantle := MultiMeshInstance3D.new()
	mantle.multimesh = batch
	mantle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mantle.visibility_range_end = 57.0
	chunk.add_child(mantle)
