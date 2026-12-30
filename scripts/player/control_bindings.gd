extends RefCounted

signal changed

# Positive codes are physical keys, negative codes are mouse buttons.
const DEFAULTS := {
	"sprint": [KEY_SHIFT],
	"move_forward": [KEY_W, KEY_UP], "move_backward": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "crouch": [KEY_CTRL, KEY_C],
	"interact": [KEY_E], "primary": [-MOUSE_BUTTON_LEFT], "secondary": [-MOUSE_BUTTON_RIGHT],
	"pickup_fixture": [KEY_R], "eat_item": [KEY_F], "drink_water": [KEY_G], "check_watch": [KEY_T],
	"toggle_map": [KEY_M], "toggle_inventory": [KEY_TAB, KEY_I, KEY_B],
	"hotbar_1": [KEY_1, KEY_KP_1], "hotbar_2": [KEY_2, KEY_KP_2],
	"hotbar_3": [KEY_3, KEY_KP_3], "hotbar_4": [KEY_4, KEY_KP_4],
	"hotbar_5": [KEY_5, KEY_KP_5], "hotbar_6": [KEY_6, KEY_KP_6],
}
# Wheel steps are discrete and contextual. Keep them out of held-key bindings.
const WHEEL_ACTIONS := {"turn_fixture_right": MOUSE_BUTTON_WHEEL_UP, "turn_fixture_left": MOUSE_BUTTON_WHEEL_DOWN}
const MOUSE_NAMES := {
	-MOUSE_BUTTON_LEFT: "Clique Esq.", -MOUSE_BUTTON_RIGHT: "Clique Dir.",
	-MOUSE_BUTTON_MIDDLE: "Meio", -MOUSE_BUTTON_XBUTTON1: "Mouse 4", -MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}
const KEY_NAMES := {
	KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_SPACE: "Espaço",
	KEY_CTRL: "Ctrl", KEY_SHIFT: "Shift", KEY_TAB: "Tab",
}

# All views (including dynamically created item slots) use the active InputMap.
static var _hints := {}

var path := "user://controles.cfg"
var keys := DEFAULTS.duplicate(true)
var toggle_sprint := false


static func code_for(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode else event.keycode
	if event is InputEventMouseButton:
		return -event.button_index
	return 0


static func valid(code: int) -> bool:
	return MOUSE_NAMES.has(code) or (code > 0 and code < KEY_UNKNOWN and code != KEY_ESCAPE and not OS.get_keycode_string(code).is_empty())


static func display(code: int) -> String:
	if code < 0:
		return MOUSE_NAMES[code]
	if KEY_NAMES.has(code):
		return KEY_NAMES[code]
	return OS.get_keycode_string(code).replace("Kp ", "Num ")


func label(action: String) -> String:
	return display(keys[action][0])


func load_settings() -> void:
	var config := ConfigFile.new()
	keys = DEFAULTS.duplicate(true)
	toggle_sprint = false
	if config.load(path) == OK:
		var saved = config.get_value("controles", "atalhos", {})
		if _valid_set(saved):
			keys = saved
		var mode = config.get_value("controles", "alternar_corrida", false)
		toggle_sprint = mode is bool and mode
	_apply()


func _valid_set(saved: Variant) -> bool:
	if not saved is Dictionary:
		return false
	var legacy: bool = not saved.has("pickup_fixture")
	if saved.size() != DEFAULTS.size() - int(legacy):
		return false
	var seen := {}
	for action: String in DEFAULTS:
		if legacy and action == "pickup_fixture":
			continue
		var row = saved.get(action)
		if not row is Array or row.size() != DEFAULTS[action].size():
			return false
		for code in row:
			if not code is int or not valid(code) or seen.has(code):
				return false
			seen[code] = true
	# Preserve old profiles, even when R is already in use.
	if legacy:
		for code: int in [KEY_R, KEY_H] + range(KEY_A, KEY_Z + 1) + range(KEY_0, KEY_9 + 1):
			if not seen.has(code):
				saved.pickup_fixture = [code]
				break
	return saved.has("pickup_fixture")


func owner_of(code: int) -> String:
	for action: String in keys:
		if code in keys[action]:
			return action
	return ""


func rebind(action: String, slot: int, code: int) -> Error:
	if not valid(code) or not keys.has(action) or slot < 0 or slot >= keys[action].size():
		return ERR_INVALID_PARAMETER
	# The menu confirms a swap before committing either side.
	var other := owner_of(code)
	if not other.is_empty():
		keys[other][keys[other].find(code)] = keys[action][slot]
	keys[action][slot] = code
	return _commit()


func switch_mode() -> Error:
	toggle_sprint = not toggle_sprint
	return _commit()


func reset_defaults() -> Error:
	keys = DEFAULTS.duplicate(true)
	toggle_sprint = false
	return _commit()


func _commit() -> Error:
	_apply()
	var config := ConfigFile.new()
	config.set_value("controles", "atalhos", keys)
	config.set_value("controles", "alternar_corrida", toggle_sprint)
	return config.save(path)


func _apply() -> void:
	for action: String in WHEEL_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var wheel := InputEventMouseButton.new()
			wheel.button_index = WHEEL_ACTIONS[action]
			InputMap.action_add_event(action, wheel)
	for action: String in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		else:
			Input.action_release(action)
			InputMap.action_erase_events(action)
		for code: int in keys[action]:
			if code < 0:
				var mouse := InputEventMouseButton.new()
				mouse.button_index = -code as MouseButton
				InputMap.action_add_event(action, mouse)
			else:
				var key := InputEventKey.new()
				key.physical_keycode = code as Key
				InputMap.action_add_event(action, key)
	_hints = {
		"E": label("interact"), "R": label("pickup_fixture"), "G": label("drink_water"), "F": label("eat_item"),
		"T": label("check_watch"), "M": label("toggle_map"), "Tab": label("toggle_inventory"),
		"W": label("move_forward"), "S": label("move_backward"),
		"A/D": label("move_left") + "/" + label("move_right"),
		"Clique Esq.": label("primary"), "Clique Esquerdo": label("primary"), "Dir.": label("secondary"),
		"Clique Esq. / F": label("primary") + " / " + label("eat_item"),
	}
	changed.emit()


# Resolve the original tokens once, even if two default shortcuts were swapped.
static func prompt(message: String) -> String:
	if not message.contains("["):
		return message
	var parts := message.split("[")
	for i in range(1, parts.size()):
		var token := parts[i].get_slice("]", 0)
		if _hints.has(token):
			parts[i] = _hints[token] + parts[i].substr(token.length())
	return "[".join(parts)
