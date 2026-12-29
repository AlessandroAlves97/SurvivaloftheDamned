extends Node3D

## Isolated turntable with the same world scale and camera on both sides.
var _titles: Array[String]
var _sources: Array[String]
var _current_side := 0
var _angles: Array[Vector3]
var _extents: Array[float]
var _offsets: Array[float]
var _extra_keys: Array[String] = []

const TITLE_FONT := preload("res://assets/ui/menu/Cinzel.ttf")
const SERIF := preload("res://assets/ui/menu/EBGaramond.ttf")
const GOLD := Color("daba81")
const PAPER := Color("f3e8cc")
const MUTED := Color("9bb9ba")
const FAINT := Color("cdae794d")

@onready var _camera: Camera3D = $Camera
@onready var _labels: Control = $Overlay/Labels
var _item := 0
var _angle: Vector3
var _scale := 1.0
var _zoom := 1.0
var _view := 0
var _dark := false
var _models: Array[Node3D] = []
var _triangles: Array[int] = []


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_labels.draw.connect(_overlay)
	_labels.resized.connect(_layout)
	_select(0)


func _populate(_pivot: Node3D, _side: int) -> void:
	pass


func _select(index: int) -> void:
	for pivot in _models:
		pivot.free()
	_models.clear()
	_triangles.clear()
	_item = posmod(index, _titles.size())
	for side in 2:
		var pivot := Node3D.new()
		add_child(pivot)
		_populate(pivot, side)
		var count := 0
		for part: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
			if part.mesh:
				count += part.mesh.get_faces().size() / 3
		_models.append(pivot)
		_triangles.append(count)
	_reset()


func _reset() -> void:
	_angle = _angles[_item]
	_zoom = 1.0
	_view = 0
	_layout()


func _layout() -> void:
	if _models.size() != 2 or _labels.size.y <= 0:
		return
	var aspect := _labels.size.aspect()
	_scale = minf(_labels.size.x / 1152.0, _labels.size.y / 648.0)
	var split := _view == 0
	_camera.size = _extents[_item] * maxf(1.0, (1.6 if split else 0.80) / aspect) / _zoom
	for i in 2:
		var pivot := _models[i]
		pivot.visible = split or _view == i + 1
		pivot.position.x = (i - 0.5) * _camera.size * aspect * 0.5 if split else 0.0
		pivot.position.y = _offsets[_item] * _camera.size
		pivot.basis = Basis(Vector3.RIGHT, _angle.x) * Basis(Vector3.UP, _angle.y) * Basis(Vector3.BACK, _angle.z)
	$Background/Cloth.material.set_shader_parameter("split", split)
	_labels.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle.y += event.relative.x * 0.01
		_angle.x = clampf(_angle.x + event.relative.y * 0.01, -PI / 2, PI / 2)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom = minf(2.8, _zoom * 1.12)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom = maxf(0.68, _zoom / 1.12)
			MOUSE_BUTTON_LEFT:
				var point: Vector2 = (event.position - Vector2(_labels.size.x * 0.5, 49 * _scale)) / _scale
				if absf(absf(point.x) - 279.0) < 30 and absf(point.y) < 26:
					_select(_item + signi(roundi(point.x)))
				return
			_: return
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4:
				if event.keycode - KEY_1 < _titles.size():
					_select(event.keycode - KEY_1)
			KEY_LEFT: _select(_item - 1)
			KEY_RIGHT: _select(_item + 1)
			KEY_TAB: _view = (_view + 1) % 3
			KEY_L:
				_dark = not _dark
				$Key.light_energy = 0.34 if _dark else 1.4
				$Rim.light_energy = 0.94 if _dark else 1.65
				$WorldEnvironment.environment.ambient_light_energy = 0.43 if _dark else 0.79
				$Background/Cloth.material.set_shader_parameter("light_level", 0.60 if _dark else 1.0)
			KEY_R: _reset()
			_: return
	else:
		return
	_layout()


func _caption(x: float, baseline: float, title: String, height: int, color: Color, font: Font) -> void:
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	_labels.draw_string(font, Vector2(x - width / 2, baseline).round(), title, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _overlay() -> void:
	_labels.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _scale)
	var size := _labels.size / _scale
	var mid := size.x * 0.5
	var sans := ThemeDB.fallback_font
	var split := _view == 0
	_caption(mid, 60, _titles[_item], 33, PAPER, TITLE_FONT)
	for side in [-1, 1]:
		var p := Vector2(mid + side * 279, 49)
		_labels.draw_polyline([p + Vector2(-side * 5, -9), p + Vector2(side * 4, 0), p + Vector2(-side * 5, 9)], GOLD, 2.0, true)
		_labels.draw_line(p + Vector2(side * 28, 0), Vector2(mid + side * (mid - 48), 49), FAINT, 1)
	for i in _titles.size():
		var p := Vector2(mid + (i - (_titles.size() - 1) * 0.5) * 17, 82)
		_labels.draw_colored_polygon([p + Vector2.UP * 4, p + Vector2.RIGHT * 4, p + Vector2.DOWN * 4, p + Vector2.LEFT * 4], GOLD if i == _item else FAINT)
	if split:
		_labels.draw_line(Vector2(mid, 110), Vector2(mid, size.y - 88), FAINT, 1)
	for i in 2:
		if not _models[i].visible:
			continue
		var x := mid * (i + 0.5) if split else mid
		var source := _sources[_item] if i == 0 else "Sculta"
		_caption(x, size.y - 100, ("Atual  ·  " if i == _current_side else "") + source, 30, GOLD, SERIF)
		var number := str(_triangles[i])
		if number.length() > 3:
			number = number.insert(number.length() - 3, ".")
		_caption(x, size.y - 75, number + " triângulos", 15, MUTED, sans)
	_labels.draw_line(Vector2(48, size.y - 55), size - Vector2(48, 55), FAINT, 1)
	var controls := ["1–%d" % _titles.size(), "Modelo", "Arrastar", "Girar", "Roda", "Zoom", "Tab", "Isolar", "L", "Luz", "R", "Restaurar"]
	controls.append_array(_extra_keys)
	var width := (18 + 9 + 37) * (controls.size() / 2.0) - 37
	for word: String in controls:
		width += sans.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var left := mid - width * 0.5
	for i in range(0, controls.size(), 2):
		var w := sans.get_string_size(controls[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18
		_labels.draw_rect(Rect2(left, size.y - 40, w, 26), Color("cdae796e"), false, 1)
		_caption(left + w / 2, size.y - 22, controls[i], 15, GOLD, sans)
		left += w + 9
		_labels.draw_string(sans, Vector2(left, size.y - 22), controls[i + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
		left += sans.get_string_size(controls[i + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 37
