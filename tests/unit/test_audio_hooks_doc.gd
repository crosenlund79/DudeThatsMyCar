extends GutTest
## docs/AUDIO_HOOKS.md (the optional zone and event sounds, and where they go)
## is generated from AudioZones and must stay in step (regenerate:
## godot --headless --path . -s tests/support/audio_hooks_writer.gd).

const Writer := preload("res://tests/support/audio_hooks_writer.gd")


func test_the_audio_hooks_list_matches_the_zones() -> void:
	assert_eq(FileAccess.get_file_as_string("res://docs/AUDIO_HOOKS.md"), Writer.render(),
		"docs/AUDIO_HOOKS.md is out of date: run the writer")
