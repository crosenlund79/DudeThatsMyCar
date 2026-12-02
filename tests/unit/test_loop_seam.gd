extends GutTest
## City Has a Voice: a bed whose loop jumps where its end meets its start is
## smoothed in memory (LoopSeam); a loop that runs on is left as recorded; the
## file is never touched.

const RATE := 8000


func _tone(frames: int, amp_from: float, amp_to: float, channels := 2) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(frames * channels)
	for i in frames:
		var a := lerpf(amp_from, amp_to, float(i) / frames)
		for c in channels:
			s[i * channels + c] = sin(TAU * 220.0 * i / RATE) * a
	return s


func test_a_level_jump_or_a_click_is_a_seam() -> void:
	var w := int(LoopSeam.WINDOW * RATE) * 2
	var even := _tone(RATE * 2, 0.3, 0.3)
	assert_false(LoopSeam.needs_seam(even.slice(0, w), even.slice(even.size() - w), 2), "a whole number of cycles: runs on")
	var falling := _tone(RATE * 2, 0.5, 0.1)
	assert_true(LoopSeam.needs_seam(falling.slice(0, w), falling.slice(falling.size() - w), 2), "loud start, quiet end")
	var clicked := even.duplicate()
	clicked[clicked.size() - 2] = 0.9
	clicked[clicked.size() - 1] = 0.9
	assert_true(LoopSeam.needs_seam(clicked.slice(0, w), clicked.slice(clicked.size() - w), 2), "a jump at the very end")


func test_the_blend_runs_the_end_into_the_start() -> void:
	var head := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
	var tail := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0, -1.0])
	var b := LoopSeam.blend(head, tail, 2)
	assert_eq(b.size(), 8)
	assert_lt(b[0], -0.7, "it begins as the old end went on")
	assert_gt(b[6], 0.7, "it ends as the old start")


func test_a_wav_bed_is_smoothed_in_memory_only_when_it_needs_it() -> void:
	var rough := _wav(_tone(RATE * 3, 0.6, 0.05))
	var frames := rough.get_length() * RATE
	assert_true(LoopSeam.apply(rough))
	assert_true(rough.has_meta("seam_smoothed"))
	assert_almost_eq(rough.get_length() * RATE, frames - LoopSeam.FADE * RATE, 1.0, "the blend's length shorter")
	assert_false(LoopSeam.apply(rough), "once")
	var smooth := _wav(_tone(RATE * 3, 0.3, 0.3))
	var before := smooth.data
	assert_false(LoopSeam.apply(smooth))
	assert_eq(smooth.data, before, "a loop that runs on: exactly as recorded")
	var ogg := AudioStreamOggVorbis.new()
	assert_false(LoopSeam.apply(ogg), "only a WAV's own samples")


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = true
	w.mix_rate = RATE
	var b := PackedByteArray()
	b.resize(samples.size() * 2)
	for i in samples.size():
		b.encode_s16(i * 2, int(samples[i] * 32767.0))
	w.data = b
	AssetResolver.set_looping(w)
	return w
