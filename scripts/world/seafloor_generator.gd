extends StaticBody3D

const ReefMeshes := preload("res://scripts/world/reef_meshes.gd")
const SeafloorTerrain := preload("res://scripts/world/seafloor_terrain.gd")
const StorageChest := preload("res://scripts/structures/storage_chest.gd")
const SALVAGE_CHEST := preload("res://scenes/structures/storage_chest.tscn")
const LIMESTONE := preload("res://shaders/limestone.gdshader")
const KELP_SHADER := preload("res://shaders/kelp.gdshader")

## Cavernas clássicas das viagens antigas e da cena de diagnóstico.
const CAVE_DEFINITIONS: Array[Dictionary] = [
	{
		"name": "Gruta do Recife Luminoso",
		"pos": Vector2(-18.0, -20.0),
		"yaw_deg": 42.0,
		"length": 15.0,
		"width": 6.4,
		"height": 5.2,
		"floor_y": -21.5,
		"glow_color": Color(0.15, 0.92, 0.85),
		"crystal_color": Color(0.20, 0.98, 0.90)
	},
	{
		"name": "Caverna Abissal Cristalina",
		"pos": Vector2(25.0, -16.0),
		"yaw_deg": -50.0,
		"length": 17.5,
		"width": 6.8,
		"height": 5.6,
		"floor_y": -24.5,
		"glow_color": Color(0.68, 0.28, 0.98),
		"crystal_color": Color(0.78, 0.42, 1.0)
	},
	{
		"name": "Túnel Submerso das Algas",
		"pos": Vector2(14.0, 22.0),
		"yaw_deg": 145.0,
		"length": 16.0,
		"width": 6.2,
		"height": 5.0,
		"floor_y": -20.0,
		"glow_color": Color(0.25, 0.95, 0.55),
		"crystal_color": Color(0.35, 1.0, 0.65)
	},
	{
		"name": "Santuário das Anêmonas",
		"pos": Vector2(-26.0, 18.0),
		"yaw_deg": -125.0,
		"length": 15.5,
		"width": 6.6,
		"height": 5.4,
		"floor_y": -22.5,
		"glow_color": Color(1.0, 0.52, 0.22),
		"crystal_color": Color(1.0, 0.65, 0.30)
	}
]

const Layout := preload("res://scripts/world/voyage_layout.gd")
var world_seed := 0
const Village := preload("res://scripts/world/coastal_village.gd")
var villages: Array[Village] = []
var layout: Layout
var voyage: Dictionary = {}
var _terrain := SeafloorTerrain.new()
var _rock_mat: StandardMaterial3D
var _limestone := ShaderMaterial.new()
var _dark_cave_mat: StandardMaterial3D
var _kelp_mat: ShaderMaterial
var _kelp_mesh: ArrayMesh
var _seagrass_mat: ShaderMaterial
var _urchin_mesh := ReefMeshes.urchin()
var _star_mesh := ReefMeshes.starfish()


func _ready() -> void:
	add_to_group("seafloor")
	_terrain.name = "TerrainChunks"
	add_child(_terrain)
	var camps := Node3D.new()
	camps.name = "CastawayCamps"
	add_child(camps)
	layout = Layout.new(world_seed, CAVE_DEFINITIONS, int(voyage.get("generation", Layout.GENERATION)))
	_terrain.initialize(layout, camps, voyage)
	for site in layout.harbors:
		var village := Village.new()
		village.build(site,_terrain.height_at)
		add_child(village)
		villages.append(village)
	voyage = {}
	_init_shared_materials()
	if layout.generation == 1:
		_build_all_caves_and_arches()
	_populate_shallow_life()
	_build_landmarks()


