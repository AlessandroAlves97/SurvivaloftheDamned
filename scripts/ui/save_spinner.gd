extends Control

const DURATION := 1.35
var _time := 0.0


func _ready() -> void:
	set_process(false)


func play() -> void:
	_time = 0.0
	show()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		hide()
		set_process(false)
	else:
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var fade := 1.0 - smoothstep(DURATION - 0.3, DURATION, _time)
	var angle := _time * TAU * 1.45
	draw_circle(center, 18.0, Color("08151c", 0.78 * fade), true, -1.0, true)
	for i in 10:
		var a := angle - TAU * i / 10.0
		var dot := center + Vector2.from_angle(a) * 11.0
		draw_circle(dot, 2.6 - 0.12 * i, Color("ffe0a0", fade * (1.0 - i * 0.086)), true, -1.0, true)
