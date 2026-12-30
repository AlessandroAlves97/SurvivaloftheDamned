extends CharacterBody3D

const HammerWork := preload("res://scripts/structures/hammer_work.gd")
const LandBuilder := preload("res://scripts/structures/land_builder.gd")
const BasePiece := preload("res://scripts/structures/base_piece.gd")
const ControlBindings := preload("res://scripts/player/control_bindings.gd")
const VoyageFlow := preload("res://scripts/world/voyage_flow.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Furniture := preload("res://scripts/structures/furniture.gd")
const SurvivalOverlay := preload("res://scripts/ui/survival_overlay.gd")
const NavigationInstruments := preload("res://scripts/items/navigation_instruments.gd")
const StatusBars := preload("res://scripts/ui/status_bars.gd")
const BubbleParticles := preload("res://scripts/effects/bubbles.gd")
const DayNightCycle := preload("res://scripts/world/day_night_cycle.gd")
const FruitTarget := preload("res://scripts/world/hanging_fruit.gd")
const CreatureBar := preload("res://scripts/ui/creature_bar.gd")
const Steak := preload("res://scripts/items/shark_meat.gd")
const GreatWhiteShark := preload("res://scripts/creatures/great_white_shark.gd")
const Ore := preload("res://scripts/world/ore_mesh.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const Preview := preload("res://scripts/structures/placement_preview.gd")
const SUPPLIES := {
	"coal": &"Pebble", "copper_ingot": &"Bar", "tin_ingot": &"Bar", "iron_ingot": &"Bar", "titanium_ingot": &"Bar",
	"copper": &"Pebble", "tin": &"Pebble", "iron": &"Pebble", "titanium": &"Pebble",
	"stone": &"Pebble", "clay": &"Pebble", "fiber": &"Bundle", "apple_seed": &"AppleSeed",
	"banana_seed": &"BananaSeed", "coconut_seed": &"CoconutSeed",
}
const FishModels := preload("res://scripts/creatures/fish_models.gd")
const FishingKit := preload("res://scripts/items/fishing_kit.gd")
const LineFishing := preload("res://scripts/player/line_fishing.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const SeaChart := preload("res://scripts/ui/sea_chart.gd")
const InventoryMenu := preload("res://scripts/ui/inventory_menu.gd")
const Bank := preload("res://scripts/structures/village_bank.gd")
const Loot := preload("res://scripts/items/loot_bag.gd")
const Merchant := preload("res://scripts/structures/village_merchant.gd")
const Market := preload("res://scripts/items/market.gd")
const TradeMenu := preload("res://scripts/ui/trade_menu.gd")
const ChestMenu := preload("res://scripts/ui/chest_menu.gd")
const VillageBed := preload("res://scripts/structures/village_bed.gd")
const VillagePier := preload("res://scripts/structures/village_pier.gd")
const HelmCamera := preload("res://scripts/player/helm_camera.gd")
const ShipwreckRaft := preload("res://scripts/structures/shipwreck_raft.gd")
const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const PaddleMotion := preload("res://scripts/player/paddle_motion.gd")
const StrideMotion := preload("res://scripts/player/stride_motion.gd")
const MealMotion := preload("res://scripts/player/meal_motion.gd")
const PlayerStance := preload("res://scripts/player/player_stance.gd")
const FirstPersonArms := preload("res://scripts/player/first_person_arms.gd")
const StorageChest := preload("res://scripts/structures/storage_chest.gd")
const Forge := preload("res://scripts/items/forge_art.gd")
const Furnace := preload("res://scripts/structures/raft_furnace.gd")
const RaftCampfire := preload("res://scripts/structures/raft_campfire.gd")
const SurvivalMeshes := preload("res://scripts/items/survival_meshes.gd")
const SurvivalCombat := preload("res://scripts/items/survival_combat.gd")
const ThrownSpear := preload("res://scripts/items/thrown_spear.gd")
const WATER_THIRST_RESTORE: float = 40.0
const WATER_SEA_DAMAGE: float = 5.0
const HOTBAR_SIZE: int = 6
const BOARDING_SECONDS: float = 0.90
const PUNCH_TIMING := Vector3(0.51, 0.13, 0.22)
const TOOL_REACH := 3.1
const CONTAINER_REACH := 2.25
# Total duration, end of the windup, and moment of contact, in seconds.
const TOOL_SWINGS: Dictionary[String, Vector3] = {"hammer": Vector3(0.57, 0.17, 0.29), "axe": Vector3(0.57, 0.17, 0.29), "pickaxe": Vector3(0.70, 0.22, 0.35)}
const Arms := preload("res://scripts/items/raider_arms.gd")
const WEAPON_SWINGS: Dictionary[String, Vector3] = {
	"pistol": Vector3(.43,.002,.023),
	"tin_sword": Vector3(.68,.18,.33),
	"iron_sword": Vector3(.63,.17,.31),
	"dagger": Vector3(0.46, 0.11, 0.21), "spear": Vector3(0.62, 0.20, 0.31), "spear_throw": Vector3(0.72, 0.25, 0.37),
}
const PLACEABLE_SIZES := Furniture.SIZES
const FIRE_STRIKE_INTERVAL := 0.43
const FIRE_IGNITION_TIME := 1.13

## Define quais itens leves/pequenos podem ser segurados diretamente nas mãos em 1ª pessoa
## (Estruturas pesadas/grandes como o "chest" ficam false e usam preview de posicionamento)
const ITEM_HOLDABLE: Dictionary = {
	"compass": true,
	"wood": true,
	"axe": true,
	"pickaxe": true,
	"dagger": true,
	"spear": true,
	"paddle": true,
	"chest": false,
	"canteen": true,
	"empty_canteen": true,
	"salt_canteen": true,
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
@export var thirst_decay_rate: float = 0.08
@export var hunger_decay_rate: float = 0.055
@export var sea_water_thirst_penalty: float = 5.0

## Sistema de Inventário e HotBar (Slots 0 a 5 -> Teclas 1 a 6)
var gold := 0
var trade_menu := TradeMenu.new()
var _trade_view: Camera3D
var inventory: Dictionary = {}
var wear := preload("res://scripts/items/tool_wear.gd").new()
var packed := preload("res://scripts/items/packed_furniture.gd").new()
var hotbar: Array[String] = ["", "", "", "", "", ""]
var selected_hotbar_slot: int = 0
var _pending_seed := ""
var controls := ControlBindings.new()
var _sprint_latched := false
var _sprint_device_down := false
var _stride := StrideMotion.new()
var _meal := MealMotion.new()
var _sight_timer := 0.0
var _enemy_bar := CreatureBar.new()
var _raw_skin := Steak.skin()
var _grilled_skin := Steak.skin(1.0)
var _held_fruit := MeshInstance3D.new()
var held_fish: Node3D = null
var _fishing := LineFishing.new()
var _instruments := NavigationInstruments.new()
var _rod: Node3D
var _canteen: Node3D

var _walk_bob_cycle: float = 0.0
var _swim_stroke_cycle: float = 0.0
var _pause_phase := 0.0
var _idle_cycle: float = 0.0
var _equip_dip: float = 0.0
signal impact(surface: String, point: Vector3)
var _recoil := 0.0
var _jolt := 0.0
var _swinging_tool: String = ""
var _tool_swing_elapsed: float = 0.0
var _last_displayed_item: String = "__init__"
var _placement_valid: bool = false
var _placement_local_pos: Vector3
var _placement_local_yaw: float
var _turned_item := ""
var _turned_yaw := 0.0
var _placement_cell: Vector2i
var _placement_floor: BasePiece
var _placement_reason := ""
var _igniting_fire: RaftCampfire
var _ignition_elapsed: float
var _ignition_sparks: CPUParticles3D
var _spark_light: OmniLight3D
var _left_spark_stone: MeshInstance3D
var _right_spark_stone: MeshInstance3D
var _rest_fade: ColorRect
var _held_weapons: Dictionary[String, Node3D] = {}
var _cooked_fish_material := FishModels.cooking_skin(1.0)

var is_swimming: bool = false
var is_head_underwater: bool = false
var is_boarding: bool = false
var home_berth := ""
var is_dead: bool = false
var last_death_reason: String = ""
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var _rain_timer: float = randf_range(90.0, 150.0)
var rain_left := 0.0
var knows_distiller := false
var _rain := preload("res://scripts/effects/rain_shower.gd").new()
var _building_swing := false
var _hammer := HammerWork.new()
@onready var building := get_node_or_null("../Bases") as LandBuilder
var _helm_view: HelmCamera
var _helm_zoom := 1.0
var _at_helm := false:
	set(active):
		if _at_helm == active:
			return
		_at_helm = active
		# Both boarding and voyage restore enter through this setter.
		if active and raft.helm.installed:
			paddle_holder.stow()
			first_person_rig.hide()
			_helm_view = HelmCamera.new()
			_helm_view.board(raft, self, _helm_zoom)
		elif not active and _helm_view:
			_helm_zoom = _helm_view.distance_scale
			camera.make_current()
			first_person_rig.show()
			_helm_view.hide()
			_helm_view.queue_free()
			_helm_view = null

var _boarding_support: Node3D
var _boarding_route := PackedVector3Array()
var _boarding_start: Vector3
var _boarding_progress: float = 0.0

var _current_interactable: Node = null
var _active_chest: StorageChest = null
var _feedback_timer: float = 0.0
var _poison_timer: float = 0.0
var _closing_game := false
var _urchin_check_timer: float = 0.0

@onready var head: Node3D = $Head
@onready var stance := PlayerStance.new(self, $CollisionShape3D, head)
@onready var camera: Camera3D = $Head/Camera3D
@onready var interaction_ray: RayCast3D = $Head/Camera3D/InteractionRay
@onready var fruit_ray: RayCast3D = $Head/Camera3D/FruitRay
@onready var punch_ray: RayCast3D = $Head/Camera3D/PunchRay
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
@onready var placement_preview: Preview = $PlacementPreview

@onready var hud: SurvivalOverlay = $HUD
@onready var underwater_overlay: ColorRect = $HUD/UnderwaterOverlay
@onready var interaction_label: Label = $HUD/InteractionLabel
@onready var feedback_label: Label = $HUD/FeedbackLabel
@onready var status_bars: StatusBars = $HUD/MarginContainer/VBoxContainer/StatusBars
@onready var mode_label: Label = $HUD/MarginContainer/VBoxContainer/ModeLabel
@onready var hotbar_slots_container: HBoxContainer = $HUD/HotBarPanel/Margin/SlotsContainer

@onready var sea_chart: SeaChart = $HUD/SeaChart
@onready var inventory_menu: InventoryMenu = $HUD/InventoryMenu

@onready var chest_menu: ChestMenu = $HUD/ChestMenu

@onready var pause_menu: PanelContainer = $HUD/PauseMenu
@onready var voyage_picker := $HUD/PauseMenu/Margin/VoyagePicker
@onready var pause_main_buttons: VBoxContainer = $HUD/PauseMenu/Margin/MainButtons
@onready var pause_options_box: OptionsMenu = $HUD/PauseMenu/Margin/OptionsBox
@onready var resume_btn: Button = $HUD/PauseMenu/Margin/MainButtons/ResumeBtn
@onready var options_btn: Button = $HUD/PauseMenu/Margin/MainButtons/OptionsBtn
@onready var quit_btn: Button = $HUD/PauseMenu/Margin/MainButtons/QuitBtn
@onready var leave_box: VBoxContainer = $HUD/PauseMenu/Margin/Leave
@onready var back_btn: Button = $HUD/PauseMenu/Margin/OptionsBox/BackBtn


func track_enemy(enemy: Node3D) -> void:
	if not is_dead:
		_enemy_bar.track(enemy, self, enemy.title, enemy.apex)


func _ready() -> void:
	if not building:
		building = LandBuilder.new()
		building.top_level = true
		add_child(building)
	building.setup(self)
	add_child(_rain)
	$HUD.add_child(_enemy_bar)
	trade_menu.name = "TradeMenu"
	$HUD.add_child(trade_menu)
	trade_menu.close_requested.connect(_close_all_submenus)
	trade_menu.trade_requested.connect(_trade)
	trade_menu.visibility_changed.connect(_update_hud)
	$HUD.move_child(_enemy_bar, $HUD/HotBarPanel.get_index())
	add_to_group("player")
	for item: String in Catalog.ITEMS:
		inventory[item] = 0
	_instruments.fit(left_arm, right_hand)
	_rod = FishingKit.make_rod(right_hand)
	_canteen = FishingKit.make_canteen(right_hand)
	add_child(_fishing)
	_fishing.message.connect(_show_feedback)
	_fishing.caught.connect(_on_fish_caught)
	interaction_ray.add_exception(self)
	punch_ray.add_exception(self)
	punch_ray.hit_from_inside = true
	fruit_ray.add_exception(self)
	controls.load_settings()
	pause_options_box.general_changed.connect(_apply_general)
	pause_options_box.setup(controls)
	controls.changed.connect(_on_controls_changed)
	_build_held_fish_model()
	_build_survival_view_items()
	inventory_menu.drop_coins.connect(_drop_coins)
	inventory_menu.setup_hotbar(hotbar_slots_container, HOTBAR_SIZE)
	_connect_ui_signals()
	_on_controls_changed()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _build_held_fish_model() -> void:
	held_fish = FishModels.catch_model()
	held_fish.name = "HeldFish"
	held_fish.hide()
	held_fish.position = Vector3(0.015, -0.05, -0.071)
	held_fish.basis = (Basis(Vector3.BACK, deg_to_rad(-119)) * Basis(Vector3.UP, deg_to_rad(50))).scaled(Vector3.ONE * 0.34)
	right_hand.add_child(held_fish)
	_held_fruit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_held_fruit.hide()
	right_hand.add_child(_held_fruit)


func _build_survival_view_items() -> void:
	for item: String in SurvivalCombat.MELEE.keys() + ["pistol"]:
		var model: Node3D = SurvivalMeshes.weapon(item) if item in ["dagger","spear"] else Arms.make(item)
		model.name = item.capitalize()
		if item in ["tin_sword","iron_sword","pistol"]:
			model.position = Vector3(0,-.018,-.06)
			model.rotation_degrees = Vector3(-29,-24,8)
		elif item == "dagger":
			# The GLB points along -Z. The hand rig wraps around the grip's +Y axis.
			model.get_child(0).rotation_degrees = Vector3(90, 0, 0)
			model.position = Vector3(0, -0.023, -0.059)
			model.rotation_degrees = Vector3(-29, -24, 8)
			model.scale = Vector3.ONE * 0.85
		else:
			model.position = Vector3(0.0, 0.024, -0.044)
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
	quit_btn.pressed.connect(_confirm_leave.bind(true))
	back_btn.pressed.connect(_close_options)
	pause_main_buttons.get_node("MenuBtn").pressed.connect(_confirm_leave.bind(false))
	leave_box.get_node("Cancel").pressed.connect(_close_options)
	leave_box.get_node("Accept").pressed.connect(_leave_game)
	pause_menu.visibility_changed.connect(_update_hud)

	inventory_menu.hotbar_slot_pressed.connect(_on_hotbar_slot_pressed)
	inventory_menu.item_dropped.connect(_on_item_dropped)
	inventory_menu.shipyard.player = self
	inventory_menu.craft_requested.connect(_craft_item)
	inventory_menu.consume_requested.connect(_consume_inventory_item)
	inventory_menu.close_requested.connect(_close_all_submenus)
	inventory_menu.visibility_changed.connect(_update_hud)

	chest_menu.transfer_requested.connect(_transfer_chest_item)
	chest_menu.close_requested.connect(_close_all_submenus)
	chest_menu.visibility_changed.connect(_update_hud)
	sea_chart.visibility_changed.connect(_update_hud)


func _on_controls_changed() -> void:
	_cancel_sprint()
	inventory_menu.update_shortcuts(controls)
	sea_chart.update_shortcuts(controls)
	hud.update_shortcuts(controls)
	_refresh_items()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_sprint()


func _cancel_sprint() -> void:
	_sprint_latched = false
	_sprint_device_down = false
	if InputMap.has_action("sprint"):
		Input.action_release("sprint")


func _sprinting() -> bool:
	if _is_any_menu_open() or is_boarding or _at_helm or stance.amount > 0.0:
		return false
	if controls.toggle_sprint:
		return _sprint_latched
	# Check the device as well as the action in case a modifier release was lost.
	if _sprint_device_down:
		var code: int = controls.keys.sprint[0]
		var down := Input.is_physical_key_pressed(code as Key) if code > 0 else Input.is_mouse_button_pressed(-code as MouseButton)
		if not down:
			_cancel_sprint()
	return Input.is_action_pressed("sprint")


func _input(event: InputEvent) -> void:
	if event.is_action("sprint"):
		if get_tree().paused or _is_any_menu_open() or is_boarding or _at_helm:
			_cancel_sprint()
		elif event.is_action_pressed("sprint"):
			if controls.toggle_sprint:
				_sprint_latched = not _sprint_latched
			else:
				_sprint_device_down = event is InputEventKey or event is InputEventMouseButton
		elif event.is_action_released("sprint") and not controls.toggle_sprint:
			_cancel_sprint()
		return

	# O Tab precisa chegar aqui antes da navegação de foco dos botões.
	if get_tree().paused or is_dead or is_boarding or not _meal.item.is_empty() or not event.is_pressed():
		return
	if trade_menu.visible:
		if event.is_action_pressed("ui_cancel") or (not event is InputEventMouseButton and event.is_action_pressed("toggle_inventory")):
			get_viewport().set_input_as_handled()
			_close_all_submenus()
		return
	if building.menu.visible:
		if event.is_action_pressed("ui_cancel") or (event.is_action_pressed("secondary") and not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)):
			get_viewport().set_input_as_handled()
			_close_all_submenus()
		return
	if event.is_action_pressed("ui_cancel") and (inventory_menu.visible or chest_menu.visible or sea_chart.visible):
		get_viewport().set_input_as_handled()
		_close_all_submenus()
		return
	# The map and inventory own their normal pointer buttons while open.
	if event is InputEventMouseButton and _is_any_menu_open() and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	if event.is_action("toggle_map"):
		get_viewport().set_input_as_handled()
		if event.is_echo():
			return
		if sea_chart.visible:
			_close_all_submenus()
		elif not _is_any_menu_open() and not _igniting_fire:
			if _at_helm:
				raft.helm.set_turn(0.0)
			_cancel_sprint()
			building.cancel()
			sea_chart.open()
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return
	if sea_chart.visible:
		if event.is_action_pressed("jump"):
			sea_chart.recenter()
			get_viewport().set_input_as_handled()
		return
	if _at_helm:
		return
	if event.is_action("toggle_inventory"):
		get_viewport().set_input_as_handled()
		if event.is_echo():
			return
		if chest_menu.visible or inventory_menu.visible:
			_close_all_submenus()
		else:
			_open_inventory_menu()
		return

	for index in range(HOTBAR_SIZE):
		if event.is_action("hotbar_%d" % (index + 1)):
			get_viewport().set_input_as_handled()
			if not event.is_echo():
				_on_hotbar_slot_pressed(index)
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not is_dead:
		if not building.mode.is_empty():
			building.cancel()
		elif voyage_picker.is_visible_in_tree():
			voyage_picker.back()
		elif pause_options_box.is_visible_in_tree() or leave_box.is_visible_in_tree():
			_close_options()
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
	if _at_helm:
		if event.is_action_pressed("interact"):
			_leave_helm()
		elif _helm_view and _helm_view.eye.current:
			if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_helm_view.orbit(event.screen_relative, mouse_sensitivity)
			elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var steps: float = event.factor if event.factor > 0.0 else 1.0
				_helm_view.zoom(-steps if event.button_index == MOUSE_BUTTON_WHEEL_UP else steps)
				get_viewport().set_input_as_handled()
		return
	if (_igniting_fire or not _meal.item.is_empty()) and not event is InputEventMouseMotion:
		return

	if event.is_action_pressed("pickup_fixture") and _get_equipped_item() == LandBuilder.HAMMER:
		_pickup_fixture()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("turn_fixture_right") or event.is_action_pressed("turn_fixture_left"):
		if _turn_fixture(event.is_action_pressed("turn_fixture_right")):
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

	elif event.is_action_pressed("interact"):
		if not building.mode.is_empty():
			return
		if not is_instance_valid(_current_interactable) or _current_interactable.is_queued_for_deletion():
			return
		if _current_interactable is FruitTarget:
			fruit_ray.force_raycast_update()
			if _aimed_fruit() == _current_interactable:
				_current_interactable.interact(self)
			return
		if raft and raft.helm.installed and _current_interactable == raft.helm and _can_use_helm():
			velocity = Vector3.ZERO
			global_position = raft.helm.to_global(raft.helm.PILOT_OFFSET)
			global_rotation.y = raft.global_rotation.y
			head.rotation.x = -0.31
			_at_helm = true
			_update_hud()
		elif _current_interactable.has_method("interact"):
			_current_interactable.interact(self)

	elif event.is_action_pressed("eat_item"):
		_consume_food(_get_equipped_item())

	elif event.is_action_pressed("drink_water"):
		var eq: String = _get_equipped_item()
		if eq == "canteen":
			drink_canteen()
		elif eq == "empty_canteen":
			if rain_left > 0.0 and not is_head_underwater:
				_change_canteen(eq, "canteen")
				_show_feedback("Cantil cheio de água da chuva.")
			elif is_swimming or is_head_underwater:
				_change_canteen(eq, "salt_canteen")
				_show_feedback("Água salgada. Use o destilador antes de beber.")
			else:
				_show_feedback("Espere a chuva ou entre no mar para encher o cantil.")
		elif eq == "salt_canteen":
			_change_canteen(eq, "empty_canteen")
			_show_feedback("Você descartou a água salgada.")
		elif eq == "fishing_rod":
			if is_head_underwater:
				_show_feedback("Suba à superfície para pescar.")
			else:
				_fishing.request_action()
		elif eq.is_empty() and is_head_underwater:
			_drink_seawater()

	elif event is InputEventMouseButton and event.pressed and Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("primary"):
		var eq: String = _get_equipped_item()
		if eq == LandBuilder.HAMMER and not building.mode.is_empty():
			building.pending = true
		elif PLACEABLE_SIZES.has(eq):
			_try_place_equipped_item(eq)
		elif eq == "helm":
			_try_install_equipped_helm()
		elif Catalog.SEEDS.has(eq):
			_pending_seed = eq
		elif MealMotion.edible(eq):
			_consume_food(eq)
		elif TOOL_SWINGS.has(Catalog.kind(eq)) or WEAPON_SWINGS.has(eq):
			_start_swing(eq)
		elif eq.is_empty():
			_start_swing("punch")
	elif event.is_action_pressed("secondary"):
		if _get_equipped_item() == LandBuilder.HAMMER:
			if building.mode.is_empty():
				_start_swing(LandBuilder.HAMMER, false, true)
			else:
				building.open()
		elif _get_equipped_item() == "spear":
			_start_swing("spear_throw")
		else:
			_consume_food(_get_equipped_item())


func _process(delta: float) -> void:
	if get_tree().paused:
		# Offset the whole view model together, keeping held objects attached.
		_pause_phase = wrapf(_pause_phase + delta * 2.0, 0.0, TAU * 2.0)
		var breath := Vector3(0.003 * sin(_pause_phase * 0.5), 0.006 * sin(_pause_phase), 0.0)
		_set_pause_sway(breath)
		return
	_recoil = maxf(0.0, _recoil - delta * 5.0)
	if _jolt > 0:
		_jolt = maxf(0.0, _jolt - delta * 4.0)
		camera.v_offset = 0.022 * sin(_jolt * 13.0) * _jolt * _jolt if pause_options_box.shake_enabled() else 0.0
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0 and feedback_label:
			feedback_label.text = ""

	if is_dead:
		return

	if trade_menu.visible:
		if not is_instance_valid(trade_menu.merchant) or not trade_menu.merchant.reachable(self):
			_close_all_submenus()
		else:
			return
	$HUD/HotBarPanel.modulate.a = 1.0 - smoothstep(0.05, 0.6, _meal.lift())
	_update_placement_preview()
	_update_interaction_target()
	if _helm_view:
		# The wristwatch and equipped compass remain readable while holding T.
		var inspect := Input.is_action_pressed("check_watch") and not _is_any_menu_open()
		if inspect == _helm_view.eye.current:
			first_person_rig.visible = inspect
			_helm_view.pilot.visible = not inspect
			if inspect:
				camera.make_current()
			else:
				_helm_view.eye.make_current()
		if not inspect:
			return
	_animate_first_person_hands(delta)


func _set_pause_sway(offset: Vector3) -> void:
	if paddle_holder.visible:
		paddle_holder.position += offset - first_person_rig.position
	first_person_rig.position = offset


func _physics_process(delta: float) -> void:
	if get_tree().paused or is_dead:
		return

	var wants_crouch := stance.amount > 0.0 if _is_any_menu_open() else Input.is_action_pressed("crouch")
	_update_water_state()
	building.tick()
	_sight_timer -= delta
	if _sight_timer <= 0.0 and not _is_any_menu_open():
		_sight_timer = 0.18
		_check_apex_sight()
	stance.advance(delta, wants_crouch and not (is_swimming or is_boarding or _at_helm))
	var bite := _meal.advance(delta)
	if not bite.is_empty():
		_finish_bite(bite)
	var equipped: String = _get_equipped_item()
	if not _pending_seed.is_empty():
		if equipped == _pending_seed and not (is_boarding or _at_helm or _igniting_fire or _is_any_menu_open()):
			_plant(equipped)
		_pending_seed = ""
	if not _meal.item.is_empty() or equipped != "fishing_rod" or is_head_underwater or is_boarding or _at_helm or _igniting_fire or _is_any_menu_open():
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

	var can_control: bool = not _is_any_menu_open() and not _at_helm
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward") if can_control else Vector2.ZERO
	if is_swimming:
		_process_swimming(delta, input_dir, can_control)
	else:
		_process_surface_movement(delta, input_dir, can_control)

	move_and_slide()
	# Floor contact is available only after the first slide in a loaded voyage.
	if _at_helm and not _can_use_helm():
		_leave_helm()
	if _helm_view and not _is_any_menu_open():
		_helm_view.follow(delta, raft.linear_velocity_xz.length_squared() > .25)
	_process_raft_controls(equipped, delta)
	if not input_dir.is_zero_approx() and _meal.item.is_empty():
		_try_auto_board(input_dir)
	_process_survival(delta)


func _update_water_state() -> void:
	var dry := raft != null and raft.in_hold(self)
	is_swimming = not dry and global_position.y + 0.9 < water_level
	is_head_underwater = not dry and camera.global_position.y < water_level
	bubbles.set_submerged(is_head_underwater)
	underwater_overlay.visible = is_head_underwater


func _process_surface_movement(delta: float, input_dir: Vector2, can_control: bool) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if can_control and Input.is_action_just_pressed("jump") and is_on_floor() and stance.amount == 0.0:
		velocity.y = jump_velocity

	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var target_speed: float = sprint_speed if _sprinting() else walk_speed
	target_speed = lerpf(target_speed, walk_speed * 0.46, stance.amount)

	if direction != Vector3.ZERO:
		var braking := velocity.dot(direction) > target_speed
		var blend := minf(1.0, surface_acceleration * delta * (1.6 if braking else 1.0))
		velocity.x = lerpf(velocity.x, direction.x * target_speed, blend)
		velocity.z = lerpf(velocity.z, direction.z * target_speed, blend)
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
	var current_swim_speed: float = fast_swim_speed if _sprinting() else swim_speed

	if wish_dir != Vector3.ZERO:
		var braking := velocity.dot(wish_dir) > current_swim_speed
		var blend := minf(1.0, swim_acceleration * delta * (1.8 if braking else 1.0))
		velocity = velocity.lerp(wish_dir * current_swim_speed, blend)
	else:
		velocity = velocity.lerp(Vector3(0.0, -0.15, 0.0), water_drag * delta)

	var chest_y: float = global_position.y + 0.9
	if can_control and chest_y > water_level - 0.35 and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity * 1.05


func _process_raft_controls(equipped: String, delta: float) -> void:
	if not raft or raft.moored_at or _is_any_menu_open() or Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, delta)
		return

	if _at_helm:
		paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, delta)
		if raft.tier:
			if Input.is_action_just_pressed("move_forward") and not raft.mast.sail_raised:
				raft.mast.toggle_sail()
			if Input.is_action_pressed("move_backward"):
				if raft.mast.sail_raised:
					raft.mast.toggle_sail()
				else:
					raft.linear_velocity_xz = raft.linear_velocity_xz.lerp(raft.global_basis.z*2.4, 1-exp(-2.8*delta))
		raft.steer_helm(Input.get_axis("move_left", "move_right"), delta)
		return

	var direction: float = 0.0
	if equipped == "paddle" and _meal.item.is_empty() and not Input.is_action_pressed("check_watch"):
		if Input.is_action_pressed("primary"):
			direction = 1.0
		elif Input.is_action_pressed("secondary"):
			direction = -1.0
	var edge: Vector3 = raft.get_rowing_edge(self) if direction != 0.0 else Vector3.ZERO
	var distance: float = raft.get_distance_to_edge(global_position, edge) if not edge.is_zero_approx() else 0.0
	var was_pulling: bool = paddle_holder.is_pulling()
	var effort: float = paddle_holder.advance_stroke(edge, direction, distance, delta)
	if effort > 0.0:
		if not was_pulling:
			_wear_tool("paddle")
		raft.apply_paddle_stroke(edge, direction, effort if direction > 0.0 else effort * 0.7, delta)


func _try_auto_board(input_dir: Vector2) -> void:
	if not raft or camera.global_position.y < water_level - 0.60:
		return
	var view_heading: Vector3 = (-camera.global_basis.z).slide(Vector3.UP).normalized()
	_boarding_support = raft
	var route := raft.get_boarding_route(global_position, view_heading, water_level)
	if route.is_empty() and global_position.y < water_level+.1:
		for ship in get_tree().get_nodes_in_group("pirate_ship"):
			route = ship.get_boarding_route(global_position,view_heading)
			if not route.is_empty():
				_boarding_support = ship
				break
	if route.is_empty():
		return
	var inward: Vector3 = (_boarding_support.global_basis * (route[2] - route[0])).slide(Vector3.UP).normalized()
	var approach: Vector3 = (camera.global_basis * Vector3(input_dir.x, 0.0, input_dir.y)).slide(Vector3.UP)
	if approach.dot(inward) <= 0.25:
		return

	var raised_world: Vector3 = _boarding_support.to_global(route[1])
	var landing_world: Vector3 = _boarding_support.to_global(route[2])
	var lifted := Transform3D(global_basis, raised_world)
	if test_move(global_transform, raised_world - global_position) or test_move(lifted, landing_world - raised_world):
		return

	_boarding_route = route
	_boarding_start = _boarding_support.to_local(global_position)
	_boarding_progress = 0.0
	is_boarding = true
	_fishing.cancel()
	velocity = Vector3.ZERO
	paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, 0.0)


