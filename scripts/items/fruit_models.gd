extends RefCounted

const PaintedMesh := preload("res://scripts/creatures/marine_mesh.gd")
const STEM := Color("593925")
const CLUSTERS := {
	"coconut": [Vector3(0.82, 4.05, 0.18), Vector3(0.38, 3.97, 0.42), Vector3(0.38, 4.07, -0.06)],
	"banana": [Vector3(0.54, 2.14, 0.13), Vector3(0.36, 2.17, -0.10), Vector3(0.36, 1.92, 0.09)],
	"apple": [Vector3(1.14, 2.09, 1.07), Vector3(-1.58, 2.49, 0.73), Vector3(-0.27, 1.88, -1.14)]
}
static var _cache: Dictionary[String, ArrayMesh] = {}


static func model(item: String) -> ArrayMesh:
	if not _cache.has(item):
		var mesh := PaintedMesh.new()
		match item:
			"apple":
				mesh.spot(Vector3.ZERO, Vector3(0.119, 0.12, 0.116), Color("e63125"))
				mesh.spot(Vector3(0, 0.124, 0), Vector3(0.008, 0.045, 0.009), STEM)
				mesh.fin(Vector3(0, 0.141, 0), [Vector3(0.045, 0.185, 0.035),
					Vector3(0.092, 0.186, 0), Vector3(0.05, 0.137, -0.025)], Color("396528"), Color("a2cf38"))
			"banana":
				for i in range(3):
					_banana(mesh, i)
			"coconut":
				mesh.spot(Vector3.ZERO, Vector3(0.166, 0.184, 0.16), Color("a06431"))
				for i in range(3):
					var mark := Vector2.from_angle(i * TAU / 3.0) * 0.046
					mesh.spot(Vector3(mark.x, mark.y, 0.147), Vector3(0.019, 0.02, 0.012), Color("422719"))
		_cache[item] = mesh.finish()
	return _cache[item]


static func _banana(mesh: PaintedMesh, index: int) -> void:
	var prior := PackedVector3Array()
	for i in range(8):
		var t := i / 7.0
		var center := Vector3((index - 1) * (0.02 + t * 0.084), 0.18 - t * 0.30,
			0.17 * t * t * t - 0.062 * sin(PI * t) + 0.017 * (index % 2))
		var ring := PackedVector3Array()
		for j in range(6):
			var a := TAU * j / 6.0
			var normal := Vector3(cos(a), t * t * sin(a), sin(a)).normalized()
			ring.append(center + normal * (0.008 + 0.043 * sin(PI * t)))
		if i > 0:
			var color := STEM if i == 1 or i == 7 else Color("ffce35").darkened(index * 0.045)
			for j in range(6):
				var k := (j + 1) % 6
				mesh.triangle(prior[j], ring[j], ring[k], color)
				mesh.triangle(prior[j], ring[k], prior[k], color)
		prior = ring
