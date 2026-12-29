extends SceneTree
## Check both openings against the same grid and diagonal as the terrain.
const Cut := preload("res://scripts/world/cavern_cut.gd")
const Layout := preload("res://scripts/world/voyage_layout.gd")
const Terrain := preload("res://scripts/world/seafloor_terrain.gd")
const STEP := Terrain.GRID_STEP


func _initialize() -> void:
	var cut := Cut.new()
	# Flat shelf above the vault isolates the contour from the height generator.
	var height_at := func(_x: float, _z: float) -> float: return 0.0
	var failed := 0
	var total := 0
	var signatures := {}
	var digest := 0
	for value in range(1, 201):
		var layout := Layout.new(value, [])
		var fingerprint := hash(layout.caves)
		signatures[fingerprint] = true
		digest = hash([digest, fingerprint])
		for cave in layout.caves:
			total += 1
			var loop := cut.wall_loop(cave, STEP, height_at)
			if loop.size() < 3:
				failed += 1
				continue
			digest = hash([digest, loop])
			for i in loop.size():
				var column := loop[i]
				var prev := loop[i-1]
				# Closed ring, adjacent columns share one grid triangle.
				if not column[2].is_finite() or column[0].y <= column[-1].y or \
						Vector2(column[0].x - prev[0].x, column[0].z - prev[0].z).length() > STEP * 1.415:
					printerr("Contorno inválido na semente %d, gruta %d" % [value, cave.id])
					failed += 1
					break
			if cut.section(cave, cave.pos, STEP).mouth >= 0:
				failed += 1
			for side in [-1, 1]:
				var center: Vector2 = cave.pos + Vector2(0, side * cave.length * 0.5).rotated(-cave.yaw)
				for point in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
					if cut.section(cave, center + point * 0.43, STEP).mouth <= 0:
						printerr("Entrada estreita na semente %d, gruta %d" % [value, cave.id])
						failed += 1
						break
	print("%d mapas únicos, %d grutas, %d falhas, assinatura %d" % [signatures.size(), total, failed, digest])
	quit(1 if failed or signatures.size() != 200 else 0)
