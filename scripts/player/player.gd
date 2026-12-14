extends CharacterBody3D

const STORAGE_CHEST_SCENE := preload("res://scenes/structures/storage_chest.tscn")
const SurvivalOverlay := preload("res://scripts/ui/survival_overlay.gd")
const NavigationInstruments := preload("res://scripts/items/navigation_instruments.gd")
const StatusBars := preload("res://scripts/ui/status_bars.gd")
const BubbleParticles := preload("res://scripts/effects/bubbles.gd")
const DayNightCycle := preload("res://scripts/world/day_night_cycle.gd")
const GreatWhiteShark := preload("res://scripts/creatures/great_white_shark.gd")
const FruitModels := preload("res://scripts/items/fruit_models.gd")
const FishModels := preload("res://scripts/creatures/fish_models.gd")
const FishingKit := preload("res://scripts/items/fishing_kit.gd")
const LineFishing := preload("res://scripts/player/line_fishing.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const InventoryMenu := preload("res://scripts/ui/inventory_menu.gd")
const ChestMenu := preload("res://scripts/ui/chest_menu.gd")
const ShipwreckRaft := preload("res://scripts/structures/shipwreck_raft.gd")
const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const PaddleMotion := preload("res://scripts/player/paddle_motion.gd")
const FirstPersonArms := preload("res://scripts/player/first_person_arms.gd")
const StorageChest := preload("res://scripts/structures/storage_chest.gd")
const RaftBed := preload("res://scripts/structures/raft_bed.gd")
const RaftCampfire := preload("res://scripts/structures/raft_campfire.gd")
const SurvivalMeshes := preload("res://scripts/items/survival_meshes.gd")
const SurvivalCombat := preload("res://scripts/items/survival_combat.gd")
const ThrownSpear := preload("res://scripts/items/thrown_spear.gd")
const FISH_HUNGER_RESTORE: float = 30.0
const COOKED_FISH_RESTORE := 55.0
const WATER_THIRST_RESTORE: float = 40.0
const WATER_SEA_DAMAGE: float = 5.0
const HOTBAR_SIZE: int = 6
const BOARDING_SECONDS: float = 0.90
const TOOL_REACH := 3.1
# Total duration, end of the windup, and moment of contact, in seconds.
const TOOL_SWINGS: Dictionary[String, Vector3] = {"axe": Vector3(0.57, 0.17, 0.29), "pickaxe": Vector3(0.70, 0.22, 0.35)}
const WEAPON_SWINGS: Dictionary[String, Vector3] = {
	"dagger": Vector3(0.46, 0.14, 0.21), "spear": Vector3(0.62, 0.20, 0.31), "spear_throw": Vector3(0.72, 0.25, 0.37),
}
const PLACEABLE_SIZES: Dictionary[String, Vector3] = {
	"chest": Vector3(0.96, 0.56, 0.68), "bed": Vector3(0.96, 0.42, 1.90), "campfire": Vector3(0.90, 0.40, 0.90),
	"deck_tile": Vector3(ShipwreckRaft.TILE_SIZE, 0.17, ShipwreckRaft.TILE_SIZE),
}
const FIRE_STRIKE_INTERVAL := 0.43
const FIRE_IGNITION_TIME := 1.13

## Define quais itens leves/pequenos podem ser segurados diretamente nas mãos em 1ª pessoa
## (Estruturas pesadas/grandes como o "chest" ficam false e usam preview de posicionamento)
const ITEM_HOLDABLE: Dictionary = {
	"compass": true,
	"wood": true,
	"axe": true,
	"pickaxe": true,
	"fish": true,
	"cooked_fish": true,
	"dagger": true,
	"spear": true,
	"paddle": true,
	"chest": false,
	"water_bottle": true,
	"fishing_rod": true
}

## Configurações de Movimentação em Terra / Jangada
@export_group("Movimentação na Superfície")
@export var walk_speed: float = 4.8
@export var sprint_speed: float = 7.5
@export var jump_velocity: float = 5.2
@export var surface_acceleration: float = 10.0
@export var surface_friction: float = 12.0

## Configurações de Natação (Estilo Subnautica)
@export_group("Natação e Mergulho")
@export var swim_speed: float = 4.2
@export var fast_swim_speed: float = 6.8
@export var swim_acceleration: float = 5.5
@export var water_drag: float = 3.5
@export var water_level: float = 0.0

## Configurações de Câmera
@export_group("Câmera First-Person")
@export var mouse_sensitivity: float = 0.0022

## Status de Sobrevivência
@export_group("Sobrevivência")
@export var max_health: float = 100.0
@export var max_oxygen: float = 45.0
@export var max_hunger: float = 100.0
@export var max_thirst: float = 100.0

var health: float = 100.0
var oxygen: float = 45.0
var hunger: float = 75.0
var thirst: float = 100.0

@export_group("Sede e Água")
@export var thirst_decay_rate: float = 0.12
@export var sea_water_thirst_penalty: float = 5.0

## Sistema de Inventário e HotBar (Slots 0 a 5 -> Teclas 1 a 6)
var inventory: Dictionary = {}
var hotbar: Array[String] = ["", "", "", "", "", ""]
var selected_hotbar_slot: int = 0
var _pending_seed := ""
var _held_fruit := MeshInstance3D.new()
var held_fish: Node3D = null
var _fishing := LineFishing.new()
var _instruments := NavigationInstruments.new()
var _rod: Node3D
var _bottle: Node3D

var _walk_bob_cycle: float = 0.0
var _swim_stroke_cycle: float = 0.0
var _idle_cycle: float = 0.0
var _equip_dip: float = 0.0
var _swinging_tool: String = ""
var _tool_swing_elapsed: float = 0.0
var _last_displayed_item: String = "__init__"
var _placement_valid: bool = false
var _placement_local_pos: Vector3
var _placement_local_yaw: float
var _placement_cell: Vector2i
var _placement_footprint: Vector2
var _igniting_fire: RaftCampfire
var _ignition_elapsed: float
var _ignition_sparks: CPUParticles3D
var _spark_light: OmniLight3D
var _left_spark_stone: MeshInstance3D
var _right_spark_stone: MeshInstance3D
var _rest_fade: ColorRect
var _held_weapons: Dictionary[String, Node3D] = {}
var _cooked_fish_material := SurvivalMeshes.material(Color("bb8050"))

var is_swimming: bool = false
var is_head_underwater: bool = false
var is_boarding: bool = false
var is_dead: bool = false
var last_death_reason: String = ""
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var _rain_timer: float = randf_range(15.0, 40.0)
var _at_helm: bool = false
var _boarding_route := PackedVector3Array()
var _boarding_start: Vector3
var _boarding_progress: float = 0.0

var _current_interactable: Node = null
var _active_chest: StorageChest = null
var _feedback_timer: float = 0.0
var _poison_timer: float = 0.0
var _urchin_check_timer: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var shark_attack_ray: RayCast3D = $Head/Camera3D/SharkAttackRay
@onready var bubbles: BubbleParticles = $Head/Camera3D/Bubbles
@onready var day_night := get_node_or_null("../DayNightCycle") as DayNightCycle
@onready var first_person_rig: FirstPersonArms = $Head/Camera3D/FirstPersonRig
@onready var left_arm: Node3D = $Head/Camera3D/FirstPersonRig/LeftArm
@onready var right_arm: Node3D = $Head/Camera3D/FirstPersonRig/RightArm
@onready var left_hand: Node3D = $Head/Camera3D/FirstPersonRig/LeftArm/LeftHand
@onready var right_hand: Node3D = $Head/Camera3D/FirstPersonRig/RightArm/RightHand
@onready var left_fingers: Node3D = $Head/Camera3D/FirstPersonRig/LeftArm/LeftHand/LeftFingers
@onready var right_fingers: Node3D = $Head/Camera3D/FirstPersonRig/RightArm/RightHand/RightFingers
@onready var held_wood: Node3D = $Head/Camera3D/FirstPersonRig/RightArm/RightHand/HeldWood
@onready var held_axe: Node3D = $Head/Camera3D/FirstPersonRig/RightArm/RightHand/HeldAxe
@onready var held_pickaxe: Node3D = $Head/Camera3D/FirstPersonRig/RightArm/RightHand/HeldPickaxe
@onready var paddle_holder: PaddleMotion = $Head/Camera3D/PaddleHolder
@onready var raft := get_tree().get_first_node_in_group("raft") as ShipwreckRaft
@onready var placement_preview: MeshInstance3D = $PlacementPreview

@onready var hud: SurvivalOverlay = $HUD
@onready var underwater_overlay: ColorRect = $HUD/UnderwaterOverlay
@onready var interaction_label: Label = $HUD/InteractionLabel
@onready var feedback_label: Label = $HUD/FeedbackLabel
@onready var status_bars: StatusBars = $HUD/MarginContainer/VBoxContainer/StatusBars
@onready var mode_label: Label = $HUD/MarginContainer/VBoxContainer/ModeLabel
@onready var hotbar_slots_container: HBoxContainer = $HUD/HotBarPanel/Margin/SlotsContainer

@onready var inventory_menu: InventoryMenu = $HUD/InventoryMenu

@onready var chest_menu: ChestMenu = $HUD/ChestMenu

@onready var pause_menu: PanelContainer = $HUD/PauseMenu
@onready var pause_main_buttons: VBoxContainer = $HUD/PauseMenu/Margin/MainButtons
@onready var pause_options_box: VBoxContainer = $HUD/PauseMenu/Margin/OptionsBox
@onready var resume_btn: Button = $HUD/PauseMenu/Margin/MainButtons/ResumeBtn
@onready var options_btn: Button = $HUD/PauseMenu/Margin/MainButtons/OptionsBtn
@onready var quit_btn: Button = $HUD/PauseMenu/Margin/MainButtons/QuitBtn
@onready var sens_label: Label = $HUD/PauseMenu/Margin/OptionsBox/SensLabel
@onready var sens_slider: HSlider = $HUD/PauseMenu/Margin/OptionsBox/SensSlider
@onready var fov_label: Label = $HUD/PauseMenu/Margin/OptionsBox/FovLabel
@onready var fov_slider: HSlider = $HUD/PauseMenu/Margin/OptionsBox/FovSlider
@onready var back_btn: Button = $HUD/PauseMenu/Margin/OptionsBox/BackBtn


func _ready() -> void:
	add_to_group("player")
	for item: String in Catalog.ITEMS:
		inventory[item] = 0
	_instruments.fit(left_arm, right_hand)
	_rod = FishingKit.make_rod(right_hand)
	_bottle = FishingKit.make_bottle(right_hand)
	add_child(_fishing)
	_fishing.message.connect(_show_feedback)
	_fishing.caught.connect(_on_fish_caught)
	shark_attack_ray.add_exception(self)
	_ensure_input_actions()
	_build_held_fish_model()
	_build_survival_view_items()
	inventory_menu.setup_hotbar(hotbar_slots_container, HOTBAR_SIZE)
	_connect_ui_signals()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_refresh_items()


func _build_held_fish_model() -> void:
	held_fish = FishModels.catch_model()
	held_fish.name = "HeldFish"
	held_fish.hide()
	held_fish.scale = Vector3.ONE * 0.46
	held_fish.position = Vector3(-0.02, 0.04, -0.065)
	held_fish.rotation_degrees = Vector3(18.0, 28.0, -12.0)
	right_hand.add_child(held_fish)
	_held_fruit.position = Vector3(-0.02, 0.043, -0.067)
	_held_fruit.hide()
	right_hand.add_child(_held_fruit)


func _build_survival_view_items() -> void:
	for item: String in SurvivalCombat.MELEE:
		var model: Node3D = SurvivalMeshes.weapon(item)
		model.name = item.capitalize()
		model.position = Vector3(0.0, 0.024, -0.044)
		model.rotation_degrees = Vector3(28.0, -48.0, 61.0)
		if item == "spear":
			model.rotation_degrees = Vector3(18.0, -51.0, 62.0)
			model.scale = Vector3.ONE * 0.75
		model.hide()
		right_hand.add_child(model)
		_held_weapons[item] = model
	_left_spark_stone = SurvivalMeshes.rock(left_hand, Vector3(0, 0.035, -0.04), Vector3(0.105, 0.064, 0.10), 0.3)
	_right_spark_stone = SurvivalMeshes.rock(right_hand, Vector3(0, 0.033, -0.036), Vector3(0.090, 0.055, 0.11), -0.6)
	_left_spark_stone.hide()
	_right_spark_stone.hide()

	_ignition_sparks = CPUParticles3D.new()
	_ignition_sparks.emitting = false
	_ignition_sparks.one_shot = true
	_ignition_sparks.explosiveness = 1.0
	_ignition_sparks.amount = 20
	_ignition_sparks.lifetime = 0.26
	_ignition_sparks.direction = Vector3(0, 0.8, -0.6)
	_ignition_sparks.gravity = Vector3(0, -4.0, 0)
	_ignition_sparks.spread = 73.0
	_ignition_sparks.initial_velocity_min = 0.5
	_ignition_sparks.initial_velocity_max = 1.65
	var spark := BoxMesh.new()
	spark.size = Vector3(0.010, 0.022, 0.009)
	spark.material = SurvivalMeshes.material(Color("ffd878"), 2.8)
	_ignition_sparks.mesh = spark
	_ignition_sparks.position = Vector3(0.0, -0.25, -0.50)
	camera.add_child(_ignition_sparks)
	_spark_light = OmniLight3D.new()
	_spark_light.light_color = Color("ffad55")
	_spark_light.light_energy = 0.0
	_spark_light.omni_range = 0.75
	_ignition_sparks.add_child(_spark_light)

	_rest_fade = ColorRect.new()
	_rest_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rest_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rest_fade.color = Color.TRANSPARENT
	$HUD.add_child(_rest_fade)


func _connect_ui_signals() -> void:
	# Pause Menu
	resume_btn.pressed.connect(_resume_game)
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(_quit_game)
	back_btn.pressed.connect(_close_options)
	sens_slider.value_changed.connect(_on_sens_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
	pause_options_box.get_node("Graphics").item_selected.connect(_on_graphics_changed)
	pause_menu.visibility_changed.connect(_update_hud)

	inventory_menu.hotbar_slot_pressed.connect(_on_hotbar_slot_pressed)
	inventory_menu.item_dropped.connect(_on_item_dropped)
	inventory_menu.craft_requested.connect(_craft_item)
	inventory_menu.consume_requested.connect(_consume_inventory_item)
	inventory_menu.close_requested.connect(_close_all_submenus)
	inventory_menu.visibility_changed.connect(_update_hud)

	chest_menu.transfer_requested.connect(_transfer_chest_item)
	chest_menu.close_requested.connect(_close_all_submenus)
	chest_menu.visibility_changed.connect(_update_hud)
	chest_menu.visibility_changed.connect(func(): $HUD/HotBarPanel.visible = not chest_menu.visible)


func _input(event: InputEvent) -> void:
	# O Tab precisa chegar aqui antes da navegação de foco dos botões.
	if get_tree().paused or is_dead or is_boarding or _at_helm or not event.is_pressed():
		return
	if event.is_action("toggle_inventory", true):
		get_viewport().set_input_as_handled()
		if event.is_echo():
			return
		if chest_menu.visible or inventory_menu.visible:
			_close_all_submenus()
		else:
			_open_inventory_menu()
		return

	for index in range(HOTBAR_SIZE):
		if event.is_action("hotbar_%d" % (index + 1), true):
			get_viewport().set_input_as_handled()
			if not event.is_echo():
				_on_hotbar_slot_pressed(index)
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not is_dead:
		if inventory_menu.visible or chest_menu.visible:
			_close_all_submenus()
		elif pause_menu.visible:
			_resume_game()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if get_tree().paused:
		return

	if is_dead:
		if event.is_action_pressed("jump"):
			_respawn_player()
			get_viewport().set_input_as_handled()
		return

	if _is_any_menu_open() or is_boarding:
		return
	if _at_helm and not event is InputEventMouseMotion:
		if event.is_action_pressed("interact"):
			_leave_helm()
		return
	if _igniting_fire and not event is InputEventMouseMotion:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

	elif event.is_action_pressed("interact"):
		if not is_instance_valid(_current_interactable) or _current_interactable.is_queued_for_deletion():
			return
		if raft and raft.helm.installed and _current_interactable == raft.helm and _can_use_helm():
			_at_helm = true
			velocity = Vector3.ZERO
		elif _current_interactable.has_method("interact"):
			_current_interactable.interact(self)

	elif event.is_action_pressed("eat_item"):
		_consume_food(_get_equipped_item())

	elif event.is_action_pressed("drink_water"):
		var eq: String = _get_equipped_item()
		if eq == "water_bottle":
			drink_water_bottle()
		elif eq == "fishing_rod":
			if is_head_underwater:
				_show_feedback("Suba à superfície para pescar.")
			else:
				_fishing.request_action()
		elif eq.is_empty() and is_head_underwater:
			_drink_seawater()

	elif event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var eq: String = _get_equipped_item()
			if PLACEABLE_SIZES.has(eq):
				_try_place_equipped_item(eq)
			elif eq == "helm":
				_try_install_equipped_helm()
			elif Catalog.SEEDS.has(eq):
				_pending_seed = eq
			elif Catalog.FRUITS.has(eq) or eq == "fish" or eq == "cooked_fish":
				_consume_food(eq)
			elif (TOOL_SWINGS.has(eq) and not is_swimming) or WEAPON_SWINGS.has(eq):
				_start_swing(eq)
			elif eq.is_empty():
				shark_attack_ray.force_raycast_update()
				var shark := _get_aimed_shark()
				if shark:
					shark.trigger_player_hunt()
					_equip_dip = 1.0
					_show_feedback("Você provocou um tubarão!")
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if _get_equipped_item() == "spear":
				_start_swing("spear_throw")
			else:
				_consume_food(_get_equipped_item())


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0 and feedback_label:
			feedback_label.text = ""

	if get_tree().paused or is_dead:
		return

	_update_placement_preview()
	_update_interaction_target()
	_animate_first_person_hands(delta)


func _physics_process(delta: float) -> void:
	if get_tree().paused or is_dead:
		return

	_update_water_state()
	var equipped: String = _get_equipped_item()
	if not _pending_seed.is_empty():
		if equipped == _pending_seed and not (is_boarding or _at_helm or _igniting_fire or _is_any_menu_open()):
			_plant(equipped)
		_pending_seed = ""
	if equipped != "fishing_rod" or is_head_underwater or is_boarding or _at_helm or _igniting_fire or _is_any_menu_open():
		_fishing.cancel()
	else:
		_fishing.advance(delta, camera, self, _rod, day_night and day_night.is_night)
	_advance_ignition(delta)
	_advance_tool_swing(delta)
	if is_boarding:
		_move_through_boarding(delta)
		_update_water_state()
		_process_survival(delta)
		return

	if _at_helm and not _can_use_helm():
		_leave_helm()
	var can_control: bool = not _is_any_menu_open() and not _at_helm
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward") if can_control else Vector2.ZERO
	if is_swimming:
		_process_swimming(delta, input_dir, can_control)
	else:
		_process_surface_movement(delta, input_dir, can_control)

	move_and_slide()
	_process_raft_controls(equipped, delta)
	if not input_dir.is_zero_approx():
		_try_auto_board(input_dir)
	_process_survival(delta)


func _update_water_state() -> void:
	is_swimming = global_position.y + 0.9 < water_level
	is_head_underwater = camera.global_position.y < water_level
	bubbles.set_submerged(is_head_underwater)
	underwater_overlay.visible = is_head_underwater


func _process_surface_movement(delta: float, input_dir: Vector2, can_control: bool) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if can_control and Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var target_speed: float = sprint_speed if Input.is_action_pressed("sprint") else walk_speed

	if direction != Vector3.ZERO:
		velocity.x = lerpf(velocity.x, direction.x * target_speed, surface_acceleration * delta)
		velocity.z = lerpf(velocity.z, direction.z * target_speed, surface_acceleration * delta)
	else:
		velocity.x = lerpf(velocity.x, 0.0, surface_friction * delta)
		velocity.z = lerpf(velocity.z, 0.0, surface_friction * delta)


func _process_swimming(delta: float, input_dir: Vector2, can_control: bool) -> void:
	var cam_basis: Basis = camera.global_transform.basis
	var wish_dir: Vector3 = (cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if can_control and Input.is_action_pressed("jump"):
		wish_dir.y += 1.0
	if can_control and Input.is_action_pressed("crouch"):
		wish_dir.y -= 1.0

	wish_dir = wish_dir.normalized()
	var current_swim_speed: float = fast_swim_speed if Input.is_action_pressed("sprint") else swim_speed

	if wish_dir != Vector3.ZERO:
		velocity = velocity.lerp(wish_dir * current_swim_speed, swim_acceleration * delta)
	else:
		velocity = velocity.lerp(Vector3(0.0, -0.15, 0.0), water_drag * delta)

	var chest_y: float = global_position.y + 0.9
	if can_control and chest_y > water_level - 0.35 and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity * 1.05


func _process_raft_controls(equipped: String, delta: float) -> void:
	if not raft or _is_any_menu_open() or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, delta)
		return

	if _at_helm:
		paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, delta)
		raft.steer_helm(Input.get_axis("move_left", "move_right"), delta)
		return

	var direction: float = 0.0
	if equipped == "paddle" and not Input.is_action_pressed("check_watch"):
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			direction = 1.0
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			direction = -1.0
	var edge: Vector3 = raft.get_rowing_edge(self) if direction != 0.0 else Vector3.ZERO
	var distance: float = raft.get_distance_to_edge(global_position, edge) if not edge.is_zero_approx() else 0.0
	var effort: float = paddle_holder.advance_stroke(edge, direction, distance, delta)
	if effort > 0.0:
		raft.apply_paddle_stroke(edge, direction, effort if direction > 0.0 else effort * 0.7, delta)


func _try_auto_board(input_dir: Vector2) -> void:
	if not raft or camera.global_position.y < water_level - 0.60:
		return
	var view_heading: Vector3 = (-camera.global_basis.z).slide(Vector3.UP).normalized()
	var route := raft.get_boarding_route(global_position, view_heading, water_level)
	if route.is_empty():
		return
	var inward: Vector3 = (raft.global_basis * (route[2] - route[0])).slide(Vector3.UP).normalized()
	var approach: Vector3 = (camera.global_basis * Vector3(input_dir.x, 0.0, input_dir.y)).slide(Vector3.UP)
	if approach.dot(inward) <= 0.25:
		return

	var raised_world: Vector3 = raft.to_global(route[1])
	var landing_world: Vector3 = raft.to_global(route[2])
	var lifted := Transform3D(global_basis, raised_world)
	if test_move(global_transform, raised_world - global_position) or test_move(lifted, landing_world - raised_world):
		return

	_boarding_route = route
	_boarding_start = raft.to_local(global_position)
	_boarding_progress = 0.0
	is_boarding = true
	_fishing.cancel()
	velocity = Vector3.ZERO
	paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, 0.0)


