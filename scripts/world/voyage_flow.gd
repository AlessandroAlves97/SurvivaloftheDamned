extends RefCounted

const Slots := preload("res://scripts/world/voyage_slots.gd")
const WORLD := "res://scenes/world/main_world.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"


# Both Continue and the pause menu must prepare the islands before _ready.
static func embark(tree: SceneTree, scene: PackedScene, directory: String, slot := 0) -> Error:
	if not scene:
		return ERR_CANT_OPEN
	var voyages := Slots.new(directory, slot)
	var data := voyages.read(slot)
	if slot != 0 and data.is_empty():
		return ERR_FILE_CORRUPT
	var next := scene.instantiate()
	next.voyages = voyages
	next._resume_data = data
	var floor_node = next.get_node("SeaFloor")
	floor_node.voyage = data
	# A direct scene preview in the editor uses the classic diagnostic map.
	floor_node.world_seed = randi_range(1, 0x7ffffffe) if slot == 0 else int(data.get("world_seed", 0))
	return _change(tree, next)


static func main_menu(tree: SceneTree, directory: String) -> Error:
	var scene := load(MENU) as PackedScene
	if not scene:
		return ERR_CANT_OPEN
	var menu := scene.instantiate()
	menu.voyages = Slots.new(directory)
	menu.skip_intro = true
	return _change(tree, menu)


static func _change(tree: SceneTree, next: Node) -> Error:
	var error := tree.change_scene_to_node(next)
	if error == OK:
		tree.paused = false
	else:
		next.free()
	return error