func _move_through_boarding(delta: float) -> void:
	var inward: Vector3 = _boarding_support.global_basis * (_boarding_route[2] - _boarding_route[0]).slide(Vector3.UP).normalized()
	rotation.y = atan2(-inward.x, -inward.z)
	head.rotation.x = lerp_angle(head.rotation.x, -0.48, 1.0 - exp(-8.0 * delta))
	var duration := BOARDING_SECONDS * (1.65 if _boarding_support == raft and raft.tier else 1.0)
	_boarding_progress = minf(1.0, _boarding_progress + delta / duration)
	var position_on_route: Vector3
	if _boarding_progress < 0.62:
		position_on_route = _boarding_start.lerp(_boarding_route[1], smoothstep(0.06, 0.62, _boarding_progress))
	else:
		position_on_route = _boarding_route[1].lerp(_boarding_route[2], smoothstep(0.62, 1.0, _boarding_progress))

	var destination: Vector3 = _boarding_support.to_global(position_on_route)
	if move_and_collide(destination - global_position):
		is_boarding = false
		_show_feedback("A passagem pela borda ficou bloqueada.")
	elif _boarding_progress >= 1.0:
		is_boarding = false


func _can_use_helm() -> bool:
	if not raft or raft.moored_at or not raft.is_player_on_deck(self) or raft.in_hold(self):
		return false
	var offset: Vector3 = raft.to_local(global_position) - raft.helm.position
	return offset.z >= 0.60 and offset.z <= 1.55 and absf(offset.x) <= 0.56


