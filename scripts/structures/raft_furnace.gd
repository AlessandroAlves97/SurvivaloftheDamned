extends StaticBody3D

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Forge := preload("res://scripts/items/forge_art.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const COAL := {"copper": 1, "tin": 1, "iron": 2, "titanium": 3}
const SWORD := {"tin_ingot": 2, "wood": 1, "coal": 1}
const SECONDS := {"tin_sword": 14.0, "copper": 10.0, "tin": 12.0, "iron": 18.0, "titanium": 24.0}
static var _body: ArrayMesh
var metal := ""
var remaining := 0.0
var _bar := MeshInstance3D.new()
var _flames: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _embers := Node3D.new()
var _sparks := CPUParticles3D.new()


func _ready() -> void:
	collision_layer = 3
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.88, 1.02, 0.88), 0.51)
	Meshes.part(self, body_mesh(), null, Vector3.ZERO)
	add_child(_embers)
	var glow := Meshes.material(Color("e43708"), 0.94)
	var bright := Meshes.material(Color("ffb534"), 2.4)
	for i in 5:
		var flame := Meshes.part(_embers, Art.mesh(&"Flame"), bright if i % 2 else glow, Vector3(0.055*(i-2),0.29,0.16+0.05*(i%2)))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	for i in 17:
		var chunk := Meshes.rock(_embers, Vector3(sin(i*2.4)*0.13, 0.16+0.035*cos(i), 0.18+0.20*sin(i)), Vector3(0.12,0.094,0.115), i)
		chunk.material_override = bright if i % 4 == 0 else glow
	_light.position = Vector3(0, 0.34, 0.37)
	_light.light_color = Color("ff8938")
	_light.omni_range = 2.9
	_embers.add_child(_light)
	_sparks.position.y = 1.0
	_sparks.amount = 16
	_sparks.lifetime = 0.7
	_sparks.direction = Vector3.UP
	_sparks.spread = 14
	_sparks.gravity = Vector3(0.2, 0.4, 0)
	_sparks.initial_velocity_min = 0.45
	_sparks.initial_velocity_max = 1.0
	_sparks.scale_amount_min = 0.45
	_sparks.scale_amount_max = 1.25
	var spark := BoxMesh.new()
	spark.size = Vector3(0.009,0.02,0.009)
	spark.material = bright
	_sparks.mesh = spark
	add_child(_sparks)
	_bar.position = Vector3(0, 0.19, 0.39)
	add_child(_bar)
	_update_fire()


func _update_fire() -> void:
	_embers.visible = remaining > 0
	_sparks.emitting = _embers.visible
	set_physics_process(_embers.visible)
	_bar.visible = not metal.is_empty() and remaining <= 0
	if _bar.visible:
		_bar.mesh = Forge.bar("tin" if metal == "tin_sword" else metal)