func _init_shared_materials() -> void:
	_limestone.shader = LIMESTONE
	_rock_mat = StandardMaterial3D.new()
	_rock_mat.albedo_color = Color(0.22, 0.26, 0.29)
	_rock_mat.roughness = 0.90

	_dark_cave_mat = StandardMaterial3D.new()
	_dark_cave_mat.albedo_color = Color(0.15, 0.19, 0.22)
	_dark_cave_mat.roughness = 0.94

	_kelp_mat = ShaderMaterial.new()
	_kelp_mat.shader = KELP_SHADER
	_kelp_mat.set_shader_parameter("base_color", Color(0.07, 0.32, 0.18))
	_kelp_mat.set_shader_parameter("tip_color", Color(0.26, 0.64, 0.30))
	_kelp_mat.set_shader_parameter("sway_speed", 1.55)
	_kelp_mat.set_shader_parameter("sway_strength", 0.32)
	_kelp_mat.set_shader_parameter("plant_height", 5.5)
	_kelp_mesh = _make_kelp_mesh()

	_seagrass_mat = ShaderMaterial.new()
	_seagrass_mat.shader = KELP_SHADER
	_seagrass_mat.set_shader_parameter("base_color", Color(0.10, 0.38, 0.22))
	_seagrass_mat.set_shader_parameter("tip_color", Color(0.32, 0.72, 0.38))
	_seagrass_mat.set_shader_parameter("sway_speed", 1.9)
	_seagrass_mat.set_shader_parameter("sway_strength", 0.16)
	_seagrass_mat.set_shader_parameter("plant_height", 1.2)


func get_seafloor_height(x: float, z: float) -> float:
	return _terrain.height_at(x, z)


# Open-water animals follow the upper surface. The player, rays and
# jellyfish use the actual hollow passages underneath it.
func get_swim_floor(x: float, z: float) -> float:
	return _terrain.height_at(x, z)


func has_terrain_at(point: Vector2) -> bool:
	return _terrain.has_chunk_at(point)


func update_exploration(focus: Vector3, daylight: float) -> void:
	_terrain.update_focus(focus)
	for village in villages:
		village.visible = village.global_position.distance_squared_to(focus) < 115.0*115.0
	_terrain.set_daylight(daylight)


func _build_all_caves_and_arches() -> void:
	var caves_container := Node3D.new()
	caves_container.name = "UnderwaterCaves"
	add_child(caves_container)

	for cave_def: Dictionary in layout.caves:
		_build_explorable_cave(caves_container, cave_def)

	# Adiciona arcos rochosos naturais onde o jogador pode nadar por baixo
	_build_natural_arch(caves_container, Vector3(-8.0, get_seafloor_height(-8.0, 12.0), 12.0), 25.0, 8.5, 6.5)
	_build_natural_arch(caves_container, Vector3(16.0, get_seafloor_height(16.0, -4.0), -4.0), -65.0, 9.5, 7.2)


