extends SceneTree
## Writes docs/AUDIO_MANIFEST.md - every sound the game knows, its file name,
## how it plays, its volume level, what ships and what it is for
## (AudioManifest, from what ships - never from a custom/ folder):
##   godot --headless --path . -s tests/support/audio_manifest_writer.gd
## tests/unit/test_audio_manifest_doc.gd checks the file stays in step.

const OUT := "res://docs/AUDIO_MANIFEST.md"


func _initialize() -> void:
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(AudioManifest.render())
	f.close()
	print("wrote ", OUT)
	quit()
