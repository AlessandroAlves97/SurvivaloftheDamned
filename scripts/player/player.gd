extends CharacterBody3D

const STORAGE_CHEST_SCENE := preload("res://scenes/structures/storage_chest.tscn")
const StatusBars := preload("res://scripts/ui/status_bars.gd")
const BubbleParticles := preload("res://scripts/effects/bubbles.gd")
const DayNightCycle := preload("res://scripts/world/day_night_cycle.gd")
const GreatWhiteShark := preload("res://scripts/creatures/great_white_shark.gd")
const Catalog := preload("res://scripts/items/item_catalog.gd")
const InventoryMenu := preload("res://scripts/ui/inventory_menu.gd")
const ChestMenu := preload("res://scripts/ui/chest_menu.gd")
const ShipwreckRaft := preload("res://scripts/structures/shipwreck_raft.gd")
const RaftMast := preload("res://scripts/structures/raft_mast.gd")
const PaddleMotion := preload("res://scripts/player/paddle_motion.gd")
const FirstPersonArms := preload("res://scripts/player/first_person_arms.gd")
const StorageChest := preload("res://scripts/structures/storage_chest.gd")
const FISH_HUNGER_RESTORE: float = 30.0
const WATER_THIRST_RESTORE: float = 40.0
const WATER_SEA_DAMAGE: float = 5.0
const HOTBAR_SIZE: int = 6
const BOARDING_SECONDS: float = 0.90
const AXE_SWING_SECONDS := 0.57
const AXE_CONTACT_SECONDS := 0.29
const AXE_REACH := 3.1

## Define quais itens leves/pequenos podem ser segurados diretamente nas mãos em 1ª pessoa
## (Estruturas pesadas/grandes como o "chest" ficam false e usam preview de posicionamento)
const ITEM_HOLDABLE: Dictionary = {
	"wood": true,
	"axe": true,
	"fish": true,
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
var inventory: Dictionary = {
	"wood": 0,
	"fiber": 0,
	"stone": 0,
	"axe": 0,
	"fish": 0,
	"paddle": 0,
	"chest": 0,
	"water_bottle": 0,
	"fishing_rod": 0,
	"helm": 0
}
var hotbar: Array[String] = ["", "", "", "", "", ""]
var selected_hotbar_slot: int = 0
var held_fish: Node3D = null

var _walk_bob_cycle: float = 0.0
var _swim_stroke_cycle: float = 0.0
var _idle_cycle: float = 0.0
var _equip_dip: float = 0.0
var _axe_swing_elapsed: float = -1.0
var _last_displayed_item: String = "__init__"
var _chest_preview_valid: bool = false
var _chest_preview_local_pos: Vector3 = Vector3.ZERO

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
var _damage_flash_alpha: float = 0.0
var _poison_timer: float = 0.0
var _urchin_check_timer: float = 0.0
var _death_pulse_cycle: float = 0.0
var _damage_overlay: ColorRect = null
var _death_screen: ColorRect = null
var _death_reason_label: Label = null
var _death_prompt_label: Label = null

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
@onready var paddle_holder: PaddleMotion = $Head/Camera3D/PaddleHolder
@onready var raft := get_tree().get_first_node_in_group("raft") as ShipwreckRaft
@onready var chest_preview: MeshInstance3D = $ChestPreview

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
	shark_attack_ray.add_exception(self)
	_ensure_input_actions()
	_build_held_fish_model()
	inventory_menu.setup_hotbar(hotbar_slots_container, HOTBAR_SIZE)
	_build_death_screen_ui()
	_connect_ui_signals()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_refresh_items()


func _build_death_screen_ui() -> void:
	var hud_node := get_node_or_null("HUD") as CanvasLayer
	if not hud_node:
		return

	# Flash vermelho de dano (mordida de tubarão, veneno, sufocamento)
	_damage_overlay = ColorRect.new()
	_damage_overlay.name = "DamageOverlay"
	_damage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_overlay.color = Color(0.82, 0.04, 0.04, 0.0)
	hud_node.add_child(_damage_overlay)

	# Tela de Morte (Death Screen) em tela cheia
	_death_screen = ColorRect.new()
	_death_screen.name = "DeathScreen"
	_death_screen.visible = false
	_death_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.color = Color(0.06, 0.01, 0.02, 0.90)
	hud_node.add_child(_death_screen)

	var center_box := CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_screen.add_child(center_box)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 290)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.11, 0.03, 0.04, 0.96)
	card_style.border_width_left = 2
	card_style.border_width_top = 2
	card_style.border_width_right = 2
	card_style.border_width_bottom = 2
	card_style.border_color = Color(0.85, 0.18, 0.18, 0.9)
	card_style.corner_radius_top_left = 10
	card_style.corner_radius_top_right = 10
	card_style.corner_radius_bottom_right = 10
	card_style.corner_radius_bottom_left = 10
	card.add_theme_stylebox_override("panel", card_style)
	center_box.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_bottom", 28)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	margin.add_child(vbox)

	var title_lbl := Label.new()
	title_lbl.text = "VOCÊ MORREU"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 38)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.22, 0.22, 1.0))
	title_lbl.add_theme_constant_override("outline_size", 6)
	title_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	vbox.add_child(title_lbl)

	_death_reason_label = Label.new()
	_death_reason_label.text = "Causa da morte: Desconhecida"
	_death_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_death_reason_label.add_theme_font_size_override("font_size", 20)
	_death_reason_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55, 1.0))
	vbox.add_child(_death_reason_label)

	var penalty_lbl := Label.new()
	penalty_lbl.text = "Todo o seu inventário foi perdido nas profundezas do oceano."
	penalty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	penalty_lbl.add_theme_font_size_override("font_size", 15)
	penalty_lbl.add_theme_color_override("font_color", Color(0.78, 0.78, 0.82, 0.9))
	vbox.add_child(penalty_lbl)

	_death_prompt_label = Label.new()
	_death_prompt_label.text = "Pressione [ESPAÇO] para renascer"
	_death_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_prompt_label.add_theme_font_size_override("font_size", 22)
	_death_prompt_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	_death_prompt_label.add_theme_constant_override("outline_size", 4)
	_death_prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	vbox.add_child(_death_prompt_label)


