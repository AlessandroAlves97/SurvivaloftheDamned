extends Node3D

# F6 studio. Both instances use the real meshes, light, fin pivots and swim cycle.
const FISH := preload("res://scenes/creatures/fish.tscn")
const Fish := preload("res://scripts/creatures/fish.gd")
const ANGLES := [-1.91, -1.93, -1.84, -2.25]
const FRAMES := [0.90, 1.00, 1.09, 1.19]
enum View { BOTH, ORIGINAL, BLENDER, COLLECTION }

const WHITE := Color("e9f6fb")
const SEA := Color("78ded4")

@onready var _labels: Control = $Overlay/Labels
@onready var _camera: Camera3D = $Camera
var _models: Array[Fish] = []
var _counts: Array[int] = []
var _view := View.BOTH
var _species := Fish.Species.REEF
var _yaw: float = ANGLES[_species]
var _pitch := 0.0
var _zoom := 1.0
var _frozen := false
var _dark := false


func _ready() -> void:
	_labels.draw.connect(_overlay)
	_labels.resized.connect(_layout)
	_load_species()


func _load_species() -> void:
	for model in _models:
		model.free()
	_models.clear()
	_counts.clear()
	var all_species := _view == View.COLLECTION
	_yaw = 0.0 if all_species else ANGLES[_species]
	_camera.position.y = 0.094 if not all_species and _species == Fish.Species.LANTERN else 0.018
	for i in range(Fish.NAMES.size() if all_species else 2):
		var fish := FISH.instantiate() as Fish
		fish.species = (i as Fish.Species) if all_species else _species
		fish.use_blender_model = all_species or i == 1
		fish.collision_layer = 0
		add_child(fish)
		fish.set_process(false)
		fish._swim_cycle = 0.0
		fish.animate_swim(0.0)
		_models.append(fish)
		# Keep each lure from illuminating the adjacent model when zooming.
		if fish._lure_light:
			fish._lure_light.light_cull_mask = 1 << i
		var count := 0
		for part: MeshInstance3D in fish.visuals.get_children():
			part.layers = 1 << i
			var mesh := part.mesh as ArrayMesh
			if not mesh:
				continue
			for surface in range(mesh.get_surface_count()):
				var indices := mesh.surface_get_array_index_len(surface)
				var vertices := indices if indices > 0 else mesh.surface_get_array_len(surface)
				count += floori(vertices / 3.0)
		_counts.append(count)
	_layout()


func _layout() -> void:
	if _labels.size.x <= 0 or _labels.size.y <= 0:
		return
	var aspect := _labels.size.x / _labels.size.y
	var collection := _view == View.COLLECTION
	var frame: float = 2.22 if collection else FRAMES[_species]
	var spread := 1.78 if collection or _view == View.BOTH else 0.94
	_camera.size = maxf(frame, frame * spread / aspect) / _zoom
	for i in range(_models.size()):
		var model := _models[i]
		model.visible = collection or _view == View.BOTH or _view == i + 1
		var angle := _yaw
		if collection:
			angle += ANGLES[i] if i % 2 == 0 else -ANGLES[i]
			model.position.y = (0.218 if i < 2 else -0.207) * _camera.size
			if i == Fish.Species.LANTERN:
				model.position.y -= 0.108
		model.position.x = (i % 2 - 0.5) * _camera.size * aspect * 0.5 if collection or _view == View.BOTH else 0.0
		model.basis = Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, angle)
		if collection:
			model.scale = Vector3.ONE * [1.6, 1.17, 1.39, 1.0][i]
	_labels.queue_redraw()


