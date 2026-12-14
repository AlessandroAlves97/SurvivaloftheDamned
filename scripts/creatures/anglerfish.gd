extends RefCounted

const MarineMesh := preload("res://scripts/creatures/marine_mesh.gd")
const SKIN := Color("513b42")
const DARK := Color("211c30")
const LIP := Color("895257")
const GUM := Color("8d4246")
const FANG := Color("f9e7bf")
const COUNT := 28


# Rings start inside the throat and turn out over the lips, leaving a real cavity.
static func build() -> Array:
	var fish := MarineMesh.new()
	var prior := PackedVector3Array()
	var station := [
		Vector4(-0.108, 0.011, 0.012, -0.026), Vector4(-0.214, 0.120, 0.092, -0.027),
		Vector4(-0.316, 0.151, 0.137, -0.024), Vector4(-0.337, 0.164, 0.147, -0.023),
		Vector4(-0.315, 0.182, 0.161, -0.024), Vector4(-0.212, 0.210, 0.205, -0.002),
		Vector4(-0.09, 0.223, 0.231, 0.011), Vector4(0.044, 0.185, 0.191, 0.016),
		Vector4(0.175, 0.093, 0.084, 0.022), Vector4(0.286, 0.033, 0.039, 0.010),
		Vector4(0.304, 0.001, 0.001, 0.008)]
	for i in range(station.size()):
		var section: Vector4 = station[i]
		var ring := PackedVector3Array()
		for j in range(COUNT):
			var a := TAU * j / COUNT
			var height := sin(a)
			var rim := smoothstep(0.15, 0.32, -section.x)
			var v := Vector3(cos(a) * section.y * (1.0 - height * rim * 0.16), section.w + height * section.z,
				section.x + rim * (height * 0.049 + 0.027 * absf(cos(a))))
			ring.append(v)
			if i == 2 and absf(height) > 0.11:
				var axis := Vector3(-cos(a) * 0.36, -signf(height), 0.16)
				_spike(fish, v + Vector3.FORWARD * 0.006, axis * (0.049 + (j * 7 % 5) * 0.014), 0.0095, FANG)
		for j in range(COUNT):
			var k := (j + 1) % COUNT
			if i == 0:
				fish.triangle(ring[j], ring[k], Vector3(0, -0.026, -0.105), Color("0d0612"))
				continue
			var tint := SKIN.lerp(DARK, smoothstep(-0.08, 0.20, ring[j].y))
			if i <= 2:
				tint = Color("18091a") if i == 1 else Color("481627")
			elif i <= 4:
				tint = GUM if i == 3 else LIP
			tint = tint.lightened(0.016 * ((j * 7 + i) % 4))
			fish.triangle(prior[j], ring[j], ring[k], tint)
			fish.triangle(prior[j], ring[k], prior[k], tint)
		prior = ring
	for side: float in [-1, 1]:
		var eye := Vector3(0.119 * side, 0.118, -0.212)
		fish.spot(eye, Vector3(0.066, 0.064, 0.066), SKIN)
		fish.spot(eye + Vector3(side * 0.021, 0, -0.027), Vector3.ONE * 0.048, Color("132131"))
		fish.spot(eye + Vector3(side * 0.029, 0.012, -0.069), Vector3.ONE * 0.008, Color("b7edf5"))
		_spike(fish, eye + Vector3.UP * 0.04, Vector3(0.035 * side, 0.039, 0.046), 0.028, SKIN)
		for i in range(7):
			var t := i / 6.0
			var x := 0.21 - 0.092 * t * t
			fish.spot(Vector3(x * side, 0.077 - t * 0.065, -0.108 + t * 0.25), Vector3.ONE * (0.009 + i % 2 * 0.005), Color("79524b"))
	for i in range(9):
		var y := 0.236 - 0.165 * pow(i / 8.0, 1.8)
		_spike(fish, Vector3(0, y - 0.024, -0.09 + 0.035 * i), Vector3(0, 0.069, 0.041), 0.018, SKIN)

	var tail := MarineMesh.new()
	var wing := MarineMesh.new()
	for i in range(8):
		var a := (i - 4) * 0.208
		var b := a + 0.208
		tail.fin(Vector3(0, 0.009, -0.015), [Vector3(0, sin(a), cos(a)) * 0.171,
			Vector3(0, sin(b), cos(b)) * 0.171], SKIN, Color("a06853").darkened(0.35 * (i % 2)))
		wing.fin(Vector3.ZERO, [Vector3(0.108, sin(a) * 0.137, cos(a) * 0.119),
			Vector3(0.108, sin(b) * 0.137, cos(b) * 0.119)], DARK, LIP.darkened(0.34 * (i % 2)))
	var lure := MarineMesh.new()
	var last := Vector3(0, 0.19, -0.158)
	var edge := last + Vector3.RIGHT * 0.014
	for i in range(1, 15):
		var t := i / 14.0
		var point := Vector3(0, 0.19 + 0.129 * t + 0.178 * sin(PI * t), -0.158 - 0.28 * smoothstep(0, 1, t))
		var next := point + Vector3.RIGHT * (0.014 - t * 0.008)
		for j in range(6):
			var a := TAU * j / 6.0
			var b := TAU * (j + 1) / 6.0
			var axis := (point - last).normalized()
			var start := last + (edge - last).rotated(axis, a)
			var end := point + (next - point).rotated(axis, b)
			fish.triangle(start, end, last + (edge - last).rotated(axis, b), SKIN)
			fish.triangle(start, point + (next - point).rotated(axis, a), end, SKIN)
		edge = next
		last = point
	lure.spot(last, Vector3(0.036, 0.047, 0.036), Color("b5fcff"))
	return [fish.finish(), tail.finish(), wing.finish(), lure.finish(1.65)]


static func _spike(mesh: MarineMesh, base: Vector3, axis: Vector3, radius: float, tint: Color) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	for i in range(6):
		var a := frame * Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0)
		var b := frame * Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 6.0)
		mesh.triangle(base + a * radius, base + b * radius, base + axis, tint)
