extends GutTest
## City Has a Voice: a bed recorded far quieter than the zones' mix expects is
## brought part of the way up where it is played (BedLevel) - never turned
## down, never past the cap, a quiet block still quieter than a busy one.


func test_quiet_beds_part_way_up_and_never_down() -> void:
	assert_eq(BedLevel.makeup_db(-20.0), 0.0, "a bed at a normal level: as it is")
	assert_eq(BedLevel.makeup_db(BedLevel.REFERENCE_DB), 0.0)
	assert_eq(BedLevel.makeup_db(NAN), 0.0, "not measured: as it is")
	var residential := BedLevel.makeup_db(-38.8)
	assert_between(residential, 5.0, BedLevel.MAX_MAKEUP_DB)
	assert_lt(-38.8 + residential, -23.5, "still under a busy market's bed")
	assert_eq(BedLevel.makeup_db(-70.0), BedLevel.MAX_MAKEUP_DB, "capped")


func test_measured_from_a_wavs_own_samples() -> void:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = false
	w.mix_rate = 8000
	var b := PackedByteArray()
	b.resize(8000 * 4 * 2)
	for i in 8000 * 4:
		b.encode_s16(i * 2, int(sin(i * 0.37) * 0.1 * 32767.0))
	w.data = b
	assert_almost_eq(BedLevel.mean_db(w), linear_to_db(0.1 / sqrt(2.0)), 1.0, "a sine at 0.1: about -23 dB")
	assert_true(is_nan(BedLevel.mean_db(AudioStreamOggVorbis.new())), "an OGG: not measured")
