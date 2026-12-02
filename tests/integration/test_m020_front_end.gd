extends GutTest
## M020: the game opens on the main menu; New Game starts a fresh playthrough in a slot; two
## slots keep independent games; saving and loading put the world back; the M019 save is
## imported into a slot and left untouched; Return to Main Menu and Continue.

const FRONT := preload("res://src/frontend/front_end.tscn")

var fe: FrontEnd
var dir := ""


func _config(g: Node) -> void:
	g.set("opening_enabled", false)
	g.set("callouts_enabled", false)
	g.set("street_talk_enabled", false)
	g.set("quiet_streets", true)
	g.set("settings_path", "")
	g.set("command_source", func(_c: PlayerController) -> PlayerCommand: return PlayerCommand.new())


func _make(legacy := "") -> void:
	fe = FRONT.instantiate()
	fe.settings_path = ""
	fe.saves_dir = dir
	fe.legacy_path = legacy if legacy != "" else dir.path_join("no_legacy.json")
	fe.override_root = OS.get_user_data_dir().path_join("tests_without_overrides/custom")
	fe.configure_game = _config
	add_child_autofree(fe)
	await wait_process_frames(2)


func before_each() -> void:
	dir = "user://m020_saves_%d" % randi()
	DirAccess.make_dir_recursive_absolute(dir)


func after_each() -> void:
	get_tree().paused = false
	if is_instance_valid(fe):
		fe.queue_free()
	await wait_process_frames(2)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func _game() -> Node2D:
	return fe.game_scene


func test_opens_on_the_menu_and_new_games_are_independent() -> void:
	await _make()
	assert_null(fe.game_scene, "no city built on the menu")
	assert_true(fe._menu.visible, "the main menu")
	assert_true(fe._buttons["continue"].disabled, "nothing to continue")
	# a new game in slot 1: money changed, saved by hand
	fe.start_game("", 1)
	await wait_physics_frames(3)
	var g := _game()
	assert_not_null(g)
	var fresh_money: int = g.rackets.money
	assert_true(g.saves.is_new_game())
	g.rackets.money += 12345
	assert_true(g.save_to_slot(1), "saved in slot 1")
	# a second new game in slot 2: fresh, nothing inherited
	fe.return_to_menu()
	await wait_physics_frames(2)
	assert_false(fe._buttons["continue"].disabled, "Continue now")
	fe.start_game("", 2)
	await wait_physics_frames(3)
	g = _game()
	assert_eq(g.rackets.money, fresh_money, "a new game inherits no money")
	assert_true(g.saves.is_new_game())
	g.walker.place(Vector2(2350, 600), 0.0)
	await wait_physics_frames(2)
	assert_true(g.save_to_slot(2))
	assert_eq(fe.slots.last_played(), 2)
	# loading slot 1 from the game: its money and its own playthrough
	var pt2: String = g.playthrough
	fe.load_from_game(fe.slots.manual_path(1), 1)
	await wait_physics_frames(4)
	g = _game()
	assert_eq(g.rackets.money, fresh_money + 12345, "slot 1's game")
	assert_ne(g.playthrough, pt2, "a different playthrough")
	assert_eq(fe.slots.last_played(), 1, "Continue follows the game being played")
	# the autosave goes to slot 1's autosave, never a manual slot
	g.rackets.money += 5
	assert_true(g.save_game())
	assert_true(FileAccess.file_exists(fe.slots.auto_path(1)))
	assert_eq(int(SaveGame.read(fe.slots.manual_path(1)).rackets.money), fresh_money + 12345, "the manual save untouched")
	assert_eq(fe.slots.continue_path(), fe.slots.auto_path(1), "Continue: slot 1's newest file")
	# slot 2 untouched, with where Danny stood
	var two := SaveGame.read(fe.slots.manual_path(2))
	assert_eq(int(two.rackets.money), fresh_money)
	assert_lt(Vector2(two.place.x, two.place.y).distance_to(Vector2(2350, 600)), 2.0, "where he was")
	assert_eq(String(two.meta.kind), "manual")
	assert_true(String(two.meta.place) != "", "the save names the place")


func test_the_legacy_save_is_imported_and_kept() -> void:
	var legacy := dir.path_join("chicago1932_save.json")
	var src := "res://tests/fixtures/saves"
	var files := Array(DirAccess.get_files_at(src)).filter(func(f: String) -> bool: return f.ends_with(".json"))
	files.sort()
	var text := FileAccess.get_file_as_string(src.path_join(files[-1]))
	var f := FileAccess.open(legacy, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	await _make(legacy)
	assert_eq(FileAccess.get_file_as_string(legacy), text, "the original is untouched")
	assert_true(fe.slots.occupied(1), "imported into slot 1")
	assert_string_contains(fe._notice.text, "Slot 1")
	assert_false(fe._buttons["continue"].disabled)
	fe.start_game(fe.slots.continue_path(), 1)
	await wait_physics_frames(3)
	assert_false(_game().saves.is_new_game(), "the imported game is played")
	assert_eq(_game().rackets.night, int(JSON.parse_string(text).rackets.night), "its night")
	fe.return_to_menu()
	await wait_physics_frames(2)
	assert_eq(FileAccess.get_file_as_string(legacy), text, "still untouched after playing")
	# a second start does not import again
	fe.queue_free()
	await wait_process_frames(2)
	await _make(legacy)
	assert_false(fe.slots.occupied(2), "imported once")


func test_a_broken_save_is_reported_not_reset() -> void:
	var legacy := dir.path_join("broken.json")
	var f := FileAccess.open(legacy, FileAccess.WRITE)
	f.store_string("{ this is not json")
	f.close()
	await _make(legacy)
	assert_string_contains(fe._notice.text, "could not be read")
	assert_eq(fe.slots.first_free(), 1, "nothing imported")
	assert_eq(FileAccess.get_file_as_string(legacy), "{ this is not json", "kept as it was")
	# an unreadable slot file is listed as such and cannot be loaded
	var bad := FileAccess.open(fe.slots.manual_path(3), FileAccess.WRITE)
	bad.store_string("garbage")
	bad.close()
	assert_true(fe.slots.meta_of(fe.slots.manual_path(3)).get("broken", false))
	assert_eq(fe.slots.latest_path(3), "")