func _build_explorable_cave(parent: Node3D, cave_def: Dictionary) -> void:
	var cave_root := Node3D.new()
	cave_root.name = str(cave_def["name"]).validate_node_name()
	var pos2d: Vector2 = cave_def["pos"]
	var floor_y: float = float(cave_def["floor_y"])
	cave_root.position = Vector3(pos2d.x, floor_y, pos2d.y)
	cave_root.rotation_degrees.y = float(cave_def["yaw_deg"])
	parent.add_child(cave_root)

	var length: float = float(cave_def["length"])
	var width: float = float(cave_def["width"])
	var height: float = float(cave_def["height"])
	var glow_col: Color = cave_def["glow_color"]
	var crystal_col: Color = cave_def["crystal_color"]

	var rib_count: int = 7
	var rib_spacing: float = length / float(rib_count - 1)
	var wall_thickness: float = 2.4
	var roof_thickness: float = 2.2

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cave_def["name"])

	# Constrói as costelas rochosas (paredes laterais + abóbada superior) formando um túnel oco amplo
	for i in range(rib_count):
		var z_off: float = -length * 0.5 + float(i) * rib_spacing
		var arch_w: float = width + sin(float(i) * 0.9) * 0.8
		var arch_h: float = height + sin(float(i) * 0.7) * 0.6

		# Parede esquerda
		var left_pos := Vector3(-arch_w * 0.5 - wall_thickness * 0.4, arch_h * 0.48, z_off)
		var left_size := Vector3(wall_thickness, arch_h + 1.4, rib_spacing * 1.28)
		_add_rock_block(cave_root, left_pos, left_size, Vector3(rng.randf_range(-6, 6), rng.randf_range(-8, 8), rng.randf_range(-8, 8)), _dark_cave_mat, true)

		# Parede direita
		var right_pos := Vector3(arch_w * 0.5 + wall_thickness * 0.4, arch_h * 0.48, z_off)
		var right_size := Vector3(wall_thickness, arch_h + 1.4, rib_spacing * 1.28)
		_add_rock_block(cave_root, right_pos, right_size, Vector3(rng.randf_range(-6, 6), rng.randf_range(-8, 8), rng.randf_range(-8, 8)), _dark_cave_mat, true)

		# Teto abobadado (deixa uma claraboia natural no anel central i == 3 para luz dramática)
		if i != 3:
			var roof_pos := Vector3(0.0, arch_h + roof_thickness * 0.35, z_off)
			var roof_size := Vector3(arch_w + wall_thickness * 1.6, roof_thickness, rib_spacing * 1.32)
			_add_rock_block(cave_root, roof_pos, roof_size, Vector3(rng.randf_range(-5, 5), rng.randf_range(-6, 6), rng.randf_range(-5, 5)), _rock_mat, true)

			# Ombreiras inclinadas para arredondar o interior da caverna
			var shoulder_l := Vector3(-arch_w * 0.42, arch_h * 0.88, z_off)
			var shoulder_r := Vector3(arch_w * 0.42, arch_h * 0.88, z_off)
			var sh_size := Vector3(2.2, 1.8, rib_spacing * 1.15)
			_add_rock_block(cave_root, shoulder_l, sh_size, Vector3(0, 0, -32), _dark_cave_mat, false)
			_add_rock_block(cave_root, shoulder_r, sh_size, Vector3(0, 0, 32), _dark_cave_mat, false)

		# Estalactites no teto e estalagmites nas bordas internas
		if i > 0 and i < rib_count - 1:
			for s in range(2):
				var sx: float = rng.randf_range(-arch_w * 0.34, arch_w * 0.34)
				var stal_h: float = rng.randf_range(0.9, 1.65)
				_add_stalactite(cave_root, Vector3(sx, arch_h - stal_h * 0.45, z_off + rng.randf_range(-0.6, 0.6)), stal_h, true)

			var stalg_side: float = (-1.0 if (i % 2 == 0) else 1.0) * (arch_w * 0.36)
			var stalg_h: float = rng.randf_range(0.85, 1.45)
			_add_stalactite(cave_root, Vector3(stalg_side, stalg_h * 0.45, z_off), stalg_h, false)

	# Cristais bioluminescentes e iluminação interna para guiar e recompensar a exploração
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = crystal_col
	crystal_mat.roughness = 0.15
	crystal_mat.emission_enabled = true
	crystal_mat.emission = glow_col
	crystal_mat.emission_energy_multiplier = 2.4

	for c_idx in range(6):
		var cz: float = -length * 0.38 + float(c_idx) * (length * 0.76 / 5.0)
		var side_sign: float = -1.0 if (c_idx % 2 == 0) else 1.0
		var cx: float = side_sign * (width * 0.42)
		var cy: float = rng.randf_range(1.1, height * 0.72)
		_add_crystal_cluster(cave_root, Vector3(cx, cy, cz), side_sign, crystal_mat)

	# Luzes OmniLight3D suaves dentro da caverna para atmosfera realista
	for l_idx in range(2):
		var lz: float = -length * 0.22 + float(l_idx) * (length * 0.44)
		var omni := OmniLight3D.new()
		omni.position = Vector3(0.0, height * 0.62, lz)
		omni.light_color = glow_col
		omni.light_energy = 1.65
		omni.omni_range = 12.0
		omni.omni_attenuation = 1.2
		cave_root.add_child(omni)

	# Sinalizadores naturais (cristais luminosos nas duas entradas da caverna)
	_add_crystal_cluster(cave_root, Vector3(-width * 0.48, 1.2, -length * 0.52), -1.0, crystal_mat)
	_add_crystal_cluster(cave_root, Vector3(width * 0.48, 1.2, length * 0.52), 1.0, crystal_mat)


