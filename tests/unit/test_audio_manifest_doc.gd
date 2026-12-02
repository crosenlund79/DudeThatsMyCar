extends GutTest
## Soundscape Preparation: docs/AUDIO_MANIFEST.md (every sound the game knows,
## from AudioCatalogue, with the user's recordings committed in custom/audio/) is generated and must stay in step (regenerate:
## godot --headless --path . -s tests/support/audio_manifest_writer.gd).


func test_the_audio_manifest_matches_the_catalogue() -> void:
	var with_repo := AudioManifest.render(AssetResolver.new(ProjectSettings.globalize_path("res://custom")), false)
	assert_eq(FileAccess.get_file_as_string("res://docs/AUDIO_MANIFEST.md"), with_repo,
		"docs/AUDIO_MANIFEST.md is out of date: run the writer")


func test_every_sound_is_listed_once_with_its_file_name() -> void:
	var text := AudioManifest.render()
	for e in AudioCatalogue.entries():
		assert_eq(text.count("| `%s` |" % e.name), 1, e.name)
