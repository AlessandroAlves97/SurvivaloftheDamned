extends Control

const Slots := preload("res://scripts/world/voyage_slots.gd")
const Flow := preload("res://scripts/world/voyage_flow.gd")
const Bindings := preload("res://scripts/player/control_bindings.gd")
const INTRO_LENGTH := 3.65

enum Screen { OPENING, HOME, VOYAGES, SETTINGS, NEW_GAME, QUIT, LOADING }

var voyages := Slots.new()
var _entries: Array[Dictionary] = []
var skip_intro := false
var controls := Bindings.new()
var _screen := Screen.OPENING
var _elapsed := 0.0
var _summary := ""
var _previous: Button
var _fade_in: Tween

@onready var _sea := $Depths
@onready var _front := $Front
@onready var _choices := $Front/Choices
@onready var _continue: Button = $Front/Choices/Continue
@onready var _options := $Panel/Margin/OptionsBox
@onready var _picker := $Panel/Margin/VoyagePicker
@onready var _dialog := $Panel/Margin/Confirm


func _ready() -> void:
	get_window().title = "Survival of the Damned"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	controls.load_settings()
	_options.setup(controls)
	_options.menu_volume_changed.connect(_set_volume)
	_start_audio()
	_read_voyage()
	_choices.get_node("NewGame").pressed.connect(_new_game)
	_continue.pressed.connect(_continue_game)
	_picker.selected.connect(_launch)
	_picker.cancelled.connect(_back)
	_picker.layout_changed.connect(_options.fit_panel)
	_choices.get_node("Quit").pressed.connect(_open_panel.bind(Screen.QUIT))
	_choices.get_node("Options").pressed.connect(_open_panel.bind(Screen.SETTINGS))
	_options.get_node("BackBtn").pressed.connect(_back)
	_dialog.get_node("Actions/Back").pressed.connect(_back)
	_dialog.get_node("Actions/Accept").pressed.connect(_accept)
	for item: Button in _choices.get_children():
		item.focus_entered.connect(_hint.bind(item))
		if item == _continue or item.disabled:
			item.mouse_entered.connect(_hint.bind(item))
			item.mouse_exited.connect(_restore_hint)
	resized.connect(_layout)
	_layout()
	_front.hide()
	if skip_intro:
		_finish_intro()
	else:
		_intro(0.0)


func _start_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var level: float = _options.get_node("Volume").ratio
	$Ocean.play()
	_fade_in = create_tween()
	_fade_in.tween_property($Ocean, "volume_linear", level, 0.32)
	if not skip_intro:
		$Bell.volume_linear = level
		$Bell.play()


func _set_volume(level: float) -> void:
	if _fade_in and _fade_in.is_valid():
		_fade_in.kill()
	$Ocean.volume_linear = level
	$Bell.volume_linear = level


func _read_voyage() -> void:
	_entries = voyages.entries()
	var valid := _entries.filter(func(entry): return entry.valid)
	_continue.disabled = valid.is_empty()
	_continue.focus_mode = Control.FOCUS_NONE if valid.is_empty() else Control.FOCUS_ALL
	_continue.mouse_default_cursor_shape = Control.CURSOR_ARROW if valid.is_empty() else Control.CURSOR_POINTING_HAND
	if valid.is_empty():
		_summary = "Nenhuma partida salva." if _entries.is_empty() else "Não foi possível ler as viagens salvas."
		return
	var latest: Dictionary = valid.front()
	var label := "Cópia de segurança" if latest.backup else "Última viagem"
	_summary = "%s   ·   %s" % [label, latest.date]
	if _entries.size() > 1:
		_summary = "%d viagens   ·   %s" % [_entries.size(), _summary]


func _continue_game() -> void:
	if _entries.size() == 1:
		_launch(_entries[0].slot)
	else:
		_open_panel(Screen.VOYAGES)



func _layout() -> void:
	var factor := minf(size.y / 648.0, size.x / 975.0)
	var center := maxf(size.x * 0.246, 238.0 * factor)
	_front.scale = Vector2.ONE * factor
	_front.position = (Vector2(center, size.y * 0.5) - Vector2(250, 300) * factor).round()
	$Opening.size = Vector2.ONE * factor * 144.0
	if $Panel.visible:
		_options.fit_panel()


func _process(delta: float) -> void:
	if _screen != Screen.OPENING:
		return
	_elapsed += delta
	if _elapsed >= INTRO_LENGTH:
		_finish_intro()
	else:
		_intro(_elapsed)


func _intro(t: float) -> void:
	$Curtain.modulate.a = 1.0 - smoothstep(0.0, 0.64, t)
	$Opening.position = size * Vector2(0.5, 0.35 + 0.14 * smoothstep(0.0, 1.0, t) + 0.08 * smoothstep(1.2, 1.94, t)) - $Opening.size * 0.5
	$Opening.modulate.a = smoothstep(0.05, 0.88, t) * (1.0 - smoothstep(1.15, 1.84, t))
	_sea.reveal = smoothstep(1.25, 2.85, t)
	_front.visible = t >= 1.84
	$Front/Anchor.modulate.a = smoothstep(1.84, 2.64, t)
	$Front/Title.modulate.a = smoothstep(1.96, 2.92, t)
	$Front/Title.material.set_shader_parameter("gleam", lerpf(-0.25, 1.38, smoothstep(2.12, 3.63, t)))
	for i in _choices.get_child_count():
		var at := 2.73 + 0.095 * i
		_choices.get_child(i).modulate.a = smoothstep(at, at + 0.53, t)
	_choices.position.y = 298.0 + 10.0 * (1.0 - smoothstep(2.73, INTRO_LENGTH, t))