func _move_through_boarding(delta: float) -> void:
	var inward: Vector3 = raft.global_basis * (_boarding_route[2] - _boarding_route[0]).slide(Vector3.UP).normalized()
	rotation.y = atan2(-inward.x, -inward.z)
	head.rotation.x = lerp_angle(head.rotation.x, -0.48, 1.0 - exp(-8.0 * delta))
	_boarding_progress = minf(1.0, _boarding_progress + delta / BOARDING_SECONDS)
	var position_on_route: Vector3
	if _boarding_progress < 0.62:
		position_on_route = _boarding_start.lerp(_boarding_route[1], smoothstep(0.06, 0.62, _boarding_progress))
	else:
		position_on_route = _boarding_route[1].lerp(_boarding_route[2], smoothstep(0.62, 1.0, _boarding_progress))

	var destination: Vector3 = raft.to_global(position_on_route)
	if move_and_collide(destination - global_position):
		is_boarding = false
		_show_feedback("A passagem pela borda ficou bloqueada.")
	elif _boarding_progress >= 1.0:
		is_boarding = false


func _can_use_helm() -> bool:
	if not raft or not raft.is_player_on_deck(self):
		return false
	var offset: Vector3 = raft.to_local(global_position) - raft.helm.position
	return offset.z <= -0.50 and Vector2(offset.x, offset.z).length() <= 1.65