func _aiming_at_helm_mount() -> bool:
	if not raft or raft.helm.installed or not raft.is_player_on_deck(self):
		return false
	var mount: Vector3 = raft.helm.global_position
	var offset := (global_position - mount) * Vector3(1, 0, 1)
	if offset.length_squared() < 0.70 * 0.70 or offset.length_squared() > 2.1 * 2.1:
		return false
	return -camera.global_basis.z.dot(camera.global_position.direction_to(mount)) >= 0.90


func _leave_helm() -> void:
	if _at_helm:
		_at_helm = false
		raft.helm.set_turn(0.0)
		_update_hud()


func is_item_holdable(item_id: String) -> bool:
	return WEAPON_SWINGS.has(item_id) or Catalog.grade(item_id) > 0 or MealMotion.edible(item_id) or SUPPLIES.has(item_id) or bool(ITEM_HOLDABLE.get(item_id, false))


func _start_swing(action: String, construction := false, repair := false) -> void:
	if _swinging_tool.is_empty() and not _igniting_fire:
		if action == LandBuilder.HAMMER and not construction and not _hammer.begin(self, repair):
			building.open()
			return
		_building_swing = construction
		_swinging_tool = action
		_tool_swing_elapsed = 0.0


func _advance_tool_swing(delta: float) -> void:
	if _swinging_tool.is_empty():
		return
	var punching := _swinging_tool == "punch"
	var weapon_action: bool = WEAPON_SWINGS.has(_swinging_tool)
	var expected: String = "spear" if _swinging_tool == "spear_throw" else _swinging_tool
	if punching:
		expected = ""
	var equipped: String = _get_equipped_item()
	var finishing_throw: bool = _spear_was_released() and equipped.is_empty()
	if is_boarding or _at_helm or _is_any_menu_open() or (equipped != expected and not finishing_throw):
		_swinging_tool = ""
		return
	var timing := PUNCH_TIMING
	if not punching:
		timing = WEAPON_SWINGS[_swinging_tool] if weapon_action else TOOL_SWINGS[Catalog.kind(_swinging_tool)]
	var previous: float = _tool_swing_elapsed
	_tool_swing_elapsed += delta
	if not _building_swing and previous < timing.z and _tool_swing_elapsed >= timing.z:
		if punching:
			_punch_contact()
		elif _swinging_tool == "spear_throw":
			_throw_spear()
		elif _swinging_tool == "pistol":
			if is_head_underwater or inventory.ammo < 1:
				_show_feedback("Suba à superfície para disparar." if is_head_underwater else "Sem cartuchos.")
				_swinging_tool = ""
				return
			_remove_item("ammo",1)
			_hit_creature(52.0,64.0)
			_recoil = 1.0
			_jolt = .72
			Arms.flash(self,_held_weapons.pistol.to_global(Vector3(0,.062,-.2)))
			_wear_tool("pistol")
		elif weapon_action:
			var stats: Vector2 = SurvivalCombat.MELEE[_swinging_tool]
			if _hit_creature(stats.x, stats.y):
				_wear_tool(equipped)
		elif equipped == LandBuilder.HAMMER and _hammer.target_id != 0:
			_hammer.contact(self)
		elif _hit_creature(SurvivalCombat.TOOL_RANGE, SurvivalCombat.TOOL_DAMAGE[Catalog.kind(equipped)]):
			_wear_tool(equipped)
		else:
			interaction_ray.force_raycast_update()
			var target: Node = _get_tool_target(_swinging_tool)
			if target:
				var contact := interaction_ray.get_collision_point()
				target.take_tool_hit(_swinging_tool, self, contact)
				_react_to_hit("rock" if Catalog.kind(equipped) == "pickaxe" else "wood", contact)
				_wear_tool(equipped)
	if _tool_swing_elapsed >= timing.x:
		_swinging_tool = ""


func _check_apex_sight() -> void:
	var origin := camera.global_position
	var hit := SurvivalCombat.cast(get_world_3d(), origin, origin - camera.global_basis.z * 65.0, get_rid())
	if not hit.is_empty() and hit.collider is Area3D:
		var target := hit.collider.get_parent() as GreatWhiteShark
		if target and target.apex and target.health > 0.0:
			track_enemy(target)


func _hit_creature(reach: float, damage: float) -> bool:
	var origin := camera.global_position
	var hit := SurvivalCombat.cast(get_world_3d(), origin, origin - camera.global_basis.z * reach, get_rid())
	# An untargeted hammer swing is for combat only.
	if hit.is_empty() or (_swinging_tool == LandBuilder.HAMMER and hit.collider is BasePiece):
		return false
	if not SurvivalCombat.hit(hit.collider, damage, self):
		return false
	var surface := "flesh"
	if hit.collider is BasePiece:
		surface = "wood" if hit.collider.tier < 2 else "rock"
	_react_to_hit(surface, hit.position)
	return true


