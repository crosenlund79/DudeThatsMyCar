class_name SaveGame
extends RefCounted
## The player's progress in one small JSON file (the sections and their owners:
## SaveSchema; reading, checking and writing them: Saves). An empty path means
## no saving at all (tests).

const DEFAULT_PATH := "user://chicago1932_save.json"


## M020: written safely - to `<path>.tmp` first, read back and checked, and only then put in
## place of the old file (kept as `<path>.bak` until the new one is there), so a crash or a full
## disk mid-write never leaves a half-written save. False when anything failed (the old file stays).
static func write(path: String, data: Dictionary) -> bool:
	if path == "":
		return false
	var out := data.duplicate()
	out["version"] = SaveSchema.VERSION
	var text := JSON.stringify(out, "\t")
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	var ok := f.get_error() == OK
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return false
	var bak := path + ".bak"
	var had := FileAccess.file_exists(path)
	if had:
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		if DirAccess.rename_absolute(path, bak) != OK:
			DirAccess.remove_absolute(tmp)
			return false
	if DirAccess.rename_absolute(tmp, path) != OK:
		if had:
			DirAccess.rename_absolute(bak, path)
		return false
	if had:
		DirAccess.remove_absolute(bak)
	return true


## M020: whether there is a save at `path` (or the copy kept while one was being replaced).
static func exists(path: String) -> bool:
	return path != "" and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"))


## The saved data, or {} when there is none (or it cannot be read). M014: a
## file that is there but cannot be read as a save is kept beside it
## (`<name>.unreadable.json`) before the game starts afresh and, in time,
## writes over it - so nothing is lost without a copy.
static func read(path: String) -> Dictionary:
	if path != "" and not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
		path = path + ".bak"  # M020: interrupted while being replaced: the previous save
	if path == "" or not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	var json := JSON.new()  # (parse quietly: a broken file is handled below, not an engine error)
	if json.parse(text) == OK and json.data is Dictionary:
		return json.data
	keep_unreadable(path, text)
	return {}


## Where an unreadable save is kept (beside it).
static func unreadable_path(path: String) -> String:
	return path.get_basename() + ".unreadable." + path.get_extension()


static func keep_unreadable(path: String, text: String) -> void:
	var copy := FileAccess.open(unreadable_path(path), FileAccess.WRITE)
	if copy != null:
		copy.store_string(text)
		copy.close()
	push_warning("Save %s could not be read; kept as %s. Starting afresh." % [path, unreadable_path(path)])