func _aiming_at_helm_mount() -> bool:
	if not _can_use_helm() or raft.helm.installed:
		return false
	var mount: Vector3 = raft.helm.to_global(Vector3(0.0, 0.82, -0.14))
	return -camera.global_basis.z.dot(camera.global_position.direction_to(mount)) >= 0.68


func _leave_helm() -> void:
	if _at_helm:
		_at_helm = false
		raft.helm.set_turn(0.0)
		_update_hud()


func is_item_holdable(item_id: String) -> bool:
	return Catalog.FRUITS.has(item_id) or bool(ITEM_HOLDABLE.get(item_id, false))


func _start_swing(action: String) -> void:
	if _swinging_tool.is_empty() and not _igniting_fire:
		_swinging_tool = action
		_tool_swing_elapsed = 0.0


func _advance_tool_swing(delta: float) -> void:
	if _swinging_tool.is_empty():
		return
	var weapon_action: bool = WEAPON_SWINGS.has(_swinging_tool)
	var expected: String = "spear" if _swinging_tool == "spear_throw" else _swinging_tool
	var equipped: String = _get_equipped_item()
	var finishing_throw: bool = _spear_was_released() and equipped.is_empty()
	if (is_swimming and not weapon_action) or is_boarding or _at_helm or _is_any_menu_open() or (equipped != expected and not finishing_throw):
		_swinging_tool = ""
		return
	var timing: Vector3 = WEAPON_SWINGS[_swinging_tool] if weapon_action else TOOL_SWINGS[_swinging_tool]
	var previous: float = _tool_swing_elapsed
	_tool_swing_elapsed += delta
	if previous < timing.z and _tool_swing_elapsed >= timing.z:
		if _swinging_tool == "spear_throw":
			_throw_spear()
		elif weapon_action:
			var stats: Vector2 = SurvivalCombat.MELEE[_swinging_tool]
			var origin: Vector3 = camera.global_position
			var hit: Dictionary = SurvivalCombat.cast(get_world_3d(), origin, origin - camera.global_basis.z * stats.x, get_rid())
			if not hit.is_empty():
				SurvivalCombat.hit(hit.collider, stats.y, self)
		else:
			interaction_ray.force_raycast_update()
			var target: Node = _get_tool_target(_swinging_tool)
			if target:
				target.take_tool_hit(_swinging_tool, self, interaction_ray.get_collision_point())
	if _tool_swing_elapsed >= timing.x:
		_swinging_tool = ""


func _spear_was_released() -> bool:
	return _swinging_tool == "spear_throw" and _tool_swing_elapsed >= WEAPON_SWINGS["spear_throw"].z


func _throw_spear() -> void:
	var thrown := ThrownSpear.new()
	get_tree().current_scene.add_child(thrown)
	thrown.launch(self, camera.global_position, -camera.global_basis.z, selected_hotbar_slot, water_level)
	_remove_item("spear", 1)


func collect_spear(previous_slot: int) -> void:
	_add_item("spear", 1)
	if hotbar.find("spear") < 0 and hotbar[previous_slot].is_empty():
		_assign_hotbar_item("spear", previous_slot)
	_show_feedback("Lança recolhida.")


func _can_use_raft_fixture(fixture: Node3D) -> bool:
	return is_instance_valid(fixture) and raft and raft.is_ancestor_of(fixture) and raft.is_player_on_deck(self) \
		and camera.global_position.distance_squared_to(fixture.global_position) < 3.8 * 3.8


