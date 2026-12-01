extends GutTest
## docs/STREET_VOICES.md (the street's lines and where their recordings would
## go) is generated from ExchangeBook and must stay in step (regenerate:
## godot --headless --path . -s tests/support/street_voices_writer.gd).

const Writer := preload("res://tests/support/street_voices_writer.gd")


func test_the_recording_list_matches_the_lines() -> void:
	assert_eq(FileAccess.get_file_as_string("res://docs/STREET_VOICES.md"), Writer.render(),
		"docs/STREET_VOICES.md is out of date: run the writer")


func test_every_kind_is_explained() -> void:
	for e in ExchangeBook.EXCHANGES:
		assert_true(Writer.KIND_TEXT.has(e.kind), e.id)
