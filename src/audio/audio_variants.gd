class_name AudioVariants
extends RefCounted
## City Has a Voice: the names one sound may be supplied under (pure). A
## sound named `dir/name` - a zone's bed, a one-shot, a cue - can be given as
##   dir/name.ogg                    one file (as before)
##   dir/name_1.ogg ... name_12.ogg  several recordings of the same event: the
##                                   game picks one at random each time, never
##                                   the same one twice running
##   dir/name_night.ogg, name_day.ogg  a version for the night and one for the
##                                   day (each may be numbered as well:
##                                   name_night_1.ogg); a file with neither is
##                                   for any time
## and, for a few hooks, under another name the user's recordings already
## carry (ALIASES: zone/dog_barking_1.wav serves zone/residential_dog). The
## extension is any of .ogg, .wav, .mp3. The user's files in custom/audio/
## come first: when any of them supplies a sound, the files that ship for it
## are not used (AssetResolver.variant_files).

## Numbered recordings are looked for up to this number (gaps allowed).
const MAX_NUMBER := 12
const TIMES := ["night", "day"]

## Other names a hook's recordings may carry, looked for after its own.
const ALIASES := {
	"zone/residential_dog": ["zone/dog_barking"],
	"zone/residential_window": ["zone/windows_slam", "zone/window_slam"],
	"zone/residential_radio": ["zone/radio_playing"],
	"ambience/room_business": ["ambience/zone_room_business"],
	"ambience/room_apartment": ["ambience/zone_apartment", "ambience/zone_room_apartment"],
}


## The sound's own name and its aliases, in the order they are looked for.
static func names(logical: String) -> Array:
	return [logical] + (ALIASES.get(logical, []) as Array)


## Every audio name the sound may be supplied under, in preference order:
## [{name, time ("" any, "night", "day"), number (0 none)}].
static func candidates(logical: String) -> Array:
	var out := []
	for base in names(logical):
		for time in ["", "night", "day"]:
			var stem: String = base if time == "" else "%s_%s" % [base, time]
			out.append({"name": stem, "time": time, "number": 0})
			for n in range(1, MAX_NUMBER + 1):
				out.append({"name": "%s_%d" % [stem, n], "time": time, "number": n})
	return out


## Of `files` (entries of candidates()), those for `time`: the ones made for
## that time and those for any time; if none, all of them (a night recording
## heard by day rather than silence).
static func for_time(files: Array, time: String) -> Array:
	var out := files.filter(func(f: Dictionary) -> bool: return f.time == "" or f.time == time)
	return out if not out.is_empty() else files.duplicate()


## The one file of `files` a bed plays at `time`: made for that time, else for
## any time, else for the other ({} when there are none).
static func bed_for(files: Array, time: String) -> Dictionary:
	for want in [time, ""]:
		for f in files:
			if f.time == want:
				return f
	return files[0] if not files.is_empty() else {}


## One of `count` variations, at random (`roll` in 0..1), never `last` again
## when there is another to pick (-1 when nothing was played yet).
static func pick(count: int, last: int, roll: float) -> int:
	if count <= 0:
		return -1
	if count == 1:
		return 0
	var options := []
	for i in count:
		if i != last:
			options.append(i)
	return int(options[mini(int(roll * options.size()), options.size() - 1)])
