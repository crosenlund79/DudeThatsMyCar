class_name SaveSlots
extends RefCounted
## M020: the player's saves as five slots, each an independent playthrough - its manual save
## (`slot_N.json`, written only when the player saves into it) and its autosave
## (`slot_N_auto.json`, the game's own saves at its safe points, never a manual slot) - in
## `user://saves/`. Which slot was played last is kept in `index.cfg`, written only when a game
## starts, is loaded or is saved by hand into a slot, so Continue always goes back to that
## playthrough (to whichever of its two files is newer), never to another one merely because a
## file of it was written later. Each file carries a `meta` section (SaveMeta) for the lists.
## The M019 save (`user://chicago1932_save.json`) is imported once into a free slot and left
## untouched, with a copy kept beside the slots.

const COUNT := 5
const DIR := "user://saves"
const INDEX := "index.cfg"

var dir := DIR
## Read once per file and kept until it changes on disk (the lists ask often).
var _meta_cache := {}


func _init(p_dir := DIR) -> void:
	dir = p_dir
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)


func manual_path(slot: int) -> String:
	return dir.path_join("slot_%d.json" % slot)


func auto_path(slot: int) -> String:
	return dir.path_join("slot_%d_auto.json" % slot)


## The `meta` of the save at `path`: {} when there is no file; {"broken": true} when it cannot be read.
func meta_of(path: String) -> Dictionary:
	if not SaveGame.exists(path):
		return {}
	var real := path if FileAccess.file_exists(path) else path + ".bak"
	var stamp := FileAccess.get_modified_time(real)
	var cached: Dictionary = _meta_cache.get(real, {})
	if not cached.is_empty() and int(cached.stamp) == stamp:
		return cached.meta
	var meta := {}
	var text := FileAccess.get_file_as_string(real)
	var json := JSON.new()
	if json.parse(text) == OK and json.data is Dictionary and SaveSchema.validate(json.data).data is Dictionary \
			and not (json.data as Dictionary).is_empty():
		var data: Dictionary = json.data
		meta = (data.get("meta", {}) as Dictionary).duplicate() if data.get("meta") is Dictionary else {}
		if meta.is_empty():  # (a save from before M020: what can be told from its sections)
			var place: Dictionary = data.get("place", {}) if data.get("place") is Dictionary else {}
			var books: Dictionary = data.get("rackets", {}) if data.get("rackets") is Dictionary else {}
			meta = {"night": int(place.get("night", books.get("night", 1))), "minute": float(place.get("minute", -1.0)),
				"saved_at": float(stamp)}
	else:
		meta = {"broken": true}
	meta["saved_at"] = float(meta.get("saved_at", stamp))
	_meta_cache[real] = {"stamp": stamp, "meta": meta}
	return meta


## One slot as the lists show it: {slot, manual: meta, auto: meta, occupied, latest: path ("" none)}.
func info(slot: int) -> Dictionary:
	var m := meta_of(manual_path(slot))
	var a := meta_of(auto_path(slot))
	return {"slot": slot, "manual": m, "auto": a, "occupied": not m.is_empty() or not a.is_empty(),
		"latest": latest_path(slot)}


## The newer readable file of the slot (manual or autosave), "" when it has none.
func latest_path(slot: int) -> String:
	var best := ""
	var best_at := -1.0
	for path in [manual_path(slot), auto_path(slot)]:
		var m := meta_of(path)
		if m.is_empty() or m.get("broken", false):
			continue
		if float(m.saved_at) > best_at:
			best_at = float(m.saved_at)
			best = path
	return best


func occupied(slot: int) -> bool:
	return SaveGame.exists(manual_path(slot)) or SaveGame.exists(auto_path(slot))


## The first slot with nothing in it (0: all taken).
func first_free() -> int:
	for s in range(1, COUNT + 1):
		if not occupied(s):
			return s
	return 0


# ---------------------------------------------------------------- the index

func _index() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(dir.path_join(INDEX))
	return cfg


func _set_index(key: String, value: Variant) -> void:
	var cfg := _index()
	cfg.set_value("saves", key, value)
	cfg.save(dir.path_join(INDEX))


