extends RefCounted

const Meshes := preload("res://scripts/items/survival_meshes.gd")
const WATCH_FACE := preload("res://assets/models/watch_face.svg")
const COMPASS_FACE := preload("res://assets/ui/items/compass.svg")
const LID := preload("res://assets/models/compass_lid.svg")

var compass: Node3D
var _card: MeshInstance3D
var _hour: Node3D
var _minute: Node3D
var _display: Label3D
var _last_minute := -1
var _brass := Meshes.material(Color("c69048"))
var _rim := Meshes.material(Color("f5ce85"))
var _leather := Meshes.material(Color("562e24"))


func fit(left_arm: Node3D, right_hand: Node3D) -> void:
	_brass.metallic = 0.38
	_brass.roughness = 0.36
	_rim.metallic = 0.25
	_rim.roughness = 0.32
	# Local X points towards the knuckles, Z is the outward face normal.
	var watch := Node3D.new()
	watch.name = "Wristwatch"
	left_arm.add_child(watch)
	watch.transform = Transform3D(Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP), Vector3(0, 0.026, -0.092))
	for offset: float in [-0.015, 0.0, 0.015]:
		var band := CylinderMesh.new()
		band.radial_segments = 24
		band.rings = 0
		band.height = 0.028 if offset == 0 else 0.0025
		band.top_radius = 0.039 if offset == 0 else 0.0395
		band.bottom_radius = band.top_radius
		var strap := Meshes.part(watch, band, _leather if offset == 0 else _brass, Vector3(offset, 0, -0.026))
		strap.rotation.z = PI / 2.0
		strap.scale.z = 0.756
	_dial(watch, WATCH_FACE, 0.029)
	Meshes.box(watch, Vector3(0.007, 0.009, 0.007), _brass, Vector3(0.030, 0, 0.005))
	# Mount the 24-hour window above the hands so it stays legible around half past.
	var lcd := Meshes.material(Color("051519"))
	lcd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Meshes.box(watch, Vector3(0.0158, 0.006, 0.0002), lcd, Vector3(0, -0.0076, 0.011))
	_display = Label3D.new()
	_display.font_size = 48
	_display.pixel_size = 0.000100
	_display.modulate = Color("cdffdb")
	_display.position = Vector3(0, -0.0076, 0.0114)
	watch.add_child(_display)
	_hour = _pointer(watch, 0.014, 0.0029, Color("ffba61"), 0.0101)
	_minute = _pointer(watch, 0.021, 0.0020, Color("ecffe0"), 0.0106)
	_disc(watch, 0.0025, 0.0015, 0.011, _rim)

	compass = Node3D.new()
	compass.name = "Compass"
	compass.position = Vector3(0, -0.050, -0.074)
	compass.hide()
	right_hand.add_child(compass)
	_make_case()
	_card = _dial(compass, COMPASS_FACE, 0.057)
	_disc(compass, 0.0045, 0.002, 0.010, _rim)
	var mark := Meshes.material(Color("ff522c"), 0.35)
	Meshes.box(compass, Vector3(0.004, 0.009, 0.003), mark, Vector3(0, 0.054, 0.01))
	var loop := TorusMesh.new()
	loop.inner_radius = 0.0095
	loop.outer_radius = 0.013
	loop.rings = 18
	loop.ring_segments = 6
	Meshes.part(compass, loop, _rim, Vector3(0, -0.077, -0.006)).rotation.x = PI / 2.0
	for part: Node in watch.find_children("*", "GeometryInstance3D", true, false) + compass.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_case() -> void:
	var oak := Meshes.material(Color("341f1b"))
	var bronze := Meshes.material(Color("a16936"))
	bronze.metallic = 0.51
	var hinge := Node3D.new()
	compass.add_child(hinge)
	hinge.position = Vector3(0, 0.067, 0.003)
	hinge.rotation.x = 0.61
	var lid := Node3D.new()
	hinge.add_child(lid)
	lid.position.y = 0.067
	for base: Node3D in [compass, lid]:
		var depth := 0.021 if base == compass else 0.010
		_octagon(base, 0.073, depth, -depth * 0.5, oak)
		_octagon(base, 0.074, 0.002, -depth, bronze)
		_octagon(base, 0.074, 0.002, 0.0, _brass)
		_octagon(base, 0.0705, 0.002, 0.001, oak)
	for side: float in [-1, 1]:
		for axis in [Vector3.RIGHT, Vector3.UP]:
			var trim := Meshes.box(compass, Vector3(0.129, 0.002, 0.001), _brass, axis * 0.026 * side + Vector3.BACK * 0.002)
			if axis == Vector3.RIGHT:
				trim.rotation.z = PI * 0.5
		Meshes.shaft(compass, Vector3(side * 0.003, 0.067, 0.003), Vector3(side * 0.024, 0.067, 0.003), 0.005, bronze)
		Meshes.box(hinge, Vector3(0.009, 0.014, 0.003), _rim, Vector3(side * 0.015, 0.006, 0.004))
	Meshes.box(compass, Vector3(0.014, 0.01, 0.016), bronze, Vector3(0, -0.068, -0.007))
	_artwork(lid, LID, 0.132, 0.0025)


func _octagon(parent: Node3D, radius: float, depth: float, z: float, mat: Material) -> void:
	var shape := CylinderMesh.new()
	shape.radial_segments = 8
	shape.rings = 0
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = depth
	var plate := Meshes.part(parent, shape, mat, Vector3.BACK * z)
	plate.basis = Basis(Vector3.BACK, PI / 8) * Basis(Vector3.RIGHT, PI / 2)


func update_time(hours: float) -> void:
	var minutes := floori(wrapf(hours, 0.0, 24.0) * 60.0)
	if minutes == _last_minute:
		return
	_last_minute = minutes
	_hour.rotation.z = -TAU * (minutes % 720) / 720.0
	_minute.rotation.z = -TAU * (minutes % 60) / 60.0
	_display.text = "%02d:%02d" % [floori(minutes / 60.0), minutes % 60]


func orient_compass(frame: Basis, forward: Vector3) -> void:
	compass.global_basis = frame * Basis(Vector3.RIGHT, -0.46) * Basis(Vector3.UP, -0.26)
	# Card rotates under a fixed index. East (+X) puts north to the left.
	_card.rotation.z = atan2(forward.x, -forward.z)


func _dial(parent: Node3D, texture: Texture2D, radius: float) -> MeshInstance3D:
	_disc(parent, radius, 0.014, 0, _brass)
	_disc(parent, radius * 1.02, 0.003, 0.006, _rim)
	return _artwork(parent, texture, radius * 1.94, 0.008)


func _artwork(parent: Node3D, texture: Texture2D, width: float, z: float) -> MeshInstance3D:
	var face := StandardMaterial3D.new()
	face.albedo_texture = texture
	face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dial := QuadMesh.new()
	dial.size = Vector2.ONE * width
	return Meshes.part(parent, dial, face, Vector3(0, 0, z))


func _disc(parent: Node3D, radius: float, depth: float, z: float, mat: Material) -> void:
	var disc := CylinderMesh.new()
	disc.radial_segments = 48
	disc.rings = 0
	disc.bottom_radius = radius
	disc.top_radius = radius
	disc.height = depth
	Meshes.part(parent, disc, mat, Vector3.BACK * z).rotation.x = PI / 2.0


func _pointer(parent: Node3D, length: float, width: float, tint: Color, z: float) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	var enamel := Meshes.material(tint)
	enamel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Meshes.box(pivot, Vector3(width, length, 0.0004), enamel, Vector3(0, length * 0.5, z))
	return pivot
