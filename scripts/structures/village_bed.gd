extends "res://scripts/structures/raft_bed.gd"

var berth_id: String


func _ready() -> void:
	super()
	remove_from_group("interactable")
	add_to_group("village_bed")


func prompt(player) -> String:
	if player.day_night.is_night:
		return "[E] Definir retorno e dormir até o amanhecer"
	if player.home_berth == berth_id:
		return "[E] Voltar a renascer na jangada"
	return "[E] Definir ponto de renascimento"


func return_player(player: CharacterBody3D) -> void:
	player.global_position = get_parent().to_global(Vector3(0,.09,0))
	player.rotation = Vector3(0, global_rotation.y+PI, 0)