func _build_held_fish_model() -> void:
	if not right_hand:
		return
	held_fish = Node3D.new()
	held_fish.name = "HeldFish"
	held_fish.visible = false
	right_hand.add_child(held_fish)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.12, 0.58, 0.86)
	body_mat.metallic = 0.25
	body_mat.roughness = 0.28

	var fin_mat := StandardMaterial3D.new()
	fin_mat.albedo_color = Color(0.98, 0.80, 0.18)
	fin_mat.roughness = 0.35

	var body := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.08
	sph.height = 0.16
	sph.material = body_mat
	body.mesh = sph
	body.scale = Vector3(0.55, 0.85, 1.65)
	held_fish.add_child(body)

	var dorsal := MeshInstance3D.new()
	var d_box := BoxMesh.new()
	d_box.size = Vector3(0.014, 0.065, 0.11)
	d_box.material = fin_mat
	dorsal.mesh = d_box
	dorsal.position = Vector3(0.0, 0.065, 0.01)
	held_fish.add_child(dorsal)

	var tail := MeshInstance3D.new()
	var t_box := BoxMesh.new()
	t_box.size = Vector3(0.014, 0.11, 0.09)
	t_box.material = fin_mat
	tail.mesh = t_box
	tail.position = Vector3(0.0, 0.0, 0.14)
	held_fish.add_child(tail)


func _connect_ui_signals() -> void:
	# Pause Menu
	resume_btn.pressed.connect(_resume_game)
	options_btn.pressed.connect(_open_options)
	quit_btn.pressed.connect(_quit_game)
	back_btn.pressed.connect(_close_options)
	sens_slider.value_changed.connect(_on_sens_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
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
	if event.is_action_pressed("ui_cancel"):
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

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		head.rotate_x(-event.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))

	elif event.is_action_pressed("interact"):
		if raft and raft.helm.installed and _current_interactable == raft.helm and _can_use_helm():
			_at_helm = true
			velocity = Vector3.ZERO
		elif _current_interactable and _current_interactable.has_method("interact"):
			_current_interactable.interact(self)

	elif event.is_action_pressed("eat_item"):
		if _get_equipped_item() == "fish":
			eat_fish()

	elif event.is_action_pressed("drink_water"):
		var eq: String = _get_equipped_item()
		if eq == "water_bottle":
			drink_water_bottle()
		elif eq == "fishing_rod":
			if is_head_underwater:
				_show_feedback("Suba à superfície para pescar.")
			else:
				_try_fish()
		elif eq.is_empty() and is_head_underwater:
			_drink_seawater()

	elif event is InputEventMouseButton and event.pressed:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var eq: String = _get_equipped_item()
			if eq == "chest":
				_try_place_equipped_chest()
			elif eq == "helm":
				_try_install_equipped_helm()
			elif eq == "fish":
				eat_fish()
			elif eq == "axe" and not is_swimming and _axe_swing_elapsed < 0.0:
				_axe_swing_elapsed = 0.0
			elif eq.is_empty():
				shark_attack_ray.force_raycast_update()
				var shark := _get_aimed_shark()
				if shark:
					shark.trigger_player_hunt()
					_equip_dip = 1.0
					_show_feedback("Você provocou um tubarão!")
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if _get_equipped_item() == "fish":
				eat_fish()


