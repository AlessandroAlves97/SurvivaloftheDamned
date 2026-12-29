extends Control

## A single target, even when several predators are nearby.
var _target: Node3D
var _player: Node3D
var _remaining := 0.0
var _label := ""
var _apex := false
var _ratio := 0.0
var _trail := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -156
	offset_right = 156
	offset_top = 20
	offset_bottom = 64
	get_viewport().size_changed.connect(_fit_width)
	_fit_width()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	hide()


func _fit_width() -> void:
	position.y = 96.0 if get_viewport_rect().size.x < 980.0 else 20.0


func track(target: Node3D, player: Node3D, title: String, apex: bool) -> void:
	var fraction: float = target.vitals.current / target.vitals.maximum
	if not visible or _target != target:
		_trail = fraction
	_target = target
	_player = player
	_label = title
	_apex = apex
	_remaining = 5.0 if apex else 3.0
	_ratio = fraction
	modulate.a = 1.0
	show()
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_remaining -= delta
	if not is_instance_valid(_target) or _player.is_dead or _target.vitals.current <= 0.0 or _remaining <= 0.0:
		hide()
		return
	var reach := 80.0 if _apex else 30.0
	if _target.global_position.distance_squared_to(_player.global_position) > reach * reach:
		hide()
		return
	modulate.a = smoothstep(0.0, 0.4, _remaining)
	if _trail != _ratio:
		_trail = move_toward(_trail, _ratio, delta * 0.52)
		queue_redraw()


func _draw() -> void:
	var gold := Color("ecc88e")
	var width := 290.0 if _apex else 186.0
	var p := Vector2((size.x - width) * 0.5, 27.0)
	var h := 8.0 if _apex else 5.0
	draw_rect(Rect2(p - Vector2(3, 3), Vector2(width + 6, h + 6)), Color("110e10ed"))
	draw_rect(Rect2(p, Vector2(width * _trail, h)), gold)
	draw_rect(Rect2(p, Vector2(width * _ratio, h)), Color("d43631") if _apex else Color("bd5544"))
	if _apex:
		for x: float in [p.x - 5, p.x + width + 5]:
			var c := Vector2(x, p.y + h / 2.0)
			draw_colored_polygon([c + Vector2(-5,0), c + Vector2(0,-7), c + Vector2(5,0), c + Vector2(0,7)], gold)
	var font := ThemeDB.fallback_font
	var point := Vector2(0, 18)
	var font_size := 17 if _apex else 14
	draw_string_outline(font, point, _label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 5, Color("0c1119"))
	draw_string(font, point, _label, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, gold if _apex else Color("f7e9d2"))