func rest_in_bed(bed: Node3D) -> void:
	if not _can_use_raft_fixture(bed) or not day_night:
		return
	if not day_night.is_night:
		_show_feedback("Você pode dormir à noite.")
		return
	day_night.time_of_day = 6.0
	day_night.advance(0.0)
	health = minf(max_health, health + 30.0)
	_rest_fade.color = Color(0.02, 0.04, 0.07, 1.0)
	var fade := create_tween()
	fade.tween_property(_rest_fade, "color:a", 0.0, 0.72).set_trans(Tween.TRANS_SINE)
	_show_feedback("Você descansou até o amanhecer.")
	_update_hud()


func start_fire(fire: RaftCampfire) -> void:
	if not _can_use_raft_fixture(fire) or fire.is_lit():
		return
	if int(inventory.get("stone", 0)) < 2:
		_show_feedback("Você precisa de duas pedras para produzir faíscas.")
		return
	if fire.requires_fuel() and int(inventory.get("wood", 0)) < 1:
		_show_feedback("Você precisa de mais uma madeira para reacender a fogueira.")
		return
	_swinging_tool = ""
	_igniting_fire = fire
	_ignition_elapsed = 0.0
	_show_feedback("")


func _advance_ignition(delta: float) -> void:
	if not is_instance_valid(_igniting_fire):
		return
	if _is_any_menu_open() or not _can_use_raft_fixture(_igniting_fire):
		_igniting_fire = null
		return
	var before: float = _ignition_elapsed
	_ignition_elapsed += delta
	for impact: float in [0.28, 0.28 + FIRE_STRIKE_INTERVAL]:
		if before < impact and _ignition_elapsed >= impact:
			_ignition_sparks.global_position = _left_spark_stone.global_position.lerp(_right_spark_stone.global_position, 0.5)
			_ignition_sparks.restart()
			_ignition_sparks.emitting = true
			_spark_light.light_energy = 1.5
			create_tween().tween_property(_spark_light, "light_energy", 0.0, 0.18)
	if _ignition_elapsed < FIRE_IGNITION_TIME:
		return
	if not _igniting_fire.is_lit() and int(inventory.get("stone", 0)) >= 2:
		if not _igniting_fire.requires_fuel() or int(inventory.get("wood", 0)) > 0:
			if _igniting_fire.requires_fuel():
				_remove_item("wood", 1)
			_igniting_fire.ignite()
			_show_feedback("Fogueira acesa.")
	_igniting_fire = null


func offer_fish_to_fire() -> bool:
	if int(inventory.get("fish", 0)) <= 0:
		_show_feedback("Você precisa de um peixe cru para assar.")
		return false
	_remove_item("fish", 1)
	return true


func _get_tool_target(tool: String) -> Node:
	if is_swimming or not interaction_ray.is_colliding():
		return null
	if camera.global_position.distance_squared_to(interaction_ray.get_collision_point()) > TOOL_REACH * TOOL_REACH:
		return null
	var candidate := interaction_ray.get_collider() as Node
	if is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and candidate.has_method("can_take_tool_hit") and candidate.can_take_tool_hit(tool):
		return candidate
	return null


