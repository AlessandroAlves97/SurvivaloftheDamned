extends "res://scripts/experiments/sculta_studio.gd"

const Fish := preload("res://scripts/creatures/fish.gd")
const FISH_SCENE := preload("res://scenes/creatures/fish.tscn")
const Rig := preload("res://scripts/creatures/blender_fish.gd")
const ALTERNATIVES := [
	preload("res://assets/models/sculta/fish/reef.glb"),
	preload("res://assets/models/sculta/fish/fan.glb"),
	preload("res://assets/models/sculta/fish/silver.glb"),
	preload("res://assets/models/creatures/anglerfish.glb"),
]
var _paused := false


func _init() -> void:
	_titles = Fish.NAMES
	_sources = ["Blender", "Blender", "Blender", "Blender"]
	_angles = [Vector3(0.04, -1.93, 0), Vector3(0.04, -1.86, 0),
		Vector3(0.07, -1.91, 0), Vector3(0.05, -2.32, 0)]
	_extents = [0.91, 1.03, 1.16, 1.32]
	_offsets = [0.03, 0.03, 0.03, 0.03]
	_extra_keys = ["Espaço", "Pausar"]


func _populate(pivot: Node3D, side: int) -> void:
	var fish := FISH_SCENE.instantiate() as Fish
	fish.species = _item as Fish.Species
	fish.collision_layer = 0
	pivot.add_child(fish)
	fish.set_process(false)
	fish.position = Vector3(0, -0.10, -0.01) if fish.lure.visible else Vector3(0, -0.018, -0.061)
	# Keep Blender on the left and Sculta on the right, even after adoption.
	_current_side = 1 if fish.species == Fish.Species.LANTERN else 0
	if side != _current_side:
		var rig := Rig.new(ALTERNATIVES[_item])
		var glow := rig.fit(fish.visuals)
		if fish.lure.visible:
			fish._lure_light.position = glow
	# Prevent the other specimen's lure from illuminating this side.
	for piece: MeshInstance3D in fish.visuals.get_children():
		piece.layers = 1 << side
	if fish.lure.visible:
		fish._lure_light.light_cull_mask = 1 << side
	fish._swim_cycle = 0
	fish.animate_swim(0)


func _process(delta: float) -> void:
	if not _paused:
		for pivot in _models:
			var fish := pivot.get_child(0) as Fish
			fish.animate_swim(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		_paused = not _paused
		_extra_keys[1] = "Retomar" if _paused else "Pausar"
		_labels.queue_redraw()
		return
	super._unhandled_input(event)
