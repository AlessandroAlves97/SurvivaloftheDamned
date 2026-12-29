extends RefCounted

# xy is the center in world XZ, zw the approximate dry shoreline radii.
const ISLANDS: Array[Vector4] = [
	Vector4(28, -56, 2.8, 3.1),
	Vector4(46, 99, 7, 5.8),
	Vector4(173, 57, 12, 8.5),
	Vector4(-112, 53, 26, 19),
	Vector4(-44, -188, 53, 42),
	Vector4(223, 146, 70, 50),
]


static func grass_coverage(point: Vector2, rolling: float, islands: Array[Vector4] = ISLANDS) -> float:
	var coverage: float = 0.0
	for island: Vector4 in islands:
		var radii := Vector2(island.z, island.w)
		var shortest: float = minf(radii.x, radii.y)
		if shortest < 8.0:
			continue
		var offset: Vector2 = point - Vector2(island.x, island.y)
		if absf(offset.x) > radii.x or absf(offset.y) > radii.y:
			continue
		var distance: float = _shore_distance(offset / radii, rolling, island.z)
		var inland: float = (1.0 - distance) * shortest
		var beach_width: float = lerpf(1.55, 4.60, smoothstep(8.0, 50.0, shortest))
		coverage = maxf(coverage, smoothstep(beach_width, beach_width + 2.4, inland))
	return coverage


static func _shore_distance(normalized: Vector2, rolling: float, radius: float) -> float:
	return normalized.length() + rolling * 0.16 * smoothstep(5.0, 28.0, radius)


# Leave several terrain cells for a shallow apron around the small islands.
static func _reach(radii: Vector2) -> Vector2:
	return radii * maxf(2.0, 1.0 + 10.0 / minf(radii.x, radii.y))


static func nearby(area: Rect2, islands: Array[Vector4]) -> Array[Vector4]:
	var result: Array[Vector4] = []
	for island in islands:
		var reach := _reach(Vector2(island.z, island.w))
		if area.intersects(Rect2(Vector2(island.x, island.y) - reach, reach * 2.0), true):
			result.append(island)
	return result


static func height_at(point: Vector2, seabed: float, rolling: float, crags: float, islands: Array[Vector4] = ISLANDS) -> float:
	var height: float = seabed
	for island: Vector4 in islands:
		var offset: Vector2 = point - Vector2(island.x, island.y)
		var radii := Vector2(island.z, island.w)
		var reach := _reach(radii)
		if absf(offset.x) > reach.x or absf(offset.y) > reach.y:
			continue
		var normalized: Vector2 = offset / radii
		var scale_factor: float = smoothstep(5.0, 28.0, radii.x)
		var distance: float = _shore_distance(normalized, rolling, island.z)
		var beach: float = (1.0 - distance) * minf(6.0, radii.y * 0.46)
		var plateau: float = 0.88 + 3.2 * scale_factor + crags * 0.22 * scale_factor
		# Low shoulders give the large islands a varied silhouette and broad level ground.
		var shoulder: float = 1.0 - smoothstep(0.05, 0.32, normalized.distance_to(Vector2(-0.46, -0.12)))
		plateau += shoulder * 4.6 * scale_factor + rolling * 0.34 * scale_factor
		var shore: float = lerpf(plateau, beach, smoothstep(0.43, 0.86, distance))
		var offshore := (distance - 1.0) * minf(radii.x, radii.y)
		var shallows := maxf(3.6, minf(radii.x, radii.y) * 0.2)
		var drop := maxf(9.5, minf(radii.x, radii.y) * 0.90)
		var bank: float = 1.0 - smoothstep(shallows, drop, offshore)
		height = maxf(height, lerpf(seabed, shore, bank))
	return height
