class_name LoopSeam
extends RefCounted
## City Has a Voice: a bed recorded with a jump where its end meets its start
## (a click, or a level that drops at the loop) is smoothed where it is
## played - in memory, never in the file: the last FADE seconds are blended
## into the first FADE seconds (equal power) and the loop made that much
## shorter, so the end runs on into the start. Only a WAV loaded as 16-bit
## PCM is touched, and only when its seam is audible (needs_seam); a loop
## that already runs on is left exactly as recorded. Only the two ends are
## read, so a long bed costs no more than a short one. Pure but for `apply`.

## Each end is measured over this long (s).
const WINDOW := 0.1
## The blend (s).
const FADE := 0.5
## A seam: the ends' levels differ by more than this (dB)...
const LEVEL_JUMP_DB := 3.0
## ...or the step from the last frame to the first is this many times the usual step there.
const STEP_JUMP := 8.0


## Whether a loop whose first WINDOW is `head` and last WINDOW is `tail`
## (interleaved samples, -1..1, `channels`) jumps where they meet.
static func needs_seam(head: PackedFloat32Array, tail: PackedFloat32Array, channels: int) -> bool:
	if head.size() < channels * 8 or tail.size() < channels * 8:
		return false
	if absf(linear_to_db(maxf(_rms(head), 1e-6)) - linear_to_db(maxf(_rms(tail), 1e-6))) > LEVEL_JUMP_DB:
		return true
	var usual := (_mean_step(head, channels) + _mean_step(tail, channels)) * 0.5
	var jump := 0.0
	for c in channels:
		jump = maxf(jump, absf(head[c] - tail[tail.size() - channels + c]))
	return jump > maxf(usual * STEP_JUMP, 0.02)


## The new start of the loop: `head` (its first FADE) faded in over `tail`
## (its last FADE, which is cut off) faded out - equal power, same length.
static func blend(head: PackedFloat32Array, tail: PackedFloat32Array, channels: int) -> PackedFloat32Array:
	var frames := mini(head.size(), tail.size()) / maxi(channels, 1)
	var out := PackedFloat32Array()
	out.resize(frames * channels)
	for i in frames:
		var t := (float(i) + 0.5) / frames
		var g_head := sin(t * PI * 0.5)
		var g_tail := cos(t * PI * 0.5)
		for c in channels:
			out[i * channels + c] = head[i * channels + c] * g_head + tail[i * channels + c] * g_tail
	return out


## Smooths a WAV bed's seam in memory when it needs it (once). Returns whether it did.
static func apply(stream: AudioStream) -> bool:
	var wav := stream as AudioStreamWAV
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or wav.has_meta("seam_checked"):
		return false
	wav.set_meta("seam_checked", true)
	var ch := 2 if wav.stereo else 1
	var data := wav.data
	var frames := data.size() / (2 * ch)
	var w := int(WINDOW * wav.mix_rate)
	var f := int(FADE * wav.mix_rate)
	if frames < f * 3 or frames < w * 4:
		return false
	if not needs_seam(_floats(data, 0, w * ch), _floats(data, (frames - w) * ch, frames * ch), ch):
		return false
	var keep := frames - f
	var mixed := blend(_floats(data, 0, f * ch), _floats(data, keep * ch, frames * ch), ch)
	var out := data.slice(0, keep * ch * 2)
	for i in mixed.size():
		out.encode_s16(i * 2, clampi(int(round(mixed[i] * 32767.0)), -32768, 32767))
	wav.data = out
	wav.set_meta("seam_smoothed", true)
	if wav.loop_mode != AudioStreamWAV.LOOP_DISABLED:
		wav.loop_begin = 0
		wav.loop_end = keep
	return true


static func _rms(s: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in s:
		sum += v * v
	return sqrt(sum / maxf(float(s.size()), 1.0))


static func _mean_step(s: PackedFloat32Array, ch: int) -> float:
	var sum := 0.0
	var n := s.size() / ch
	for i in range(1, n):
		for c in ch:
			sum += absf(s[i * ch + c] - s[(i - 1) * ch + c])
	return sum / maxf(float((n - 1) * ch), 1.0)


## Samples `from`..`to` (indices into the interleaved 16-bit data) as -1..1.
static func _floats(data: PackedByteArray, from: int, to: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(to - from)
	for i in range(from, to):
		out[i - from] = data.decode_s16(i * 2) / 32768.0
	return out