func _build_natural_arch(parent: Node3D, base_pos: Vector3, yaw_deg: float, span: float, arch_height: float) -> void:
	var arch_root := Node3D.new()
	arch_root.position = base_pos
	arch_root.rotation_degrees.y = yaw_deg
	parent.add_child(arch_root)

	# Overlapping strata follow an ellipse with a clear central swim lane.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(base_pos)
	for i in range(9):
		var arc := i * PI / 8.0
		var center := Vector3(cos(arc) * span * 0.48, sin(arc) * arch_height, rng.randf_range(-0.35, 0.35))
		var width := lerpf(3.6, 2.05, sin(arc)) * rng.randf_range(0.85, 1.12)
		var height := lerpf(4.9, 3.6, sin(arc))
		var angles := Vector3(rng.randf_range(-11, 11), rng.randf_range(-14, 14), rad_to_deg(arc))
		_add_rock_block(arch_root, center, Vector3(width, height, width * 1.14), angles, _limestone, true)
		if i % 2 == 0:
			var ledge := center + Vector3(cos(arc), sin(arc), 0.65) * width * 0.46
			_add_rock_block(arch_root, ledge, Vector3(width * 0.76, 1.65, width), angles, _limestone, true)


func _add_rock_block(parent: Node3D, pos: Vector3, size: Vector3, rot_deg: Vector3, mat: Material, with_collision: bool) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.mesh = ReefMeshes.limestone(size, hash(pos), mat)
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	parent.add_child(mesh_inst)

	if with_collision:
		var col := CollisionShape3D.new()
		col.shape = mesh_inst.mesh.create_convex_shape()
		col.transform = parent.transform * mesh_inst.transform
		add_child(col)


func _add_stalactite(parent: Node3D, pos: Vector3, h: float, hanging: bool) -> void:
	var mesh_inst := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.height = h
	cyl.top_radius = 0.36 if hanging else 0.06
	cyl.bottom_radius = 0.06 if hanging else 0.40
	cyl.radial_segments = 10
	cyl.material = _dark_cave_mat
	mesh_inst.mesh = cyl
	mesh_inst.position = pos
	parent.add_child(mesh_inst)


func _add_crystal_cluster(parent: Node3D, pos: Vector3, side_sign: float, mat: Material) -> void:
	var cluster := Node3D.new()
	cluster.position = pos
	parent.add_child(cluster)

	for i in range(3):
		var shard := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.02
		cyl.bottom_radius = 0.14 - float(i) * 0.025
		cyl.height = 0.72 - float(i) * 0.12
		cyl.radial_segments = 6
		cyl.material = mat
		shard.mesh = cyl
		shard.position = Vector3(0.0, float(i) * 0.12, float(i - 1) * 0.16)
		shard.rotation_degrees = Vector3((i - 1) * 18.0, i * 25.0, -side_sign * (38.0 + i * 12.0))
		cluster.add_child(shard)


