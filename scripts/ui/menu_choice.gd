extends Button

const GOLD := Color("e8c589")
const DIM := Color("807f75")
var _highlight := 0.0
var _wash := GradientTexture2D.new()


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_theme_color_override("font_color", Color("d8d5c8"))
	add_theme_color_override("font_disabled_color", DIM)
	for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
		add_theme_color_override("font_" + state + "_color", Color("ffdfa3"))
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0, 0.22, 0.50, 0.78, 1])
	ramp.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE * 0.75, Color.WHITE, Color.WHITE * 0.75, Color.TRANSPARENT])
	_wash.gradient = ramp
	_wash.width = 320
	_wash.height = 1
	mouse_entered.connect(_point)
	focus_entered.connect(_animate)
	focus_exited.connect(_animate)
	set_process(false)


func _point() -> void:
	if not disabled:
		grab_focus()


func _animate() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_highlight = move_toward(_highlight, 1.0 if has_focus() else 0.0, delta * 8.0)
	queue_redraw()
	if _highlight == 0.0 or _highlight == 1.0:
		set_process(false)


func _draw() -> void:
	var mid := size * 0.5
	if name == &"Multiplayer":
		var lock := mid + Vector2(85, -4)
		draw_arc(lock, 3.5, PI, TAU, 12, DIM, 1.6, true)
		draw_rect(Rect2(lock + Vector2(-5, 0), Vector2(10, 8)), DIM)
		draw_circle(lock + Vector2(0, 3.5), 1.25, Color("171913"))
	if _highlight <= 0:
		return
	var span := 292.0 + 28.0 * _highlight
	draw_texture_rect(_wash, Rect2(mid.x - span / 2.0, 2, span, size.y - 4.0), false, Color("977138", _highlight * 0.23))
	for side in [-1.0, 1.0]:
		var edge := mid + Vector2(0, side * 19)
		draw_texture_rect(_wash, Rect2(edge.x - span / 2.0, edge.y, span, 1), false, Color(GOLD, 0.69 * _highlight))
		var p := mid + Vector2(side * (119.0 - 8.0 * _highlight), 0)
		var color := Color(GOLD, _highlight)
		draw_polyline(PackedVector2Array([p + Vector2.LEFT * 7, p + Vector2.UP * 4, p + Vector2.RIGHT * 7,
				p + Vector2.DOWN * 4, p + Vector2.LEFT * 7]), color, 1.1, true)
		draw_circle(p, 1.5, color)
		draw_line(p + Vector2(side * 7, 0), p + Vector2(side * 24, 0), color, 1, true)
