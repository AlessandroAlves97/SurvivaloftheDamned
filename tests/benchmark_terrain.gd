extends SceneTree

# CPU only. Walk the same route and drain streaming work at each stop.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	change_scene_to_file("res://scenes/world/main_world.tscn")
	await scene_changed
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	var terrain = current_scene.sea_floor._terrain
	while not terrain._pending.is_empty():
		terrain.update_focus(Vector3.ZERO)
	for run in 3:
		var times: Array[int] = []
		for step in range(1, 33):
			var target := Vector3(223, 0, 146) * (1.0 - absf(step - 16.0) / 16.0)
			for frame in 300:
				var start := Time.get_ticks_usec()
				terrain.update_focus(target)
				var cost := Time.get_ticks_usec() - start
				if cost > 100 or not terrain._pending.is_empty():
					times.append(cost)
				if terrain._pending.is_empty():
					break
			if terrain._chunks.size() != 25:
				printerr("Incomplete terrain")
				quit(1)
				return
			await process_frame
		times.sort()
		print("stream CPU us: n=%d p50=%d p95=%d peak=%d total=%d" % [times.size(),
			times[times.size() >> 1], times[floori(times.size() * 0.95)], times.back(), times.reduce(func(a, b): return a + b)])
	quit()