func _process(delta: float) -> void:
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0 and feedback_label:
			feedback_label.text = ""

	if _damage_flash_alpha > 0.0:
		_damage_flash_alpha = move_toward(_damage_flash_alpha, 0.0, delta * 1.4)
		if _damage_overlay:
			_damage_overlay.color = Color(0.82, 0.04, 0.04, _damage_flash_alpha)

	if get_tree().paused:
		return

	if is_dead:
		_death_pulse_cycle = wrapf(_death_pulse_cycle + delta * 3.2, 0.0, TAU)
		if _death_prompt_label:
			var pulse: float = 0.65 + (sin(_death_pulse_cycle) * 0.5 + 0.5) * 0.35
			_death_prompt_label.modulate = Color(1.0, 1.0, 1.0, pulse)
		return

	_update_chest_placement_preview()
	_update_interaction_target()
	_animate_first_person_hands(delta)


func _physics_process(delta: float) -> void:
	if get_tree().paused or is_dead:
		return

	_update_water_state()
	_advance_axe_swing(delta)
	if is_boarding:
		_move_through_boarding(delta)
		_update_water_state()
		_process_survival(delta)
		return

	var equipped: String = _get_equipped_item()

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
	if equipped == "paddle":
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
	return bool(ITEM_HOLDABLE.get(item_id, false))


func _advance_axe_swing(delta: float) -> void:
	if _axe_swing_elapsed < 0.0:
		return
	if is_swimming or is_boarding or _at_helm or _is_any_menu_open() or _get_equipped_item() != "axe":
		_axe_swing_elapsed = -1.0
		return
	var previous: float = _axe_swing_elapsed
	_axe_swing_elapsed += delta
	if previous < AXE_CONTACT_SECONDS and _axe_swing_elapsed >= AXE_CONTACT_SECONDS:
		interaction_ray.force_raycast_update()
		var target: Node = _get_axe_target()
		if target:
			target.hit_with_axe(self)
	if _axe_swing_elapsed >= AXE_SWING_SECONDS:
		_axe_swing_elapsed = -1.0


func _get_axe_target() -> Node:
	if is_swimming or not interaction_ray.is_colliding():
		return null
	if camera.global_position.distance_squared_to(interaction_ray.get_collision_point()) > AXE_REACH * AXE_REACH:
		return null
	var candidate := interaction_ray.get_collider() as Node
	if is_instance_valid(candidate) and not candidate.is_queued_for_deletion() and candidate.has_method("can_take_axe_hit") and candidate.can_take_axe_hit():
		return candidate
	return null


