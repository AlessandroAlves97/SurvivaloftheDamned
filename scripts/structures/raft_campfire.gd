extends StaticBody3D

const Steak := preload("res://scripts/items/shark_meat.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const FishModels := preload("res://scripts/creatures/fish_models.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Meshes := preload("res://scripts/items/survival_meshes.gd")
const DISTILL_SECONDS := 18.0
var _still: Node3D
var _vessel: Node3D
var _steam: CPUParticles3D

const COOK_SECONDS := 5.0
const BURN_SECONDS := 240.0

var _burn_left: float
var _cook_left: float
var _food := ""
var _steak := MeshInstance3D.new()
var _steak_skin := Steak.skin()
var _has_initial_fuel: bool = true
var _flames: Array[MeshInstance3D] = []
var _fire_light: OmniLight3D
var _embers: CPUParticles3D
var _spit: Node3D
var _fish_visual: Node3D
var _fish_skin := FishModels.cooking_skin(0.0)
var _fire_time: float


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	collision_layer = 3
	add_to_group("interactable")
	Meshes.collision_box(self, Vector3(0.88, 0.40, 0.88), 0.20)
	Art.attach(self, &"Hearth")
	_spit = Node3D.new()
	_spit.position = Vector3(0.01, 0.54, 0.04)
	add_child(_spit)
	_steak.mesh = Steak.mesh()
	_steak.material_override = _steak_skin
	_steak.rotation.y = 1.3
	_steak.scale = Vector3.ONE * 1.23
	_spit.add_child(_steak)
	_fish_visual = FishModels.catch_model()
	_fish_visual.basis = Basis(Vector3.UP, Vector3.FORWARD, Vector3.LEFT).scaled(Vector3(0.68, 0.49, 0.54))
	_spit.add_child(_fish_visual)
	for part: MeshInstance3D in _fish_visual.get_children():
		part.material_override = _fish_skin
	Meshes.shaft(_spit, Vector3(-0.41, -0.029, 0), Vector3(0.43, -0.029, 0), 0.014, Meshes.wood)
	_update_spit()
	_build_fire_effect()
	set_process(false)


func _build_fire_effect() -> void:
	var core := Meshes.material(Color("ffce62"), 1.05)
	core.vertex_color_use_as_albedo = true
	var tips := Meshes.material(Color("ff6a26"), 0.68)
	tips.vertex_color_use_as_albedo = true
	for i in range(6):
		var flame := Art.mesh(&"Flame")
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
	if not get_tree().paused:
		_advance_cooking(delta)
	_animate_fire(delta)


func _advance_cooking(delta: float) -> void:
	_burn_left = maxf(0.0, _burn_left - delta)
	if _cook_left > 0.0:
		_cook_left = maxf(0.0, _cook_left - delta)
		_update_roast()


func _update_spit() -> void:
	var distilling := _food == "salt_canteen"
	_spit.visible = not _food.is_empty() and not distilling
	if _still:
		_vessel.visible = distilling
		_steam.emitting = distilling and _cook_left > 0.0
	_fish_visual.visible = _food == "fish"
	_steak.visible = _food == "shark_meat"
	_update_roast()


func _update_roast() -> void:
	if _food == "salt_canteen":
		_steam.emitting = _cook_left > 0.0
		return
	var mat := _steak_skin if _food == "shark_meat" else _fish_skin
	mat.set_shader_parameter("roast", 1.0 - _cook_left / COOK_SECONDS)


func _animate_fire(delta: float) -> void:
	_fire_time += delta
	for i in range(_flames.size()):
		var phase: float = _fire_time * (8.0 + i * 1.2) + i * 2.4
		var stretch: float = 0.56 + 0.31 * sin(phase) + 0.25 * cos(phase * 0.51)
		var flame: MeshInstance3D = _flames[i]
		flame.rotation = Vector3(sin(phase) * 0.27, i * 2.4, cos(phase) * 0.28)
		flame.position = Vector3(sin(i * 2.4) * 0.12, 0.235 + stretch * 0.17, cos(i * 2.4) * 0.12)
		flame.scale.y = stretch
	_fire_light.light_energy = 1.15 + sin(_fire_time * 18.0) * 0.13 + cos(_fire_time * 9.0) * 0.16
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


# Hand-thrown clay, wider at the shoulder, blackened near the flame.
func _pot_section(parent: Node3D, base: Vector3, height: float, lower: float, upper: float, mat: Material) -> void:
	var piece := CylinderMesh.new()
	piece.radial_segments = 12
	piece.rings = 0
	piece.height = height
	piece.bottom_radius = lower
	piece.top_radius = upper
	piece.cap_bottom = false
	piece.cap_top = false
	Meshes.part(parent, piece, mat, base + Vector3.UP * height * 0.5)


func _fit_still() -> void:
	_still = Node3D.new()
	add_child(_still)
	var clay := Meshes.material(Color("ac5f3b"))
	var rim := Meshes.material(Color("cc8655"))
	var reed := Meshes.material(Color("b99868"))
	var soot := Meshes.material(Color("502f24"))
	var cup := Vector3(0.33, 0.12, 0.23)
	Meshes.shaft(_still, cup - Vector3.UP * 0.12, cup, 0.074, Meshes.wood)
	_pot_section(_still, cup, 0.17, 0.065, 0.088, clay)
	_pot_section(_still, cup + Vector3.UP * 0.17, 0.017, 0.094, 0.094, rim)
	Meshes.shaft(_still, cup + Vector3.UP * 0.14, cup + Vector3.UP * 0.17, 0.091, soot)
	_vessel = Node3D.new()
	_still.add_child(_vessel)
	# Rest the kettle across the existing spit supports.
	for z in [-0.078, 0.078]:
		Meshes.shaft(_vessel, Vector3(-0.4, 0.47, z), Vector3(0.4, 0.47, z), 0.019, Meshes.wood)
	_pot_section(_vessel, Vector3.UP * 0.48, 0.088, 0.137, 0.203, soot)
	_pot_section(_vessel, Vector3.UP * 0.568, 0.09, 0.203, 0.191, clay)
	_pot_section(_vessel, Vector3.UP * 0.658, 0.028, 0.198, 0.198, rim)
	_pot_section(_vessel, Vector3.UP * 0.686, 0.097, 0.194, 0.055, clay)
	_pot_section(_vessel, Vector3.UP * 0.783, 0.037, 0.055, 0.048, rim)
	Meshes.shaft(_vessel, Vector3.UP * 0.81, Vector3(0.33, 0.56, 0.23), 0.023, reed)
	Meshes.shaft(_vessel, Vector3(0.33, 0.56, 0.23), Vector3(0.33, 0.32, 0.23), 0.018, reed)
	Meshes.shaft(_vessel, Vector3(0.33, 0.54, 0.23), Vector3(0.33, 0.57, 0.23), 0.027, Meshes.fiber)
	_steam = CPUParticles3D.new()
	_steam.position = Vector3(0.015, 0.81, 0.02)
	_steam.amount = 12
	_steam.lifetime = 0.7
	_steam.gravity = Vector3.UP * 0.45
	_steam.direction = Vector3.UP
	_steam.initial_velocity_min = 0.2
	_steam.initial_velocity_max = 0.4
	var puff := SphereMesh.new()
	puff.radius = 0.045
	puff.height = 0.09
	puff.radial_segments = 6
	puff.rings = 3
	var mist := Meshes.material(Color(0.91, 0.94, 0.98, 0.14))
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = mist
	_steam.mesh = puff
	_vessel.add_child(_steam)
	_update_spit()


func get_interaction_prompt(equipped := "") -> String:
	if _food == "salt_canteen":
		return "[E] Recolher água potável" if _cook_left <= 0 else "Destilando água… %d s" % ceili(_cook_left)
	if _food.is_empty():
		if equipped == "distiller":
			return "Destilador instalado" if _still else "[E] Instalar destilador"
		if equipped == "salt_canteen":
			if not _still:
				return "Instale o destilador · Projeto no naufrágio"
			if is_lit():
				return "[E] Destilar água do mar"
	if not _food.is_empty() and _cook_left <= 0.0:
		return "[E] Recolher " + Catalog.ITEMS[Catalog.ROASTS[_food]].name.to_lower()
	if not is_lit():
		return "[E] Acender com 2 pedras e 1 madeira" if requires_fuel() else "[E] Bater duas pedras para acender"
	if _food.is_empty():
		return "[E] Assar peixe ou carne de tubarão"
	return "Carne de tubarão assando…" if _food == "shark_meat" else "Peixe assando…"


func interact(player: Node) -> void:
	if get_parent().is_in_group("land_foundation") and not player.can_use_fixture(self):
		return
	var equipped: String = player._get_equipped_item()
	if _food.is_empty() and equipped == "distiller":
		if not _still:
			player._remove_item("distiller", 1)
			_fit_still()
		return
	if _food.is_empty() and equipped == "salt_canteen" and not _still:
		return
	if not _food.is_empty() and _cook_left <= 0.0:
		var cooked: String = "canteen" if _food == "salt_canteen" else Catalog.ROASTS[_food]
		_food = ""
		_update_spit()
		player.receive_resources({cooked: 1}, "+1 " + Catalog.ITEMS[cooked].name.to_lower())
	elif not is_lit():
		player.start_fire(self)
	elif _food.is_empty():
		if equipped == "salt_canteen":
			if _burn_left < DISTILL_SECONDS:
				player.receive_resources({}, "Pouca brasa. Reacenda a fogueira para destilar.")
				return
			player._remove_item(equipped, 1)
			_food = equipped
			_cook_left = DISTILL_SECONDS
			_update_spit()
			return
		if _burn_left < COOK_SECONDS:
			player.receive_resources({}, "As brasas estão se apagando. Reacenda para assar.")
			return
		_food = player.offer_food_to_fire()
		if not _food.is_empty():
			_cook_left = COOK_SECONDS
			_update_spit()


func snapshot() -> Dictionary:
	return {"burn": _burn_left, "cook": _cook_left, "food": _food, "fuel": _has_initial_fuel, "still": _still != null}


func restore(data: Dictionary) -> void:
	_burn_left = data.burn
	_cook_left = data.cook
	_food = data.get("food", "fish" if data.get("fish", false) else "")
	_has_initial_fuel = data.fuel
	if data.get("still", false) and not _still:
		_fit_still()
	_update_spit()
	_set_fire_visible(is_lit())
	set_process(is_lit())
