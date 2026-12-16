extends VBoxContainer

const Slots := preload("res://scripts/world/voyage_slots.gd")

@onready var _save: Button = $Buttons/Save
@onready var _load: Button = $Buttons/Load
@onready var _status: Label = $Status
@onready var _picker := $"../../VoyagePicker"
var _pending := ""


func _ready() -> void:
	_save.pressed.connect(_on_save_pressed)
	_load.pressed.connect(_on_load_pressed)
	visibility_changed.connect(_refresh)
	_picker.selected.connect(_replace)
	_picker.cancelled.connect(_close_picker)
	_picker.layout_changed.connect(_fit_panel)


func _refresh() -> void:
	if not is_visible_in_tree() or not get_tree().current_scene:
		return
	var world = get_tree().current_scene
	var voyages: Slots = world.voyages
	var state := voyages.read(voyages.current)
	_pending = ""
	_save.text = "Salvar partida"
	_load.text = "Carregar partida"
	_save.disabled = world.player.is_boarding
	_load.disabled = state.is_empty()
	if _save.disabled:
		_status.text = "Termine de subir para salvar."
	elif voyages.current == 0:
		_status.text = "Nova viagem · Ainda não salva"
	elif state.is_empty():
		_status.text = "Não foi possível ler a viagem atual."
	else:
		var label := "Viagem %02d" % voyages.current
		if state.get("backup", false):
			label += " · Reserva"
		_status.text = label + " · " + Slots.date_label(state)


func _confirm(action: String, question: String) -> void:
	_pending = action
	_save.text = "Confirmar"
	_load.text = "Cancelar"
	_load.disabled = false
	_save.disabled = false
	_status.text = question


func _on_save_pressed() -> void:
	var world = get_tree().current_scene
	if _pending.is_empty() and world.voyages.current != 0:
		_confirm("save", "Atualizar a Viagem %02d?" % world.voyages.current)
		return
	if _pending == "load":
		if world.load_voyage() != OK:
			_refresh()
			_status.text = "Falha ao carregar. Você continua aqui."
		return
	var result: Error = world.save_voyage()
	if result == ERR_ALREADY_IN_USE:
		choose_replacement()
	else:
		_show_result(result)


func _show_result(result: Error) -> void:
	_refresh()
	if result == OK:
		_status.text = "Viagem %02d salva · %s" % [get_tree().current_scene.voyages.current, Time.get_time_string_from_system().left(5)]
	else:
		_status.text = "Falha ao salvar. Confira o espaço em disco."


func _on_load_pressed() -> void:
	if not _pending.is_empty():
		_refresh()
		return
	_confirm("load", "Carregar e perder alterações não salvas?")


func choose_replacement() -> void:
	get_parent().hide()
	_picker.open(get_tree().current_scene.voyages.entries(), true)


func _fit_panel() -> void:
	get_tree().current_scene.player.pause_options_box.fit_panel()


func _close_picker() -> void:
	_picker.hide()
	get_parent().show()
	_save.grab_focus()
	_fit_panel()


func _replace(slot: int) -> void:
	var result: Error = get_tree().current_scene.save_voyage(slot)
	_close_picker()
	_show_result(result)