func _animate_first_person_hands(delta: float) -> void:
	if is_boarding:
		held_wood.hide()
		held_fish.hide()
		held_axe.hide()
		paddle_holder.stow()
		first_person_rig.climb(raft.to_global(_boarding_route[0]), camera.global_position, global_basis, _boarding_progress)
		return
	var equipped: String = "" if _at_helm else _get_equipped_item()
	var holdable: bool = is_item_holdable(equipped)
	var active_hand_item: String = equipped if holdable else ""

	# Dispara uma leve animação de transição nos braços ao trocar o item exibido
	if active_hand_item != _last_displayed_item:
		_last_displayed_item = active_hand_item
		_equip_dip = 1.0

	_equip_dip = move_toward(_equip_dip, 0.0, delta * 5.0)
	_idle_cycle = wrapf(_idle_cycle + delta * 2.0, 0.0, TAU)

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var total_speed: float = velocity.length()

	# Atualiza visibilidade dos itens leves seguráveis nas mãos
	var show_paddle: bool = (active_hand_item == "paddle") and not is_swimming
	var show_wood: bool = (active_hand_item == "wood")
	var show_fish: bool = (active_hand_item == "fish")
	var show_axe: bool = (active_hand_item == "axe") and not is_swimming
	held_axe.visible = show_axe

	if held_wood:
		held_wood.visible = show_wood
		if show_wood:
			# Posiciona a tábua apoiada na palma e inclinada diagonalmente para cima/frente,
			# ficando claramente visível na tela em uma pegada humana natural
			held_wood.position = Vector3(-0.025, 0.045, -0.055)
			held_wood.rotation_degrees = Vector3(46.0, 14.0, 22.0)
	if held_fish:
		held_fish.visible = show_fish
		if show_fish:
			held_fish.position = Vector3(-0.02, 0.04, -0.065)
			held_fish.rotation_degrees = Vector3(18.0, 28.0, -12.0)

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

			if show_wood or show_fish:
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

			if show_wood or show_fish:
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

		if show_axe:
			var swing: float = maxf(0.0, _axe_swing_elapsed)
			var windup: float = smoothstep(0.0, 0.17, swing) * (1.0 - smoothstep(0.17, 0.29, swing))
			var follow: float = smoothstep(0.17, 0.29, swing) * (1.0 - smoothstep(0.32, AXE_SWING_SECONDS, swing))
			right_target_pos = Vector3(
				0.195 + windup * 0.10 - follow * 0.15,
				-0.27 + idle_y + windup * 0.17 - follow * 0.07,
				-0.34 + windup * 0.09 - follow * 0.16
			)
			right_target_rot = Vector3(
				29.0 + windup * 40.0 - follow * 38.0,
				41.0 + windup * 9.0 + follow * 22.0,
				-13.0 - windup * 12.0 - follow * 25.0
			)
			right_hand_rot = Vector3(windup * 22.0 - follow * 35.0, 10.0, -10.0)
			right_finger_curl = -44.0
		elif show_wood or show_fish:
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
		elif equipped == "chest":
			# Item pesado (Baú): mãos livres dobradas para dentro em postura de posicionamento
			left_target_pos = Vector3(-0.27, -0.27 + idle_y + dip_offset * 0.5, -0.28)
			left_target_rot = Vector3(24.0, -44.0, 14.0)
			left_finger_curl = -8.0

			right_target_pos = Vector3(0.27, -0.27 + idle_y + dip_offset * 0.5, -0.28)
			right_target_rot = Vector3(24.0, 44.0, -14.0)
			right_finger_curl = -8.0
		else:
			# Mãos vazias dobradas naturalmente nos cantos inferiores, com balanço de caminhada
			left_target_pos = Vector3(-0.30, -0.30 + absf(bob_s) * 0.015 + idle_y + dip_offset * 0.4, -0.27 + bob_s * 0.022)
			left_target_rot = Vector3(18.0 + bob_s * 5.5, -48.0 + bob_c * 3.0, 16.0)
			left_finger_curl = -14.0

			right_target_pos = Vector3(0.30, -0.30 + absf(bob_c) * 0.015 + idle_y + dip_offset * 0.4, -0.27 - bob_s * 0.022)
			right_target_rot = Vector3(18.0 - bob_s * 5.5, 48.0 - bob_c * 3.0, -16.0)
			right_finger_curl = -14.0

	left_arm.position = left_arm.position.lerp(left_target_pos, 12.0 * delta)
	left_arm.rotation_degrees = left_arm.rotation_degrees.lerp(left_target_rot, 12.0 * delta)

	right_arm.position = right_arm.position.lerp(right_target_pos, 12.0 * delta)
	right_arm.rotation_degrees = right_arm.rotation_degrees.lerp(right_target_rot, 12.0 * delta)

	if left_hand:
		left_hand.rotation_degrees = left_hand.rotation_degrees.lerp(left_hand_rot, 12.0 * delta)
	if right_hand:
		right_hand.rotation_degrees = right_hand.rotation_degrees.lerp(right_hand_rot, 12.0 * delta)
	if left_fingers:
		left_fingers.rotation_degrees.x = lerpf(left_fingers.rotation_degrees.x, left_finger_curl, 14.0 * delta)
	if right_fingers:
		right_fingers.rotation_degrees.x = lerpf(right_fingers.rotation_degrees.x, right_finger_curl, 14.0 * delta)


