extends SceneTree

const Flow := preload("res://scripts/world/voyage_flow.gd")
const Slots := preload("res://scripts/world/voyage_slots.gd")
const Plans := preload("res://scripts/structures/ship_plans.gd")
var folder := "user://test_helm_camera_%d" % Time.get_ticks_usec()
var checks := 0
var failures := 0
var last_distance := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _wheel(button: MouseButton, factor := 1.0) -> void:
	var event := InputEventMouseButton.new()
	event.position = root.get_visible_rect().get_center()
	event.button_index = button
	event.factor = factor
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func _test_zoom(view, stern: Vector3) -> void:
	var start: float = view.arm.spring_length
	var initial_z: float = view.eye.position.z
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(view.distance_scale < 1.0 and is_equal_approx(view.arm.spring_length, start), "aproximar sem salto")
	for i in 16:
		await physics_frame
	_check(view.arm.spring_length < start and view.arm.spring_length > start * view.distance_scale, "aproximação gradual")
	_wheel(MOUSE_BUTTON_WHEEL_UP, 30.0)
	_check(is_equal_approx(view.distance_scale, view.MIN_SCALE), "limite de aproximação")
	for i in 26:
		await physics_frame
	_check(view.eye.position.z < initial_z and view.eye.is_position_in_frustum(stern), "popa visível na aproximação máxima")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN, (1.0 - view.MIN_SCALE) / view.ZOOM_STEP)
	_check(is_equal_approx(view.distance_scale, 1.0), "rodinha para baixo afasta")
	for i in 40:
		await physics_frame
	_check(absf(view.eye.position.z - initial_z) < .02, "retornar à distância inicial")


func _steer(tier: int) -> void:
	var p = current_scene.player
	var r = p.raft
	if tier > 0:
		r.fit_hull(tier)
	p.global_position = r.helm.to_global(r.helm.PILOT_OFFSET) + Vector3.UP * .04
	p.rotation.y = r.rotation.y
	p.head.rotation.x = -.54
	for i in 15:
		await physics_frame
	p.interaction_ray.force_raycast_update()
	p._update_interaction_target()
	p._unhandled_input(_press("interact"))
	for i in 4:
		await physics_frame
	var view = p._helm_view
	_check(p._at_helm and view != null, "assumir o timão da embarcação %d" % tier)
	if not view:
		return
	var eye: Camera3D = view.eye
	_check(root.get_camera_3d() == eye and not p.first_person_rig.visible and view.pilot.is_visible_in_tree(), "alternar piloto e braços")
	_check(not p.get_node("HUD/Crosshair").visible and not p.get_node("HUD/HotBarPanel").visible, "convés livre de sobreposições")
	var offset: Vector3 = r.to_local(eye.global_position)
	_check(offset.z > Plans.half(tier).y and offset.y > r.deck_height() + Plans.MAST_HEIGHTS[tier].x, "acima e atrás do navio")
	_check(offset.length() > last_distance, "afastamento proporcional ao casco")
	last_distance = offset.length()
	var half_size := Plans.half(tier)
	for s in [-1, 1]:
		_check(eye.is_position_in_frustum(r.to_global(Vector3(s * half_size.x, 0, half_size.y))), "popa enquadrada")
	_check(eye.is_position_in_frustum(r.to_global(Vector3(0, 0, -half_size.y - Plans.bow_length(tier)))), "proa enquadrada")
	await _test_zoom(view, r.to_global(Vector3(0, 0, half_size.y)))
	var heading: float = r.rotation.y
	var pose: Transform3D = p.camera.transform
	view.orbit(Vector2(432, 15), .0022)
	for i in 12:
		await physics_frame
	_check(absf(r.to_local(eye.global_position).x) > 5 and is_equal_approx(r.rotation.y, heading) and p.camera.transform == pose, "olhar sem virar o navio")
	p._input(_press("toggle_map"))
	_check(p.sea_chart.visible and eye.current, "abrir carta")
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_check(is_equal_approx(view.distance_scale, 1.0), "zoom da carta independente do timão")
	p._input(_press("toggle_map"))
	_check(not p.sea_chart.visible and eye.current, "retomar a navegação")
	Input.action_press("check_watch")
	await process_frame
	await process_frame
	_check(p.camera.current and p.first_person_rig.visible and not view.pilot.visible, "consultar relógio")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	_check(is_equal_approx(view.distance_scale, 1.0), "ignorar a roda durante a consulta do relógio")
	Input.action_release("check_watch")
	await process_frame
	await process_frame
	_check(eye.current and not p.first_person_rig.visible, "voltar da consulta")
	if tier == 0:
		_wheel(MOUSE_BUTTON_WHEEL_DOWN, 30.0)
		_check(is_equal_approx(view.distance_scale, view.MAX_SCALE), "limite de afastamento")
		p._unhandled_input(_press("interact"))
		await physics_frame
		p.head.rotation.x = -.54
		p.interaction_ray.force_raycast_update()
		p._update_interaction_target()
		p._unhandled_input(_press("interact"))
		view = p._helm_view
		_check(view != null and is_equal_approx(view.distance_scale, view.MAX_SCALE), "preservar o afastamento ao reassumir o timão")
		if not view:
			return
		_wheel(MOUSE_BUTTON_WHEEL_UP, (view.MAX_SCALE - 1.0) / view.ZOOM_STEP)
	if tier == Plans.LAST:
		r.mast.toggle_sail()
		r.angular_velocity_y = .5
		for i in 240:
			await physics_frame
		_check(not is_equal_approx(r.rotation.y, heading) and absf(r.to_local(eye.global_position).x) < 1, "acompanhar curva e recentralizar")
		_check(current_scene.save_voyage() == OK and current_scene.load_voyage() == OK, "salvar ao timão")
		await scene_changed
		for i in 18:
			await physics_frame
		p = current_scene.player
		_check(p._at_helm and p._helm_view and p._helm_view.eye.current, "retomar viagem na câmera externa")
	p._unhandled_input(_press("interact"))
	await process_frame
	_check(not p._at_helm and p.camera.current and p.first_person_rig.visible and p._helm_view == null, "voltar à primeira pessoa")
	_check(p.get_node("HUD/Crosshair").visible and p.get_node("HUD/HotBarPanel").visible, "restaurar HUD")


func _run() -> void:
	var world = load(Flow.WORLD).instantiate()
	world.voyages = Slots.new(folder)
	world.get_node("SeaFloor").world_seed = 739
	change_scene_to_node(world)
	await scene_changed
	var boat = current_scene.player.raft
	boat.mast.repair()
	boat.helm.install()
	for tier in range(Plans.LAST + 1):
		await _steer(tier)
	var path: String = current_scene.voyages.path_for(1)
	for file in [path, path + ".bak", path.get_base_dir(), folder.path_join("viagens"), folder]:
		DirAccess.remove_absolute(file)
	print("Câmera do timão — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