func _populate_shallow_life() -> void:
	var flora_container := Node3D.new()
	flora_container.name = "UnderwaterFloraAndBenthos"
	add_child(flora_container)

	var rng := RandomNumberGenerator.new()
	rng.seed = 420891 ^ world_seed

	# 1. Florestas de Algas Gigantes (Kelp) em torno dos recifes e entradas de cavernas
	for i in range(60):
		var angle: float = rng.randf() * TAU
		var radius: float = rng.randf_range(6.0, 82.0)
		var x: float = cos(angle) * radius
		var z: float = sin(angle) * radius
		if layout.in_passage(Vector2(x, z)):
			continue
		var y: float = get_seafloor_height(x, z)
		if y > -28.0 and y < -8.5:
			var kelp_h: float = rng.randf_range(3.2, 6.8)
			_spawn_kelp_plant(flora_container, Vector3(x, y, z), kelp_h, rng)

	var blades: Array[Transform3D] = []
	# 2. Bancos de Grama Marinha (Seagrass) nas dunas e encostas arenosas
	for i in range(95):
		var angle: float = rng.randf() * TAU
		var radius: float = rng.randf_range(4.0, 75.0)
		var x: float = cos(angle) * radius
		var z: float = sin(angle) * radius
		if layout.in_passage(Vector2(x, z)):
			continue
		var y: float = get_seafloor_height(x, z)
		if y > -26.5 and y < -1.5:
			_sample_patch(blades, Vector3(x, y, z), rng)
	_plant_seagrass(flora_container, blades)

	# 3. Pequenos animais bentônicos no fundo (Estrelas-do-mar e Ouriços-do-mar)
	var star_mat_orange := StandardMaterial3D.new()
	star_mat_orange.albedo_color = Color(0.96, 0.38, 0.16)
	star_mat_orange.roughness = 0.65
	star_mat_orange.vertex_color_use_as_albedo = true

	var star_mat_red := StandardMaterial3D.new()
	star_mat_red.albedo_color = Color(0.86, 0.18, 0.26)
	star_mat_red.roughness = 0.65
	star_mat_red.vertex_color_use_as_albedo = true

	var urchin_mat := StandardMaterial3D.new()
	urchin_mat.albedo_color = Color(0.34, 0.25, 0.54)
	urchin_mat.vertex_color_use_as_albedo = true
	urchin_mat.roughness = 0.75

	for i in range(45):
		var angle: float = rng.randf() * TAU
		var radius: float = rng.randf_range(4.0, 58.0)
		var x: float = cos(angle) * radius
		var z: float = sin(angle) * radius
		if layout.in_passage(Vector2(x, z)):
			continue
		var y: float = get_seafloor_height(x, z)
		if y > -1.5:
			continue
		if i % 2 == 0:
			var sm: StandardMaterial3D = star_mat_orange if (i % 4 == 0) else star_mat_red
			_spawn_starfish(flora_container, Vector3(x, y + 0.018, z), sm, rng)
		else:
			_spawn_sea_urchin(flora_container, Vector3(x, y + 0.12, z), urchin_mat, rng)


func _spawn_kelp_plant(parent: Node3D, base_pos: Vector3, total_height: float, rng: RandomNumberGenerator) -> void:
	var plant := MeshInstance3D.new()
	plant.mesh = _kelp_mesh
	plant.position = base_pos
	plant.rotation.y = rng.randf() * TAU
	var width: float = rng.randf_range(0.65, 1.22)
	plant.scale = Vector3(width, total_height / 5.5, width)
	plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plant)


func _make_kelp_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_kelp_mat)
	var stem := PackedVector3Array([Vector3.ZERO, Vector3(0.13, 1.45, 0.02),
		Vector3(-0.20, 3.0, 0.12), Vector3(0.01, 4.37, 0.14), Vector3(0.41, 5.5, 0.25)])
	var stem_widths := PackedFloat32Array([0.17, 0.15, 0.12, 0.10, 0.03])
	_add_kelp_ribbon(surface, stem, stem_widths, Vector3.RIGHT)
	_add_kelp_ribbon(surface, stem, stem_widths, Vector3.FORWARD)
	for i in range(9):
		var y: float = 0.85 + i * 0.49
		var axis := Vector3(cos(i * 2.39), 0.0, sin(i * 2.39))
		var side := Vector3(-axis.z, 0.25, axis.x).normalized()
		var base := Vector3(sin(y * 1.5) * 0.12, y, 0.025 * y)
		var length: float = 1.25 - i * 0.048
		var blade := PackedVector3Array([base, base + axis * length * 0.29 + Vector3.UP * 0.28,
			base + axis * length * 0.65 + Vector3.UP * 0.57 + side * 0.17,
			base + axis * length + Vector3.UP * 0.74 + side * 0.26])
		_add_kelp_ribbon(surface, blade, PackedFloat32Array([0.05, 0.30, 0.26, 0.018]), side)
	surface.generate_normals()
	return surface.commit()