func _process(delta: float) -> void:
	if not _frozen:
		for model in _models:
			model.animate_swim(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_yaw += event.relative.x * 0.011
		_pitch = clampf(_pitch + event.relative.y * 0.008, -PI * 0.5, PI * 0.5)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = minf(2.2, _zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxf(0.75, _zoom / 1.1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var previous_view := _view
		match event.keycode:
			KEY_LEFT, KEY_RIGHT:
				_species = wrapi(_species + (1 if event.keycode == KEY_RIGHT else -1), 0, Fish.NAMES.size()) as Fish.Species
				if _view == View.COLLECTION:
					_view = View.BOTH
				_load_species()
				return
			KEY_1: _view = View.ORIGINAL
			KEY_2: _view = View.BLENDER
			KEY_3: _view = View.BOTH
			KEY_4: _view = View.COLLECTION
			KEY_SPACE: _frozen = not _frozen
			KEY_L: _lighting(not _dark)
			KEY_R:
				_zoom = 1.0
				_yaw = ANGLES[_species]
				_pitch = 0.0
				_view = View.BOTH
				_frozen = false
				_lighting(false)
			_: return
		if (_view == View.COLLECTION) != (previous_view == View.COLLECTION):
			_zoom = 1.0
			_pitch = 0.0
			_load_species()
			return
	else:
		return
	_layout()


func _lighting(dark: bool) -> void:
	_dark = dark
	$Key.light_energy = 0.08 if dark else 1.30
	$Rim.light_energy = 0.38 if dark else 2.1
	$WorldEnvironment.environment.ambient_light_energy = 0.18 if dark else 0.83
	$Background/Water.material.set_shader_parameter("light_level", 0.31 if dark else 1.0)


func _overlay() -> void:
	var width := _labels.size.x
	var height := _labels.size.y
	var scale_factor := minf(width / 1152.0, height / 648.0)
	if scale_factor <= 0.0:
		return
	_labels.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * scale_factor)
	width /= scale_factor
	height /= scale_factor
	var font := ThemeDB.fallback_font
	var separator := Color("426271", 0.54)
	var hint := Color("b9d2dd")
	if _view == View.COLLECTION:
		for i in range(_models.size()):
			var x := width * (0.25 if i % 2 == 0 else 0.75)
			var y := height * (0.082 if i < 2 else 0.512)
			_labels.draw_string(font, Vector2(x - 180, y), Fish.NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 360, 21, WHITE)
	else:
		var center := width / 2
		_labels.draw_string(font, Vector2(center - 130, 47), "‹   " + Fish.NAMES[_species] + "   ›", HORIZONTAL_ALIGNMENT_CENTER, 260, 19, WHITE)
		_labels.draw_string(font, Vector2(center - 130, 72), "←   Espécie   →", HORIZONTAL_ALIGNMENT_CENTER, 260, 14, SEA)
		if _view == View.BOTH:
			_labels.draw_line(Vector2(width / 2, 95), Vector2(width / 2, height - 96), separator, 1.0)
		for i in range(2):
			if not _models[i].visible:
				continue
			var x := width * ((0.25 + i * 0.5) if _view == View.BOTH else 0.20)
			var source := "Sculta" if _species == Fish.Species.LANTERN else "Blender 2.79"
			var nameplate := "Godot original" if i == 0 else source
			var text := str(_counts[i])
			if text.length() > 3:
				text = text.insert(text.length() - 3, ".")
			text += " triângulos"
			_labels.draw_string(font, Vector2(x - 190, 47), nameplate, HORIZONTAL_ALIGNMENT_CENTER, 380, 24, WHITE)
			_labels.draw_string(font, Vector2(x - 190, 73), text, HORIZONTAL_ALIGNMENT_CENTER, 380, 15, SEA)
	_labels.draw_line(Vector2(42, height - 66), Vector2(width - 42, height - 66), separator, 1.0)
	var actions := [
		["Arrastar", "Girar"], ["Roda", "Zoom"], ["1 / 2", "Isolar"], ["3", "Comparar"], ["4", "Galeria"],
		["L", "Clarear" if _dark else "Escurecer"], ["Espaço", "Animar" if _frozen else "Pausar"], ["R", "Restaurar"]]
	var cursor := 44.0
	for pair: Array in actions:
		var key: String = pair[0]
		var key_width := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_labels.draw_string(font, Vector2(cursor, height - 28), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, SEA)
		_labels.draw_string(font, Vector2(cursor + key_width + 9, height - 28), pair[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, hint)
		cursor += (width - 76) / actions.size()