func _physics_process(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	for i in _flames.size():
		var pulse := sin(remaining*(9.0+i) + i*2.4)
		_flames[i].rotation = Vector3(0.12*pulse, i*1.8, 0.2*pulse)
		_flames[i].scale = Vector3(0.48,0.58+0.2*pulse,0.48)
	_light.light_energy = 1.5 + 0.21*sin(remaining*16) + 0.14*sin(remaining*31)
	if remaining == 0.0:
		_update_fire()


func get_interaction_prompt(equipped: String) -> String:
	if metal == "tin_sword":
		return "Forjando espada · %d s" % ceili(remaining) if remaining > 0 else "[E] Recolher espada de estanho"
	if remaining > 0:
		return "Fundindo %s · %d s" % [Catalog.ITEMS[metal].name.to_lower(), ceili(remaining)]
	if not metal.is_empty():
		return "[E] Recolher " + Catalog.ITEMS[metal + "_ingot"].name.to_lower()
	if equipped == "tin_ingot":
		return "[E] Forjar espada · 2 barras de estanho, 1 madeira e 1 carvão"
	if COAL.has(equipped):
		return "[E] Fundir %s · %d carvão" % [Catalog.ITEMS[equipped].name.to_lower(), COAL[equipped]]
	return "Fornalha · Equipe minério ou barra de estanho"


func interact(player: Node) -> void:
	if remaining > 0 or not player.can_use_fixture(self):
		return
	player.interaction_ray.force_raycast_update()
	if player.interaction_ray.get_collider() != self:
		return
	if not metal.is_empty():
		var product := metal if metal == "tin_sword" else metal + "_ingot"
		metal = ""
		_update_fire()
		player.receive_resources({product: 1}, "+1 " + Catalog.ITEMS[product].name.to_lower())
		return
	var ore: String = player._get_equipped_item()
	if ore == "tin_ingot":
		for id in SWORD:
			if player.inventory.get(id,0) < SWORD[id]:
				player._show_feedback("Para forjar, use 2 barras de estanho, 1 madeira e 1 carvão.")
				return
		for id in SWORD:
			player._debit_item(id,SWORD[id])
		metal = "tin_sword"
		remaining = SECONDS[metal]
		_update_fire()
		player._refresh_items()
		return
	if not COAL.has(ore) or player.inventory.get(ore, 0) < 1:
		return
	if player.inventory.get("coal", 0) < COAL[ore]:
		player._show_feedback("Carvão insuficiente. Você precisa de %d." % COAL[ore])
		return
	player._debit_item("coal", COAL[ore])
	player._debit_item(ore, 1)
	metal = ore
	remaining = SECONDS[metal]
	_update_fire()
	player._refresh_items()


func snapshot() -> Dictionary:
	return {"metal": metal, "left": remaining}


func restore(data: Dictionary) -> void:
	metal = data.get("metal", "")
	if not SECONDS.has(metal):
		metal = ""
	remaining = clampf(data.get("left", 0), 0.0, SECONDS.get(metal, 0.0))
	_update_fire()


# Staggered courses of rough basalt, a firebox and an open flue.
static func body_mesh() -> ArrayMesh:
	if _body:
		return _body
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8341
	var radii := [0.49, 0.46, 0.46, 0.45, 0.42, 0.35, 0.28, 0.26]
	for row in 7:
		var gap := [0.0, 0.49, 0.48, 0.36, 0.0, 0.0, 0.0][row] as float
		var count := 12 if row < 5 else 8
		var step := (TAU-2.0*gap)/count
		var start := gap if gap > 0 else row*0.33
		for block in count:
			var a := start+step*block
			var tint := Color("908477").darkened(rng.randf_range(0.0, 0.35))
			var layers: Array[PackedVector3Array] = []
			var offset := rng.randf_range(-0.016,0.013)
			for layer in 4:
				var bevel := layer == 0 or layer == 3
				var inset := 0.016 if bevel else 0.0
				var y: float = row*0.15 + [0.0,0.016,0.134,0.15][layer]
				var r: float = radii[row + (1 if layer > 1 else 0)] + offset - inset
				var inner := 0.01 if row == 0 else r*0.58
				var lo := Vector3(sin(a+inset),0,cos(a+inset))
				var hi := Vector3(sin(a+step-inset),0,cos(a+step-inset))
				var h := Vector3.UP*y
				layers.append(PackedVector3Array([h+lo*r,h+hi*r,h+hi*inner,h+lo*inner]))
			for i in 4:
				var j := (i+1)%4
				for level in 3:
					var low := layers[level]
					var high := layers[level+1]
					_quad(s,low[i], high[i], high[j], low[j], tint.darkened(0.58 if i == 2 else 0.0))
			var top := layers[3]
			var base := layers[0]
			_quad(s,top[0],top[3],top[2],top[1],tint.lightened(0.07))
			_quad(s,base[0],base[1],base[2],base[3],tint.darkened(0.25))
	s.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/furnace.gdshader")
	s.set_material(mat)
	_body = s.commit()
	return _body


static func _quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	s.set_color(tint.srgb_to_linear())
	for point in [a,b,c,a,c,d]:
		s.add_vertex(point)
