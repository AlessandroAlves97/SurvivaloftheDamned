extends Node3D

@export var water_level: float = 0.0
@export var max_floating_wood: int = 7
@export var wood_spawn_interval: float = 8.5
@export var max_fish: int = 50
@export var fish_spawn_interval: float = 0.85
@export var shark_count: int = 8

@export_group("Ciclo Dia/Noite")
@export var night_fog_density: float = 0.004
@export var night_water_fog: Color = Color(0.01, 0.04, 0.10, 1)

const VoyageFlow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const AUTOSAVE_SECONDS := 300.0
const VoyageState := preload("res://scripts/world/voyage_state.gd")
const FLOATING_WOOD_SCENE := preload("res://scenes/items/floating_wood.tscn")
const FISH_SCENE := preload("res://scenes/creatures/fish.tscn")
const Territories := preload("res://scripts/world/shark_territories.gd")
const Fish := preload("res://scripts/creatures/fish.gd")
const GreatWhiteShark := preload("res://scripts/creatures/great_white_shark.gd")
const DayNightCycle := preload("res://scripts/world/day_night_cycle.gd")
const OceanSurface := preload("res://scripts/world/ocean_surface.gd")
const SeaFloor := preload("res://scripts/world/seafloor_generator.gd")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var player: CharacterBody3D = $Player
@onready var ocean_mesh: OceanSurface = $OceanSurface
@onready var floating_debris_container: Node3D = $FloatingDebris
@onready var sea_floor: SeaFloor = $SeaFloor
@onready var day_night: DayNightCycle = $DayNightCycle
@onready var shark_hunt_timer: Timer = $SharkHuntTimer

var _spawn_timer: float = 0.0
var _fish_spawn_timer: float = 0.0
var soundscape := preload("res://scripts/world/sea_audio.gd").new()
var _fish_container := Territories.new()
var pirates := preload("res://scripts/world/pirate_events.gd").new()
var voyages := Slots.new()
var elapsed := 0.0
var _since_save := 0.0
var _resume_data: Dictionary = {}


func save_voyage(replace_slot := 0) -> Error:
	if player.is_dead or player.is_boarding:
		return ERR_BUSY
	var state := VoyageState.capture(self)
	state.elapsed = elapsed
	var result := voyages.save(state, replace_slot)
	if result == OK:
		_since_save = 0.0
		player.get_node("HUD/SaveSpinner").play()
	return result


func load_voyage() -> Error:
	if voyages.current == 0:
		return ERR_DOES_NOT_EXIST
	return VoyageFlow.embark(get_tree(), load(scene_file_path), voyages.root, voyages.current)


func _tick_autosave(delta: float) -> void:
	if get_tree().paused or player.is_dead:
		return
	elapsed += delta
	_since_save += delta
	if _since_save < AUTOSAVE_SECONDS or player.is_boarding:
		return
	# Wait for a safe moment before interrupting an open container or chart.
	if voyages.current == 0 and player._is_any_menu_open() and voyages.first_free() == 0:
		_since_save = AUTOSAVE_SECONDS - 1.0
		return
	var result := save_voyage()
	if result == ERR_ALREADY_IN_USE:
		_since_save = 0.0
		player._open_pause_menu()
		player.pause_main_buttons.get_node("Voyage").choose_replacement()
	elif result != OK:
		_since_save = AUTOSAVE_SECONDS - 30.0
		player._show_feedback("Falha ao salvar. Nova tentativa em 30 s.")


func _ready() -> void:
	for id: String in sea_floor.layout.sites:
		player.sea_chart.logbook.bosses[id].center = sea_floor.layout.sites[id]
	ocean_mesh.vessel = player.raft
	ocean_mesh.global_position.y = water_level
	_apply_atmosphere(water_level, day_night.night_factor)
	shark_hunt_timer.timeout.connect(_start_periodic_shark_hunt)
	_fish_container.name = "MarineLifeContainer"
	add_child(soundscape)
	add_child(_fish_container)
	if sea_floor.layout.generation >= 2:
		_place_flotsam()
	call_deferred("_spawn_initial_fish_population")
	var encounters: Array = _resume_data.get("encounters",[])
	if not _resume_data.is_empty():
		elapsed = _resume_data.get("elapsed", 0.0)
		VoyageState.restore(self, _resume_data)
		_resume_data = {}
	else:
		var chest: Node = player.raft.get_node("StarterChest")
		chest.store("canteen", 1)
		chest.store("fiber", 2)
		chest.store("compass", 1)
	add_child(pirates)
	pirates.start(self,encounters)