func _react_to_hit(surface: String, point: Vector3) -> void:
	match surface:
		"rock":
			_recoil = 1.0
			_jolt = 0.68
		"wood": _recoil = 0.78
		_: _recoil = 0.46
	impact.emit(surface, point)


func _punch_contact() -> void:
	punch_ray.force_raycast_update()
	var hit := punch_ray.get_collider() as Node
	if not is_instance_valid(hit) or hit.is_queued_for_deletion():
		return
	if not hit is BasePiece and SurvivalCombat.hit(hit, SurvivalCombat.PUNCH_DAMAGE, self):
		_react_to_hit("flesh", punch_ray.get_collision_point())
		return
	var percent := 0
	if hit.has_method("punch_penalty"):
		percent = hit.punch_penalty()
	elif hit.is_in_group("floating_wood") or hit.is_in_group("hard_wood") or hit is StorageChest:
		percent = 2
	elif raft and (hit == raft or raft.is_ancestor_of(hit)):
		percent = 2
	if percent > 0:
		_react_to_hit("rock" if percent >= 4 else "wood", punch_ray.get_collision_point())
		take_damage(max_health * percent / 100.0, "Mão machucada")


func _spear_was_released() -> bool:
	return _swinging_tool == "spear_throw" and _tool_swing_elapsed >= WEAPON_SWINGS["spear_throw"].z


func _throw_spear() -> void:
	var thrown := ThrownSpear.new()
	thrown.condition = wear.current("spear")
	get_tree().current_scene.add_child(thrown)
	thrown.launch(self, camera.global_position, -camera.global_basis.z, selected_hotbar_slot, water_level)
	_remove_item("spear", 1)


func collect_spear(previous_slot: int, condition := Catalog.durability("spear")) -> void:
	wear.append("spear", inventory.spear, [condition])
	_credit_pickup("spear", 1, previous_slot)
	_refresh_items()
	_show_feedback("Lança recolhida.")


func can_use_fixture(fixture: Node3D) -> bool:
	if not is_instance_valid(fixture) or fixture.is_queued_for_deletion() or is_head_underwater:
		return false
	if camera.global_position.distance_squared_to(fixture.global_position) >= 3.8 * 3.8:
		return false
	if fixture is VillageBed:
		interaction_ray.force_raycast_update()
		return not is_swimming and interaction_ray.get_collider() == fixture
	var support := fixture.get_parent()
	if support is BasePiece:
		if support.kind != "floor" or support.is_queued_for_deletion() or is_swimming:
			return false
		interaction_ray.force_raycast_update()
		return interaction_ray.get_collider() == fixture
	return raft and raft.is_ancestor_of(fixture) and raft.is_player_on_deck(self)


func rest_in_bed(bed: Node3D) -> void:
	if not can_use_fixture(bed) or not day_night:
		return
	if bed is VillageBed:
		if not day_night.is_night and home_berth == bed.berth_id:
			home_berth = ""
			_show_feedback("Ponto de renascimento no navio." if raft and raft.tier else "Ponto de renascimento na jangada.")
			return
		home_berth = bed.berth_id
		if not day_night.is_night:
			_show_feedback("Ponto de renascimento salvo nesta casa.")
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
	_show_feedback("Você descansou até o amanhecer. Retorno salvo na vila." if bed is VillageBed else "Você descansou até o amanhecer.")
	_update_hud()


func start_fire(fire: RaftCampfire) -> void:
	if not can_use_fixture(fire) or fire.is_lit():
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
		_igniting_fire = null
		return
	if _is_any_menu_open() or not can_use_fixture(_igniting_fire):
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


func offer_food_to_fire() -> String:
	# If both foods are in the bag, the equipped one takes priority.
	var item := _get_equipped_item()
	if not Catalog.ROASTS.has(item):
		for raw: String in Catalog.ROASTS:
			if inventory.get(raw, 0) > 0:
				item = raw
				break
	if not Catalog.ROASTS.has(item) or inventory.get(item, 0) < 1:
		_show_feedback("Você precisa de peixe ou carne de tubarão crua.")
		return ""
	_remove_item(item, 1)
	return item


func _get_tool_target(tool: String) -> Node:
	if not interaction_ray.is_colliding():
		return null
	if camera.global_position.distance_squared_to(interaction_ray.get_collision_point()) > TOOL_REACH * TOOL_REACH:
		return null
	var candidate := interaction_ray.get_collider() as Node
	if is_swimming and (not is_instance_valid(candidate) or not candidate.is_in_group("marine_deposit")):
		return null
	if is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and candidate.has_method("can_take_tool_hit") and candidate.can_take_tool_hit(tool):
		return candidate
	return null


