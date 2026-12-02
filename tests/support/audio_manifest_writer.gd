extends SceneTree
## Writes docs/AUDIO_MANIFEST.md - every sound the game knows, its file name,
## how it plays, its volume level, what ships, what the user's recordings
## committed in this repository's custom/audio/ supply (City Has a Voice), the
## files in use for the zones' hooks and what each is for (AudioManifest):
##   godot --headless --path . -s tests/support/audio_manifest_writer.gd
## tests/unit/test_audio_manifest_doc.gd checks the file stays in step.

const OUT := "res://docs/AUDIO_MANIFEST.md"


func _initialize() -> void:
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(AudioManifest.render(AssetResolver.new(ProjectSettings.globalize_path("res://custom")), false))
	f.close()
	print("wrote ", OUT)
	quit()