func _add_kelp_ribbon(surface: SurfaceTool, spine: PackedVector3Array, widths: PackedFloat32Array, side: Vector3) -> void:
	for i in range(spine.size() - 1):
		var edge_a: Vector3 = side * widths[i] * 0.5
		var edge_b: Vector3 = side * widths[i + 1] * 0.5
		var left_a: Vector3 = spine[i] - edge_a
		var right_a: Vector3 = spine[i] + edge_a
		var left_b: Vector3 = spine[i + 1] - edge_b
		var right_b: Vector3 = spine[i + 1] + edge_b
		surface.add_vertex(left_a)
		surface.add_vertex(left_b)
		surface.add_vertex(right_a)
		surface.add_vertex(right_a)
		surface.add_vertex(left_b)
		surface.add_vertex(right_b)


func _sample_patch(blades: Array[Transform3D], base_pos: Vector3, rng: RandomNumberGenerator) -> void:
	for i in range(5):
		var height := rng.randf_range(0.65, 1.35)
		var center := base_pos + Vector3(rng.randf_range(-0.35, 0.35), 0.45 * height, rng.randf_range(-0.35, 0.35))
		var frame := Basis.from_euler(Vector3(deg_to_rad(rng.randf_range(-14.0, 14.0)), rng.randf() * TAU, deg_to_rad(rng.randf_range(-14.0, 14.0))))
		frame.y *= height
		blades.append(Transform3D(frame, center))


func _plant_seagrass(parent: Node3D, blades: Array[Transform3D]) -> void:
	var blade := PlaneMesh.new()
	blade.orientation = PlaneMesh.FACE_Z
	blade.size = Vector2(0.11, 1.05)
	blade.subdivide_depth = 3
	blade.material = _seagrass_mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = blade
	batch.instance_count = blades.size()
	for i in range(blades.size()):
		batch.set_instance_transform(i, blades[i])
	var patch := MultiMeshInstance3D.new()
	patch.multimesh = batch
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(patch)


func _spawn_starfish(parent: Node3D, base_pos: Vector3, mat: Material, rng: RandomNumberGenerator) -> void:
	var star := MeshInstance3D.new()
	star.mesh = _star_mesh
	star.material_override = mat
	star.position = base_pos
	var rise_x := get_seafloor_height(base_pos.x + 0.14, base_pos.z) - get_seafloor_height(base_pos.x - 0.14, base_pos.z)
	var rise_z := get_seafloor_height(base_pos.x, base_pos.z + 0.14) - get_seafloor_height(base_pos.x, base_pos.z - 0.14)
	star.basis = Basis(Quaternion(Vector3.UP, Vector3(-rise_x, 0.28, -rise_z).normalized())) * Basis(Vector3.UP, rng.randf() * TAU)
	star.visibility_range_end = 31.0
	parent.add_child(star)


func _spawn_sea_urchin(parent: Node3D, base_pos: Vector3, mat: Material, rng: RandomNumberGenerator) -> void:
	var inst := MeshInstance3D.new()
	inst.mesh = _urchin_mesh
	inst.material_override = mat
	inst.scale = Vector3.ONE * rng.randf_range(0.14, 0.24)
	inst.position = base_pos
	inst.visibility_range_end = 35.0
	inst.add_to_group("venomous_urchin")
	parent.add_child(inst)