func _animate_first_person_hands(delta: float) -> void:
	var equipped: String = "" if is_boarding or _igniting_fire else _get_equipped_item()
	if not _meal.item.is_empty():
		equipped = _meal.item
	if _at_helm and equipped != "compass":
		equipped = ""
	if day_night:
		_instruments.update_time(day_night.time_of_day)
	_instruments.compass.visible = equipped == "compass"
	_rod.visible = equipped == "fishing_rod" and not is_head_underwater
	_canteen.visible = equipped in Catalog.CANTEENS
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
		first_person_rig.climb(_boarding_support.to_global(_boarding_route[0]), camera.global_position, global_basis, _boarding_progress)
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
	var fast := _sprinting()
	var moving := Input.get_vector("move_left", "move_right", "move_forward", "move_backward").length_squared() > 0.0
	if is_swimming:
		moving = moving or Input.is_action_pressed("jump") or Input.is_action_pressed("crouch")
	else:
		moving = moving and is_on_floor()
	var ratio := total_speed / fast_swim_speed if is_swimming else horiz_speed / sprint_speed
	_stride.advance(delta, is_swimming, fast and moving, ratio)

	# Atualiza visibilidade dos itens leves seguráveis nas mãos
	var reading_watch := _meal.item.is_empty() and _swinging_tool != "punch" and Input.is_action_pressed("check_watch") and not _is_any_menu_open() and not _igniting_fire
	var show_paddle: bool = active_hand_item == "paddle" and not is_swimming and not reading_watch
	var show_wood: bool = (active_hand_item == "wood")
	var show_fish: bool = active_hand_item == "fish" or active_hand_item == "cooked_fish"
	var hand_kind := Catalog.kind(active_hand_item)
	var show_axe := hand_kind in ["axe", "hammer"]
	var show_pickaxe := hand_kind == "pickaxe"
	if changed_item and (show_axe or show_pickaxe):
		Forge.equip(held_pickaxe if show_pickaxe else held_axe, active_hand_item)
	held_axe.visible = show_axe
	held_pickaxe.visible = show_pickaxe

	held_wood.visible = show_wood
	var food := MealMotion.edible(active_hand_item)
	_held_fruit.visible = not _meal.bitten() and ((food and not show_fish) or SUPPLIES.has(active_hand_item))
	if _held_fruit.visible and changed_item:
		_held_fruit.material_override = null
		if Catalog.SEAFOOD.has(active_hand_item):
			_held_fruit.mesh = Steak.mesh()
			_held_fruit.material_override = _raw_skin if active_hand_item == "shark_meat" else _grilled_skin
			_held_fruit.position = Vector3(0, -0.052, -0.089)
			_held_fruit.rotation_degrees = Vector3(6, 9, 179)
			_held_fruit.scale = Vector3.ONE * 0.45
		elif food:
			MealMotion.fit_fruit(_held_fruit, active_hand_item)
		elif active_hand_item.ends_with("_ingot"):
			_held_fruit.mesh = Forge.bar(active_hand_item.get_slice("_", 0))
			_held_fruit.position = Vector3(0, -0.05, -0.067)
			_held_fruit.rotation_degrees = Vector3(10, -8, -136)
			_held_fruit.scale = Vector3.ONE * 0.56
		elif Catalog.ORE_COLORS.has(active_hand_item):
			_held_fruit.mesh = Ore.sample(active_hand_item)
			_held_fruit.position = Vector3(0.0, -0.05, -0.067)
			_held_fruit.rotation_degrees = Vector3(10, -8, -136)
			_held_fruit.scale = Vector3.ONE * 0.063
		else:
			_held_fruit.mesh = Art.mesh(SUPPLIES[active_hand_item])
			if active_hand_item == "clay":
				_held_fruit.material_override = SurvivalMeshes.material(Color("b76a45"))
			_held_fruit.position = Vector3(0.0, -0.05, -0.067)
			_held_fruit.rotation_degrees = Vector3(10, -8, -136)
			_held_fruit.scale = Vector3.ONE * 0.43
	held_fish.visible = show_fish and not _meal.bitten()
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
	if _at_helm and not reading_watch and not _instruments.compass.visible:
		first_person_rig.grip_wheel(raft.helm.wheel, camera.global_position, raft.global_basis)
		return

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

	var grip_angle := 0.0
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

			# Folga para os polegares na volta da braçada.
			var spread_x: float = 0.152 + sweep_wide * 0.18 - recovery_tuck * 0.006
			var stroke_y: float = -0.23 + vertical_wave * 0.045 - recovery_tuck * 0.035
			var stroke_z: float = -0.31 - reach_forward * 0.075 + sweep_wide * 0.03

			var arm_pitch: float = 24.0 + reach_forward * 10.0 - sweep_wide * 12.0
			var arm_yaw_inward: float = 18.0 + reach_forward * 4.0 - sweep_wide * 9.0
			var arm_roll: float = 18.0 + sweep_wide * 28.0 - recovery_tuck * 14.0

			left_target_pos = Vector3(-spread_x, stroke_y + idle_y, stroke_z)
			left_target_rot = Vector3(arm_pitch, -arm_yaw_inward, arm_roll)
			left_hand_rot = Vector3(-8.0 * sweep_wide, 7.0, 18.0 * sweep_wide)
			left_finger_curl = 4.0

			if show_fish or _held_fruit.visible:
				# Se estiver segurando alimento durante o nado, mão direita mantém o item firme junto ao corpo
				right_target_pos = Vector3(0.24, -0.22 + vertical_wave * 0.015 + dip_offset, -0.27)
				right_target_rot = Vector3(26.0, 44.0, -18.0)
				right_hand_rot = Vector3(10.0, 12.0, -18.0)
				right_finger_curl = -42.0
			else:
				right_target_pos = Vector3(spread_x, stroke_y + idle_y, stroke_z)
				right_target_rot = Vector3(arm_pitch, arm_yaw_inward, -arm_roll)
				right_hand_rot = Vector3(-8.0 * sweep_wide, -7.0, -18.0 * sweep_wide)
				right_finger_curl = 4.0
		else:
			# Boiando parado na água (Treading Water / Sculling suave de sustentação)
			var scull_s: float = sin(_swim_stroke_cycle)
			var scull_c: float = cos(_swim_stroke_cycle)

			left_target_pos = Vector3(-0.24 - scull_s * 0.035, -0.26 + scull_c * 0.012, -0.29)
			left_target_rot = Vector3(22.0, -34.0 - scull_s * 5.0, 18.0 + scull_c * 14.0)
			left_hand_rot = Vector3(4.0, 3.0, 16.0 * scull_c)
			left_finger_curl = -4.0

			if show_fish or _held_fruit.visible:
				right_target_pos = Vector3(0.24, -0.21 + scull_c * 0.01 + dip_offset, -0.27)
				right_target_rot = Vector3(28.0, 44.0, -18.0)
				right_hand_rot = Vector3(10.0, 12.0, -18.0)
				right_finger_curl = -42.0
			else:
				right_target_pos = Vector3(0.24 + scull_s * 0.035, -0.26 + scull_c * 0.012, -0.29)
				right_target_rot = Vector3(22.0, 34.0 + scull_s * 5.0, -18.0 - scull_c * 14.0)
				right_hand_rot = Vector3(4.0, -3.0, -16.0 * scull_c)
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

		if show_fish or _held_fruit.visible:
			# Mão direita traz o alimento para uma posição visível e ergonômica à frente/direita;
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
	elif _canteen.visible:
		right_target_pos = Vector3(0.357, -0.217 + idle_y + dip_offset, -0.345)
		right_target_rot = Vector3(24, 30, -72)
		right_hand_rot = Vector3(-21, 0, -14)
		right_finger_curl = -34.0
	elif _rod.visible:
		right_target_pos = Vector3(0.33, -0.28 + idle_y + dip_offset, -0.34)
		right_target_rot = Vector3(22, 22, -6)
		right_hand_rot = Vector3(-13, -12, -5)
		right_finger_curl = -43.0
	elif show_axe or show_pickaxe:
		var swing: float = _tool_swing_elapsed if _swinging_tool == equipped else 0.0
		var timing: Vector3 = TOOL_SWINGS[Catalog.kind(equipped)]
		var windup: float = smoothstep(0.0, timing.y, swing) * (1.0 - smoothstep(timing.y, timing.z, swing))
		var follow: float = smoothstep(timing.y, timing.z, swing) * (1.0 - smoothstep(timing.z + 0.03, timing.x, swing))
		if show_axe:
			# The grip stays fixed. At the contact frame the local +X edge meets the sight line.
			var rest := Vector3(0.351, -0.282 + idle_y, -0.366)
			right_target_pos = rest + Vector3(0.042, 0.096, 0.053) * windup + Vector3(-0.05, 0.13, -0.17) * follow
			right_target_rot = Vector3(29.0 + windup * 23.0 - follow * 26.0, 41.0, -13.0 - windup * 12.0 + follow * 4.0)
			right_hand_rot = Vector3(windup * 6.0 - follow * 8.0, 10.0, -10.0)
		else:
			var rest := Vector3(0.365, -0.273 + idle_y, -0.431)
			right_target_pos = rest + Vector3(0.10, 0.17, 0.09) * windup - Vector3(0.15, 0.07, 0.16) * follow
			right_target_rot = Vector3(
				29.0 + windup * 40.0 - follow * 38.0,
				41.0 + windup * 9.0 + follow * 22.0,
				-13.0 - windup * 12.0 - follow * 25.0
			)
			right_hand_rot = Vector3(windup * 22.0 - follow * 35.0, 10.0, -10.0)
		right_finger_curl = -44.0
	elif equipped == "pistol":
		var kick := _recoil if _swinging_tool == equipped else 0.0
		right_target_pos = Vector3(.30,-.261+idle_y+dip_offset+.044*kick,-.43+.075*kick)
		right_target_rot = Vector3(12,24,-9)
		right_hand_rot = Vector3(-10,2,-3)
		right_finger_curl = -42
	elif equipped in ["tin_sword","iron_sword"]:
		var timing: Vector3 = WEAPON_SWINGS[equipped]
		var t := _tool_swing_elapsed if _swinging_tool == equipped else 0.0
		var pull := smoothstep(0,timing.y,t)
		var cut := smoothstep(timing.y,timing.z+.09,t)
		var back := smoothstep(timing.z+.11,timing.x,t)
		right_target_pos = Vector3(.33,-.285+idle_y+dip_offset,-.35) + Vector3(.08*pull-.32*cut,.096*pull-.136*cut,-.13*cut)*(1-back)
		right_target_rot = Vector3(18,28,-12).lerp(Vector3(6,2,57),pull*(1-back))
		right_hand_rot = Vector3(-6,2,-4).lerp(Vector3(-22,8,8),cut*(1-back))
		right_finger_curl = -45
	elif equipped == "dagger":
		var t := _tool_swing_elapsed if _swinging_tool == "dagger" else 0.0
		var timing: Vector3 = WEAPON_SWINGS.dagger
		# Set the wrist before extending. Keep the blade on the same line
		# through contact and the first part of the withdrawal.
		var release := timing.z + 0.04
		var align := smoothstep(0.0, timing.y, t) * (1.0 - smoothstep(release + 0.06, timing.x, t))
		var thrust := smoothstep(timing.y, timing.z, t) * (1.0 - smoothstep(release, release + 0.12, t))
		var guard := Vector3(0.36, -0.268 + idle_y + dip_offset, -0.34)
		var contact := Vector3(0.150, -0.155, -0.464)
		var travel := Vector3(-0.155, 0.159, -0.170)
		right_target_pos = guard.lerp(contact - travel, align) + travel * thrust
		right_target_rot = Vector3(18, 28, -12).lerp(Vector3(9, 10, 53.5), align)
		right_hand_rot = Vector3(lerpf(-6.0, -21.0, align), 2, -4)
		grip_angle = deg_to_rad(27.0) * align
		right_finger_curl = -44.0
	elif equipped == "spear" or spear_released:
		var weapon := "spear"
		var swinging: bool = _swinging_tool == weapon or _swinging_tool == "spear_throw"
		var action: String = _swinging_tool if swinging else weapon
		var time: float = _tool_swing_elapsed if swinging else 0.0
		var timing: Vector3 = WEAPON_SWINGS[action]
		var windup: float = smoothstep(0.0, timing.y, time) * (1.0 - smoothstep(timing.y, timing.z, time))
		var follow: float = smoothstep(timing.y, timing.z, time) * (1.0 - smoothstep(timing.z + 0.04, timing.x, time))
		var throw_windup: float = windup if action == "spear_throw" else 0.0
		right_target_pos = Vector3(0.30, -0.215 + idle_y + throw_windup * 0.39, -0.32 + windup * 0.15 - follow * 0.29)
		right_target_rot = Vector3(12.0 + throw_windup * 34.0 - follow * 18.0, 27.0 - windup * 28.0, -10.0)
		right_hand_rot = Vector3(-12.0, -6.0, 6.0)
		right_finger_curl = -49.0

	if show_wood:
		var step := sin(_walk_bob_cycle) * minf(1.0, horiz_speed / walk_speed)
		var sway := sin(_swim_stroke_cycle) if is_swimming else step
		right_target_pos = Vector3(0.36 + 0.006 * sway, -0.236 + idle_y + dip_offset + absf(sway) * 0.012, -0.34)
		right_target_rot = Vector3(20 + 2.0 * sway, 31, -79)
		right_hand_rot = Vector3(-4, -7, -21)
		right_finger_curl = -43.0
	elif food or SUPPLIES.has(equipped):
		var lift := _meal.lift()
		var arc := sin(lift * PI)
		var bite := smoothstep(0.39, 0.49, _meal.elapsed) * (1.0 - smoothstep(0.49, 0.60, _meal.elapsed))
		var palm_up := food and not show_fish
		var carry := Vector3(0.325, -0.242, -0.294) if palm_up else Vector3(0.352, -0.221, -0.325)
		carry.y += idle_y + dip_offset
		if is_swimming:
			carry.y += 0.012 * sin(_swim_stroke_cycle)
		elif is_on_floor():
			carry += Vector3(0.01 * cos(_walk_bob_cycle), 0.012 * absf(sin(_walk_bob_cycle)), 0.0) * minf(1.0, horiz_speed / walk_speed)
		right_target_pos = carry.lerp(Vector3(0.142, -0.213, 0.055), lift)
		right_target_pos += Vector3(-0.056 * arc, 0.066 * arc + 0.008 * bite, 0.012 * bite)
		# Dip out of frame before taking the next piece from a stack.
		right_target_pos.y -= 0.24 * smoothstep(0.61, 0.86, _meal.elapsed)
		if palm_up:
			# Turn the whole forearm to support the fruit. Keep the wrist nearly straight.
			var arm := Vector3(37, 24, -100) if equipped == "coconut" else Vector3(34, 24, -90)
			right_target_rot = arm.lerp(Vector3(13, 46, -86), lift)
			var roll := -25.0 if equipped == "banana" else -68.0
			var yaw := 3.0 if equipped == "coconut" else 0.0
			right_hand_rot = Vector3(-8, yaw, roll).lerp(Vector3(-14, 6, roll + 14.0), lift)
		else:
			right_target_rot = Vector3(14, 27, -10).lerp(Vector3(13, 46, -19), lift)
			right_hand_rot = Vector3(-7, 4, 134).lerp(Vector3(-13, 7, 114), lift)
		right_finger_curl = lerpf(MealMotion.curl(equipped), -12.0, smoothstep(0.51, 0.76, _meal.elapsed))

	# Blend locomotion only on free limbs. Tools and food keep their own grips.
	if not _igniting_fire and _swinging_tool.is_empty() and _meal.item.is_empty():
		var free_right := active_hand_item.is_empty()
		var low := stance.amount
		left_target_pos += Vector3(0.035, 0.035, -0.045) * low
		left_hand_rot.x -= 11.0 * low
		if free_right:
			right_target_pos += Vector3(-0.035, 0.035, -0.045) * low
			right_hand_rot.x -= 11.0 * low
		var weight := _stride.weight
		if weight > 0.0:
			left_target_pos = left_target_pos.lerp(_stride.left.position, weight)
			left_target_rot = left_target_rot.lerp(_stride.left.rotation, weight)
			left_hand_rot = left_hand_rot.lerp(_stride.left.wrist, weight)
			left_finger_curl = lerpf(left_finger_curl, _stride.left.curl, weight)
			if free_right:
				right_target_pos = right_target_pos.lerp(_stride.right.position, weight)
				right_target_rot = right_target_rot.lerp(_stride.right.rotation, weight)
				right_hand_rot = right_hand_rot.lerp(_stride.right.wrist, weight)
				right_finger_curl = lerpf(right_finger_curl, _stride.right.curl, weight)
			elif not _instruments.compass.visible and not _rod.visible:
				right_target_pos += Vector3(0.008 * cos(_stride.phase), -0.012, -0.024 * sin(_stride.phase)) * weight

	if _swinging_tool == "punch":
		var t := _tool_swing_elapsed
		var guard := smoothstep(0.0, PUNCH_TIMING.y, t) * (1.0 - smoothstep(0.30, PUNCH_TIMING.x, t))
		var reach := smoothstep(PUNCH_TIMING.y, PUNCH_TIMING.z, t) * (1.0 - smoothstep(0.24, 0.44, t))
		right_target_pos = right_target_pos.lerp(Vector3(0.285, -0.18, -0.17), guard).lerp(Vector3(0.093, -0.069, -0.44), reach)
		right_target_rot = right_target_rot.lerp(Vector3(24, 30, -22), guard).lerp(Vector3(14, 19, 2), reach)
		right_hand_rot = right_hand_rot.lerp(Vector3(-5, -4, 0), guard)
		right_finger_curl = lerpf(right_finger_curl, -70.0, guard)
		left_target_pos = left_target_pos.lerp(Vector3(-0.25, -0.22, -0.24), guard)
		left_finger_curl = lerpf(left_finger_curl, -67.0, guard)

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

	if _recoil > 0 and not _swinging_tool.is_empty():
		right_target_pos += Vector3(0.015, 0.028, 0.075) * _recoil * _recoil
		right_target_rot.x += 7.0 * _recoil
	# Exponential smoothing stays bounded during long frames.
	var blend := 1.0 - exp(-14.0 * delta)
	if (show_axe and _swinging_tool == equipped) or _swinging_tool in ["dagger", "punch"]:
		blend = 1.0  # The swing curve already interpolates to the frame of contact.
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

	if show_wood or food or _canteen.visible or show_axe or show_pickaxe or equipped in ["dagger","tin_sword","iron_sword","pistol"] or _swinging_tool == "punch" or _stride.weight > 0.0:
		first_person_rig.fit_sleeve(1, camera.global_position, camera.global_basis)
	if _stride.weight > 0.0:
		first_person_rig.fit_sleeve(0, camera.global_position, camera.global_basis)
	if _instruments.compass.visible:
		_instruments.orient_compass(camera.global_basis, -global_basis.z)
	elif _rod.visible:
		var tilt := -1.21 + _fishing.rod_lift() + idle_y
		_rod.global_basis = camera.global_basis * Basis(Vector3.UP, -0.23) * Basis(Vector3.RIGHT, tilt)
		_fishing.update_line(_rod)

	var handle: Node3D = null
	if show_axe:
		handle = held_axe
	elif show_pickaxe:
		handle = held_pickaxe
	elif equipped in ["dagger","tin_sword","iron_sword","pistol"]:
		handle = _held_weapons[equipped]
		if equipped == "pistol":
			handle.global_basis = camera.global_basis*Basis(Vector3.UP,.12)*Basis(Vector3.RIGHT,.055+(_recoil*.32 if _swinging_tool == equipped else 0.0))
		elif equipped != "dagger":
			var timing: Vector3 = WEAPON_SWINGS[equipped]
			var t := _tool_swing_elapsed if _swinging_tool == equipped else 0.0
			var cut := smoothstep(timing.y,timing.z+.09,t)
			var weight := smoothstep(0,timing.y,t)*(1-smoothstep(timing.z+.11,timing.x,t))
			var angle := lerpf(-.88,-.24-1.63*cut,weight)
			handle.global_basis = camera.global_basis*Basis(Vector3.UP,lerpf(.08,-.54+1.45*cut,weight))*Basis(Vector3.RIGHT,angle)
	elif _rod.visible:
		handle = _rod
	first_person_rig.flex_digits(handle, show_wood or _canteen.visible or (_held_fruit.visible and food), grip_angle)


