extends RefCounted

# Poses are relative to the camera, leaving the aim and interaction rays steady.
class Arm:
	var position: Vector3
	var rotation: Vector3
	var wrist: Vector3
	var curl: float

	func run(side: float, phase: float) -> void:
		var swing := sin(phase)
		var drive := (1.0 + swing) * 0.5
		position = Vector3(side * (0.345 - 0.075 * drive), -0.32 + 0.13 * drive - 0.015 * cos(phase * 2.0), -0.21 - 0.13 * drive)
		rotation = Vector3(14.0 + 15.0 * drive, side * (33.0 + drive * 8.0), -side * 16.0)
		wrist = Vector3(2.0, side * 6.0, side * (50.0 + 7.0 * swing))
		curl = -53.0 + 4.0 * cos(phase)

	func crawl(side: float, phase: float) -> void:
		var reach := cos(phase)
		var pull := maxf(0.0, sin(phase))
		var recover := maxf(0.0, -sin(phase))
		# Reach near the centre, pull down and back, then return on the outside.
		position = Vector3(side * (0.245 - 0.068 * reach + 0.12 * recover),
				-0.209 + 0.047 * reach - 0.095 * pull + 0.097 * recover, -0.32 - 0.15 * reach)
		rotation = Vector3(14.0 + 7.0 * reach - 13.0 * pull, side * (18.0 - recover * 11.0), -side * (15.0 + 42.0 * recover))
		wrist = Vector3(-31.0 * pull + 5.0 * recover, -side * 4.0, side * 12.0 * pull)
		curl = -3.0 - 12.0 * pull


var left := Arm.new()
var right := Arm.new()
var weight := 0.0
var phase := 0.0


func advance(delta: float, swimming: bool, fast: bool, speed_ratio: float) -> void:
	var target := smoothstep(0.15, 0.92, speed_ratio) if fast else 0.0
	weight = move_toward(weight, target, delta * (5.5 if fast else 10.0))
	if weight <= 0.0:
		return
	var cadence := (6.55 if swimming else 11.8) * clampf(speed_ratio, 0.65, 1.08)
	phase = wrapf(phase + delta * cadence, 0.0, TAU)
	if swimming:
		left.crawl(-1.0, phase)
		right.crawl(1.0, phase + PI)
	else:
		left.run(-1.0, phase)
		right.run(1.0, phase + PI)