func _finish_intro() -> void:
	_intro(INTRO_LENGTH)
	$Opening.hide()
	$Curtain.hide()
	_screen = Screen.HOME
	set_process(false)
	_focus_home()


func _focus_home() -> void:
	if not _previous or _previous.disabled:
		_previous = _choices.get_node("NewGame") if _continue.disabled else _continue
	_previous.grab_focus()
	_hint(_previous)


func _hint(button: Button) -> void:
	if _screen != Screen.HOME:
		return
	if button == _continue:
		$Front/Hint.text = _summary
	elif button == $Front/Choices/Multiplayer:
		$Front/Hint.text = "Multiplayer em breve."
	else:
		$Front/Hint.text = ""


func _restore_hint() -> void:
	var button := get_viewport().gui_get_focus_owner() as Button
	if button:
		_hint(button)
	else:
		$Front/Hint.text = ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	if _screen == Screen.LOADING:
		get_viewport().set_input_as_handled()
	elif _screen == Screen.OPENING:
		get_viewport().set_input_as_handled()
		if event.is_pressed() and not event.is_echo():
			_finish_intro()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _screen == Screen.HOME:
			_open_panel(Screen.QUIT)
		else:
			_back()
	elif _screen == Screen.HOME and (event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down")):
		_move_focus(-1 if event.is_action_pressed("ui_up") else 1)
		get_viewport().set_input_as_handled()


func _move_focus(direction: int) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if not focused:
		_focus_home()
		return
	var i := focused.get_index()
	for step in _choices.get_child_count():
		i = wrapi(i + direction, 0, _choices.get_child_count())
		var button := _choices.get_child(i) as Button
		if not button.disabled:
			button.grab_focus()
			break


func _new_game() -> void:
	if _entries.is_empty():
		_launch(0)
	else:
		_open_panel(Screen.NEW_GAME)


func _open_panel(screen: Screen) -> void:
	_previous = get_viewport().gui_get_focus_owner() as Button
	_screen = screen
	_front.hide()
	_sea.shade = 0.68
	_options.visible = screen == Screen.SETTINGS
	_dialog.visible = screen == Screen.QUIT or screen == Screen.NEW_GAME
	$Panel.show()
	if screen == Screen.VOYAGES:
		_picker.open(_entries, false)
	elif _options.visible:
		_options.tabs.grab_focus()
	else:
		var closing := screen == Screen.QUIT
		_dialog.get_node("Question").text = "Encerrar sessão" if closing else "Nova viagem?"
		var message := "A nova partida terá seu próprio espaço. Suas outras viagens serão preservadas."
		if _entries.size() == Slots.LIMIT:
			message = "As quatro vagas estão ocupadas. Ao salvar pela primeira vez, você precisará escolher qual viagem substituir."
		_dialog.get_node("Message").text = "Você quer fechar o jogo?" if closing else message
		_dialog.get_node("Actions/Accept").text = "Sair" if closing else "Começar"
		_dialog.get_node("Actions/Back").grab_focus()
	_options.fit_panel()


func _accept() -> void:
	if _screen == Screen.QUIT:
		await _fade_out()
		get_tree().quit()
	elif _screen == Screen.NEW_GAME:
		_launch(0)


func _back() -> void:
	$Panel.hide()
	_picker.hide()
	_options.hide()
	_dialog.hide()
	_sea.shade = 0.0
	_screen = Screen.HOME
	_front.show()
	_focus_home()


func _fade_out() -> void:
	_screen = Screen.LOADING
	$Curtain.show()
	if _fade_in and _fade_in.is_valid():
		_fade_in.kill()
	var fade := create_tween().set_parallel()
	fade.tween_property($Ocean, "volume_linear", 0.0, 0.35)
	fade.tween_property($Bell, "volume_linear", 0.0, 0.35)
	fade.tween_property($Curtain, "modulate:a", 1.0, 0.38)
	await fade.finished
	$Ocean.stop()
	$Bell.stop()
	await get_tree().create_timer(0.08).timeout


func _launch(slot: int) -> void:
	if _screen == Screen.LOADING:
		return
	$Curtain/Loading.show()
	await _fade_out()
	var scene := load(Flow.WORLD) as PackedScene
	if Flow.embark(get_tree(), scene, voyages.root, slot) == OK:
		return
	_read_voyage()
	if DisplayServer.get_name() != "headless":
		$Ocean.play()
	_set_volume(_options.get_node("Volume").ratio)
	_back()
	$Front/Hint.text = "Falha ao abrir a viagem. Confira a partida salva." if slot != 0 else "Não foi possível iniciar a viagem."
	$Curtain/Loading.hide()
	await create_tween().tween_property($Curtain, "modulate:a", 0.0, 0.25).finished
	$Curtain.hide()
