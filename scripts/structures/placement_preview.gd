extends MeshInstance3D

const Art := preload("res://scripts/items/nautical_art.gd")
const Deck := preload("res://scripts/structures/raft_details.gd")
const PREVIEW := preload("res://shaders/placement.gdshader")
const MODELS := {"bed": &"Berth", "campfire": &"Hearth", "chest": &"Locker"}

var _ghost := ShaderMaterial.new()
var _item := ""
var _valid := false
var _cover: MeshInstance3D
var _clasp: MeshInstance3D


func _ready() -> void:
	_ghost.shader = PREVIEW
	# Draw after the transparent ocean, with depth testing against solid objects.
	_ghost.render_priority = 8
	material_override = _ghost
	_cover = Art.attach(self, &"Cover")
	_clasp = Art.attach(self, &"Clasp")
	for trim in [_cover, _clasp]:
		trim.material_override = _ghost
		trim.cast_shadow = SHADOW_CASTING_SETTING_OFF


func display(item: String, allowed: bool, width: float) -> void:
	if _item != item:
		_item = item
		var deck := item == "deck_tile"
		_ghost.set_shader_parameter("deck", deck)
		if item == "furnace":
			mesh = preload("res://scripts/structures/raft_furnace.gd").body_mesh()
		else:
			mesh = Deck.deck_mesh(width, 1) if deck else Art.mesh(MODELS[item])
		_cover.visible = item == "chest"
		_clasp.visible = item == "chest"
	if _valid != allowed:
		_valid = allowed
		_ghost.set_shader_parameter("allowed", allowed)
	show()
