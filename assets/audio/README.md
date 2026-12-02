# Packaged audio — Chicago, 1932

The full catalogue (logical names, override paths, loops, buses) is generated in `docs/ASSET_SPECS.md`;
the override rules are in `assets/README.md`. Your own sounds go in `custom/audio/<logical name>.ogg`
(or `.wav` / `.mp3`), in the project or next to the exported game, and replace these after a restart.

**Every sound the game knows** - these templates, the user's recordings and the hooks that ship with no file
(the zones' beds and one-shots, the event cues, the street's voice lines, the card players' taunts) - is
listed with its file name, how it plays, its volume level, what ships and what it overlaps in
`docs/AUDIO_MANIFEST.md` (generated). To audition and isolate sounds in the running game, switch the
developer tools on (Esc > Developer tools): the *Hear:* pages play any sound as its file is on disk now
(a replacement is heard without restarting), *Sound: the zones* puts a zone around Danny, *Sound: mute a
layer* / *hear one layer alone* and the on-screen readout (each layer, what it plays, its level and how
loud it comes out) isolate what is being worked on, and *Back to the normal mix* undoes it all.

**M017 voices** (generated with ElevenLabs, in the voices listed in `docs/ELEVENLABS_VOICES.md`): the townsfolk's
lines in `voice/town/<words>.ogg`, the street's exchanges in `voice/street/<exchange>_<n>.ogg`, Augie's hellos in
`voice/augie/<words>.ogg`, and `places/crate_down.ogg`; every request in `voice/generation_log.json`. They are made
from the game's own text by `tools/voices/generate_lines.py` (only the ones missing), and each is replaced by a
file of the same name in `custom/audio/`.

## The user's recordings

The originals in `_inbox/` are never modified, and `_inbox/` is ignored by Godot (`.gdignore`), so the
old HyperCars recordings there are not imported or used by this game.

| Original in `_inbox/` | SHA-256 of the original | Shipped as | Logical name |
| --- | --- | --- | --- |
| `Danny Dimes Mercer - Opening Monologue.mp3` | `18d93b867f707cf5278b8a4fcc8ace44f4ec16b3c0b99a34f98ae261277d7b87` | `voice/danny_opening.mp3` — a byte-for-byte copy (same SHA-256), unaltered | `voice/danny_opening` |
| `Copper Owl Bird - Leave the lights low.mp3` | `db4654ab4afdb3d7e2f161f0e21bddc2a6257d2e1b6fa339222bafb445873933` | `music/copper_owl_jazz.ogg` — the cleaned version below | `music/copper_owl_jazz` |

### The people's voices (M006)

| Original in `_inbox/` | SHA-256 of the original | Shipped as (byte-for-byte copy) | Length | Loudness (EBU R128) / true peak | Gain at playback |
| --- | --- | --- | --- | --- | --- |
| `Augie Bartender - Greeting when first meeting.mp3` | `e62d1661f52a714b60f2ca65b646559f9627896a595df65e35a813e64c77298e` | `voice/augie_greeting.mp3` | 9.48 s | −18.9 LUFS / −3.8 dBFS | −0.1 dB |
| `Rourke The Boss - Greeting when first meeting.mp3` | `8ef37a018821a8539eb9fe5b97f83053e1351aa2be66dcce34dfbc94945c8cf9` | `voice/rourke_greeting.mp3` | 21.39 s | −17.4 LUFS / −1.6 dBFS | −1.6 dB |
| `Eddie Gun Dealer - Greeting when first meeting.mp3` | `c03f3f246bb1d23124ce4e4af2980ed90d6a41a5c09e4479031b24d825414877` | `voice/eddie_greeting.mp3` | 11.08 s | −18.0 LUFS / −2.9 dBFS | −1.0 dB |
| `Eddie Gun Dealer - Greeting when accessing his sales.mp3` | `90b3420fec7f38efeb952b09f0127c072930800b9dc8b5993de9dba88d9fac1d` | `voice/eddie_sales.mp3` | 4.52 s | −17.3 LUFS / −3.2 dBFS | −1.7 dB |
| `The Bird Singer - Greeting when first meeting.mp3` | `b1cdb6e917aa9eca92fb671cabbf4657acc98e0d6617c6ae0ea6cbbbf8daffea` | `voice/bird_greeting.mp3` | 12.43 s | −19.1 LUFS / −4.3 dBFS | +0.1 dB |
| `The Bird Singer - Interrupted on stage.mp3` | `8db95904c189030f98c8f9a8fb7b7675ce647dc4dc6aa0ae5f0fd2f510f12c28` | `voice/bird_interrupted.mp3` | 9.80 s | −19.6 LUFS / −3.6 dBFS | +0.6 dB |

All six are MP3, mono, 44.1 kHz, about 140 kbit/s, and start and end on the voice (no silence to trim).
They were already within 2.3 LU of each other, so they ship unaltered (no second lossy encoding) and
the game evens them out to about −19 LUFS with the small gain above (`VoiceLines.LINES[...].gain_db`).
Their transcripts (the dialogue text shown while they play) were made with faster-whisper `small.en` and
`medium.en`, which agreed word for word.

### Danny's monologue

MP3, mono, 44.1 kHz, 23.41 s. Shipped exactly as recorded. The opening's subtitles were transcribed from
it with two speech-recognition models (faster-whisper `small.en` and `medium.en`), which agreed word for
word; the cue times come from their word timestamps. They are shown only while the shipped recording
plays (an override in `custom/audio/voice/` plays without them).

### The Copper Owl's song: how it was cleaned

The original (MP3, stereo, 48 kHz, 320 kbit/s, 261.22 s) was inspected frame by frame (RMS and peak per
0.1–0.25 s, decoded with FFmpeg 6.1.1):

| Time in the original | What is there |
| --- | --- |
| 0.00–0.90 s | digital silence |
| ~0.90–1.05 s | the faint onset, then the first attack at ~1.05 s |
| 248.0 s | the final chord, decaying naturally |
| 253.25 s | the decay at about −32 dB RMS |
| 254.75 s | the decay at about −66 dB RMS (the music is over) |
| ~254.9–255.9 s | low hiss (−67 to −72 dB) |
| **256.0–256.9 s** | **a loud stray burst (about −15 to −20 dB RMS, peaks 0.48): the unwanted noise** |
| 257.0–261.2 s | near-silence, then digital silence |

The burst correlates strongly (0.82) with the song's own opening bars: a stray fragment, not part of the
performance. Cleaning trims it away completely, with a short fade over the end of the natural decay so
the cut is inaudible:

```bash
ffmpeg -i "assets/audio/_inbox/Copper Owl Bird - Leave the lights low.mp3" \
  -af "atrim=start=0.6:end=254.75,asetpts=PTS-STARTPTS,afade=t=out:st=253.15:d=1.0" \
  -ar 48000 -ac 2 -c:a libvorbis -q:a 8 -map_metadata -1 assets/audio/music/copper_owl_jazz.ogg
```

- **Trim at the start:** 0.60 s of digital silence removed (0.30 s of silence and the faint onset are
  kept before the first attack, a natural breath when the song comes round again).
- **Trim at the end:** everything after **254.75 s** of the original is removed: the hiss and the burst
  never play.
- **Fade-out:** linear, **1.0 s**, from **253.75 s to 254.75 s of the original** (253.15–254.15 s of the
  shipped file), over the last of the natural decay (−39 dB at its start).
- **Nothing else** is changed: no equalisation, compression, filtering or level change. The muffling
  heard outside the club is done live by the game (a low-pass on its own bus), not in the file.
- **Format:** OGG Vorbis, quality 8 (about 200 kbit/s), stereo, 48 kHz, **254.15 s**, 6.4 MB.

Checked after encoding: the last 0.4 s peak at 0.0027 (below −51 dBFS), falling to about −80 dB RMS at the very end; the
first 0.25 s are digital silence; the step between the last and the first sample (where the loop joins)
is 0.0000055 (about −105 dB), so the loop cannot click; peak level 0.993 (no clipping added). The game
loops the whole file; the join is the song ending in silence and starting again after a short breath.

## The City Has a Voice (2026-12-02)

### The user's environmental recordings (`custom/audio/`)

Uploaded by the user to `main` and taken onto the working branch byte for byte (the SHA-256 below is the uploaded
file's). They are overrides in `custom/audio/` - never modified, renamed or converted - and are found by the naming
convention in `src/audio/audio_variants.gd` (night / day versions, numbered variations, the names they were made under).
All are 48 kHz stereo WAV, 16-bit except `zone_railway.wav` (24-bit, read by Godot as 16-bit).

| File | SHA-256 | Serves |
| --- | --- | --- |
| `custom/audio/ambience/zone_apartment.wav` | `159a4393f90c7818f76c8439b767fb7a043475408dce5e804cb0184786c32a31` | `ambience/room_apartment` (any time) |
| `custom/audio/ambience/zone_commercial_day.wav` | `61a8e7a2f8b02ee74052355e783589e95b7dce9c9cd0f96f9dc22501e9d4ade1` | `ambience/zone_commercial` (day) |
| `custom/audio/ambience/zone_commercial_night.wav` | `c416dbb8c6900813b7123b04a9c0f74194f223308ab3957383681cb8e68c1a73` | `ambience/zone_commercial` (night) |
| `custom/audio/ambience/zone_industrial_day.wav` | `6578ef9ca2a31351ca133358ac5d42317b87d8a03b189e2af0b67ce331e5794a` | `ambience/zone_industrial` (day) |
| `custom/audio/ambience/zone_industrial_night.wav` | `2cd2906ad6d5128c5f2d71f649e1c76f50d5a87c3ad61f7a74c5411c44994c26` | `ambience/zone_industrial` (night) |
| `custom/audio/ambience/zone_nightlife_night.wav` | `d75e0f5f3d2b5bb2985230553edd873852fb9f89f0ef98b3f3e76ac9deaa294e` | `ambience/zone_nightlife` (night) |
| `custom/audio/ambience/zone_railway.wav` | `6c3bb55b870521f057ee47000c51d48fe5dc469fd903e32550ddd15ecb98e3cb` | `ambience/zone_railway` (any time) |
| `custom/audio/ambience/zone_residential_day.wav` | `95a90d3b11e576908489c89289a17d0ea5fdf3bd0271ab69ad1d1c67325daed3` | `ambience/zone_residential` (day) |
| `custom/audio/ambience/zone_residential_night.wav` | `fa07db10f87458a92fb12f27a55dd905ae7fbfbfeee4c801d31bb1ec86863924` | `ambience/zone_residential` (night) |
| `custom/audio/ambience/zone_room_business.wav` | `af2508ddbecb911a7bbf4be3be4bf34b8de7c92a8de5ec5d454abfe2accb81ba` | `ambience/room_business` (any time) |
| `custom/audio/ambience/zone_waterfront_day.wav` | `c8f2153a9d0ead0fcb6e94891a32a89fbdbe3287c405693df081956b9862484d` | `ambience/zone_waterfront` (day) |
| `custom/audio/ambience/zone_waterfront_night.wav` | `167e5ce1764173f29a2c59a93d1ff0b9a86677d14e4763703a8a7294c20e0b9d` | `ambience/zone_waterfront` (night) |
| `custom/audio/zone/dog_barking_1.wav` | `196abce2996ca6b385d1b471fe0b603013e44210fb0d52fa8b047117ddd710d5` | `zone/residential_dog` (one of four) |
| `custom/audio/zone/dog_barking_2.wav` | `2485b5a122267208455f92e748e2a2b919f8cb810ea08fd286cee0456b683e4d` | `zone/residential_dog` (one of four) |
| `custom/audio/zone/dog_barking_3.wav` | `ebabef6ab4335add4b7785017c998af5d8d042f236b36b84305048ebcce8cb7a` | `zone/residential_dog` (one of four) |
| `custom/audio/zone/dog_barking_4.wav` | `45e75be8a26a650409975725f6028cab1d1c397489efab9169a5a7037c909fe7` | `zone/residential_dog` (one of four) |
| `custom/audio/zone/radio_playing_1.wav` | `8ce1509045938f74eb99adf904e7bd6ad0bda47c20786259d0eb77e8d48baf84` | `zone/residential_radio` (one of four) |
| `custom/audio/zone/radio_playing_2.wav` | `397d08813d119f50ad971b871acbacbceabe947d70218e436352dffd8830e4dc` | `zone/residential_radio` (one of four) |
| `custom/audio/zone/radio_playing_3.wav` | `5f76dde8731badefce4fe244366b9f5e94ba7952ae569321a3f3cc59452b5635` | `zone/residential_radio` (one of four) |
| `custom/audio/zone/radio_playing_4.wav` | `1cd8cb12b94dd0d3e067d327e4bf92c336ca0120fe824b763494742a1e1b43b6` | `zone/residential_radio` (one of four) |
| `custom/audio/zone/windows_slam_1.wav` | `03ccce7e067cd1dc50be445f408a1afacd79a4cb7f3a438f4463e44bb32aeb5d` | `zone/residential_window` (one of four) |
| `custom/audio/zone/windows_slam_2.wav` | `b34e1b762a3b345a7ab0907fd88b0c4c9a6429c643bf5d02052cdfb0025e9171` | `zone/residential_window` (one of four) |
| `custom/audio/zone/windows_slam_3.wav` | `4b73a8b963fc4c476daf06c820df25302aee6f516d4c2932c8d87c62b84b8b61` | `zone/residential_window` (one of four) |
| `custom/audio/zone/windows_slam_4.wav` | `8c38fa752689d879f9071eac2d9919310603bf291cda0123f629c6a0e7b3de99` | `zone/residential_window` (one of four) |

Measured (mean / peak): the commercial, industrial and railway beds about -22 / -1 dB; the residential, nightlife,
waterfront and room beds -37 to -44 / -17 to -25 dB - brought part way up where they play (`BedLevel`), never in the
file; `zone_commercial_night` drops 9 dB from its start to its end, so its loop is blended over 0.5 s where it plays
(`LoopSeam`); the others' ends meet.

### Generated with ElevenLabs (`assets/audio/zone/`, `assets/audio/cues/`)

For the hooks that had a trigger in the game and no recording, from the user's ElevenLabs account (sound-generation API,
default sound-effects model, MP3 44.1 kHz 192 kbps). The originals and `generation_log.json` (prompt, length, credits
for each request) are in `_inbox/elevenlabs/` and never modified. The game plays copies made with ffmpeg: mono,
44.1 kHz, OGG Vorbis q6, the leading silence below -50 dB and trailing silence below -60 dB trimmed (20 ms fade in at
the trim), peaks taken down to -1 dBFS where they were higher (never raised). Total: 458 credits.

| Shipped as | Original | Credits |
| --- | --- | --- |
| `zone/commercial_shutter.ogg` | `_inbox/elevenlabs/zone__commercial_shutter.mp3` | 33 |
| `zone/commercial_cart.ogg` | `_inbox/elevenlabs/zone__commercial_cart.mp3` | 44 |
| `zone/industrial_clank.ogg` | `_inbox/elevenlabs/zone__industrial_clank.mp3` | 28 |
| `zone/industrial_steam.ogg` | `_inbox/elevenlabs/zone__industrial_steam.mp3` | 28 |
| `zone/industrial_whistle.ogg` | `_inbox/elevenlabs/zone__industrial_whistle.mp3` | 44 |
| `zone/waterfront_horn.ogg` | `_inbox/elevenlabs/zone__waterfront_horn.mp3` | 44 |
| `zone/waterfront_splash.ogg` | `_inbox/elevenlabs/zone__waterfront_splash.mp3` | 22 |
| `zone/nightlife_laugh.ogg` | `_inbox/elevenlabs/zone__nightlife_laugh.mp3` | 33 |
| `zone/nightlife_taxi.ogg` | `_inbox/elevenlabs/zone__nightlife_taxi.mp3` | 44 |
| `zone/railway_whistle.ogg` | `_inbox/elevenlabs/zone__railway_whistle.mp3` | 44 |
| `zone/railway_couplings.ogg` | `_inbox/elevenlabs/zone__railway_couplings.mp3` | 33 |
| `cues/cab_away.ogg` | `_inbox/elevenlabs/cues__cab_away.mp3` | 33 |
| `cues/journal_follow.ogg` | `_inbox/elevenlabs/cues__journal_follow.mp3` | 11 |
| `cues/light_switch.ogg` | `_inbox/elevenlabs/cues__light_switch_candidate2.mp3` | 11 |

`_inbox/elevenlabs/cues__light_switch.mp3` is the first light-switch candidate, kept but not used: it came back
near-silent (peak -57 dBFS).

## Templates

Everything else here is a Claude-made `template_` sound: the M002 effects (`tools/template_audio/make_audio.py`),
the HyperCars engine, tyre and impact sounds, and the M005 ambience and place sounds
(`tools/template_audio/make_ambience.py`). Replace any of them through `custom/audio/`.

### The Copper Owl's back rooms (M011)

Synthesised in numpy by `tools/template_audio/make_gaming.py` (no recordings, no samples, nothing downloaded),
OGG Vorbis, 44.1 kHz. Each plays from its packaged `template_` file unless you put your own at the override
path: `custom/audio/<logical name>.ogg` (or `.wav` / `.mp3`), in the project folder while developing or next
to an exported Windows/Linux game; restart the game to hear it. A missing or unreadable override falls back
to the template. Loops repeat the whole file (make both ends meet); one-shots should start on the sound.

| Logical name (packaged file: `assets/audio/<dir>/template_<name>.ogg`) | Loop | Bus | Length (template / recommended) | Used for |
| --- | --- | --- | --- | --- |
| `ambience/gaming_room` | yes | Ambience | 24 s stereo / 15-60 s | The back rooms' bed (card room and gaming room): room tone, quiet voices (no words), a chip or card now and then. Only heard inside the back rooms. Keep it low and even. |
| `gaming/laugh` | no | Ambience | 1.2 s / under 2 s | A laugh across the room (no words), now and then at a spot in the room. |
| `gaming/chips_stack` | no | Ambience | 0.9 s / under 1.5 s | Somebody stacking chips. |
| `gaming/murmur` | no | Ambience | 2.5 s / under 3 s | M013: two regulars exchanging a few words (voiced murmurs, no words), played where they stand in the gaming room. |
| `gaming/shuffle` | no | Ambience | 1.2 s / under 2 s | A riffle shuffle somewhere in the room. |
| `gaming/glass` | no | Ambience | 1.0 s / under 1.5 s | Glasses touching, one set down. |
| `gaming/chair` | no | Ambience | 1.0 s / under 1.5 s | A chair pushed back on the boards. |
| `roulette/spin` | no | Effects | 4.2 s / 3.5-4.5 s | The wheel spun, the ball round the track; fades out before the drop (at 62 % of the 6.5 s spin). |
| `roulette/ball_drop` | no | Effects | 2.8 s / 2-2.5 s | The ball off the track, bouncing over the frets, settling. |
| `roulette/ball_rest` | no | Effects | 0.15 s / under 0.3 s | The ball's last knock into its pocket. |
| `roulette/chips` | no | Effects | 0.2 s / under 0.3 s | A chip set down on the layout. |
| `roulette/cue` | no | Effects | 1.4 s / under 2 s | The croupier's call bell as the number is marked (no speech). |
| `roulette/win` | no | Effects | 1.0 s / about 1 s | Winnings pushed across the felt. |
| `roulette/lose` | no | Effects | 0.8 s / under 1 s | The rake drawing the lost chips off. |
| `slots/lever` | no | Effects | 0.7 s / under 1 s | A machine's lever: ratchet, spring, a clunk. |
| `slots/reels` | yes | Effects | 1.0 s stereo / 0.5-2 s | The reels running; stopped with the last reel (never doubled). |
| `slots/stop` | no | Effects | 0.3 s / under 0.4 s | One reel stopping (played for each). |
| `slots/coin` | no | Effects | 0.35 s / under 0.4 s | One coin into the payout cup (played for each coin). |
| `slots/bell` | no | Effects | 1.8 s / under 2.5 s | The machine's bell for a good payout (10 coins or more). |
| `slots/hold` | no | Effects | 0.22 s / under 0.4 s | M013: a HOLD latch thrown over a reel (a brass catch snapping home). |
| `slots/release` | no | Effects | 0.4 s / under 0.6 s | M013: the latches springing back (a hold let go, or a stake change putting lit lamps out). |
| `slots/lamp` | no | Effects | 0.7 s / under 1 s | M013: the HOLD lamps lighting after a losing pull (a relay's click, a soft tap on the bell). |
| `poker/shuffle` | no | Effects | 1.3 s / under 1.5 s | The dealer's riffle before each hand at the card table. |
| `poker/pot` | no | Effects | 1.0 s / about 1 s | The pot pushed to the winner. |
| `poker/reveal` | no | Effects | 0.45 s / under 0.6 s | Hole cards turned over at a showdown. |

The mix (`SoundscapeMix`): in the card room and the gaming room the bed plays at −12 dB and the room's own
sounds come every few seconds (−15 to −10 dB, at a spot in the room); the Copper Owl's band comes through the
wall low-passed (two walls: at most 320 Hz, about −23 dB in the card room, fainter in the gaming room). Back in
the club the bed is silent and the band full again; outside, as before. The bed is one player started once and
only its level changes; speech and narration duck it like the rest of the night (−10 dB). Every level obeys the
Master, Music, Effects, Voice and Ambience sliders on the game menu's Sound page (M012; the pause screen before); the Master limiter prevents clipping.

### Heavy weather (M012)

Synthesised in numpy by `tools/template_audio/make_weather.py` (no recordings, no samples, nothing downloaded),
OGG Vorbis, 44.1 kHz; overridden the same way (`custom/audio/<logical name>.ogg|.wav|.mp3`, restart to hear it).

| Logical name (packaged file: `assets/audio/<dir>/template_<name>.ogg`) | Loop | Bus | Length (template / recommended) | Used for |
| --- | --- | --- | --- | --- |
| `ambience/downpour` | yes | Ambience (through the street's bus) | 12 s stereo / 10-30 s | A downpour over the rain bed: heavier hiss and rush, water off gutters and awnings, drumming on tin. Comes up with each downpour (at full −7 dB), duller and quieter indoors. |
| `weather/thunder_far` | no | Ambience (through the street's bus) | 7.5 s stereo / 5-9 s | Distant thunder rolling over the roofs, now and then in a downpour (−9 dB; −15 dB indoors, low-passed). Start on the sound. |
| `weather/thunder_near` | no | Ambience (through the street's bus) | 6.5 s stereo / 5-8 s | Thunder close by: a crack, a heavy roll, echoes off the walls; rarer (−4 dB; −10 dB indoors). |

The thunder plays on the street's bus, so a room's walls dull it like the rest of the street; one clap at a time,
whatever the clock's speed. The street is lit cold for a breath with each clap (dimmer from indoors).

The `_inbox/` originals are untouched; nothing here was made from them. M012 adds no voices: the established
recordings play as before, and the new characters' lines are text (their delivery notes for a future recording are
in `docs/M012_PERFORMANCE_SCRIPT.md`).
