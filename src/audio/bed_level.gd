class_name BedLevel
extends RefCounted
## City Has a Voice: a zone or room bed recorded far quieter than the level
## the zones' mix expects (beds mastered at a normal level, about -20 dB
## mean, as the street's own) would vanish under the street; it is brought
## part of the way up where it is played - in memory, never in the file - so
## that a quiet recording still stays quieter than a busy one (a residential
## block under the market). A bed at or above REFERENCE_DB is left exactly as
## it is; nothing is ever turned down here. Measured from a WAV's own samples
## (every STRIDE-th frame); an OGG or MP3 bed is played as it is.

const REFERENCE_DB := -26.0
## The share of the shortfall made up, and the most made up (dB).
const SHARE := 0.6
const MAX_MAKEUP_DB := 10.0
const STRIDE := 256


## The make-up (dB, 0 or more) for a bed whose mean level is `mean_db` (NAN: not measured - none).
static func makeup_db(mean_db: float) -> float:
	if is_nan(mean_db):
		return 0.0
	return clampf((REFERENCE_DB - mean_db) * SHARE, 0.0, MAX_MAKEUP_DB)


## A 16-bit WAV's mean level (dB RMS of every STRIDE-th frame), or NAN for anything else.
static func mean_db(stream: AudioStream) -> float:
	var wav := stream as AudioStreamWAV
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS:
		return NAN
	var data := wav.data
	var ch := 2 if wav.stereo else 1
	var frames := data.size() / (2 * ch)
	if frames < STRIDE * 4:
		return NAN
	var sum := 0.0
	var n := 0
	for i in range(0, frames, STRIDE):
		for c in ch:
			var v := data.decode_s16((i * ch + c) * 2) / 32768.0
			sum += v * v
			n += 1
	return linear_to_db(maxf(sqrt(sum / n), 0.000001))