func _animate_first_person_hands(delta: float) -> void:
	var equipped: String = "" if is_boarding or _igniting_fire else _get_equipped_item()
	if _at_helm and equipped != "compass":
		equipped = ""
	if day_night:
		_instruments.update_time(day_night.time_of_day)
	_instruments.compass.visible = equipped == "compass"
	_rod.visible = equipped == "fishing_rod" and not is_head_underwater
	_bottle.visible = equipped == "water_bottle"
	var spear_released: bool = _spear_was_released()
	for item: String in _held_weapons:
		_held_weapons[item].visible = equipped == item and not (item == "spear" and spear_released)
	_left_spark_stone.visible = is_instance_valid(_igniting_fire) and not is_boarding
	_right_spark_stone.visible = _left_spark_stone.visible
	if is_boarding:
		held_wood.hide()
		held_fish.hide()
		_held_fruit.hide()
		held_axe.hide()
		held_pickaxe.hide()
		paddle_holder.stow()
		first_person_rig.climb(raft.to_global(_boarding_route[0]), camera.global_position, global_basis, _boarding_progress)
		return
	var holdable: bool = is_item_holdable(equipped)
	var active_hand_item: String = equipped if holdable else ""

	# Dispara uma leve animação de transição nos braços ao trocar o item exibido
	var changed_item := active_hand_item != _last_displayed_item
	if changed_item:
		_last_displayed_item = active_hand_item
		_equip_dip = 1.0

	_equip_dip = move_toward(_equip_dip, 0.0, delta * 5.0)
	_idle_cycle = wrapf(_idle_cycle + delta * 2.0, 0.0, TAU)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var total_speed: float = velocity.length()

	# Atualiza visibilidade dos itens leves seguráveis nas mãos
	var reading_watch := Input.is_action_pressed("check_watch") and not _is_any_menu_open() and not _igniting_fire
	var show_paddle: bool = active_hand_item == "paddle" and not is_swimming and not reading_watch
	var show_wood: bool = (active_hand_item == "wood")
	var show_fish: bool = active_hand_item == "fish" or active_hand_item == "cooked_fish"
	var show_axe: bool = (active_hand_item == "axe") and not is_swimming
	var show_pickaxe: bool = (active_hand_item == "pickaxe") and not is_swimming
	held_axe.visible = show_axe
	held_pickaxe.visible = show_pickaxe

	if held_wood:
		held_wood.visible = show_wood
		if show_wood:
			# Posiciona a tábua apoiada na palma e inclinada diagonalmente para cima/frente,
			# ficando claramente visível na tela em uma pegada humana natural
			held_wood.position = Vector3(-0.025, 0.045, -0.055)
			held_wood.rotation_degrees = Vector3(46.0, 14.0, 22.0)
	_held_fruit.visible = Catalog.FRUITS.has(active_hand_item)
	if _held_fruit.visible and changed_item:
		_held_fruit.mesh = FruitModels.model(active_hand_item)
	held_fish.visible = show_fish
	if show_fish and changed_item:
		var food_material: Material = _cooked_fish_material if equipped == "cooked_fish" else null
		for part: MeshInstance3D in held_fish.get_children():
			part.material_override = food_material

	if show_paddle:
		var bow: Vector3 = -raft.global_basis.z if raft else -global_basis.z
		paddle_holder.pose(camera, self, first_person_rig, bow, water_level, _equip_dip, delta)
		return
	paddle_holder.stow()
	first_person_rig.reset_sections()

	if not left_arm or not right_arm:
		return

	var idle_y: float = sin(_idle_cycle) * 0.005
	var idle_x: float = cos(_idle_cycle * 0.5) * 0.004
	var dip_offset: float = -_equip_dip * 0.11

	# Postura base anatômica: cotovelos entram pelos cantos inferiores externos e
	# os antebraços dobram para dentro (±46° yaw) e levemente para cima (+20° pitch)
	var left_target_pos := Vector3(-0.30 + idle_x, -0.30 + idle_y + dip_offset, -0.27)
	var left_target_rot := Vector3(20.0, -46.0, 16.0)
	var left_hand_rot := Vector3(6.0, -8.0, 12.0)
	var left_finger_curl: float = -12.0

	var right_target_pos := Vector3(0.30 - idle_x, -0.30 + idle_y + dip_offset, -0.27)
	var right_target_rot := Vector3(20.0, 46.0, -16.0)
	var right_hand_rot := Vector3(6.0, 8.0, -12.0)
	var right_finger_curl: float = -12.0

	if is_swimming:
		var swim_move_factor: float = clampf(total_speed / swim_speed, 0.0, 1.4)
		var stroke_speed: float = lerpf(2.2, 4.2, clampf(swim_move_factor, 0.0, 1.0))
		_swim_stroke_cycle = wrapf(_swim_stroke_cycle + delta * stroke_speed, 0.0, TAU)

		if swim_move_factor > 0.15:
			# Nado Peito (Breaststroke) humano realista em 3 fases contínuas:
			# 1) Esticar mãos juntas à frente -> 2) Puxada aberta para os lados/trás -> 3) Recolhimento pelo peito
			var p: float = _swim_stroke_cycle
			var reach_forward: float = cos(p)                     # +1 esticado à frente, -1 puxado atrás
			var sweep_wide: float = maxf(0.0, sin(p))             # Abre os braços para fora na fase de puxada
			var recovery_tuck: float = maxf(0.0, -sin(p))         # Recolhe os cotovelos por baixo na volta
			var vertical_wave: float = sin(p - 0.6)               # Desce na puxada, sobe no alcance

			var spread_x: float = 0.15 + sweep_wide * 0.19 - recovery_tuck * 0.03
			var stroke_y: float = -0.23 + vertical_wave * 0.045 - recovery_tuck * 0.035
			var stroke_z: float = -0.31 - reach_forward * 0.075 + sweep_wide * 0.03

			var arm_pitch: float = 24.0 + reach_forward * 10.0 - sweep_wide * 12.0
			var arm_yaw_inward: float = 42.0 + reach_forward * 8.0 - sweep_wide * 24.0
			var arm_roll: float = 18.0 + sweep_wide * 28.0 - recovery_tuck * 14.0

			left_target_pos = Vector3(-spread_x, stroke_y + idle_y, stroke_z)
			left_target_rot = Vector3(arm_pitch, -arm_yaw_inward, arm_roll)
			left_hand_rot = Vector3(-8.0 * sweep_wide, -10.0, 18.0 * sweep_wide)
			left_finger_curl = 4.0

			if show_wood or show_fish or _held_fruit.visible:
				# Se estiver segurando madeira ou peixe durante o nado, mão direita mantém o item firme junto ao corpo
				right_target_pos = Vector3(0.24, -0.22 + vertical_wave * 0.015 + dip_offset, -0.27)
				right_target_rot = Vector3(26.0, 44.0, -18.0)
				right_hand_rot = Vector3(10.0, 12.0, -18.0)
				right_finger_curl = -42.0
			else:
				right_target_pos = Vector3(spread_x, stroke_y + idle_y, stroke_z)
				right_target_rot = Vector3(arm_pitch, arm_yaw_inward, -arm_roll)
				right_hand_rot = Vector3(-8.0 * sweep_wide, 10.0, -18.0 * sweep_wide)
				right_finger_curl = 4.0
		else:
			# Boiando parado na água (Treading Water / Sculling suave de sustentação)
			var scull_s: float = sin(_swim_stroke_cycle)
			var scull_c: float = cos(_swim_stroke_cycle)

			left_target_pos = Vector3(-0.24 - scull_s * 0.035, -0.26 + scull_c * 0.012, -0.29)
			left_target_rot = Vector3(22.0, -44.0 - scull_s * 10.0, 18.0 + scull_c * 14.0)
			left_hand_rot = Vector3(4.0, -8.0, 16.0 * scull_c)
			left_finger_curl = -4.0

			if show_wood or show_fish or _held_fruit.visible:
				right_target_pos = Vector3(0.24, -0.21 + scull_c * 0.01 + dip_offset, -0.27)
				right_target_rot = Vector3(28.0, 44.0, -18.0)
				right_hand_rot = Vector3(10.0, 12.0, -18.0)
				right_finger_curl = -42.0
			else:
				right_target_pos = Vector3(0.24 + scull_s * 0.035, -0.26 + scull_c * 0.012, -0.29)
				right_target_rot = Vector3(22.0, 44.0 + scull_s * 10.0, -18.0 - scull_c * 14.0)
				right_hand_rot = Vector3(4.0, 8.0, -16.0 * scull_c)
				right_finger_curl = -4.0
	else:
		# Balanço de caminhada/corrida na superfície
		if horiz_speed > 0.2 and is_on_floor():
			var bob_speed: float = clampf(horiz_speed / walk_speed, 0.5, 1.8) * 7.5
			_walk_bob_cycle = wrapf(_walk_bob_cycle + delta * bob_speed, 0.0, TAU)
		else:
			_walk_bob_cycle = move_toward(_walk_bob_cycle, 0.0, delta * 4.0)

		var move_amp: float = clampf(horiz_speed / walk_speed, 0.0, 1.2)
		var bob_s: float = sin(_walk_bob_cycle) * move_amp
		var bob_c: float = cos(_walk_bob_cycle) * move_amp

		if show_axe or show_pickaxe:
			var swing: float = _tool_swing_elapsed if _swinging_tool == equipped else 0.0
			var timing: Vector3 = TOOL_SWINGS[equipped]
			var windup: float = smoothstep(0.0, timing.y, swing) * (1.0 - smoothstep(timing.y, timing.z, swing))
			var follow: float = smoothstep(timing.y, timing.z, swing) * (1.0 - smoothstep(timing.z + 0.03, timing.x, swing))
			var rest := Vector3(0.145, -0.284, -0.40) if show_pickaxe else Vector3(0.195, -0.27, -0.34)
			right_target_pos = Vector3(
				rest.x + windup * 0.10 - follow * 0.15,
				rest.y + idle_y + windup * 0.17 - follow * 0.07,
				rest.z + windup * 0.09 - follow * 0.16
			)
			right_target_rot = Vector3(
				29.0 + windup * 40.0 - follow * 38.0,
				41.0 + windup * 9.0 + follow * 22.0,
				-13.0 - windup * 12.0 - follow * 25.0
			)
			right_hand_rot = Vector3(windup * 22.0 - follow * 35.0, 10.0, -10.0)
			right_finger_curl = -44.0
		elif show_wood or show_fish or _held_fruit.visible:
			# Mão direita traz a tábua de madeira ou o peixe para uma posição visível e ergonômica à frente/direita;
			# dedos fecham ao redor do item e mão esquerda acompanha relaxada no canto inferior
			right_target_pos = Vector3(0.24 + bob_c * 0.01, -0.21 + absf(bob_s) * 0.014 + idle_y + dip_offset, -0.27 - bob_s * 0.012)
			right_target_rot = Vector3(28.0 + bob_s * 3.5, 44.0, -18.0)
			right_hand_rot = Vector3(10.0, 12.0, -18.0)
			right_finger_curl = -42.0

			left_target_pos = Vector3(-0.30 - bob_c * 0.01, -0.30 + absf(bob_c) * 0.014 + idle_y, -0.27 + bob_s * 0.018)
			left_target_rot = Vector3(18.0 - bob_s * 4.5, -48.0, 16.0)
			left_hand_rot = Vector3(6.0, -8.0, 12.0)
			left_finger_curl = -14.0
		elif PLACEABLE_SIZES.has(equipped):
			# As mãos ficam livres enquanto a estrutura é posicionada.
			left_target_pos = Vector3(-0.27, -0.27 + idle_y + dip_offset * 0.5, -0.28)
			left_target_rot = Vector3(24.0, -44.0, 14.0)
			left_finger_curl = -8.0

			right_target_pos = Vector3(0.27, -0.27 + idle_y + dip_offset * 0.5, -0.28)
			right_target_rot = Vector3(24.0, 44.0, -14.0)
			right_finger_curl = -8.0
		else:
			# Mãos vazias dobradas naturalmente nos cantos inferiores, com balanço de caminhada
			left_target_pos = Vector3(-0.36, -0.278 + absf(bob_s) * 0.015 + idle_y + dip_offset * 0.4, -0.30 + bob_s * 0.022)
			left_target_rot = Vector3(18.0 + bob_s * 5.5, -48.0 + bob_c * 3.0, 16.0)
			left_finger_curl = -14.0

			right_target_pos = Vector3(0.36, -0.278 + absf(bob_c) * 0.015 + idle_y + dip_offset * 0.4, -0.30 - bob_s * 0.022)
			right_target_rot = Vector3(18.0 - bob_s * 5.5, 48.0 - bob_c * 3.0, -16.0)
			right_finger_curl = -14.0

	if _igniting_fire:
		var pullback: float = 0.10 * clampf(_ignition_elapsed / 0.12, 0.0, 1.0)
		for impact: float in [0.28, 0.28 + FIRE_STRIKE_INTERVAL]:
			pullback -= 0.10 * (1.0 - smoothstep(0.025, 0.16, absf(_ignition_elapsed - impact)))
		left_target_pos = Vector3(-0.145, -0.27, -0.34)
		left_target_rot = Vector3(16, -39, 12)
		left_hand_rot = Vector3(12, -8, -10)
		left_finger_curl = -48.0
		right_target_pos = Vector3(0.147 + pullback, -0.27 + pullback * 0.45, -0.34 + pullback * 0.28)
		right_target_rot = Vector3(16 + pullback * 80.0, 39, -12)
		right_hand_rot = Vector3(12, 8, 10)
		right_finger_curl = -48.0
	elif _instruments.compass.visible:
		right_target_pos = Vector3(0.30, -0.178 + idle_y + dip_offset, -0.205)
		right_target_rot = Vector3(19, 26, -22)
		right_hand_rot = Vector3(-9, -4, -146)
		right_finger_curl = -25.0
	elif _rod.visible or _bottle.visible:
		right_target_pos = Vector3(0.30, -0.28 + idle_y + dip_offset, -0.32)
		right_target_rot = Vector3(22, 22, -6)
		right_hand_rot = Vector3(-13, -12, -5)
		right_finger_curl = -48.0
	elif SurvivalCombat.MELEE.has(equipped) or spear_released:
		var weapon: String = "spear" if spear_released else equipped
		var swinging: bool = _swinging_tool == weapon or _swinging_tool == "spear_throw"
		var action: String = _swinging_tool if swinging else weapon
		var time: float = _tool_swing_elapsed if swinging else 0.0
		var timing: Vector3 = WEAPON_SWINGS[action]
		var windup: float = smoothstep(0.0, timing.y, time) * (1.0 - smoothstep(timing.y, timing.z, time))
		var follow: float = smoothstep(timing.y, timing.z, time) * (1.0 - smoothstep(timing.z + 0.04, timing.x, time))
		var throw_windup: float = windup if action == "spear_throw" else 0.0
		var blade_sweep: float = follow if weapon == "dagger" else 0.0
		right_target_pos = Vector3(0.23 - blade_sweep * 0.28, -0.29 + idle_y + throw_windup * 0.39, -0.32 + windup * 0.15 - follow * 0.29)
		right_target_rot = Vector3(12.0 + throw_windup * 34.0 - follow * 18.0, 27.0 - windup * 28.0 + blade_sweep * 43.0, -10.0 - blade_sweep * 32.0)
		right_hand_rot = Vector3(-12.0, -6.0, 6.0)
		right_finger_curl = -49.0

	if reading_watch:
		left_target_pos = Vector3(-0.225, -0.087 + idle_y * 0.36, -0.237)
		left_target_rot = Vector3(6.0, -74.0, -73.0)
		left_hand_rot = Vector3.ZERO
		left_finger_curl = -17.0

	# Keep both dials readable over the adjustable camera field of view.
	if reading_watch or _instruments.compass.visible:
		var distance_scale := tan(deg_to_rad(75.0) * 0.5) / tan(deg_to_rad(camera.fov) * 0.5)
		if reading_watch:
			left_target_pos.z -= 0.225 * (distance_scale - 1.0)
		if _instruments.compass.visible:
			right_target_pos.z -= 0.305 * (distance_scale - 1.0)

	# Exponential smoothing stays bounded during long frames.
	var blend := 1.0 - exp(-14.0 * delta)
	left_arm.position = left_arm.position.lerp(left_target_pos, blend)
	left_arm.rotation_degrees = left_arm.rotation_degrees.lerp(left_target_rot, blend)

	right_arm.position = right_arm.position.lerp(right_target_pos, blend)
	right_arm.rotation_degrees = right_arm.rotation_degrees.lerp(right_target_rot, blend)

	if left_hand:
		left_hand.rotation_degrees = left_hand.rotation_degrees.lerp(left_hand_rot, blend)
	if right_hand:
		right_hand.rotation_degrees = right_hand.rotation_degrees.lerp(right_hand_rot, blend)
	if left_fingers:
		left_fingers.rotation_degrees.x = lerpf(left_fingers.rotation_degrees.x, left_finger_curl, blend)
	if right_fingers:
		right_fingers.rotation_degrees.x = lerpf(right_fingers.rotation_degrees.x, right_finger_curl, blend)

	first_person_rig.flex_digits()
	if _instruments.compass.visible:
		_instruments.orient_compass(camera.global_basis, -global_basis.z)
	elif _held_fruit.visible:
		var size := 0.38 if equipped == "coconut" else 0.46
		var tilt := Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.BACK, -0.28 + idle_x)
		_held_fruit.global_basis = camera.global_basis * tilt.scaled(Vector3.ONE * size)
	elif _rod.visible:
		var tilt := -1.21 + _fishing.rod_lift() + idle_y
		_rod.global_basis = camera.global_basis * Basis(Vector3.UP, -0.23) * Basis(Vector3.RIGHT, tilt)
		_fishing.update_line(_rod)
	elif _bottle.visible:
		_bottle.global_basis = camera.global_basis * Basis(Vector3.BACK, 0.19 + idle_x)