# Start aligned to the camera. Once turned, keep the chosen direction in
# support space even if the player walks around the preview or the raft turns.
func _fixture_yaw(item: String, support: Node3D) -> float:
	if item == _turned_item:
		return _turned_yaw
	return snappedf(global_rotation.y - support.global_rotation.y, PI * 0.5)


func _turn_fixture(clockwise: bool) -> bool:
	var item := _get_equipped_item()
	if not PLACEABLE_SIZES.has(item) or item == "deck_tile":
		return false
	_update_placement_preview()
	if not placement_preview.visible:
		return false
	_turned_item = item
	var delta := -PI * 0.5 if clockwise else PI * 0.5
	_turned_yaw = wrapf(_placement_local_yaw + delta, -PI, PI)
	_update_placement_preview()
	return true


func _pickup_target() -> StaticBody3D:
	var target := interaction_ray.get_collider() as StaticBody3D
	if not target or not target.has_meta("item_id") or target.is_queued_for_deletion() or is_swimming or is_head_underwater:
		return null
	var support := target.get_parent()
	if support is BasePiece:
		if support.kind != "floor" or support.is_queued_for_deletion():
			return null
	elif not raft or support != raft.placed_structures or not raft.is_player_on_deck(self):
		return null
	if target is StorageChest:
		return target if _container_in_sight(target) else null
	if camera.global_position.distance_squared_to(interaction_ray.get_collision_point()) > TOOL_REACH * TOOL_REACH:
		return null
	return target


func _pickup_fixture() -> void:
	if not _swinging_tool.is_empty():
		return
	# Unlike E, never use proximity fallback to decide what to remove.
	interaction_ray.force_raycast_update()
	var target := _pickup_target()
	if not target:
		_show_feedback("Mire de perto em um móvel colocado por você.")
		return
	building.cancel()
	var item: String = target.get_meta("item_id")
	_current_interactable = null
	Furniture.pack(target, self)
	var slot := hotbar.find(item)
	if slot >= 0:
		_select_hotbar_slot(slot)
		_show_feedback(Catalog.ITEMS[item].name + " em mãos.")
	else:
		_refresh_items()
		_show_feedback(Catalog.ITEMS[item].name + " na mochila.")
	_update_placement_preview()
	_update_interaction_target()


func _update_placement_preview() -> void:
	placement_preview.hide()
	_placement_valid = false
	var item: String = _get_equipped_item()
	_placement_floor = null
	_placement_reason = ""
	if not _meal.item.is_empty() or not PLACEABLE_SIZES.has(item) or _is_any_menu_open() or is_boarding or _at_helm:
		return
	if not raft or not raft.is_player_on_deck(self):
		if item != "deck_tile" and not is_swimming and not is_head_underwater and is_on_floor():
			_preview_on_foundation(item)
		return

	if item == "deck_tile" and (raft.tier or raft.module_count() >= raft.Plans.EXTRA_LIMIT):
		_placement_reason = "Limite de módulos atingido. Abra a aba Estaleiro."
		return
	var support_y: float = raft.Plans.HOLD_Y if raft.in_hold(self) else raft.deck_height()
	var deck := Plane(raft.global_basis.y, raft.to_global(Vector3.UP * support_y))
	var hit: Variant = deck.intersects_ray(camera.global_position, -camera.global_basis.z)
	if not hit is Vector3 or camera.global_position.distance_squared_to(hit) > 5.2 * 5.2:
		return

	var dimensions: Vector3 = PLACEABLE_SIZES[item]
	_placement_local_pos = raft.to_local(hit)
	_placement_local_pos.y = support_y
	if item == "deck_tile":
		_placement_cell = raft.deck_cell_at(_placement_local_pos)
		_placement_local_pos = raft.tile_center(_placement_cell)
		_placement_local_yaw = 0.0
		_placement_valid = raft.can_add_deck_tile(_placement_cell)
	else:
		_placement_local_yaw = _fixture_yaw(item, raft)
		var footprint := Furniture.footprint(item, _placement_local_yaw)
		_placement_local_pos = raft.fit_deck_position(_placement_local_pos, footprint)
		var local_foot: Vector3 = raft.to_local(global_position)
		var area := Rect2(Vector2(_placement_local_pos.x, _placement_local_pos.z) - footprint * 0.5, footprint)
		_placement_valid = not area.grow(0.30).has_point(Vector2(local_foot.x, local_foot.z)) \
			and raft.is_valid_structure_placement(_placement_local_pos, footprint)

	placement_preview.global_position = raft.to_global(_placement_local_pos)
	placement_preview.global_rotation = Vector3(0, raft.rotation.y + _placement_local_yaw, 0)
	placement_preview.display(item, _placement_valid, dimensions.x)


func _preview_on_foundation(item: String) -> void:
	interaction_ray.force_raycast_update()
	var hit := interaction_ray.get_collider() as Node3D
	if not hit or hit.is_queued_for_deletion():
		return
	var support := hit as BasePiece
	if hit.has_meta("item_id"):
		support = hit.get_parent() as BasePiece
	if not support or support.kind != "floor" or support.is_queued_for_deletion():
		return
	if hit == support and interaction_ray.get_collision_normal().y < 0.9:
		return
	_placement_floor = support
	_placement_local_yaw = _fixture_yaw(item, support)
	var footprint := Furniture.footprint(item, _placement_local_yaw)
	var aim := support.to_local(interaction_ray.get_collision_point())
	_placement_local_pos = building.fit_fixture(aim, footprint)
	_placement_reason = "Espaço ocupado" if hit != support else building.fixture_obstacle(support, _placement_local_pos, footprint)
	_placement_valid = _placement_reason.is_empty()
	placement_preview.global_transform = support.global_transform * Transform3D(Basis(Vector3.UP, _placement_local_yaw), _placement_local_pos)
	placement_preview.display(item, _placement_valid, PLACEABLE_SIZES[item].x)


func _try_place_equipped_item(item: String) -> void:
	if item != _get_equipped_item() or not PLACEABLE_SIZES.has(item):
		return
	_update_placement_preview()
	if not _placement_valid:
		var hint := "Mire numa borda livre do convés." if item == "deck_tile" else "Mire no convés ou em uma fundação livre."
		_show_feedback(hint if _placement_reason.is_empty() else _placement_reason)
		return

	if item == "deck_tile":
		if not raft.add_deck_tile(_placement_cell):
			return
	else:
		var fixture := build_fixture(item, _placement_local_pos, _placement_local_yaw, _placement_floor)
		if not fixture:
			return
		packed.unpack(item, fixture)

	_remove_item(item, 1)
	_update_placement_preview()


func build_fixture(item: String, at: Vector3, yaw: float, support: BasePiece = null) -> Node3D:
	var parent: Node3D = support if support else raft.placed_structures
	return Furniture.attach(parent, item, at, yaw)


func use_raft_mast(mast: RaftMast) -> void:
	if not raft or raft.mast != mast or not raft.is_player_on_deck(self) or raft.in_hold(self):
		return
	if mast.repaired and raft.moored_at:
		_show_feedback("Solte as amarras no píer antes de abrir a vela.")
	elif mast.repaired:
		mast.toggle_sail()
	elif int(inventory.get("wood", 0)) < RaftMast.REPAIR_COST:
		_show_feedback("São necessárias %d madeiras para consertar o mastro." % RaftMast.REPAIR_COST)
	elif mast.repair():
		_remove_item("wood", RaftMast.REPAIR_COST)
		_show_feedback("Mastro consertado. Use [E] para abrir a vela.")


func _try_install_equipped_helm() -> void:
	if not _aiming_at_helm_mount():
		_show_feedback("Afaste-se um passo e mire no suporte de madeira à direita da popa.")
		return
	if raft.helm.install():
		_remove_item("helm", 1)
		_show_feedback("Fique entre a roda e a popa. Use [E] para assumir o timão.")


func _aimed_fruit() -> FruitTarget:
	var fruit := fruit_ray.get_collider() as FruitTarget
	if not fruit or fruit.collision_layer == 0:
		return null
	# Coconuts hang higher than the other two crops.
	if fruit.item != "coconut" and camera.global_position.distance_to(fruit_ray.get_collision_point()) > 3.8:
		return null
	return fruit


# Check the first solid surface under the crosshair, including the deck and walls.
func _container_in_sight(target: Node3D) -> bool:
	return is_instance_valid(target) and target.is_visible_in_tree() and not target.is_queued_for_deletion() \
		and not (target.get_parent() is BasePiece and (is_swimming or target.get_parent().is_queued_for_deletion())) \
		and interaction_ray.get_collider() == target \
		and camera.global_position.distance_squared_to(interaction_ray.get_collision_point()) <= CONTAINER_REACH * CONTAINER_REACH


func can_access_container(target: Node3D) -> bool:
	# The mouse or the raft may have moved since the last physics tick.
	interaction_ray.force_raycast_update()
	return _container_in_sight(target)


func _update_interaction_target() -> void:
	var message := _find_interaction()
	if not message.is_empty() and not _igniting_fire:
		var equipped := _get_equipped_item()
		if equipped == LandBuilder.HAMMER and _pickup_target():
			message += "   ·   [R] Recolher"
		elif placement_preview.visible and equipped != "deck_tile":
			message += "   ·   [Roda ↑/↓] Girar"
	interaction_label.text = ControlBindings.prompt(message)


func _find_interaction() -> String:
	_current_interactable = null

	if _is_any_menu_open() or is_boarding or _at_helm or not _meal.item.is_empty():
		return ""
	if _fishing.phase != LineFishing.Phase.IDLE:
		return _fishing.prompt()
	if _get_equipped_item() == "helm" and _aiming_at_helm_mount():
		return "[Clique Esquerdo] Instalar o leme e o timão"

	var equipped: String = _get_equipped_item()
	if not building.mode.is_empty():
		return building.prompt
	if equipped == LandBuilder.HAMMER:
		var target := HammerWork.aimed(self)
		if target:
			if target is BasePiece:
				_current_interactable = target
			return HammerWork.prompt(target)
	# A second copy in the hotbar must not take E away from the placed object.
	var aimed := interaction_ray.get_collider() as Node
	if aimed is ShipwreckRaft.Ship.Passage and raft.is_player_on_deck(self) and aimed.below == raft.in_hold(self):
		_current_interactable = aimed
		return aimed.get_interaction_prompt()
	if aimed is VillageBed or aimed is VillagePier or aimed is Merchant or aimed is Bank:
		_current_interactable = aimed
		return aimed.prompt(self)
	var using_fixture := is_instance_valid(_placement_floor) and aimed and aimed.get_parent() == _placement_floor
	if PLACEABLE_SIZES.has(equipped) and placement_preview.visible and not using_fixture:
		if is_instance_valid(_placement_floor):
			return "[Clique Esq.] Posicionar na fundação" if _placement_valid else _placement_reason
		if _placement_valid:
			return "[Clique Esq.] Encaixar módulo" if equipped == "deck_tile" else "[Clique Esq.] Posicionar no convés"
		return "Escolha uma peça livre junto ao convés" if equipped == "deck_tile" else "Espaço indisponível no convés"
	if _igniting_fire:
		return "Acendendo a fogueira…"

	_current_interactable = _aimed_fruit()
	if _current_interactable:
		return _current_interactable.get_interaction_prompt()
	if interaction_ray and interaction_ray.is_colliding():
		var col: Object = interaction_ray.get_collider()
		if col is BasePiece and not col.is_queued_for_deletion():
			_current_interactable = col
			return col.get_interaction_prompt()
		if (col is RaftCampfire or col is Furnace) and (is_head_underwater or camera.global_position.y <= col.global_position.y):
			col = null
		if col is Node and not col.is_queued_for_deletion() and (col.is_in_group("interactable") or col.is_in_group("island_resource") or col.is_in_group("marine_deposit")):
			if not col.is_in_group("loot_container") or _container_in_sight(col):
				_current_interactable = col as Node

	# Fallback de proximidade para facilitar pegar madeiras nas ondas e peixes em movimento
	if not _current_interactable:
		var cam_pos: Vector3 = camera.global_position
		var cam_forward: Vector3 = -camera.global_transform.basis.z
		var best_score: float = 0.62
		for item in get_tree().get_nodes_in_group("interactable"):
			if raft and raft.tier and (raft.in_hold(self) or raft.is_ancestor_of(item)):
				continue
			if item is Furnace or item.is_in_group("loot_container") or item.get_parent() is BasePiece:
				continue
			if item is RaftCampfire and (is_head_underwater or cam_pos.y <= item.global_position.y):
				continue
			if item is Node3D and not item.is_queued_for_deletion():
				var max_dist: float = 3.8 if item.is_in_group("fish") else 3.4
				var dist: float = cam_pos.distance_to(item.global_position)
				if dist <= max_dist:
					var dir_to: Vector3 = (item.global_position - cam_pos).normalized()
					var dot_val: float = cam_forward.dot(dir_to)
					if dot_val > best_score:
						best_score = dot_val
						_current_interactable = item

	var tool_target: Node = _get_tool_target(equipped) if TOOL_SWINGS.has(Catalog.kind(equipped)) else null
	if tool_target:
		if tool_target is StorageChest and tool_target != _current_interactable:
			return "[Clique Esq.] Quebrar baú"
		return tool_target.get_tool_prompt()
	elif raft and raft.moored_at and (_current_interactable == raft.helm or (_current_interactable == raft.mast and raft.mast.repaired)):
		return "Solte as amarras no píer para navegar"
	elif raft and _current_interactable == raft.helm and not _can_use_helm():
		return "Fique entre a roda e a popa, olhando para a proa"
	elif _current_interactable is RaftCampfire or _current_interactable is Furnace:
		return _current_interactable.get_interaction_prompt(equipped)
	elif _current_interactable and _current_interactable.has_method("get_interaction_prompt"):
		return _current_interactable.get_interaction_prompt()
	elif Catalog.SEEDS.has(equipped):
		return "[Clique Esq.] Plantar em solo livre"
	elif MealMotion.edible(equipped):
		return "[Clique Esq. / F] Comer " + _food_label(equipped)
	elif equipped.is_empty() and _get_aimed_shark():
		return "[Clique Esq.] Socar tubarão"
	else:
		return ""