func _update_chest_placement_preview() -> void:
	if not chest_preview:
		return

	if _get_equipped_item() != "chest" or is_swimming or _is_any_menu_open():
		chest_preview.visible = false
		_chest_preview_valid = false
		return

	if not raft:
		chest_preview.visible = false
		_chest_preview_valid = false
		return

	# Calcula o ponto no plano do deck do raft onde o jogador está mirando
	var cam_origin: Vector3 = camera.global_position
	var cam_dir: Vector3 = -camera.global_transform.basis.z
	var deck_plane := Plane(raft.global_transform.basis.y, raft.global_position + raft.global_transform.basis.y * 0.2)
	var hit_world: Variant = deck_plane.intersects_ray(cam_origin, cam_dir)

	var target_world: Vector3
	if hit_world is Vector3 and cam_origin.distance_to(hit_world) <= 4.2:
		target_world = hit_world
	else:
		target_world = global_position + (-transform.basis.z * 1.6)

	var local_pos: Vector3 = raft.to_local(target_world)
	local_pos.y = 0.20

	_chest_preview_local_pos = local_pos
	_chest_preview_valid = raft.is_valid_structure_placement(local_pos, 0.48)

	chest_preview.visible = true
	chest_preview.global_position = raft.to_global(local_pos + Vector3(0.0, 0.28, 0.0))
	chest_preview.global_rotation = Vector3(0.0, rotation.y, 0.0)

	var mat := chest_preview.get_active_material(0) as StandardMaterial3D
	if mat:
		if _chest_preview_valid:
			mat.albedo_color = Color(0.2, 0.95, 0.4, 0.48)
		else:
			mat.albedo_color = Color(0.95, 0.22, 0.22, 0.52)


func _try_place_equipped_chest() -> void:
	if _get_equipped_item() != "chest" or int(inventory["chest"]) <= 0:
		return

	if not _chest_preview_valid:
		_show_feedback("Posição inválida! Coloque dentro dos limites livres do raft.")
		return

	if not raft:
		return

	_remove_item("chest", 1)

	var chest_instance := STORAGE_CHEST_SCENE.instantiate() as Node3D
	var container := raft.get_node_or_null("PlacedStructures") as Node3D
	if container:
		container.add_child(chest_instance)
	else:
		raft.add_child(chest_instance)

	chest_instance.position = _chest_preview_local_pos
	chest_instance.rotation.y = rotation.y - raft.rotation.y
	_update_chest_placement_preview()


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
	if _get_equipped_item() == "helm" and _aiming_at_helm_mount():
		interaction_label.text = "[Clique Esquerdo] Instalar o leme e o timão"
		return

	if _get_equipped_item() == "chest" and chest_preview and chest_preview.visible:
		if _chest_preview_valid:
			interaction_label.text = "[Clique Esquerdo] Posicionar Baú no Raft"
		else:
			interaction_label.text = "Fora dos limites do Raft ou local ocupado"
		return

	if interaction_ray and interaction_ray.is_colliding():
		var col: Object = interaction_ray.get_collider()
		if col is Node and (col.is_in_group("interactable") or col.is_in_group("island_resource")):
			_current_interactable = col as Node

	# Fallback de proximidade para facilitar pegar madeiras nas ondas e peixes em movimento
	if not _current_interactable:
		var cam_pos: Vector3 = camera.global_position
		var cam_forward: Vector3 = -camera.global_transform.basis.z
		var best_score: float = 0.62
		for item in get_tree().get_nodes_in_group("interactable"):
			if item is Node3D:
				var max_dist: float = 3.8 if item.is_in_group("fish") else 3.4
				var dist: float = cam_pos.distance_to(item.global_position)
				if dist <= max_dist:
					var dir_to: Vector3 = (item.global_position - cam_pos).normalized()
					var dot_val: float = cam_forward.dot(dir_to)
					if dot_val > best_score:
						best_score = dot_val
						_current_interactable = item

	var axe_target: Node = _get_axe_target() if _get_equipped_item() == "axe" else null
	if axe_target:
		interaction_label.text = axe_target.get_axe_prompt()
	elif raft and _current_interactable == raft.helm and not _can_use_helm():
		interaction_label.text = ""
	elif _current_interactable and _current_interactable.has_method("get_interaction_prompt"):
		interaction_label.text = _current_interactable.get_interaction_prompt()
	elif _get_equipped_item() == "fish":
		interaction_label.text = "[Clique Esquerdo / F] Comer Peixe (+%d%% Fome)" % int(FISH_HUNGER_RESTORE)
	elif _get_equipped_item().is_empty() and _get_aimed_shark():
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


