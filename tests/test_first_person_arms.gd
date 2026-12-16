extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tests/test_first_person_arms.gd

const Hands := preload("res://scripts/player/hand_meshes.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHA — ", message)


func _point(rig: Skeleton3D, bone: String, offset := Vector3.ZERO) -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)) * offset)


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	await process_frame
	var player = current_scene.player
	player.set_physics_process(false)
	player.set_process(false)
	var arms = player.first_person_rig
	var left := player.left_arm.find_child("Skeleton3D", true, false) as Skeleton3D
	var right := player.right_arm.find_child("Skeleton3D", true, false) as Skeleton3D
	_check(left != null and right != null and left != right, "esqueletos independentes")
	if failures:
		quit(1)
		return
	_check(left.get_node("Forearm").mesh == right.get_node("Forearm").mesh, "uma malha compartilhada")
	for rig: Skeleton3D in [left, right]:
		_check(rig.get_node("Forearm").skin.get_bind_count() == rig.get_bone_count(), "vínculos da pele")
		_check(rig.get_bone_count() == 19, "articulações do antebraço, punho e cinco dedos")

	player.is_swimming = true
	# Sample both sculling and a complete breaststroke, including recovery.
	for speed: float in [0.0, player.swim_speed]:
		player.velocity = Vector3.FORWARD * speed
		var clearance := INF
		for i in range(120):
			player._animate_first_person_hands(1.0 / 30.0)
			for digit in ["ThumbC", "Digit0C"]:
				var tip := Vector3.UP * 0.021
				var span := _point(right, digit, tip) - _point(left, digit, tip)
				clearance = minf(clearance, span.dot(player.camera.global_basis.x))
		_check(clearance > 0.018, "dedos separados no nado a %.1f m/s (%.3f m)" % [speed, clearance])

	player.is_swimming = false
	var eye: Vector3 = player.camera.global_position
	var frame: Basis = player.global_basis
	var ledge := eye + frame * Vector3(0, -0.35, -0.54)
	arms.climb(ledge, eye, frame, 0.28)
	for rig: Skeleton3D in [left, right]:
		var tip := _point(rig, "Digit1C", Vector3.UP * 0.023)
		_check(tip.y > ledge.y and tip.y < ledge.y + 0.03, "mão apoiada sobre a borda")

	player.receive_resources({"paddle": 1, "fishing_rod": 1}, "")
	player._assign_hotbar_item("paddle", 0)
	player._assign_hotbar_item("fishing_rod", 1)
	player._select_hotbar_slot(0)
	player._animate_first_person_hands(0.5)
	for rig: Skeleton3D in [left, right]:
		var marker := "UpperGrip" if rig == left else "LowerGrip"
		var grip: Vector3 = player.paddle_holder.get_node("PaddleRig/" + marker).global_position
		var palm := rig.find_bone("Palm")
		var pose := rig.get_bone_global_pose(palm) * rig.get_bone_global_rest(palm).affine_inverse()
		_check(rig.to_global(pose * Hands.GRIP_OFFSET).distance_to(grip) < 0.001, "mão no remo")
		_check(pose.basis.is_equal_approx(pose.basis.orthonormalized()), "alcance preserva as proporções da mão")
	player._select_hotbar_slot(1)
	player._animate_first_person_hands(0.5)
	var rest := right.get_bone_global_rest(right.find_bone("Palm"))
	var hand := right.get_bone_global_pose(right.find_bone("Palm")) * rest.affine_inverse()
	_check(right.to_global(hand * Hands.GRIP_OFFSET).distance_to(player._rod.global_position) < 0.001, "mão na vara")
	player._select_hotbar_slot(2)
	Input.action_press("check_watch")
	player._animate_first_person_hands(0.5)
	Input.action_release("check_watch")
	_check(_point(right, "Palm").distance_to(player.right_hand.global_position) < 0.001, "soltar a vara")
	_check(_point(left, "Palm").distance_to(player.left_hand.global_position) < 0.001, "pulso do relógio")
	_check(not arms._posed, "reposição das mangas")
	player.add_wood(1)
	player._select_hotbar_slot(player.hotbar.find("wood"))
	var plank: MeshInstance3D = player.held_wood.get_child(0)
	for swimming: bool in [false, true]:
		player.is_swimming = swimming
		player._animate_first_person_hands(0.50)
		hand = right.get_bone_global_pose(right.find_bone("Palm")) * rest.affine_inverse()
		var contact := plank.to_local(right.to_global(hand * Hands.GRIP_OFFSET))
		_check(plank.is_visible_in_tree() and plank.get_aabb().has_point(contact), "tábua encaixada na palma")
		var across := plank.global_basis.z.normalized()
		var fingers := _point(right, "Digit3A") - _point(right, "Digit0A")
		_check(absf(across.dot(fingers.normalized())) > 0.98, "comprimento da madeira atravessa a mão")
	print("Braços — %d verificações, %d falhas" % [checks, failures])
	quit(1 if failures else 0)
