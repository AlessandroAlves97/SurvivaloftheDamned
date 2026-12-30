extends RefCounted

## Local +Z points out to sea. One frame drives terrain, exclusion zones and the actual dock.
const GROUND := 1.34
const PIER_Y := 0.15
const RAMP_START := 3.8
const LANDING := GROUND + .10
const LANDING_START := 1.75
const QUAY := 11.0
const END := 23.0
const HALF_WIDTH := 1.45

var island: Vector4
var id: int
var origin: Vector2
var yaw: float
var mirrored: bool
var _right: Vector2
var _out: Vector2


func _init(index: int, shape: Vector4, direction: float, flipped: bool) -> void:
	id = index
	island = shape
	yaw = direction
	mirrored = flipped
	_right = Vector2.RIGHT.rotated(-yaw)
	_out = Vector2.DOWN.rotated(-yaw)
	var radius := 1.0 / (_out / Vector2(shape.z, shape.w)).length()
	origin = Vector2(shape.x, shape.y) + _out * (radius - 6.0)


func local(point: Vector2) -> Vector2:
	var offset := point - origin
	return Vector2(offset.dot(_right), offset.dot(_out))


func protected_land(point: Vector2) -> bool:
	# Include the irregular high-water line and a foundation's outer corners.
	return ((point - Vector2(island.x, island.y)) / Vector2(island.z, island.w)).length_squared() <= 1.22 * 1.22


func reserved(point: Vector2) -> bool:
	var p := local(point)
	return (absf(p.x) < 10.4 and p.y > -9.3 and p.y < 7.5) \
		or (absf(p.x) < 6.0 and p.y >= 7.5 and p.y < END + 4.0)


func grade(point: Vector2, terrain: float) -> float:
	if point.distance_squared_to(origin) > 34.0 * 34.0:
		return terrain
	var p := local(point)
	# Blend into the hillside. Leave the cave on the other side of the ridge intact.
	var edge := maxf(absf(p.x) - 9.1, -p.y - 7.9)
	var weight := (1.0 - smoothstep(0.0, 5.0, edge)) * (1.0 - smoothstep(14.0, 18.0, p.y))
	var bank := 4.2 + 2.4 * smoothstep(1.7, 4.6, absf(p.x))
	var shore := GROUND - 0.46 * maxf(0.0, p.y - bank)
	var result := lerpf(terrain, shore, weight)
	result = lerpf(result,minf(result,terrain),smoothstep(9.0,13.5,p.y))
	# Clear both berths, including space for expanded rafts to turn.
	var channel := smoothstep(8.5, QUAY, p.y) * (1.0 - smoothstep(END+2.0, END+7.0, p.y))
	return lerpf(result, minf(result, -1.8), channel * (1.0 - smoothstep(7.5, 12.0, absf(p.x))))


func street(point: Vector2) -> float:
	var p := local(point)
	return (1.0 - smoothstep(1.3, 3.6, absf(p.x))) * smoothstep(-6.0, -3.0, p.y) * (1.0 - smoothstep(4.0, 7.0, p.y))