func _update_placement_preview() -> void:
	placement_preview.hide()
	_placement_valid = false
	var item: String = _get_equipped_item()
	if not raft or not PLACEABLE_SIZES.has(item) or _is_any_menu_open() or is_boarding or _at_helm or not raft.is_player_on_deck(self):
		return

	var deck := Plane(raft.global_basis.y, raft.to_global(Vector3.UP * ShipwreckRaft.DECK_HEIGHT))
	var hit: Variant = deck.intersects_ray(camera.global_position, -camera.global_basis.z)
	if not hit is Vector3 or camera.global_position.distance_squared_to(hit) > 5.2 * 5.2:
		return

	var dimensions: Vector3 = PLACEABLE_SIZES[item]
	_placement_local_pos = raft.to_local(hit)
	_placement_local_pos.y = ShipwreckRaft.DECK_HEIGHT
	_placement_local_yaw = snappedf(rotation.y - raft.rotation.y, PI * 0.5)
	var offset: float = dimensions.y * 0.5
	if item == "deck_tile":
		_placement_cell = raft.deck_cell_at(_placement_local_pos)
		_placement_local_pos = raft.tile_center(_placement_cell)
		_placement_local_yaw = 0.0
		offset = 0.105
		_placement_valid = raft.can_add_deck_tile(_placement_cell)
	else:
		var turned: bool = absf(sin(_placement_local_yaw)) > 0.5
		_placement_footprint = Vector2(dimensions.z, dimensions.x) if turned else Vector2(dimensions.x, dimensions.z)
		var local_foot: Vector3 = raft.to_local(global_position)
		var area := Rect2(Vector2(_placement_local_pos.x, _placement_local_pos.z) - _placement_footprint * 0.5, _placement_footprint)
		_placement_valid = not area.grow(0.30).has_point(Vector2(local_foot.x, local_foot.z)) \
			and raft.is_valid_structure_placement(_placement_local_pos, _placement_footprint)

	var box: BoxMesh = placement_preview.mesh
	if not box.size.is_equal_approx(dimensions):
		box.size = dimensions
	var mat: StandardMaterial3D = placement_preview.get_active_material(0)
	mat.albedo_color = Color(0.18, 0.89, 0.53, 0.40) if _placement_valid else Color(0.95, 0.24, 0.19, 0.52)
	placement_preview.global_position = raft.to_global(_placement_local_pos + Vector3.UP * offset)
	placement_preview.global_rotation = Vector3(0, raft.rotation.y + _placement_local_yaw, 0)
	placement_preview.show()


func _try_place_equipped_item(item: String) -> void:
	if item != _get_equipped_item() or not PLACEABLE_SIZES.has(item):
		return
	_update_placement_preview()
	if not _placement_valid:
		_show_feedback("Mire numa borda livre do convés." if item == "deck_tile" else "Mire numa área livre do convés.")
		return

	if item == "deck_tile":
		if not raft.add_deck_tile(_placement_cell):
			return
	else:
		var structure: Node3D
		match item:
			"chest": structure = STORAGE_CHEST_SCENE.instantiate()
			"bed": structure = RaftBed.new()
			"campfire": structure = RaftCampfire.new()
		structure.name = Catalog.ITEMS[item]["name"]
		structure.position = _placement_local_pos
		structure.rotation.y = _placement_local_yaw
		structure.set_meta("footprint", _placement_footprint)
		raft.placed_structures.add_child(structure, true)

	_remove_item(item, 1)
	_update_placement_preview()


func use_raft_mast(mast: RaftMast) -> void:
	if not raft or raft.mast != mast or not raft.is_player_on_deck(self):
		return
	if mast.repaired:
		mast.toggle_sail()
	elif int(inventory.get("wood", 0)) < RaftMast.REPAIR_COST:
		_show_feedback("São necessárias %d madeiras para consertar o mastro." % RaftMast.REPAIR_COST)
	elif mast.repair():
		_remove_item("wood", RaftMast.REPAIR_COST)
		_show_feedback("Mastro consertado. Use [E] para abrir a vela.")


func _try_install_equipped_helm() -> void:
	if not _aiming_at_helm_mount():
		_show_feedback("Mire no local do timão na popa, de dentro da jangada.")
		return
	if raft.helm.install():
		_remove_item("helm", 1)
		_show_feedback("Timão instalado. Use [E] para assumir e [A/D] para virar.")


func _update_interaction_target() -> void:
	_current_interactable = null

	if _is_any_menu_open() or is_boarding:
		interaction_label.text = ""
		return
	if _at_helm:
		interaction_label.text = "[A / D] Virar   |   [E] Soltar o timão"
		return
	if _fishing.phase != LineFishing.Phase.IDLE:
		interaction_label.text = _fishing.prompt()
		return
	if _get_equipped_item() == "helm" and _aiming_at_helm_mount():
		interaction_label.text = "[Clique Esquerdo] Instalar o leme e o timão"
		return

	var equipped: String = _get_equipped_item()
	if PLACEABLE_SIZES.has(equipped) and placement_preview.visible:
		if _placement_valid:
			interaction_label.text = "[Clique Esq.] Encaixar módulo" if equipped == "deck_tile" else "[Clique Esq.] Posicionar no convés"
		else:
			interaction_label.text = "Escolha uma peça livre junto ao convés" if equipped == "deck_tile" else "Espaço indisponível no convés"
		return
	if _igniting_fire:
		interaction_label.text = "Acendendo a fogueira…"
		return

	if interaction_ray and interaction_ray.is_colliding():
		var col: Object = interaction_ray.get_collider()
		if col is Node and not col.is_queued_for_deletion() and (col.is_in_group("interactable") or col.is_in_group("island_resource")):
			_current_interactable = col as Node

	# Fallback de proximidade para facilitar pegar madeiras nas ondas e peixes em movimento
	if not _current_interactable:
		var cam_pos: Vector3 = camera.global_position
		var cam_forward: Vector3 = -camera.global_transform.basis.z
		var best_score: float = 0.62
		for item in get_tree().get_nodes_in_group("interactable"):
			if item is Node3D and not item.is_queued_for_deletion():
				var max_dist: float = 3.8 if item.is_in_group("fish") else 3.4
				var dist: float = cam_pos.distance_to(item.global_position)
				if dist <= max_dist:
					var dir_to: Vector3 = (item.global_position - cam_pos).normalized()
					var dot_val: float = cam_forward.dot(dir_to)
					if dot_val > best_score:
						best_score = dot_val
						_current_interactable = item

	var tool_target: Node = _get_tool_target(equipped) if TOOL_SWINGS.has(equipped) else null
	if tool_target:
		interaction_label.text = tool_target.get_tool_prompt()
	elif raft and _current_interactable == raft.helm and not _can_use_helm():
		interaction_label.text = ""
	elif _current_interactable and _current_interactable.has_method("get_interaction_prompt"):
		interaction_label.text = _current_interactable.get_interaction_prompt()
	elif Catalog.SEEDS.has(equipped):
		interaction_label.text = "[Clique Esq.] Plantar em solo livre"
	elif Catalog.FRUITS.has(equipped):
		interaction_label.text = "[Clique Esq. / F] Comer " + Catalog.ITEMS[equipped].name.to_lower()
	elif equipped == "fish" or equipped == "cooked_fish":
		interaction_label.text = "[Clique Esq. / F] Comer peixe assado" if equipped == "cooked_fish" else "[Clique Esq. / F] Comer peixe"
	elif equipped.is_empty() and _get_aimed_shark():
		interaction_label.text = "[Clique Esquerdo] Atacar tubarão"
	else:
		interaction_label.text = ""