func _place_flotsam() -> void:
	# The barrel marks the heading of the wreck, even after reloading. Only
	# planks drift, so their saved positions take precedence on a return trip.
	var wreck := sea_floor.layout.wreck
	var rng := RandomNumberGenerator.new()
	rng.seed = sea_floor.world_seed ^ 60419
	var heading := wreck.angle()
	var barrel := floating_debris_container.get_node("FloatingBarrel") as Node3D
	var marker := wreck.normalized() * rng.randf_range(6.4, 9.0)
	barrel.position = Vector3(marker.x, water_level, marker.y)
	player.inventory_menu.set_wreck_hint(wreck)
	if not _resume_data.is_empty():
		return
	var index := 0
	for item: Node3D in floating_debris_container.get_children():
		if item == barrel:
			continue
		index += 1
		var a := heading + index * TAU / 6.0 + rng.randf_range(-0.24, 0.24)
		var point := Vector2.from_angle(a) * rng.randf_range(5.6, 13.5)
		item.position = Vector3(point.x, water_level, point.y)
		item.rotation.y = rng.randf_range(-PI, PI)


func _process(delta: float) -> void:
	day_night.advance(delta)
	if not player:
		return

	ocean_mesh.follow(player.global_position, delta)
	sea_floor.update_exploration(player.global_position, 1.0 - day_night.night_factor)
	if not player.is_dead:
		player.sea_chart.observe(player, sea_floor.get_seafloor_height, water_level)

	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam:
		_apply_atmosphere(cam.global_position.y, day_night.night_factor)

	_process_wood_spawner(delta)
	_process_fish_spawner(delta)
	_tick_autosave(delta)


