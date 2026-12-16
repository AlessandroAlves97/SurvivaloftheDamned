extends RefCounted

## Slot zero is an unsaved session. A new game never inherits the previous slot.
const VoyageFile := preload("res://scripts/world/voyage_file.gd")
const LIMIT := 4
const FILE := "viagem.json"

var root: String
var current: int


func _init(directory := "user://", slot := 0) -> void:
	root = directory
	current = slot


func path_for(slot: int) -> String:
	assert(slot >= 1 and slot <= LIMIT)
	return root.path_join("viagens/%02d" % slot).path_join(FILE)


func _occupied(slot: int) -> bool:
	var path := path_for(slot)
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func first_free() -> int:
	for slot in range(1, LIMIT + 1):
		if not _occupied(slot):
			return slot
	return 0


func _prepare() -> Error:
	# If the game closed between the two renames, restore the untouched voyage.
	for slot in range(1, LIMIT + 1):
		var folder := path_for(slot).get_base_dir()
		if DirAccess.dir_exists_absolute(folder + ".anterior"):
			if not DirAccess.dir_exists_absolute(folder):
				var result := DirAccess.rename_absolute(folder + ".anterior", folder)
				if result != OK:
					return result
			else:
				_clear_staging(folder + ".anterior")

	# Import both original files together. Leave the user's originals untouched.
	var legacy := root.path_join(FILE)
	var first := path_for(1).get_base_dir()
	if DirAccess.dir_exists_absolute(first) or not (FileAccess.file_exists(legacy) or FileAccess.file_exists(legacy + ".bak")):
		return OK
	var staging := first + ".legado"
	var error := DirAccess.make_dir_recursive_absolute(staging)
	if error != OK:
		return error
	for suffix in ["", ".bak"]:
		var source := legacy + str(suffix)
		if FileAccess.file_exists(source):
			var target := staging.path_join(FILE) + str(suffix)
			error = DirAccess.copy_absolute(source, target)
			if error != OK or FileAccess.get_sha256(source) != FileAccess.get_sha256(target):
				return ERR_FILE_CANT_WRITE
	return DirAccess.rename_absolute(staging, first)


func read(slot: int) -> Dictionary:
	if slot < 1 or slot > LIMIT:
		return {}
	return VoyageFile.read(path_for(slot))


static func date_label(state: Dictionary) -> String:
	var stamp := str(state.stamp)
	return "%s/%s/%s   %s" % [stamp.substr(8, 2), stamp.substr(5, 2), stamp.left(4), stamp.substr(11, 5)]


func entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _prepare() != OK:
		push_warning("Não foi possível preparar a pasta de viagens.")
	for slot in range(1, LIMIT + 1):
		if not _occupied(slot):
			continue
		var state := read(slot)
		result.append({
			"slot": slot, "valid": not state.is_empty(),
			"backup": state.get("backup", false),
			"date": date_label(state) if not state.is_empty() else "Arquivo ilegível",
			"stamp": str(state.get("stamp", "")), "saved_at": state.get("saved_at", 0.0),
			"elapsed": int(state.get("elapsed", -1))
		})
	result.sort_custom(func(a, b):
		if a.saved_at != b.saved_at:
			return a.saved_at > b.saved_at
		return a.stamp > b.stamp)
	return result


func save(state: Dictionary, replace_slot := 0) -> Error:
	# An established voyage only ever reads/writes its own folder.
	if current != 0:
		if replace_slot != 0:
			return ERR_INVALID_PARAMETER
		return VoyageFile.write(path_for(current), state)
	var error := _prepare()
	if error != OK:
		return error
	if replace_slot != 0:
		if replace_slot < 1 or replace_slot > LIMIT or first_free() != 0:
			return ERR_INVALID_PARAMETER
		error = _replace(replace_slot, state)
		if error == OK:
			current = replace_slot
		return error
	var slot := first_free()
	if slot == 0:
		return ERR_ALREADY_IN_USE
	error = VoyageFile.write(path_for(slot), state)
	if error == OK:
		current = slot
	return error


# Stage a verified save in a separate folder. Never rotate the discarded
# voyage into the new one's backup, even if the primary file is corrupted.
func _replace(slot: int, state: Dictionary) -> Error:
	var folder := path_for(slot).get_base_dir()
	var temp := folder + ".nova"
	var previous := folder + ".anterior"
	if DirAccess.dir_exists_absolute(temp) and not _clear_staging(temp):
		return ERR_FILE_CANT_WRITE
	var error := VoyageFile.write(temp.path_join(FILE), state)
	if error != OK:
		return error
	error = DirAccess.rename_absolute(folder, previous)
	if error != OK:
		return error
	error = DirAccess.rename_absolute(temp, folder)
	if error != OK:
		if DirAccess.rename_absolute(previous, folder) != OK:
			push_warning("A viagem anterior será recuperada ao reabrir o menu.")
		return error
	if not _clear_staging(previous):
		push_warning("A pasta antiga não pôde ser removida por completo.")
	return OK


static func _clear_staging(folder: String) -> bool:
	for suffix in ["", ".bak", ".tmp"]:
		var path := folder.path_join(FILE) + str(suffix)
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	return DirAccess.remove_absolute(folder) == OK