func _get_aimed_shark() -> GreatWhiteShark:
	var target := shark_attack_ray.get_collider() as Area3D
	return target.get_parent() as GreatWhiteShark if target else null


## ==========================================
## INVENTÁRIO, HOTBAR E CRAFT
## ==========================================

func add_wood(amount: int) -> void:
	# Sem exibir mensagem de total coletado na tela, conforme solicitado
	_add_item("wood", amount)


func receive_resources(resources: Dictionary, feedback: String) -> void:
	for item_id: String in resources:
		inventory[item_id] = int(inventory.get(item_id, 0)) + int(resources[item_id])
	if not resources.is_empty():
		_refresh_items()
	_show_feedback(feedback)


func add_fish(amount: int) -> void:
	_add_item("fish", amount)
	_show_feedback("Peixe coletado! Equipe na HotBar e clique para comer.")


func _consume_food(item: String) -> void:
	if item == "fish" or item == "cooked_fish":
		eat_fish(item)
	elif Catalog.FRUITS.has(item) and inventory.get(item, 0) > 0:
		var fruit: Dictionary = Catalog.FRUITS[item]
		_debit_item(item, 1)
		hunger = minf(max_hunger, hunger + fruit.hunger)
		thirst = minf(max_thirst, thirst + fruit.thirst)
		_equip_dip = 1.0
		receive_resources({fruit.seed: 1}, "Você comeu %s. +1 %s" % [
			Catalog.ITEMS[item].name.to_lower(), Catalog.ITEMS[fruit.seed].name.to_lower()])
		_update_hud()


func _plant(item: String) -> void:
	if not Catalog.SEEDS.has(item) or inventory.get(item, 0) < 1:
		return
	interaction_ray.force_raycast_update()
	var ground := interaction_ray.get_collider() as StaticBody3D
	if is_swimming or not is_on_floor() or (raft and raft.is_player_on_deck(self)) or not ground or not ground.is_in_group("island_ground"):
		_show_feedback("Em terra, mire no solo seco da ilha.")
		return
	var terrain := ground.get_parent()
	if not terrain.plant_tree(Catalog.SEEDS[item], interaction_ray.get_collision_point()):
		_show_feedback("Escolha um terreno plano e livre, longe de outras árvores.")
		return
	_remove_item(item, 1)
	_show_feedback("Plantio concluído. A árvore cresce em 2 minutos.")


func eat_fish(item: String = "fish") -> void:
	if int(inventory.get(item, 0)) <= 0:
		return
	var cooked: bool = item == "cooked_fish"
	var restore: float = COOKED_FISH_RESTORE if cooked else FISH_HUNGER_RESTORE
	_remove_item(item, 1)
	hunger = minf(max_hunger, hunger + restore)
	if not cooked:
		thirst = minf(max_thirst, thirst + 5.0)
	health = minf(max_health, health + (8.0 if cooked else 5.0))
	_equip_dip = 1.0
	_update_hud()
	_show_feedback("Você comeu %s. (+%d de saciedade)" % ["peixe assado" if cooked else "peixe fresco", int(restore)])


func drink_water_bottle() -> void:
	if int(inventory.get("water_bottle", 0)) <= 0:
		return
	_remove_item("water_bottle", 1)
	thirst = minf(max_thirst, thirst + max_thirst * WATER_THIRST_RESTORE / 100.0)
	health = minf(max_health, health + max_health * 0.05)
	_equip_dip = 1.0
	_update_hud()
	_show_feedback("Bebeu água da garrafa (+%d%% Sede, +5%% Vida)" % int(WATER_THIRST_RESTORE))


func _drink_seawater() -> void:
	thirst = maxf(0.0, thirst - sea_water_thirst_penalty)
	take_damage(WATER_SEA_DAMAGE, "Água salgada")
	if not is_dead:
		_show_feedback("Água salgada! Você perdeu vida e ficou com mais sede.")


func _on_fish_caught() -> void:
	_add_item("fish", 1)
	_show_feedback("Você pescou um peixe!")
	_equip_dip = 1.0


func _add_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	_refresh_items()


func _remove_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	_debit_item(item_id, amount)
	_refresh_items()


func _debit_item(item_id: String, amount: int) -> void:
	inventory[item_id] = maxi(0, int(inventory.get(item_id, 0)) - amount)
	if int(inventory[item_id]) == 0:
		for index in range(HOTBAR_SIZE):
			if hotbar[index] == item_id:
				hotbar[index] = ""


func _on_hotbar_slot_pressed(index: int) -> void:
	var item_id := inventory_menu.selected_item()
	if not item_id.is_empty():
		_assign_hotbar_item(item_id, index)
	else:
		_select_hotbar_slot(index)


func _on_item_dropped(item_id: String, source_slot: int, destination_slot: int) -> void:
	if not inventory_menu.visible or is_dead:
		return
	if source_slot >= 0 and (source_slot >= HOTBAR_SIZE or hotbar[source_slot] != item_id):
		return
	if destination_slot >= 0:
		_assign_hotbar_item(item_id, destination_slot)
	elif source_slot >= 0:
		hotbar[source_slot] = ""
		_refresh_items()


func _assign_hotbar_item(item_id: String, index: int) -> void:
	if index < 0 or index >= HOTBAR_SIZE or int(inventory.get(item_id, 0)) <= 0:
		return
	var previous_slot: int = hotbar.find(item_id)
	if previous_slot >= 0 and previous_slot != index:
		hotbar[previous_slot] = ""
	hotbar[index] = item_id
	inventory_menu.clear_selection()
	_select_hotbar_slot(index)


func _select_hotbar_slot(index: int) -> void:
	if index < 0 or index >= HOTBAR_SIZE:
		return
	if selected_hotbar_slot != index:
		_equip_dip = maxf(_equip_dip, 0.65)
	selected_hotbar_slot = index
	_refresh_items()


func _get_equipped_item() -> String:
	if selected_hotbar_slot < 0 or selected_hotbar_slot >= HOTBAR_SIZE:
		return ""
	var item_id: String = hotbar[selected_hotbar_slot]
	if item_id != "" and int(inventory.get(item_id, 0)) > 0:
		return item_id
	return ""


func _open_inventory_menu() -> void:
	_fishing.cancel()
	_swinging_tool = ""
	chest_menu.visible = false
	inventory_menu.visible = true
	_refresh_items()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _refresh_items() -> void:
	if _get_equipped_item() != "fishing_rod":
		_fishing.cancel()
	inventory_menu.refresh(inventory, hotbar, selected_hotbar_slot, _installed_upgrades())
	if chest_menu.visible:
		_refresh_chest_ui()
	_update_hud()


func _installed_upgrades() -> Array[String]:
	return raft.installed_upgrades() if raft else []


func _consume_inventory_item(item_id: String) -> void:
	if inventory_menu.visible:
		_consume_food(item_id)


func _craft_item(item_id: String) -> void:
	if not inventory_menu.visible or not Catalog.can_craft(item_id, inventory, _installed_upgrades()):
		return
	var ingredients: Dictionary = Catalog.RECIPES[item_id]
	for ingredient: String in ingredients:
		_debit_item(ingredient, int(ingredients[ingredient]))
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	_refresh_items()
	inventory_menu.show_crafted_feedback()


## ==========================================
## BAÚ DE ARMAZENAMENTO
## ==========================================

func open_chest_ui(chest: StorageChest) -> void:
	_swinging_tool = ""
	_active_chest = chest
	inventory_menu.visible = false
	chest_menu.open(chest.get_display_name())
	_refresh_chest_ui()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _refresh_chest_ui() -> void:
	if not is_instance_valid(_active_chest):
		return
	chest_menu.refresh(inventory, _active_chest.contents(), _active_chest.used_capacity(), _active_chest.max_capacity)


func _transfer_chest_item(item_id: String, deposit: bool, whole_stack: bool) -> void:
	if not chest_menu.visible or not is_instance_valid(_active_chest) or not Catalog.ITEMS.has(item_id):
		return
	if deposit:
		var owned: int = int(inventory.get(item_id, 0))
		var amount: int = owned if whole_stack else mini(owned, 1)
		_remove_item(item_id, _active_chest.store(item_id, amount))
	else:
		var amount: int = _active_chest.item_count(item_id) if whole_stack else 1
		_add_item(item_id, _active_chest.withdraw(item_id, amount))


## ==========================================
## PAUSE E OPÇÕES
## ==========================================

func _close_all_submenus() -> void:
	inventory_menu.visible = false
	chest_menu.visible = false
	_active_chest = null
	if not pause_menu.visible:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _open_pause_menu() -> void:
	_swinging_tool = ""
	inventory_menu.visible = false
	chest_menu.visible = false
	pause_main_buttons.visible = true
	pause_options_box.visible = false
	pause_menu.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _resume_game() -> void:
	pause_menu.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _open_options() -> void:
	pause_main_buttons.visible = false
	pause_options_box.visible = true


func _close_options() -> void:
	pause_options_box.visible = false
	pause_main_buttons.visible = true