func _start_periodic_shark_hunt() -> void:
	if not player or player.get("is_dead"):
		return

	var nearest_shark: GreatWhiteShark
	var nearest_distance: float = INF
	for shark: GreatWhiteShark in get_tree().get_nodes_in_group("shark"):
		if shark.is_queued_for_deletion():
			continue
		if shark.state != GreatWhiteShark.SharkState.PATROL_DEEP:
			return
		var distance: float = shark.global_position.distance_squared_to(player.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_shark = shark

	if nearest_shark:
		nearest_shark.trigger_player_hunt()


func _spawn_initial_fish_population() -> void:
	if not is_inside_tree():
		return
	_fish_container.refresh()
	var remaining: int = max_fish
	for school in range(8):
		if remaining <= 0:
			break
		remaining -= _spawn_school(mini(remaining, 5), true)


func _process_fish_spawner(delta: float) -> void:
	_fish_spawn_timer += delta
	if _fish_spawn_timer < fish_spawn_interval:
		return
	_fish_spawn_timer = 0.0
	_fish_container.refresh()

	var retained: int = 0
	for fish: Fish in get_tree().get_nodes_in_group("fish"):
		var position: Vector3 = fish.global_position
		var d2 := position.distance_squared_to(player.global_position)
		if d2 > 46.0 * 46.0 or absf(position.y - player.global_position.y) > 26.0:
			fish.queue_free()
		else:
			# Keep the player's per-frame pickup scan local, too.
			if d2 < 16.0 * 16.0 and not fish.is_in_group("interactable"):
				fish.add_to_group("interactable")
			elif d2 >= 16.0 * 16.0 and fish.is_in_group("interactable"):
				fish.remove_from_group("interactable")
			retained += 1
	if retained < max_fish:
		_spawn_school(mini(max_fish - retained, randi_range(3, 6)), false)


func _spawn_school(count: int, initial: bool) -> int:
	var focus := Vector2(player.global_position.x, player.global_position.z)
	var view_y: float = minf(player.global_position.y, water_level - 5.0)
	for attempt in range(14):
		var distance: float = randf_range(6.0, 28.0) if initial else randf_range(17.0, 32.0)
		var center: Vector2 = focus + Vector2.from_angle(randf() * TAU) * distance
		if not sea_floor.has_terrain_at(center):
			continue
		var top: float = minf(water_level - 2.0, view_y + 7.0)
		var bottom: float = maxf(view_y - 13.0, sea_floor.get_swim_floor(center.x, center.y) + 2.0)
		if top - bottom < 1.8:
			continue
		var y: float = randf_range(bottom, top)
		var species: Fish.Species = Fish.species_for_depth(water_level - y, randf() < 0.46)
		var depth_band: Vector2 = Fish.DEPTH_RANGES[species]
		var home := Vector3(center.x, y, center.y)
		var spawned: int = 0
		for i in range(count):
			var point: Vector2 = center + Vector2.from_angle(randf() * TAU) * randf_range(0.3, 2.75)
			var spawn_bottom: float = maxf(sea_floor.get_swim_floor(point.x, point.y) + 1.2, water_level - depth_band.y)
			var spawn_top: float = water_level - depth_band.x
			if spawn_bottom > spawn_top or not sea_floor.has_terrain_at(point):
				continue
			var spawn := Vector3(point.x, clampf(y + randf_range(-0.9, 0.9), spawn_bottom, spawn_top), point.y)
			var fish := FISH_SCENE.instantiate() as Fish
			fish.species = species
			fish.water_level = water_level
			fish.roam_radius = 7.0
			fish.home_position = home
			fish.position = _fish_container.to_local(spawn)
			_fish_container.add_child(fish)
			spawned += 1
		if spawned > 0:
			return spawned
	return 0


func _process_wood_spawner(delta: float) -> void:
	_spawn_timer += delta
	if _spawn_timer < wood_spawn_interval:
		return
	_spawn_timer = 0.0

	# Remove madeiras que já derivaram para muito longe (> 65m) para permitir renovação
	var retained := 0
	for wood: Node3D in get_tree().get_nodes_in_group("floating_wood"):
		if wood.global_position.distance_squared_to(player.global_position) > 65.0 * 65.0:
			wood.queue_free()
		else:
			retained += 1
	if retained >= max_floating_wood:
		return

	# Spawna um novo pedaço de madeira a uma distância moderada (14m a 30m)
	var angle: float = randf() * TAU
	var dist: float = randf_range(14.0, 30.0)
	var spawn_pos := Vector3(
		player.global_position.x + cos(angle) * dist,
		water_level,
		player.global_position.z + sin(angle) * dist
	)
	if sea_floor.get_seafloor_height(spawn_pos.x, spawn_pos.z) > water_level - 0.30:
		return
	var wood_instance := FLOATING_WOOD_SCENE.instantiate() as Node3D
	if floating_debris_container:
		floating_debris_container.add_child(wood_instance)
	else:
		add_child(wood_instance)
	wood_instance.global_position = spawn_pos
	wood_instance.rotation.y = randf() * TAU


func _apply_atmosphere(camera_height: float, night_factor: float) -> void:
	if not world_env or not world_env.environment:
		return

	var env: Environment = world_env.environment
	env.fog_enabled = true

	var depth: float = water_level - camera_height
	if depth > 0.0:
		var twilight: float = smoothstep(9.0, 58.0, depth)
		var abyss: float = smoothstep(52.0, 125.0, depth)
		var fog_col: Color = Color(0.075, 0.34, 0.42).lerp(Color(0.047, 0.15, 0.26), twilight)
		fog_col = fog_col.lerp(Color(0.028, 0.047, 0.12), abyss)
		var amb_col: Color = Color(0.27, 0.53, 0.57).lerp(Color(0.14, 0.25, 0.38), twilight)
		amb_col = amb_col.lerp(Color(0.09, 0.12, 0.24), abyss)
		env.fog_light_color = fog_col.lerp(night_water_fog, night_factor * (1.0 - abyss * 0.55))
		env.fog_density = lerpf(0.016, 0.029, twilight) + night_factor * 0.003
		env.fog_sky_affect = lerpf(0.85, 0.95, night_factor)
		env.ambient_light_color = amb_col.lerp(amb_col * 0.48, night_factor)
		env.ambient_light_energy = lerpf(0.96, 0.57, twilight) * lerpf(1.0, 0.65, night_factor)
	else:
		# Superfície: transição suave entre céu diurno e noturno
		var fog_col: Color = Color(0.62, 0.78, 0.88).lerp(Color(0.05, 0.06, 0.12), night_factor)
		var amb_col: Color = Color(0.75, 0.85, 0.95).lerp(Color(0.40, 0.45, 0.56), night_factor)
		var warmth := 4.0 * night_factor * (1.0 - night_factor)
		env.fog_light_color = fog_col.lerp(Color("f6b28c"), warmth * 0.62)
		env.fog_density = lerpf(0.0008, night_fog_density, night_factor)
		env.fog_sky_affect = lerpf(0.25, 0.45, night_factor)
		env.ambient_light_color = amb_col.lerp(Color("ffdfb8"), warmth * 0.5)
		env.ambient_light_energy = lerpf(0.61, 0.35, night_factor) + warmth * 0.23
