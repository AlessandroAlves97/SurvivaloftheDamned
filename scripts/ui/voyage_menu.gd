extends VBoxContainer

const VoyageFile := preload("res://scripts/world/voyage_file.gd")

@onready var _save: Button = $Buttons/Save
@onready var _load: Button = $Buttons/Load
@onready var _status: Label = $Status
var _pending := ""
var _exists := false


func _ready() -> void:
	_save.pressed.connect(_on_save_pressed)
	_load.pressed.connect(_on_load_pressed)
	visibility_changed.connect(_refresh)


func _refresh() -> void:
	if not is_visible_in_tree() or not get_tree().current_scene:
		return
	var world = get_tree().current_scene
	var path: String = world.save_path
	var state := VoyageFile.read(path)
	_exists = FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")
	_pending = ""
	_save.text = "Salvar partida"
	_load.text = "Carregar partida"
	_save.disabled = world.player.is_boarding
	_load.disabled = state.is_empty()
	if _save.disabled:
		_status.text = "Termine de subir para salvar."
	elif state.is_empty():
		_status.text = "Não foi possível ler a partida." if _exists else "Nenhuma partida salva"
	else:
		var stamp := String(state.stamp)
		var date := "%s/%s/%s · %s" % [stamp.substr(8, 2), stamp.substr(5, 2), stamp.left(4), stamp.substr(11, 5)]
		_status.text = ("Reserva" if state.get("backup", false) else "Último save") + " · " + date


func _confirm(action: String, question: String) -> void:
	_pending = action
	_save.text = "Confirmar"
	_load.text = "Cancelar"
	_load.disabled = false
	_save.disabled = false
	_status.text = question


func _on_save_pressed() -> void:
	if _pending.is_empty() and _exists:
		_confirm("save", "Substituir a partida salva?")
		return
	var world = get_tree().current_scene
	if _pending == "load":
		var result: Error = world.load_voyage()
		if result != OK:
			_refresh()
			_status.text = "Falha ao carregar. Você continua aqui."
		return
	var result: Error = world.save_voyage()
	_refresh()
	if result != OK:
		_status.text = "Falha ao salvar. Confira o espaço em disco."
	else:
		_status.text = "Partida salva · " + Time.get_time_string_from_system().left(5)


func _on_load_pressed() -> void:
	if not _pending.is_empty():
		_refresh()
		return
	_confirm("load", "Carregar e perder alterações não salvas?")
