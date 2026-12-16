extends RefCounted

## Saved games only contain data. The scene and every resource come from the project.
const VERSION := 1
const MAX_BYTES := 32 * 1024 * 1024


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {}
	var envelope: Dictionary = json.data
	if not envelope.get("payload") is String or envelope.payload.sha256_text() != envelope.get("checksum"):
		return {}
	if json.parse(envelope.payload) != OK or not json.data is Dictionary:
		return {}
	var state: Dictionary = json.data
	if state.get("version") != VERSION or not state.has_all(["stamp", "player", "raft", "islands", "chart",
			"hour", "chests", "barrel", "planks", "sharks", "hunt", "spawn", "spears"]):
		return {}
	if not state.player is Dictionary or not state.player.has_all(["pos", "hotbar", "inventory", "slot"]):
		return {}
	if not state.player.hotbar is Array or state.player.hotbar.size() != 6 or not state.player.inventory is Dictionary:
		return {}
	return state


static func read(path: String) -> Dictionary:
	var data := _read(path)
	if data.is_empty():
		data = _read(path + ".bak")
		if not data.is_empty():
			data.backup = true
	return data


static func write(path: String, state: Dictionary) -> Error:
	state.version = VERSION
	state.saved_at = Time.get_unix_time_from_system()
	state.stamp = Time.get_datetime_string_from_system(false, true)
	var payload := JSON.stringify(state, "", true, true)
	var contents := JSON.stringify({"checksum": payload.sha256_text(), "payload": payload})
	if contents.to_utf8_buffer().size() > MAX_BYTES:
		return ERR_OUT_OF_MEMORY
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(contents)
	file.flush()
	error = file.get_error()
	file.close()
	if error != OK or _read(temp).is_empty():
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CANT_WRITE

	# Only rotate verified files. Never replace a healthy backup with a broken primary.
	if not _read(path).is_empty():
		error = DirAccess.rename_absolute(path, path + ".bak")
	elif FileAccess.file_exists(path):
		error = DirAccess.remove_absolute(path)
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
	return error