func eat_fish() -> void:
	if int(inventory.get("fish", 0)) <= 0:
		return
	_remove_item("fish", 1)
	hunger = minf(max_hunger, hunger + FISH_HUNGER_RESTORE)
	thirst = minf(max_thirst, thirst + 5.0)
	health = minf(max_health, health + 5.0)
	_equip_dip = 1.0
	_update_hud()
	_show_feedback("Você comeu um Peixe fresco! (+%d%% Fome saciada)" % int(FISH_HUNGER_RESTORE))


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


func _try_fish() -> void:
	var chance: float = 0.40
	if day_night and day_night.is_night:
		chance = 0.55  # À noite os peixes ficam mais ativos perto da superfície
	if randf() < chance:
		_add_item("fish", 1)
		_show_feedback("Pescou um Peixe! (+1)")
	else:
		_show_feedback("Não pegou nada desta vez...")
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
	_axe_swing_elapsed = -1.0
	chest_menu.visible = false
	inventory_menu.visible = true
	_refresh_items()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _refresh_items() -> void:
	inventory_menu.refresh(inventory, hotbar, selected_hotbar_slot, _installed_upgrades())
	if chest_menu.visible:
		_refresh_chest_ui()
	_update_hud()


func _installed_upgrades() -> Array[String]:
	return raft.installed_upgrades() if raft else []


func _consume_inventory_item(item_id: String) -> void:
	if inventory_menu.visible and item_id == "fish":
		eat_fish()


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
	_axe_swing_elapsed = -1.0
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
	_axe_swing_elapsed = -1.0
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
	_damage_flash_alpha = 0.68
	if _damage_overlay:
		_damage_overlay.color = Color(0.82, 0.04, 0.04, _damage_flash_alpha)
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
	is_boarding = false
	_leave_helm()
	health = 0.0
	bubbles.set_submerged(false)
	last_death_reason = reason if reason != "" else "Causa desconhecida"
	velocity = Vector3.ZERO
	paddle_holder.advance_stroke(Vector3.ZERO, 0.0, 0.0, 0.0)
	paddle_holder.stow()
	_close_all_submenus()
	if chest_preview:
		chest_preview.visible = false
	if interaction_label:
		interaction_label.text = ""
	if feedback_label:
		feedback_label.text = ""
	if _death_reason_label:
		_death_reason_label.text = "Causa da morte: %s" % last_death_reason
	if _death_screen:
		_death_screen.visible = true
	_update_hud()


func _respawn_player() -> void:
	if not is_dead:
		return
	is_dead = false
	_poison_timer = 0.0
	_damage_flash_alpha = 0.0
	if _damage_overlay:
		_damage_overlay.color = Color(0.82, 0.04, 0.04, 0.0)
	if _death_screen:
		_death_screen.visible = false

	# Perde TODO o inventário e limpa todos os slots da HotBar ao morrer
	for key in inventory.keys():
		inventory[key] = 0
	for i in range(HOTBAR_SIZE):
		hotbar[i] = ""
	selected_hotbar_slot = 0
	_axe_swing_elapsed = -1.0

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
			_damage_flash_alpha = maxf(_damage_flash_alpha, 0.28)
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
					_damage_flash_alpha = maxf(_damage_flash_alpha, 0.45)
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
	mode_label.visible = not inventory_menu.visible and not chest_menu.visible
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
			item_hint = "  |  Segure [Clique Esq.] Remar / [Dir.] Ré"
		else:
			item_hint = "  |  Vá até um dos lados para remar"
	elif equipped == "chest":
		item_hint = "  |  [Clique Esq.] Posicionar Baú"
	elif equipped == "axe" and not is_swimming:
		item_hint = "  |  [Clique Esq.] Usar machado"
	elif equipped == "helm":
		item_hint = "  |  Mire na popa para instalar o timão"
	elif equipped == "fish":
		item_hint = "  |  [Clique Esq. / F] Comer Peixe (+%d%% Fome)" % int(FISH_HUNGER_RESTORE)
	elif equipped == "water_bottle":
		item_hint = "  |  [G] Beber água"
	elif equipped == "fishing_rod" and not is_head_underwater:
		item_hint = "  |  [G] Pescar"

	mode_label.text = "Estado: %s  |  [E] Interagir  |  [Tab/I] Inventário & Craft  |  [1-6] HotBar%s" % [state_text, item_hint]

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