func _food_label(id: String) -> String:
	if id == "shark_meat":
		return "carne crua"
	if id == "cooked_shark_meat":
		return "carne assada"
	return Catalog.ITEMS[id].name.to_lower()


func _get_aimed_shark() -> GreatWhiteShark:
	var target := punch_ray.get_collider() as Area3D
	return target.get_parent() as GreatWhiteShark if target else null


## ==========================================
## INVENTÁRIO, HOTBAR E CRAFT
## ==========================================

func add_wood(amount: int) -> void:
	# Sem exibir mensagem de total coletado na tela, conforme solicitado
	_add_item("wood", amount)


func receive_resources(resources: Dictionary, feedback: String) -> void:
	for item_id: String in resources:
		_credit_pickup(item_id, int(resources[item_id]))
	if not resources.is_empty():
		_refresh_items()
	_show_feedback(feedback)


func add_fish(amount: int) -> void:
	_add_item("fish", amount)
	_show_feedback("Peixe coletado!")


func _consume_food(item: String) -> void:
	if not MealMotion.edible(item) or inventory.get(item, 0) < 1 or not _meal.item.is_empty():
		return
	if _igniting_fire or is_boarding or _at_helm or is_dead or get_tree().paused or not _swinging_tool.is_empty():
		return
	if inventory_menu.visible:
		_close_all_submenus()
	_meal.start(item)


func _finish_bite(item: String) -> void:
	if Catalog.SEAFOOD.has(item) and inventory.get(item, 0) > 0:
		var portion: Dictionary = Catalog.SEAFOOD[item]
		_remove_item(item, 1)
		hunger = minf(max_hunger, hunger + portion.hunger)
		thirst = minf(max_thirst, thirst + portion.thirst)
		health = minf(max_health, health + portion.health)
		_update_hud()
		_show_feedback("Você comeu %s. (+%d de saciedade)" % [Catalog.ITEMS[item].name.to_lower(), int(portion.hunger)])
	elif Catalog.FRUITS.has(item) and inventory.get(item, 0) > 0:
		var fruit: Dictionary = Catalog.FRUITS[item]
		_debit_item(item, 1)
		hunger = minf(max_hunger, hunger + fruit.hunger)
		thirst = minf(max_thirst, thirst + fruit.thirst)
		inventory[fruit.seed] += 1
		_refresh_items()
		_show_feedback("Você comeu %s. +1 %s" % [
			Catalog.ITEMS[item].name.to_lower(), Catalog.ITEMS[fruit.seed].name.to_lower()])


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


func _change_canteen(before: String, after: String) -> void:
	_debit_item(before, 1)
	_credit_pickup(after, 1, selected_hotbar_slot)
	_refresh_items()


func drink_canteen() -> void:
	if int(inventory.get("canteen", 0)) <= 0:
		return
	_change_canteen("canteen", "empty_canteen")
	thirst = minf(max_thirst, thirst + max_thirst * WATER_THIRST_RESTORE / 100.0)
	health = minf(max_health, health + max_health * 0.05)
	_equip_dip = 1.0
	_update_hud()
	_show_feedback("Bebeu água do cantil (+%d%% Sede, +5%% Vida)" % int(WATER_THIRST_RESTORE))


func _drink_seawater() -> void:
	thirst = maxf(0.0, thirst - sea_water_thirst_penalty)
	take_damage(WATER_SEA_DAMAGE, "Água salgada")
	if not is_dead:
		_show_feedback("Água salgada! Você perdeu vida e ficou com mais sede.")


func _wear_tool(id: String) -> void:
	if inventory.get(id, 0) <= 0 or Catalog.durability(id) == 0:
		return
	if wear.use_once(id):
		_debit_item(id, 1)
		_show_feedback("%s quebrou." % Catalog.ITEMS[id].name)
		_refresh_items()
	else:
		inventory_menu.update_condition(id, inventory[id], wear)


func _on_fish_caught() -> void:
	_wear_tool("fishing_rod")
	_add_item("fish", 1)
	_show_feedback("Você pescou um peixe!")
	_equip_dip = 1.0


# The inventory holds quantities for crafting, saves and chests. Each stack is
# displayed in exactly one place in the backpack screen.
func _credit_pickup(item_id: String, amount: int, preferred_slot := -1) -> void:
	if amount <= 0 or not Catalog.ITEMS.has(item_id):
		return
	if item_id == "gold" and inventory.gold + amount > Market.MAX_CASH:
		var overflow: int = inventory.gold + amount - Market.MAX_CASH
		drop_loot({"gold": overflow})
		amount -= overflow
		if amount == 0:
			return
	inventory[item_id] += amount
	if item_id in hotbar:
		return
	var slot := preferred_slot
	if slot < 0 or slot >= hotbar.size() or not hotbar[slot].is_empty():
		slot = hotbar.find("")
	if slot >= 0:
		hotbar[slot] = item_id


func _add_item(item_id: String, amount: int) -> void:
	_credit_pickup(item_id, amount)
	_refresh_items()


func _remove_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	_debit_item(item_id, amount)
	_refresh_items()


func _debit_item(item_id: String, amount: int) -> void:
	wear.remove(item_id, amount)
	packed.remove(item_id, amount)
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
		building.cancel()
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
	building.cancel()
	_cancel_sprint()
	_fishing.cancel()
	_swinging_tool = ""
	chest_menu.visible = false
	inventory_menu.visible = true
	_refresh_items()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _refresh_items() -> void:
	if _turned_item != _get_equipped_item():
		_turned_item = ""
	if _get_equipped_item() != "fishing_rod":
		_fishing.cancel()
	inventory_menu.wallet.set_balance(gold, "Banco  ")
	inventory_menu.refresh(inventory, hotbar, selected_hotbar_slot, _installed_upgrades(), knows_distiller, wear)
	if chest_menu.visible:
		_refresh_chest_ui()
	_update_hud()


func _installed_upgrades() -> Array[String]:
	return raft.installed_upgrades() if raft else []


func _consume_inventory_item(item_id: String) -> void:
	if inventory_menu.visible:
		_consume_food(item_id)


func can_make_module() -> bool:
	return raft and not raft.tier and raft.module_count() + inventory.get("deck_tile",0) < raft.Plans.EXTRA_LIMIT


func _craft_item(item_id: String) -> void:
	if item_id == "deck_tile" and not can_make_module():
		return
	if not inventory_menu.visible or not Catalog.can_craft(item_id, inventory, _installed_upgrades(), knows_distiller):
		return
	var ingredients: Dictionary = Catalog.RECIPES[item_id]
	for ingredient: String in ingredients:
		_debit_item(ingredient, int(ingredients[ingredient]))
	_add_item(item_id, 1)
	inventory_menu.show_crafted_feedback()


## ==========================================
## BAÚ DE ARMAZENAMENTO
## ==========================================

func drop_loot(goods: Dictionary) -> void:
	var start := camera.global_position
	var end := start - camera.global_basis.z.slide(Vector3.UP).normalized()*.95
	var ray := PhysicsRayQueryParameters3D.create(start,end,1,[get_rid()])
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	if hit:
		end = start.lerp(hit.position,.68)
	ray.from = end
	ray.to = end - Vector3.UP*3
	hit = space.intersect_ray(ray)
	var point: Vector3 = hit.position if hit else end-Vector3.UP*.35
	var support := get_tree().current_scene as Node3D
	if hit and (hit.collider == raft or raft.is_ancestor_of(hit.collider)):
		support = raft
	elif point.y < water_level:
		point.y = water_level
	Loot.spawn(support,point,goods)


func _drop_coins(count: int) -> void:
	if inventory_menu.visible and not is_dead and count > 0 and count <= mini(Catalog.COIN_STACK,inventory.gold):
		drop_loot({"gold":count})
		_remove_item("gold",count)


func open_trade(seller: Node3D) -> void:
	if not (seller is Merchant or seller is Bank) or _is_any_menu_open() or not is_instance_valid(seller) or not _meal.item.is_empty() or _igniting_fire:
		return
	interaction_ray.force_raycast_update()
	if not seller.reachable(self):
		return
	_cancel_sprint()
	_fishing.cancel()
	_swinging_tool = ""
	placement_preview.hide()
	paddle_holder.stow()
	first_person_rig.hide()
	if seller is Bank:
		trade_menu.open_bank(self,seller)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	# A separate camera leaves the player's view and interaction ray untouched.
	_trade_view = Camera3D.new()
	seller.add_child(_trade_view)
	_trade_view.fov = 41
	_trade_view.look_at_from_position(seller.to_global(Vector3(0,1.58,2.05)),seller.to_global(Vector3(.54,1.4,0)))
	_trade_view.make_current()
	trade_menu.open(self,seller)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _trade(id: String, buying: bool, amount: int) -> void:
	if not trade_menu.visible or get_tree().paused:
		return
	var seller := trade_menu.merchant
	interaction_ray.force_raycast_update()
	if not is_instance_valid(seller) or not seller.reachable(self):
		_close_all_submenus()
		return
	if seller is Bank:
		if id == "gold" and Market.bank(self,buying,amount):
			trade_menu.bank_receipt(buying,amount)
		return
	var before := Market.funds(self)
	if Market.exchange(self,seller.smith,buying,id,amount):
		trade_menu.receipt(Market.funds(self)-before)


func _end_trade() -> void:
	if not trade_menu.visible:
		return
	trade_menu.dismiss()
	if is_instance_valid(_trade_view):
		_trade_view.queue_free()
	camera.make_current()
	first_person_rig.show()


func open_chest_ui(chest: StorageChest) -> void:
	if not can_access_container(chest):
		return
	_cancel_sprint()
	_swinging_tool = ""
	_active_chest = chest
	inventory_menu.visible = false
	var title := chest.get_display_name()
	if chest.is_in_group("distiller_plan") and not knows_distiller:
		knows_distiller = true
		title = "Projeto descoberto · Destilador de bordo"
	chest_menu.open(title)
	_refresh_chest_ui()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _refresh_chest_ui() -> void:
	if not is_instance_valid(_active_chest):
		return
	chest_menu.refresh(inventory, _active_chest.contents(), _active_chest.used_capacity(), _active_chest.max_capacity, wear, _active_chest.wear, _active_chest.is_in_group("pirate_chest"))


