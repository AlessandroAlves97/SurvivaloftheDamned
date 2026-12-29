extends VBoxContainer

signal menu_volume_changed(level: float)
signal general_changed(sensitivity: float, fov: float, preset: int)

const PROFILE := "user://opcoes.cfg"
const Bindings := preload("res://scripts/player/control_bindings.gd")
const LABELS := {
	"sprint": "Correr / nadar rápido", "move_forward": "Avançar", "move_backward": "Recuar",
	"move_left": "Ir à esquerda", "move_right": "Ir à direita", "jump": "Pular / subir na água",
	"crouch": "Agachar / mergulhar", "interact": "Interagir", "primary": "Ação principal / remar",
	"secondary": "Ação secundária / ré", "pickup_fixture": "Recolher mobília", "eat_item": "Comer", "drink_water": "Beber / pescar",
	"check_watch": "Ver horas", "toggle_map": "Mapa", "toggle_inventory": "Inventário",
}
const SECTIONS := {"sprint": "MOVIMENTO", "interact": "AÇÕES", "hotbar_1": "BARRA RÁPIDA"}
const HELP := "Clique em um atalho e pressione uma tecla ou um botão do mouse."
const GOLD := Color("ffcf7e")
const CYAN := Color("8ad3df")

var profile_path := PROFILE
var has_profile := false
var _dirty := false
var bindings: Bindings
var _buttons := {}
var _mode: Button
var _action := ""
var _slot := 0
var _conflict := 0

@onready var tabs: TabBar = $Tabs
@onready var _scroll: ScrollContainer = $Shortcuts/Scroll
@onready var _status: Label = $Shortcuts/Help
@onready var _panel: PanelContainer = $"../.."


func _ready() -> void:
	set_process_input(false)
	$SensSlider.value_changed.connect(_adjust)
	$FovSlider.value_changed.connect(_adjust)
	$Volume.value_changed.connect(_set_volume)
	$WorldVolume.value_changed.connect(_update_world_audio)
	$Shake.toggled.connect(func(_enabled): _dirty = true)
	$Graphics.item_selected.connect(_select_graphics)
	tabs.add_tab("Geral")
	tabs.add_tab("Atalhos")
	tabs.tab_changed.connect(_show_tab)
	$Shortcuts/Reset.pressed.connect(_restore)
	visibility_changed.connect(_on_visibility)
	get_viewport().size_changed.connect(fit_panel)


func setup(settings: Bindings) -> void:
	bindings = settings
	_load_profile()
	_apply_world_audio()
	if not has_profile:
		_update_general()
	for action: String in Bindings.DEFAULTS:
		if SECTIONS.has(action):
			var section := Label.new()
			section.text = SECTIONS[action]
			section.add_theme_color_override("font_color", CYAN)
			section.add_theme_font_size_override("font_size", 13)
			section.custom_minimum_size.y = 26
			_scroll.get_child(0).add_child(section)
		_add_row(action)
	_refresh()


func _load_profile() -> void:
	var config := ConfigFile.new()
	if config.load(profile_path) == OK:
		var world_level = config.get_value("audio", "world", 60.0)
		if world_level is float and is_finite(world_level):
			$WorldVolume.set_value_no_signal(world_level)
		$Shake.set_pressed_no_signal(config.get_value("video", "shake", true) == true)
		var level = config.get_value("audio", "menu", 45.0)
		if level is float and is_finite(level):
			$Volume.set_value_no_signal(level)
			_update_volume()
		var sens = config.get_value("video", "sensitivity", 0.0022)
		var fov = config.get_value("video", "fov", 75.0)
		var preset = config.get_value("video", "preset", 0)
		if sens is float and fov is float and preset is int and is_finite(sens) and is_finite(fov):
			has_profile = true
			apply_general(sens, fov, preset)


func apply_general(sens: float, fov: float, preset: int) -> void:
	$SensSlider.set_value_no_signal(sens)
	$FovSlider.set_value_no_signal(fov)
	$Graphics.select(clampi(preset, 0, $Graphics.item_count - 1))
	_update_general()


func shake_enabled() -> bool:
	return $Shake.button_pressed


func _update_world_audio(_value: float) -> void:
	_dirty = true
	_apply_world_audio()


func _apply_world_audio() -> void:
	$WorldVolumeLabel.text = "Som da partida   %d%%" % roundi($WorldVolume.value)
	var bus := AudioServer.get_bus_index("Partida")
	AudioServer.set_bus_mute(bus, $WorldVolume.value <= 0.0)
	AudioServer.set_bus_volume_linear(bus, maxf(0.0001, $WorldVolume.ratio))


func _set_volume(_value: float) -> void:
	_dirty = true
	_update_volume()


func _update_volume() -> void:
	$VolumeLabel.text = "Som do menu   %d%%" % roundi($Volume.value)
	menu_volume_changed.emit($Volume.ratio)


func _select_graphics(preset: int) -> void:
	$Graphics.select(preset)
	_adjust()


func _adjust(_value := 0.0) -> void:
	_dirty = true
	_update_general()


func _update_general() -> void:
	var sens: float = $SensSlider.value
	var fov: float = $FovSlider.value
	$SensLabel.text = "Sensibilidade do mouse   %d%%" % roundi(sens * 100.0 / 0.0022)
	$FovLabel.text = "Campo de visão   %d°" % roundi(fov)
	general_changed.emit(sens, fov, $Graphics.selected)


