extends Control

# A moving layer of marine snow over the still painting. Broad motes pass close
# to the viewer, finer ones settle more slowly in the shafts of light.
@onready var _art: TextureRect = $"../Wreck"
var _motes: Array[Vector4] = []
var _time := 0.0
var reveal := 0.0
var shade := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1784
	for i in 142:
		_motes.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.2, 1.0), rng.randf() * TAU))
	resized.connect(_crop)
	_crop()


func _crop() -> void:
	var ratio := size.aspect() / _art.texture.get_size().aspect()
	_art.material.set_shader_parameter("crop", Vector2(minf(1.0, ratio), minf(1.0, 1.0 / ratio)))


func _process(delta: float) -> void:
	_time += delta
	_art.material.set_shader_parameter("reveal", reveal)
	_art.material.set_shader_parameter("shade", shade)
	queue_redraw()


func _draw() -> void:
	var unit := size.y / 648.0
	for mote: Vector4 in _motes:
		var t := _time * mote.z
		var x := fposmod(mote.x + t * 0.004 + sin(t * 0.37 + mote.w) * 0.015, 1.0)
		var y := fposmod(mote.y + t * 0.014, 1.0)
		var lit := lerpf(0.54, 1.0, smoothstep(0.25, 0.67, x))
		var alpha := lit * (0.22 + 0.14 * sin(t * 1.2 + mote.w)) * (1.0 - 0.9 * shade)
		var pos := Vector2(x, y) * size
		var radius := unit * (0.35 + mote.z * mote.z)
		draw_circle(pos, radius, Color(0.8, 0.91, 0.88, alpha), true, -1.0, true)
		if mote.z > 0.91:
			draw_circle(pos, radius * 2.1, Color(0.7, 0.91, 0.91, alpha * 0.2), true, -1.0, true)
