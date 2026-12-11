extends StaticBody3D

const Meshes := preload("res://scripts/items/survival_meshes.gd")
const COOK_SECONDS := 5.0
const BURN_SECONDS := 240.0

var _burn_left: float
var _cook_left: float
var _has_fish: bool
var _has_initial_fuel: bool = true
var _flames: Array[MeshInstance3D] = []
var _fire_light: OmniLight3D
var _embers: CPUParticles3D
var _fish_visual: Node3D
var _fire_time: float


func _ready() -> void:
	collision_layer = 3
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.88, 0.40, 0.88), 0.20)
	var charred := Meshes.material(Color("42342d"))
	var dark := Meshes.material(Color("262325"))
	for i in range(3):
		Meshes.box(self, Vector3(0.29, 0.08, 0.88), charred, Vector3((i - 1) * 0.29, 0.046, 0))
	for i in range(6):
		var direction: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0)
		Meshes.shaft(self, direction * 0.39 + Vector3.UP * 0.12, direction * 0.08 + Vector3.UP * 0.28, 0.070, Meshes.wood)
		Meshes.shaft(self, direction * 0.16 + Vector3.UP * 0.24, direction * 0.08 + Vector3.UP * 0.28, 0.069, dark)
	var fish_mesh := SphereMesh.new()
	fish_mesh.radial_segments = 8
	fish_mesh.rings = 3
	_fish_visual = Node3D.new()
	_fish_visual.position = Vector3(0.01, 0.54, 0.04)
	add_child(_fish_visual)
	var skin := Meshes.material(Color("aa7448"))
	var body := Meshes.part(_fish_visual, fish_mesh, skin, Vector3.ZERO)
	body.scale = Vector3(0.38, 0.09, 0.16)
	var tail := PrismMesh.new()
	tail.size = Vector3(0.13, 0.12, 0.021)
	var fin := Meshes.part(_fish_visual, tail, skin, Vector3(-0.226, -0.003, 0.0))
	fin.rotation_degrees = Vector3(90.0, 90.0, 0.0)
	Meshes.shaft(_fish_visual, Vector3(-0.41, -0.029, 0), Vector3(0.43, -0.029, 0), 0.014, Meshes.wood)
	for i in range(3):
		var mark := Meshes.box(_fish_visual, Vector3(0.012, 0.011, 0.092), charred, Vector3(i * 0.063 - 0.058, 0.041, 0))
		mark.rotation.y = 0.52
	_fish_visual.hide()
	_build_fire_effect()
	set_process(false)


func _build_fire_effect() -> void:
	var core := Meshes.material(Color("ffc242"), 1.6)
	var tips := Meshes.material(Color("ff6124"), 1.0)
	for i in range(6):
		var flame := CylinderMesh.new()
		flame.radial_segments = 5
		flame.rings = 0
		flame.height = 0.48
		flame.bottom_radius = 0.12
		flame.top_radius = 0.003
		var tongue := Meshes.part(self, flame, core if i < 3 else tips, Vector3.UP * 0.42)
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(tongue)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("ff9c50")
	_fire_light.omni_range = 6.5
	_fire_light.position.y = 0.64
	add_child(_fire_light)
	_embers = CPUParticles3D.new()
	_embers.position.y = 0.42
	_embers.amount = 18
	_embers.lifetime = 0.65
	_embers.direction = Vector3.UP
	_embers.spread = 39.0
	_embers.gravity = Vector3.UP * 0.22
	_embers.initial_velocity_min = 0.35
	_embers.initial_velocity_max = 1.45
	var ember := BoxMesh.new()
	ember.size = Vector3(0.013, 0.028, 0.013)
	ember.material = core
	_embers.mesh = ember
	add_child(_embers)
	_set_fire_visible(false)


func _set_fire_visible(active: bool) -> void:
	for flame: MeshInstance3D in _flames:
		flame.visible = active
	_fire_light.visible = active
	_embers.emitting = active


func _process(delta: float) -> void:
	_burn_left = maxf(0.0, _burn_left - delta)
	_cook_left = maxf(0.0, _cook_left - delta)
	_fire_time += delta
	for i in range(_flames.size()):
		var phase: float = _fire_time * (8.0 + i * 1.2) + i * 2.4
		var stretch: float = 0.56 + 0.31 * sin(phase) + 0.25 * cos(phase * 0.51)
		var flame: MeshInstance3D = _flames[i]
		flame.rotation = Vector3(sin(phase) * 0.27, i * 2.4, cos(phase) * 0.28)
		flame.position = Vector3(sin(i * 2.4) * 0.12, 0.22 + stretch * 0.20, cos(i * 2.4) * 0.12)
		flame.scale.y = stretch
	_fire_light.light_energy = 1.7 + sin(_fire_time * 18.0) * 0.24 + cos(_fire_time * 9.0) * 0.22
	if not is_lit():
		_set_fire_visible(false)
		set_process(false)


func is_lit() -> bool:
	return _burn_left > 0.0


func requires_fuel() -> bool:
	return not _has_initial_fuel


func ignite() -> void:
	_has_initial_fuel = false
	_burn_left = BURN_SECONDS
	_set_fire_visible(true)
	set_process(true)


func get_interaction_prompt() -> String:
	if _has_fish and _cook_left <= 0.0:
		return "[E] Recolher peixe assado"
	if not is_lit():
		return "[E] Acender com 2 pedras e 1 madeira" if requires_fuel() else "[E] Bater duas pedras para acender"
	return "Peixe assando…" if _has_fish else "[E] Colocar peixe para assar"


func interact(player: Node) -> void:
	if _has_fish and _cook_left <= 0.0:
		_has_fish = false
		_fish_visual.hide()
		player.receive_resources({"cooked_fish": 1}, "Peixe assado recolhido.")
	elif not is_lit():
		player.start_fire(self)
	elif not _has_fish and _burn_left >= COOK_SECONDS and player.offer_fish_to_fire():
		_has_fish = true
		_cook_left = COOK_SECONDS
		_fish_visual.show()
	elif not _has_fish and _burn_left < COOK_SECONDS:
		player.receive_resources({}, "As brasas estão se apagando. Reacenda para assar.")
