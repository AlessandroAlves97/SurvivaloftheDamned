extends RefCounted

const Catalog := preload("res://scripts/items/item_catalog.gd")
const Art := preload("res://scripts/items/nautical_art.gd")
const MODELS := {"apple": &"Apple", "banana": &"Banana", "coconut": &"Coconut"}
const CLUSTERS := {
	"coconut": [Vector3(0.82, 4.05, 0.18), Vector3(0.38, 3.97, 0.42), Vector3(0.38, 4.07, -0.06)],
	"banana": [Vector3(0.54, 2.14, 0.13), Vector3(0.36, 2.17, -0.10), Vector3(0.36, 1.92, 0.09)],
	"apple": [Vector3(1.14, 2.09, 1.07), Vector3(-1.58, 2.49, 0.73), Vector3(-0.27, 1.88, -1.14)]
}


static func model(item: String) -> ArrayMesh:
	return Art.mesh(MODELS[item])


# The banana mesh represents one three-fruit bunch, even after falling.
static func harvest_prompt(action: String, item: String) -> String:
	var label := "cacho · 3 bananas" if item == "banana" else String(Catalog.ITEMS[item].name).to_lower()
	return "[E] %s %s" % [action, label]


static func give_crop(player: Node, item: String) -> void:
	var amount := 3 if item == "banana" else 1
	var title := "bananas" if item == "banana" else String(Catalog.ITEMS[item].name).to_lower()
	player.receive_resources({item: amount}, "+%d %s" % [amount, title])
