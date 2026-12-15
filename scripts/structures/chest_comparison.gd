extends Node3D

## The same orthographic camera sees both specimens. Drag or zoom them together.
const STARTER := preload("res://scenes/structures/starter_storage_chest.tscn")
const BLENDER := preload("res://assets/models/raft/mariner_chest.glb")
const FINISH := preload("res://shaders/nautical.gdshader")
const NAMES := ["Tripo", "Blender 2.79"]
const YAW := -0.52
const PITCH := 0.37
var _angle := YAW
var _pitch := PITCH
var _zoom := 1.0
var _view := 3
var _twilight := false
var _models: Array[Node3D] = []
var _triangles: Array[int] = []

@onready var _camera: Camera3D = $Camera
@onready var _labels: Control = $Overlay/Labels


func _ready() -> void:
	var chest := STARTER.instantiate()
	var tripo: Node3D = chest.get_node("NavalChestModel")
	chest.remove_child(tripo)
	chest.free()
	for i in range(2):
		var pivot := Node3D.new()
		add_child(pivot)
		_models.append(pivot)
		var visual: Node3D = tripo if i == 0 else BLENDER.instantiate()
		pivot.add_child(visual)
		if i == 1:
			var finish := ShaderMaterial.new()
			finish.shader = FINISH
			visual.get_node("Mariner").material_override = finish
		visual.position.y = -0.27
		var count := 0
		for part: MeshInstance3D in pivot.find_children("*", "MeshInstance3D", true, false):
			for surface in range(part.mesh.get_surface_count()):
				var indices: int = part.mesh.surface_get_array_index_len(surface)
				count += floori((indices if indices else part.mesh.surface_get_array_len(surface)) / 3.0)
		_triangles.append(count)
	_labels.draw.connect(_overlay)
	_labels.resized.connect(_layout)
	_layout()


func _layout() -> void:
	var size := _labels.size
	if size.y <= 0.0:
		return
	var split := _view == 3
	var aspect := size.x / size.y
	_camera.size = maxf(1.26, (2.37 if split else 1.18) / aspect) / _zoom
	for i in range(2):
		var pivot := _models[i]
		pivot.visible = split or _view == i + 1
		pivot.position.x = (i - 0.5) * aspect * _camera.size * 0.5 if split else 0.0
		pivot.basis = Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, _angle)
	_labels.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle += event.relative.x * 0.011
		_pitch = clampf(_pitch + event.relative.y * 0.009, -1.55, 1.55)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = minf(2.4, _zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxf(0.72, _zoom / 1.1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3:
				_view = event.keycode - KEY_1 + 1
				_zoom = 1.0
			KEY_L: _twilight = not _twilight
			KEY_R:
				_angle = YAW
				_pitch = PITCH
				_zoom = 1.0
				_view = 3
				_twilight = false
		$Key.light_energy = 0.29 if _twilight else 1.36
		$Rim.light_energy = 0.93 if _twilight else 1.58
		$WorldEnvironment.environment.ambient_light_energy = 0.43 if _twilight else 0.93
		$Background/Water.material.set_shader_parameter("light_level", 0.45 if _twilight else 1.0)
	else:
		return
	_layout()


func _overlay() -> void:
	var size := _labels.size
	var font := ThemeDB.fallback_font
	var color := Color("f5eee1")
	var accent := Color("8ce0d5")
	var split := _view == 3
	var width := size.x / (2.0 if split else 1.0)
	if split:
		_labels.draw_line(Vector2(width, 32), Vector2(width, size.y-83), Color("92c5ca45"))
	for i in range(2):
		if not _models[i].visible:
			continue
		var x := i * width if split else 0.0
		_labels.draw_string(font, Vector2(x, 48), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, width, 25, color)
		var digits := "%d" % _triangles[i]
		if digits.length() > 3:
			digits = digits.insert(digits.length()-3, ".")
		_labels.draw_string(font, Vector2(x, 74), digits + " triângulos", HORIZONTAL_ALIGNMENT_CENTER, width, 16, accent)
	_labels.draw_line(Vector2(44, size.y-67), size-Vector2(44, 67), Color("92c5ca45"))
	var hint := "Arrastar   Girar       Roda   Zoom       1 / 2   Isolar       3   Comparar       L   Luz       R   Restaurar"
	_labels.draw_string(font, Vector2(0, size.y-26), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, clampi(int(size.x / 65), 11, 17), color)