func _transfer_chest_item(item_id: String, deposit: bool, whole_stack: bool) -> void:
	if not chest_menu.visible or not is_instance_valid(_active_chest) or not Catalog.ITEMS.has(item_id):
		return
	if not can_access_container(_active_chest):
		_close_all_submenus()
		return
	if deposit:
		if _active_chest.is_in_group("pirate_chest"):
			return
		var owned: int = int(inventory.get(item_id, 0))
		var amount: int = owned if whole_stack else mini(owned, 1)
		var before := _active_chest.item_count(item_id)
		amount = mini(amount, _active_chest.space_for(item_id))
		if item_id == "gold" and whole_stack:
			amount = mini(amount,chest_menu.stack_size(true))
		if not packed.can_store(item_id, amount):
			chest_menu.show_transfer_hint("Esvazie o baú recolhido antes de guardá-lo em outro baú.")
			return
		var moved := _active_chest.store(item_id, amount)
		packed.copy_to(_active_chest.packed, item_id, moved)
		_active_chest.wear.append(item_id, before, wear.first(item_id, moved))
		_remove_item(item_id, moved)
	else:
		var amount: int = _active_chest.item_count(item_id) if whole_stack else 1
		if item_id == "gold":
			amount = mini(amount,Market.MAX_CASH-inventory.gold)
			if whole_stack:
				amount = mini(amount,chest_menu.stack_size(false))
			if amount <= 0:
				chest_menu.show_transfer_hint("Deposite moedas no Banco para liberar espaço.")
				return
		_active_chest.packed.copy_to(packed, item_id, amount)
		wear.append(item_id, inventory[item_id], _active_chest.wear.first(item_id, amount))
		_add_item(item_id, _active_chest.withdraw(item_id, amount))


## ==========================================
## PAUSE E OPÇÕES
## ==========================================

func _close_all_submenus() -> void:
	# Release the viewport's hover and tooltip before recapturing the pointer.
	var viewport := get_viewport()
	var hovered := viewport.gui_get_hovered_control() != null
	if hovered:
		viewport.notify_mouse_exited()
	building.cancel()
	_end_trade()
	sea_chart.hide()
	inventory_menu.visible = false
	chest_menu.visible = false
	_active_chest = null
	if hovered:
		viewport.notify_mouse_entered()
	if not pause_menu.visible:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _open_pause_menu() -> void:
	_end_trade()
	building.cancel()
	_cancel_sprint()
	sea_chart.hide()
	_pause_phase = 0.0
	inventory_menu.visible = false
	chest_menu.visible = false
	pause_main_buttons.visible = true
	leave_box.hide()
	pause_options_box.visible = false
	pause_menu.visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _resume_game() -> void:
	_cancel_sprint()
	_set_pause_sway(Vector3.ZERO)
	pause_menu.visible = false
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _open_options() -> void:
	pause_main_buttons.visible = false
	pause_options_box.visible = true


func _close_options() -> void:
	pause_options_box.hide()
	leave_box.hide()
	pause_main_buttons.show()
	pause_options_box.fit_panel()


func _apply_general(sensitivity: float, fov: float, preset: int) -> void:
	mouse_sensitivity = sensitivity
	camera.fov = fov
	const SCALES: Array[float] = [1.0, 0.75, 0.60]
	get_viewport().scaling_3d_scale = SCALES[preset]
	if day_night:
		day_night.shadows_enabled = preset != 2
		day_night.advance(0.0)


func _confirm_leave(close_game: bool) -> void:
	_closing_game = close_game
	leave_box.get_node("Question").text = "Fechar o jogo?" if close_game else "Voltar ao menu principal?"
	leave_box.get_node("Warning").text = "Você perderá todo o progresso que ainda não salvou."
	leave_box.get_node("Accept").text = "Fechar o jogo" if close_game else "Voltar ao menu"
	pause_main_buttons.hide()
	leave_box.show()
	leave_box.get_node("Cancel").grab_focus()
	pause_options_box.fit_panel()


func _leave_game() -> void:
	if _closing_game:
		get_tree().quit()
	elif VoyageFlow.main_menu(get_tree(), get_tree().current_scene.voyages.root) != OK:
		leave_box.get_node("Warning").text = "Não foi possível abrir o menu. Sua partida continua pausada."


func _is_any_menu_open() -> bool:
	return pause_menu.visible or inventory_menu.visible or trade_menu.visible or chest_menu.visible or sea_chart.visible or building.menu.visible or is_dead


func _show_feedback(msg: String) -> void:
	if feedback_label:
		feedback_label.text = ControlBindings.prompt(msg)
		_feedback_timer = 3.2


func take_damage(amount: float, reason: String, knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	last_death_reason = reason
	hud.flash(0.68)
	if knockback != Vector3.ZERO:
		_jolt = 1.0
		velocity += knockback
	_show_feedback("Perigo: %s (-%d%% Vida)" % [reason, int(round(amount))])
	_update_hud()
	if health <= 0.0:
		_trigger_death(reason)


func _trigger_death(reason: String) -> void:
	if is_dead:
		return
	_cancel_sprint()
	is_dead = true
	if inventory.gold > 0:
		drop_loot({"gold":inventory.gold})
		_remove_item("gold",inventory.gold)
	_meal.start("")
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
	stance.set_amount(0.0)
	_poison_timer = 0.0
	hud.reset()

	wear.stacks.clear()
	packed.stacks.clear()
	_turned_item = ""
	# The non-craftable flask survives only when it was actually carried.
	for key in inventory.keys():
		if key not in Catalog.CANTEENS:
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

	var home := find_home(home_berth)
	if home:
		home.return_player(self)
	elif raft:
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
	var saved_flask := Catalog.CANTEENS.any(func(id): return inventory[id] > 0)
	var place := "na vila" if home else ("no navio" if raft and raft.tier else "na jangada")
	_show_feedback("Você renasceu %s. " % place + ("Só o cantil ficou na mochila." if saved_flask else "Você perdeu o inventário."))


func find_home(id: String) -> VillageBed:
	for bed: VillageBed in get_tree().get_nodes_in_group("village_bed"):
		if bed.berth_id == id:
			return bed
	return null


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

	var exertion := 1.35 if _sprinting() and velocity.length_squared() > 4.0 else 1.0
	hunger = maxf(0.0, hunger - delta * hunger_decay_rate * exertion)
	thirst = maxf(0.0, thirst - delta * thirst_decay_rate * exertion)

	if rain_left > 0.0:
		rain_left = maxf(0.0, rain_left - delta)
	else:
		_rain_timer -= delta
		if _rain_timer <= 0.0:
			_rain_timer = randf_range(180.0, 300.0)
			rain_left = 32.0
			if not is_head_underwater:
				_show_feedback("Chuva! Equipe um cantil vazio para captar água.")
	_rain.emitting = rain_left > 0.0 and not is_head_underwater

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

	$HUD/Crosshair.visible = not _helm_view and not trade_menu.visible and not building.menu.visible and not sea_chart.visible and not pause_menu.visible
	$HUD/HotBarPanel.visible = not _helm_view and not trade_menu.visible and not building.menu.visible and not chest_menu.visible and not sea_chart.visible and not pause_menu.visible
	status_bars.visible = not _is_any_menu_open()
	mode_label.visible = status_bars.visible
	interaction_label.visible = status_bars.visible
	feedback_label.visible = status_bars.visible
	if not status_bars.visible:
		return
	var depth := maxf(0.0, water_level - camera.global_position.y) if is_head_underwater else 0.0
	status_bars.update_stats(health, max_health, oxygen, max_oxygen, hunger, max_hunger, thirst, max_thirst, depth / maxf(swim_speed, 0.1))
	var state_text: String = "MERGULHANDO" if is_head_underwater else ("NADANDO" if is_swimming else "NA JANGADA")
	if is_boarding:
		state_text = "SUBINDO"
	elif _at_helm:
		state_text = "NO TIMÃO"
	elif is_head_underwater:
		state_text += " (%d m)" % roundi(depth)
		if status_bars.ascent_warning:
			state_text += "  ↑ SUBA"
	elif is_on_floor() and not is_swimming and (not raft or not raft.is_player_on_deck(self)):
		state_text = "EM TERRA FIRME"
		for ship in get_tree().get_nodes_in_group("pirate_ship"):
			if ship.global_position.distance_squared_to(global_position) < 36:
				state_text = "NAVIO PIRATA"
				break
	if raft and raft.tier and raft.is_player_on_deck(self) and not _at_helm:
		state_text = "PORÃO" if raft.in_hold(self) else raft.Plans.NAMES[raft.tier].to_upper()
	var equipped: String = "" if is_boarding or _at_helm else _get_equipped_item()
	if stance.amount > 0.5 and not is_swimming:
		state_text += " · AGACHADO"
	var item_hint: String = ""
	if equipped == "paddle":
		if raft and raft.tier:
			item_hint = "  ·  Use o timão para navegar"
		elif raft and not raft.get_rowing_edge(self).is_zero_approx():
			item_hint = "  ·  Segure [Clique Esq.] Remar / [Dir.] Ré"
		else:
			item_hint = "  ·  Vá até um dos lados para remar"
	elif equipped == "deck_tile":
		item_hint = "  ·  Abra o Estaleiro" if raft and (raft.tier or raft.module_count() >= raft.Plans.EXTRA_LIMIT) else "  ·  Mire na água junto a uma borda livre"
	elif PLACEABLE_SIZES.has(equipped):
		item_hint = "  ·  [Clique Esq.] Posicionar no convés ou na fundação"
	elif equipped == "pistol":
		item_hint = "  ·  [Clique Esq.] Disparar  ·  %d cartuchos" % inventory.ammo
	elif equipped in ["dagger","tin_sword","iron_sword"]:
		item_hint = "  ·  [Clique Esq.] Golpear"
	elif equipped == "spear":
		item_hint = "  ·  [Clique Esq.] Estocar / [Dir.] Arremessar"
	elif Catalog.kind(equipped) == "hammer":
		var target := HammerWork.aimed(self)
		if not building.mode.is_empty():
			item_hint = "  ·  [Dir.] Construir  ·  [Esc] Cancelar"
		elif HammerWork.needs_repair(target):
			item_hint = "  ·  Para construir, mire fora da peça e use [Dir.]"
		elif target:
			item_hint = "  ·  Martelo de cobre"
		else:
			item_hint = "  ·  [Dir.] Construir  ·  [R] Recolher mobília  ·  [Clique Esq.] Golpear"
	elif Catalog.kind(equipped) == "axe":
		item_hint = "  ·  [Clique Esq.] Usar machado"
	elif Catalog.kind(equipped) == "pickaxe":
		item_hint = "  ·  [Clique Esq.] Usar picareta"
	elif equipped == "helm":
		item_hint = "  ·  Mire no suporte de madeira à direita, perto da popa"
	elif Catalog.SEEDS.has(equipped):
		item_hint = "  ·  [Clique Esq.] Plantar"
	elif Catalog.FRUITS.has(equipped):
		item_hint = "  ·  [F] Comer fruta"
	elif Catalog.SEAFOOD.has(equipped):
		item_hint = "  ·  [Clique Esq. / F] Comer " + _food_label(equipped)
	elif equipped == "canteen":
		item_hint = "  ·  [G] Beber água"
	elif equipped == "empty_canteen":
		item_hint = "  ·  [G] Captar chuva" if rain_left > 0 and not is_head_underwater else "  ·  [G] Encher no mar ou na chuva"
	elif equipped == "salt_canteen":
		item_hint = "  ·  [E] Destilar na fogueira   [G] Esvaziar"
	elif equipped == "distiller":
		item_hint = "  ·  [E] Instalar na fogueira"
	elif equipped == "fishing_rod" and not is_head_underwater:
		item_hint = "  ·  [G] Lançar a linha" if _fishing.phase == LineFishing.Phase.IDLE else ""

	if _at_helm:
		item_hint = "  ·  [A/D] Virar   [Mouse] Olhar   [Roda] Zoom   [E] Soltar   [T] Ver horas   [M] Mapa"
		if raft.tier:
			item_hint = "  ·  [W] Abrir velas   [S] Recolher / segure para ré   [A/D] Virar   [Mouse] Olhar   [Roda] Zoom   [E] Soltar"
	elif is_boarding or _igniting_fire or not _meal.item.is_empty() or placement_preview.visible:
		item_hint = ""
	elif item_hint.is_empty():
		item_hint = "  ·  [E] Interagir   [Tab] Inventário   [T] Ver horas   [M] Mapa"
	var caption := state_text + ControlBindings.prompt(item_hint)
	if mode_label.text != caption:
		mode_label.text = caption
