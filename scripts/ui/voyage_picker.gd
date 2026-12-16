extends VBoxContainer

signal selected(slot: int)
signal cancelled
signal layout_changed

const FACE := preload("res://assets/ui/menu/EBGaramond.ttf")
var _replacing := false
var _pending := 0


func _ready() -> void:
	$Actions/Back.pressed.connect(back)
	$Actions/Replace.pressed.connect(_accept)


func open(entries: Array[Dictionary], replacing: bool) -> void:
	_replacing = replacing
	for child in $Rows.get_children():
		$Rows.remove_child(child)
		child.queue_free()
	for entry in entries:
		_add_row(entry)
	show()
	_show_list()


func _show_list() -> void:
	_pending = 0
	$Heading/Title.text = "Quatro viagens salvas" if _replacing else "Diário de bordo"
	$Message.text = "Escolha qual viagem deseja substituir." if _replacing else "Escolha a viagem que deseja continuar."
	$Rows.show()
	$Actions/Replace.hide()
	$Actions/Back.text = "Cancelar" if _replacing else "Voltar"
	$Actions/Back.grab_focus()
	if not _replacing:
		for button: Button in $Rows.get_children():
			if not button.disabled:
				button.grab_focus()
				break
	layout_changed.emit()


func _add_row(entry: Dictionary) -> void:
	var button := Button.new()
	button.name = "Voyage%d" % entry.slot
	button.custom_minimum_size.y = 61
	button.disabled = not entry.valid and not _replacing
	button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
	button.pressed.connect(_choose.bind(entry))
	$Rows.add_child(button)
	var body := VBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 13)
	body.offset_top = 0
	body.offset_bottom = 0
	body.add_theme_constant_override("separation", 0)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(line)
	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", FACE)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("f0ce90"))
	title.text = "Viagem %02d" % entry.slot
	line.add_child(title)
	var date := Label.new()
	date.text = entry.date
	date.add_theme_font_size_override("font_size", 15)
	line.add_child(date)
	var details := Label.new()
	details.add_theme_font_size_override("font_size", 13)
	details.add_theme_color_override("font_color", Color("b4c6c5"))
	details.text = _duration(entry.elapsed)
	if entry.backup:
		details.text += "   ·   Cópia de segurança"
	if not entry.valid:
		details.text = "Não foi possível recuperar esta viagem."
	body.add_child(details)


func _duration(seconds: int) -> String:
	if seconds < 0:
		return "Viagem importada"
	var minutes := floori(seconds / 60.0)
	if minutes == 0:
		return "Menos de 1 min de jogo"
	if minutes < 60:
		return "%d min de jogo" % minutes
	return "%d h %02d min de jogo" % [floori(minutes / 60.0), minutes % 60]


func _choose(entry: Dictionary) -> void:
	if not _replacing:
		selected.emit(entry.slot)
		return
	_pending = entry.slot
	$Heading/Title.text = "Apagar a Viagem %02d?" % _pending
	$Message.text = "%s\nVocê perderá esta viagem e a cópia de segurança dela. A partida atual ocupará a vaga." % entry.date
	$Rows.hide()
	$Actions/Back.text = "Voltar"
	$Actions/Replace.show()
	$Actions/Back.grab_focus()
	layout_changed.emit()


func _accept() -> void:
	if _replacing and _pending > 0:
		selected.emit(_pending)


func back() -> void:
	if _pending > 0:
		_show_list()
	else:
		cancelled.emit()