func _build_landmarks() -> void:
	var landmarks := Node3D.new()
	landmarks.name = "OceanLandmarks"
	add_child(landmarks)

	var rng := RandomNumberGenerator.new()
	rng.seed = 581407 ^ world_seed
	var forest := Node3D.new()
	forest.name = "BosqueDasAlgas"
	landmarks.add_child(forest)
	for i in range(35):
		var grove: Vector2 = layout.kelp_bank + Vector2(-11, -7).rotated(TAU * (i % 3) / 3.0)
		var point: Vector2 = grove + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(2.5, 9.0)
		var y: float = get_seafloor_height(point.x, point.y)
		var height: float = minf(-y - 2.0, rng.randf_range(5.0, 10.0))
		_spawn_kelp_plant(forest, Vector3(point.x, y, point.y), height, rng)

	_build_wreck(landmarks)
	_build_lantern_rift(landmarks, rng)
	_build_caldera(landmarks)


func _build_wreck(parent: Node3D) -> void:
	var wreck := StaticBody3D.new()
	wreck.name = "CostelasDoNaufragio"
	wreck.add_to_group("hard_wood")
	var site: Vector2 = layout.wreck
	wreck.position = Vector3(site.x, get_seafloor_height(site.x, site.y), site.y)
	wreck.rotation.y = deg_to_rad(-21.0)
	parent.add_child(wreck)

	var timber := StandardMaterial3D.new()
	timber.albedo_color = Color(0.25, 0.16, 0.09)
	timber.roughness = 0.97
	var weathered: StandardMaterial3D = timber.duplicate()
	weathered.albedo_color = Color(0.39, 0.28, 0.16)
	_add_wreck_beam(wreck, Vector3(0, 0.24, -6.9), Vector3(0, 0.38, 5.0), 0.68, timber)
	for i in range(6):
		var z: float = -5.7 + i * 1.82
		var spread: float = 1.25 + sin(i * PI / 6.0) * 1.22
		for side: int in [-1, 1]:
			var elbow := Vector3(side * spread * 0.83, 1.05, z - 0.16)
			var tip := Vector3(side * spread, (2.3 if side < 0 else 3.35) - (i % 3) * 0.43, z + 0.26)
			_add_wreck_beam(wreck, Vector3(0, 0.29, z), elbow, 0.28, timber)
			_add_wreck_beam(wreck, elbow, tip, 0.27, weathered)
	for i in range(4):
		var x: float = -0.78 + i * 0.50
		_add_wreck_beam(wreck, Vector3(x, 0.49, -4.2), Vector3(x + 0.14, 0.47, 3.4 - i * 0.45), 0.21, weathered)
	_add_wreck_beam(wreck, Vector3(1.1, 1.2, -5.0), Vector3(2.4, 1.8, 2.1), 0.38, timber)
	_add_wreck_beam(wreck, Vector3(2.1, 1.9, -3.6), Vector3(2.55, 2.4, 0.2), 0.32, weathered)

	var chest := SALVAGE_CHEST.instantiate() as StorageChest
	chest.name = "Baú do naufrágio"
	chest.add_to_group("distiller_plan")
	chest.position = Vector3(-0.32, 0.61, -0.65)
	chest.rotation.y = deg_to_rad(26.0)
	wreck.add_child(chest)
	chest.store("wood", 3)
	chest.store("stone", 2)


func _add_wreck_beam(parent: StaticBody3D, start: Vector3, end: Vector3, width: float, material: Material) -> void:
	var size := Vector3(width, width, start.distance_to(end))
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var beam := MeshInstance3D.new()
	beam.mesh = box
	beam.transform = Transform3D(Basis.looking_at(end - start), (start + end) * 0.5)
	parent.add_child(beam)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.transform = beam.transform
	parent.add_child(collider)