func save_profile() -> void:
	if not _dirty:
		return
	var config := ConfigFile.new()
	config.set_value("audio", "menu", $Volume.value)
	config.set_value("audio", "world", $WorldVolume.value)
	config.set_value("video", "shake", $Shake.button_pressed)
	config.set_value("video", "sensitivity", $SensSlider.value)
	config.set_value("video", "fov", $FovSlider.value)
	config.set_value("video", "preset", $Graphics.selected)
	if config.save(profile_path) == OK:
		_dirty = false
		has_profile = true
	else:
		push_warning("Não foi possível salvar as opções gerais.")


func _title(action: String) -> String:
	return LABELS.get(action, "Espaço " + action.right(1))


func _add_row(action: String) -> void:
	var row := HBoxContainer.new()
	row.name = action
	row.add_theme_constant_override("separation", 7)
	_scroll.get_child(0).add_child(row)
	var title := Label.new()
	title.text = _title(action)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	_buttons[action] = []
	for index in bindings.keys[action].size():
		var key := _button(row)
		key.pressed.connect(_listen.bind(action, index))
		_buttons[action].append(key)
	if action == "sprint":
		_mode = _button(row)
		_mode.pressed.connect(_toggle_mode)
		_mode.add_theme_color_override("font_color", GOLD)
		_mode.add_theme_color_override("font_hover_color", GOLD)
	# Align the first binding of every action in the same column.
	var spacer := Control.new()
	spacer.custom_minimum_size.x = (4 - row.get_child_count()) * 115 + 4
	row.add_child(spacer)


func _button(row: HBoxContainer) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(108, 32)
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(5)
		style.set_border_width_all(1)
		style.bg_color = Color("0c1c28") if state == "normal" else Color("204154")
		style.border_color = Color("365769") if state == "normal" else CYAN
		button.add_theme_stylebox_override(state, style)
	row.add_child(button)
	return button


func _refresh(message := HELP) -> void:
	_action = ""
	_conflict = 0
	set_process_input(false)
	_status.text = message
	_status.add_theme_color_override("font_color", Color("c1d5dc"))
	for action: String in _buttons:
		for i in _buttons[action].size():
			var button: Button = _buttons[action][i]
			button.text = Bindings.display(bindings.keys[action][i])
			button.tooltip_text = "Alterar • " + _title(action) + " (" + button.text + ")"
			button.remove_theme_color_override("font_color")
	_mode.text = "Pressionar" if bindings.toggle_sprint else "Segurar"
	_mode.tooltip_text = "Clique para alternar entre manter o botão apertado e pressionar uma vez para ligar ou desligar."


func _saved(result: Error, message: String) -> void:
	_refresh(message if result == OK else "Alteração aplicada, mas não foi possível salvar os atalhos.")


func _restore() -> void:
	_saved(bindings.reset_defaults(), "Atalhos originais restaurados. Mantenha Shift pressionado para correr.")


func _toggle_mode() -> void:
	var result := bindings.switch_mode()
	var key := bindings.label("sprint")
	var hint := "Pressione %s para correr e pressione de novo para parar." if bindings.toggle_sprint else "Mantenha %s pressionado para correr ou nadar mais rápido."
	_saved(result, hint % key)


func _listen(action: String, index: int) -> void:
	_action = action
	_slot = index
	_conflict = 0
	var key: Button = _buttons[action][index]
	key.text = "…"
	key.add_theme_color_override("font_color", GOLD)
	_status.text = "Escolha o atalho de “%s”. Esc cancela." % _title(action)
	_status.add_theme_color_override("font_color", GOLD)
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if _action.is_empty() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var code := Bindings.code_for(event)
	if code == KEY_ESCAPE:
		_refresh()
		return
	if not Bindings.valid(code):
		_status.text = "Escolha uma tecla ou um botão do mouse. Esc cancela."
		return
	var other := bindings.owner_of(code)
	if not other.is_empty() and other != _action and _conflict != code:
		_conflict = code
		_status.text = "Já em “%s”. Repita para trocar os atalhos ou use Esc." % _title(other)
		return
	var message := "%s   ·   %s" % [_title(_action), Bindings.display(code)]
	if not other.is_empty() and other != _action:
		message += "      %s   ·   %s" % [_title(other), Bindings.display(bindings.keys[_action][_slot])]
	_saved(bindings.rebind(_action, _slot, code), message)


func _on_visibility() -> void:
	if not is_visible_in_tree():
		save_profile()
		tabs.current_tab = 0
		if not _action.is_empty():
			_refresh()
	fit_panel()


func _show_tab(index: int) -> void:
	for node: Control in [$SensLabel, $SensSlider, $FovLabel, $FovSlider, $VolumeLabel, $Volume, $WorldVolumeLabel, $WorldVolume, $Shake, $Graphics]:
		node.visible = index == 0
	$Shortcuts.visible = index == 1
	if index == 1:
		_scroll.scroll_vertical = 0
		_refresh()
	fit_panel()


func fit_panel() -> void:
	var view := get_viewport_rect().size
	_scroll.custom_minimum_size = Vector2(clampf(view.x - 86, 560, 610), clampf(view.y - 292, 100, 392))
	# PanelContainer grows around the center, but needs to shrink after closing the list.
	_center_panel.call_deferred()


func _center_panel() -> void:
	# A scene change may detach the panel before this deferred resize.
	if not is_inside_tree():
		return
	_panel.reset_size()
	var view := get_viewport_rect().size
	var factor := minf(1.0, minf((view.x - 16) / _panel.size.x, (view.y - 16) / _panel.size.y))
	_panel.scale = Vector2.ONE * maxf(0.1, factor)
	_panel.position = ((view - _panel.size * _panel.scale) * 0.5).round()