func _on_sens_changed(val: float) -> void:
	mouse_sensitivity = val
	var pct: int = int(round((val / 0.0022) * 100.0))
	sens_label.text = "Sensibilidade do Mouse: %d%%" % pct


func _on_fov_changed(val: float) -> void:
	if camera:
		camera.fov = val
	fov_label.text = "Campo de Visão (FOV): %d°" % int(round(val))


func _on_graphics_changed(preset: int) -> void:
	const SCALES: Array[float] = [1.0, 0.75, 0.60]
	get_viewport().scaling_3d_scale = SCALES[preset]
	if day_night:
		day_night.shadows_enabled = preset != 2
		day_night.advance(0.0)


func _quit_game() -> void:
	get_tree().quit()


func _is_any_menu_open() -> bool:
	return pause_menu.visible or inventory_menu.visible or chest_menu.visible or is_dead


func _show_feedback(msg: String) -> void:
	if feedback_label:
		feedback_label.text = msg
		_feedback_timer = 3.2


func take_damage(amount: float, reason: String, knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	last_death_reason = reason
	hud.flash(0.68)
	if knockback != Vector3.ZERO:
		velocity += knockback
	_show_feedback("Perigo: %s (-%d%% Vida)" % [reason, int(round(amount))])
	_update_hud()
	if health <= 0.0:
		_trigger_death(reason)


func _trigger_death(reason: String) -> void:
	if is_dead:
		return
	is_dead = true
	_fishing.cancel()
	is_boarding = false
	_leave_helm()
	health = 0.0
	bubbles.set_submerged(false)
	last_death_reason = reason if reason != "" else "Causa desconhecida"
	velocity = Vector3.ZERO
	paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, 0.0)
	paddle_holder.stow()
	_close_all_submenus()
	_igniting_fire = null
	placement_preview.hide()
	if interaction_label:
		interaction_label.text = ""
	if feedback_label:
		feedback_label.text = ""
	hud.show_death(last_death_reason)
	_update_hud()


func _respawn_player() -> void:
	if not is_dead:
		return
	is_dead = false
	_poison_timer = 0.0
	hud.reset()

	# Perde TODO o inventário e limpa todos os slots da HotBar ao morrer
	for key in inventory.keys():
		inventory[key] = 0
	for i in range(HOTBAR_SIZE):
		hotbar[i] = ""
	selected_hotbar_slot = 0
	_swinging_tool = ""

	# Restaura os status vitais
	health = max_health
	oxygen = max_oxygen
	hunger = 80.0
	thirst = max_thirst
	_rain_timer = randf_range(15.0, 40.0)

	# Reposiciona o jogador no spawn em cima da jangada (ShipwreckRaft)
	if raft:
		global_position = raft.get_spawn_position()
		rotation = Vector3(0.0, raft.rotation.y, 0.0)
	else:
		global_position = Vector3(0.0, 0.35, 1.18)
		rotation = Vector3.ZERO

	if head:
		head.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	is_swimming = false
	is_head_underwater = false
	if underwater_overlay:
		underwater_overlay.visible = false

	# Faz os tubarões voltarem para a patrulha profunda após o renascimento
	for s in get_tree().get_nodes_in_group("shark"):
		if s.has_method("reset_to_deep_patrol"):
			s.call("reset_to_deep_patrol")

	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_refresh_items()
	_show_feedback("Você renasceu na jangada. Todo o seu inventário foi perdido.")


func _process_survival(delta: float) -> void:
	if is_dead:
		return

	if is_head_underwater:
		oxygen = maxf(0.0, oxygen - delta)
		if oxygen <= 0.0:
			last_death_reason = "Sufocamento (Falta de Oxigênio embaixo d'água)"
			health = maxf(0.0, health - 7.5 * delta)
			hud.flash(0.28)
	else:
		oxygen = minf(max_oxygen, oxygen + delta * 15.0)

	# Verifica contato com ouriços-do-mar venenosos no fundo do mar
	if is_swimming:
		_urchin_check_timer += delta
		if _urchin_check_timer >= 0.35:
			_urchin_check_timer = 0.0
			for u in get_tree().get_nodes_in_group("venomous_urchin"):
				if u is Node3D and global_position.distance_to(u.global_position) < 0.95:
					if _poison_timer <= 0.0:
						_show_feedback("Envenenado por Ouriço-do-Mar!")
					_poison_timer = 6.0
					hud.flash(0.45)
					break

	if _poison_timer > 0.0:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		last_death_reason = "Envenenamento (Toxina de Ouriço-do-Mar)"
		health = maxf(0.0, health - 4.5 * delta)

	hunger = maxf(0.0, hunger - delta * 0.14)
	thirst = maxf(0.0, thirst - delta * thirst_decay_rate)

	# Chuva ocasional repõe sede quando está na superfície (ao ar livre)
	if not is_head_underwater:
		_rain_timer -= delta
		if _rain_timer <= 0.0:
			_rain_timer = randf_range(15.0, 40.0)
			thirst = minf(max_thirst, thirst + 15.0)
			_show_feedback("Chuva! Você coletou água da chuva (+15% Sede)")

	if hunger <= 0.0:
		last_death_reason = "Inanição (Morreu de Fome)"
		health = maxf(0.0, health - 2.0 * delta)
	if thirst <= 0.0:
		last_death_reason = "Desidratação (Morreu de Sede)"
		health = maxf(0.0, health - 2.2 * delta)

	_update_hud()
	if health <= 0.0 and not is_dead:
		_trigger_death(last_death_reason)


func _update_hud() -> void:
	if not status_bars or not mode_label:
		return

	status_bars.visible = not _is_any_menu_open()
	mode_label.visible = status_bars.visible
	interaction_label.visible = status_bars.visible
	feedback_label.visible = status_bars.visible
	if not status_bars.visible:
		return
	var state_text: String = "MERGULHANDO" if is_head_underwater else ("NADANDO" if is_swimming else "NA JANGADA")
	if is_boarding:
		state_text = "SUBINDO"
	elif _at_helm:
		state_text = "NO TIMÃO"
	elif is_head_underwater:
		state_text += " (%d m)" % roundi(water_level - camera.global_position.y)
	elif is_on_floor() and not is_swimming and (not raft or not raft.is_player_on_deck(self)):
		state_text = "EM TERRA FIRME"
	var equipped: String = "" if is_boarding or _at_helm else _get_equipped_item()
	var item_hint: String = ""
	if equipped == "paddle":
		if raft and not raft.get_rowing_edge(self).is_zero_approx():
			item_hint = "  ·  Segure [Clique Esq.] Remar / [Dir.] Ré"
		else:
			item_hint = "  ·  Vá até um dos lados para remar"
	elif equipped == "deck_tile":
		item_hint = "  ·  Mire na água junto a uma borda livre"
	elif PLACEABLE_SIZES.has(equipped):
		item_hint = "  ·  [Clique Esq.] Posicionar no convés"
	elif equipped == "dagger":
		item_hint = "  ·  [Clique Esq.] Golpear"
	elif equipped == "spear":
		item_hint = "  ·  [Clique Esq.] Estocar / [Dir.] Arremessar"
	elif equipped == "axe" and not is_swimming:
		item_hint = "  ·  [Clique Esq.] Usar machado"
	elif equipped == "pickaxe" and not is_swimming:
		item_hint = "  ·  [Clique Esq.] Usar picareta"
	elif equipped == "helm":
		item_hint = "  ·  Mire na popa para instalar o timão"
	elif Catalog.SEEDS.has(equipped):
		item_hint = "  ·  [Clique Esq.] Plantar"
	elif Catalog.FRUITS.has(equipped):
		item_hint = "  ·  [F] Comer fruta"
	elif equipped == "fish" or equipped == "cooked_fish":
		item_hint = "  ·  [Clique Esq. / F] Comer peixe"
	elif equipped == "water_bottle":
		item_hint = "  ·  [G] Beber água"
	elif equipped == "fishing_rod" and not is_head_underwater:
		item_hint = "  ·  [G] Lançar a linha" if _fishing.phase == LineFishing.Phase.IDLE else ""

	if _at_helm:
		item_hint = "  ·  [A/D] Virar   [E] Soltar   [T] Ver horas"
	elif is_boarding or _igniting_fire:
		item_hint = ""
	elif item_hint.is_empty():
		item_hint = "  ·  [E] Interagir   [Tab] Inventário   [T] Ver horas"
	var caption := state_text + item_hint
	if mode_label.text != caption:
		mode_label.text = caption

	status_bars.update_stats(health, max_health, oxygen, max_oxygen, hunger, max_hunger, thirst, max_thirst)


func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"move_forward": [KEY_W, KEY_UP],
		"move_backward": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"sprint": [KEY_SHIFT],
		"crouch": [KEY_CTRL, KEY_C],
		"interact": [KEY_E],
		"eat_item": [KEY_F],
		"check_watch": [KEY_T],
		"drink_water": [KEY_G],
		"toggle_inventory": [KEY_TAB, KEY_I, KEY_B],
		"hotbar_1": [KEY_1, KEY_KP_1],
		"hotbar_2": [KEY_2, KEY_KP_2],
		"hotbar_3": [KEY_3, KEY_KP_3],
		"hotbar_4": [KEY_4, KEY_KP_4],
		"hotbar_5": [KEY_5, KEY_KP_5],
		"hotbar_6": [KEY_6, KEY_KP_6]
	}

	for action_name: String in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for key_code: int in bindings[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key_code as Key
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)