func _build_lantern_rift(parent: Node3D, rng: RandomNumberGenerator) -> void:
	var rift := StaticBody3D.new()
	rift.name = "FendaDasLanternas"
	parent.add_child(rift)
	var basalt := CylinderMesh.new()
	basalt.radial_segments = 6
	basalt.top_radius = 0.42
	basalt.bottom_radius = 0.58
	basalt.height = 1.0
	basalt.material = _dark_cave_mat
	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color(0.25, 0.60, 0.67)
	lantern_mat.roughness = 0.52
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color(0.15, 0.73, 0.90)
	lantern_mat.emission_energy_multiplier = 2.5
	var lantern := SphereMesh.new()
	lantern.radial_segments = 8
	lantern.rings = 4
	lantern.material = lantern_mat
	# Follow the west bank first, then cross the widening fissure.
	var route: Array[Vector2] = [Vector2(25, 43), Vector2(10, 33), Vector2(-11, 28),
		Vector2(-33, 24), Vector2(-51, 16), Vector2(-65, 10), Vector2(-81, -5), Vector2(-98, -15)]
	for marker: Vector2 in route:
		var z: float = marker.x
		var point := Vector2(_terrain.trench_center(z) - marker.y, z).rotated(layout.angle)
		for i in range(4):
			var site: Vector2 = point + Vector2.from_angle(i * 2.4) * (i * 1.75)
			var ground := Vector3(site.x, get_seafloor_height(site.x, site.y), site.y)
			var height: float = rng.randf_range(2.0, 6.3) + (3.0 if i == 0 else 0.0)
			var width: float = rng.randf_range(1.6, 3.4)
			_add_basalt_column(rift, basalt, ground.y - 0.45, site, Vector2(width, height), rng.randf() * TAU)
			if i < 2:
				var light_coral := MeshInstance3D.new()
				light_coral.mesh = lantern
				light_coral.position = ground + Vector3.UP * (height - 0.35)
				light_coral.scale = Vector3(0.95, 1.1, 0.95) * (1.25 if i == 0 else 0.65)
				rift.add_child(light_coral)
				if i == 0:
					var light := OmniLight3D.new()
					light.position = light_coral.position + Vector3.UP * 0.7
					light.light_color = Color(0.18, 0.73, 0.90)
					light.light_energy = 2.1
					light.omni_range = 13.0
					rift.add_child(light)


func _build_caldera(parent: Node3D) -> void:
	var caldera := StaticBody3D.new()
	caldera.name = "CaldeiraSubmersa"
	parent.add_child(caldera)
	var crust: StandardMaterial3D = _dark_cave_mat.duplicate()
	crust.albedo_color = Color(0.30, 0.18, 0.13)
	var chimney := CylinderMesh.new()
	chimney.radial_segments = 7
	chimney.top_radius = 0.34
	chimney.bottom_radius = 0.62
	chimney.height = 1.0
	chimney.material = crust
	var chimneys: Array[Vector2] = [Vector2(-1.2, -1.5), Vector2(2.6, 1.1), Vector2(0.8, 3.5),
		Vector2(-4.8, 0.6), Vector2(4.2, -3.2), Vector2(-2.7, -4.2)]
	for i in range(chimneys.size()):
		var point: Vector2 = layout.caldera + chimneys[i]
		var y: float = get_seafloor_height(point.x, point.y)
		var height: float = 6.8 - i * 0.74
		_add_basalt_column(caldera, chimney, y - 0.38, point, Vector2(1.9 - i * 0.13, height), i * 1.8)
		if i == 0:
			var warm_light := OmniLight3D.new()
			warm_light.position = Vector3(point.x, y + height + 0.4, point.y)
			warm_light.light_color = Color(1.0, 0.40, 0.16)
			warm_light.light_energy = 2.35
			warm_light.omni_range = 15.0
			caldera.add_child(warm_light)


func _add_basalt_column(parent: StaticBody3D, mesh: Mesh, floor_y: float, point: Vector2, size: Vector2, yaw: float) -> void:
	var center := Vector3(point.x, floor_y + size.y * 0.5, point.y)
	var column := MeshInstance3D.new()
	column.mesh = mesh
	column.position = center
	column.scale = Vector3(size.x, size.y, size.x)
	column.rotation.y = yaw
	parent.add_child(column)
	var shape := CylinderShape3D.new()
	shape.radius = size.x * 0.48
	shape.height = size.y
	var collision := CollisionShape3D.new()
	collision.position = center
	collision.shape = shape
	parent.add_child(collision)
