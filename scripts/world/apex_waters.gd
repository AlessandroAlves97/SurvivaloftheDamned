extends RefCounted

## Coordinates in the XZ plane. Chart, terrain and encounters use the same sites.
const WHITE := "apex_white"
const HAMMER := "apex_hammer"
const NAMES := {WHITE: "Tubarão-branco", HAMMER: "Tubarão-martelo"}
const NORTH_EAST := Vector2(216, -155)
const SOUTH_WEST := Vector2(-210, 202)
const CENTERS := {WHITE: NORTH_EAST, HAMMER: SOUTH_WEST}
const PATROL := 36.0
const TERRITORY := 66.0
const CLEAR_RADIUS := 96.0
const LOAD_RADIUS := 110.0
const LEAVE_RADIUS := 135.0


static func nearest_squared(point: Vector2, sites: Dictionary = CENTERS) -> float:
	return minf(point.distance_squared_to(sites[WHITE]), point.distance_squared_to(sites[HAMMER]))


static func basin_height(point: Vector2, height: float, rolling: float, sites: Dictionary = CENTERS) -> float:
	# Only lower the old floor. A returning diver cannot load inside a new ridge.
	const RIM := CLEAR_RADIUS + 34.0
	var distance_sq := nearest_squared(point, sites)
	if distance_sq >= RIM * RIM:
		return height
	var bottom := minf(height, -137.0 + 3.0 * rolling)
	return lerpf(bottom, height, smoothstep(CLEAR_RADIUS, RIM, sqrt(distance_sq)))
