extends RefCounted

const MarineMesh := preload("res://scripts/creatures/marine_mesh.gd")
const Anglerfish := preload("res://scripts/creatures/anglerfish.gd")
enum Species { REEF, FAN, SILVER, LANTERN }

# Half-width, height and nose-to-tail length of each body in metres.
const FORM := [Vector3(0.091, 0.148, 0.273), Vector3(0.066, 0.204, 0.232),
	Vector3(0.081, 0.096, 0.385), Vector3(0.203, 0.215, 0.318)]
const BACK := ["073675", "ae2e12", "244765"]
const SIDE := ["1ebddd", "ff7b22", "83b8cc"]
const BELLY := ["8ce5ed", "ffbb4d", "dae7e2"]
const FIN := ["ffd03d", "ff8c27", "628a9a"]
static var _models: Dictionary[int, Array] = {}


static func parts(kind: int) -> Array:
	if not _models.has(kind):
		_models[kind] = _build(kind)
	return _models[kind]


# The catch is a single inventory type, whether held or placed over the fire.
static func catch_model() -> Node3D:
	var fish := Node3D.new()
	var meshes := parts(Species.REEF)
	var size: Vector3 = FORM[Species.REEF]
	for i in range(4):
		var part := MeshInstance3D.new()
		part.mesh = meshes[mini(i, 2)]
		if i == 1:
			part.position.z = size.z * 0.88
		elif i >= 2:
			var side := -1.0 if i == 2 else 1.0
			part.position = Vector3(side * size.x * 0.91, -size.y * 0.16, -size.z * 0.29)
			part.scale.x = side
		fish.add_child(part)
	return fish


static func _build(kind: int) -> Array:
	if kind == Species.LANTERN:
		return Anglerfish.build()
	var size: Vector3 = FORM[kind]
	var h := size.y
	var length := size.z
	var body := MarineMesh.new()
	var fin := Color(FIN[kind])
	var back := Color(BACK[kind])
	var bands := {}
	match kind:
		Species.REEF:
			bands = {4: Color("12335e"), 6: Color("146698"), 8: Color("093865")}
		Species.FAN:
			bands = {4: Color("fff6d8"), 5: Color("6a281e"), 7: Color("ffefcd"), 9: Color("642c1f")}
	var stations: Array[Vector4] = [
		Vector4(-1, 0.10, 0.05, -0.07), Vector4(-0.85, 0.49, 0.45, -0.39),
		Vector4(-0.60, 0.87, 0.79, -0.72), Vector4(-0.40, 0.96, 0.94, -0.89),
		Vector4(-0.25, 1, 1, -0.98), Vector4(-0.18, 1, 1, -1),
		Vector4(0.07, 0.95, 0.95, -0.93), Vector4(0.22, 0.84, 0.86, -0.81),
		Vector4(0.48, 0.61, 0.61, -0.55), Vector4(0.63, 0.39, 0.41, -0.34),
		Vector4(0.84, 0.18, 0.21, -0.18), Vector4(0.94, 0.14, 0.17, -0.17)]
	for i in range(stations.size()):
		stations[i] *= Vector4(length, size.x, h, h)
	body.body(stations, back, Color(SIDE[kind]), Color(BELLY[kind]), bands, kind == Species.SILVER)
	var eye_size := 0.021
	body.eyes(size * Vector3(0.762, 0.21, -0.625), eye_size, fin.lightened(0.28))
	var height: float = [1.39, 1.67, 1.48][kind]
	for side: float in [-1, 1]:
		var lift := side * h * (height if side > 0 else 1.07)
		body.fin(Vector3(0, side * h * 0.60, -length * 0.11), [
			Vector3(0, side * h * 0.78, -length * 0.54), Vector3(0, lift, -length * 0.04),
			Vector3(0, lift * 0.83, length * 0.32), Vector3(0, lift * 0.54, length * 0.59),
			Vector3(0, side * h * 0.29, length * 0.62)], back, fin)
		body.triangle(Vector3(0, 0, -length * 1.01), Vector3(side * size.x * 0.54, -0.012, -length * 0.84),
			Vector3(0, -0.007, -length * 1.01), Color("202538"))
	var tail := MarineMesh.new()
	var span: float = [0.135, 0.145, 0.137][kind]
	var notch := 0.092 if kind == Species.FAN else 0.062
	tail.fin(Vector3(0, 0, -0.012), [
		Vector3(0, 0.024, 0.015), Vector3(0, span, 0.151), Vector3(0, span * 0.54, 0.126),
		Vector3(0, 0, notch), Vector3(0, -span * 0.54, 0.126), Vector3(0, -span, 0.151),
		Vector3(0, -0.024, 0.015)], fin.darkened(0.26), fin.lightened(0.14))
	var wing := MarineMesh.new()
	wing.fin(Vector3.ZERO, [Vector3(0, 0.019, 0.032), Vector3(0.064, 0.038, 0.114),
		Vector3(0.078, -0.009, 0.102), Vector3(0.046, -0.036, 0.031), Vector3(0, -0.02, 0)], back, fin)
	return [body.finish(), tail.finish(), wing.finish()]