## The slot played last (0: none, or its files are gone or unreadable).
func last_played() -> int:
	var s := int(_index().get_value("saves", "last_played", 0))
	return s if s >= 1 and s <= COUNT and latest_path(s) != "" else 0


func set_last_played(slot: int) -> void:
	_set_index("last_played", slot)


## What Continue loads: the latest file of the slot played last ("" when there is nothing).
func continue_path() -> String:
	var s := last_played()
	return latest_path(s) if s > 0 else ""


## Both files of a slot gone (and the index forgets it if it was the last played).
func delete(slot: int) -> void:
	for path in [manual_path(slot), auto_path(slot)]:
		for p in [path, path + ".bak", path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
	_meta_cache.clear()
	if int(_index().get_value("saves", "last_played", 0)) == slot:
		_set_index("last_played", 0)


## Only the autosave of a slot (a new manual save there replaces the playthrough's record).
func delete_auto(slot: int) -> void:
	for p in [auto_path(slot), auto_path(slot) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	_meta_cache.clear()


# ---------------------------------------------------------------- the M019 save

## Brings the single save of the earlier versions into the first free slot, once: the original
## file is never written or moved (a copy is also kept in the saves folder). Returns
## {status: "none" | "imported" | "unreadable" | "full" | "done", slot, message}.
func import_legacy(legacy_path: String = SaveGame.DEFAULT_PATH) -> Dictionary:
	var cfg := _index()
	if not FileAccess.file_exists(legacy_path):
		return {"status": "none", "slot": 0, "message": ""}
	if bool(cfg.get_value("saves", "legacy_done", false)):
		return {"status": "done", "slot": int(cfg.get_value("saves", "legacy_slot", 0)), "message": ""}
	var text := FileAccess.get_file_as_string(legacy_path)
	var json := JSON.new()
	var copy := dir.path_join("legacy_backup_" + legacy_path.get_file())
	if not FileAccess.file_exists(copy):
		var f := FileAccess.open(copy, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
			f.close()
	if json.parse(text) != OK or not json.data is Dictionary or (json.data as Dictionary).is_empty():
		_set_index("legacy_done", true)
		return {"status": "unreadable", "slot": 0, "message": "Your save from the earlier version could not be read, so it was not imported. "
			+ "It has been left as it was (%s), with a copy beside your new saves." % ProjectSettings.globalize_path(legacy_path)}
	var slot := first_free()
	if slot == 0:
		return {"status": "full", "slot": 0, "message": "Your save from the earlier version is waiting to be imported: free a slot (delete one) and restart the game."}
	var data: Dictionary = json.data
	var checked := SaveSchema.validate(SaveSchema.migrate(data))
	var place: Dictionary = data.get("place", {}) if data.get("place") is Dictionary else {}
	var books: Dictionary = data.get("rackets", {}) if data.get("rackets") is Dictionary else {}
	var out := data.duplicate(true)
	out["meta"] = {"name": "Imported from the earlier version", "night": int(place.get("night", books.get("night", 1))),
		"minute": float(place.get("minute", -1.0)), "place": "", "saved_at": float(FileAccess.get_modified_time(legacy_path)),
		"playthrough": "legacy-%d" % FileAccess.get_modified_time(legacy_path), "kind": "manual", "imported": true}
	if not SaveGame.write(manual_path(slot), out):
		return {"status": "failed", "slot": 0, "message": "Your save from the earlier version could not be copied into a slot (the disk may be full). It is untouched."}
	cfg = _index()
	cfg.set_value("saves", "legacy_done", true)
	cfg.set_value("saves", "legacy_slot", slot)
	if int(cfg.get_value("saves", "last_played", 0)) == 0:
		cfg.set_value("saves", "last_played", slot)
	cfg.save(dir.path_join(INDEX))
	_meta_cache.clear()
	var note := "" if checked.problems.is_empty() else " Some parts could not be used and start afresh: %s." % "; ".join(checked.problems)
	return {"status": "imported", "slot": slot, "message": "Your game from the earlier version is now in Slot %d. The original file is kept as it was.%s" % [slot, note]}
