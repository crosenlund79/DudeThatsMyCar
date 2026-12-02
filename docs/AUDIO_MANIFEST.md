# Audio manifest - every sound the game knows

Generated from `src/audio/audio_catalogue.gd` (which reads `AssetCatalog.AUDIO`, `AudioZones`, `ExchangeBook`
and `PokerTaunts`) and the files in this repository - what ships in `assets/audio/` and the user's recordings
committed in `custom/audio/` - by `tests/support/audio_manifest_writer.gd`; do not edit by hand. The developer
tools write the same list with what is in the `custom/audio/` folder the game is using.

## Supplying a sound

- Put a file named after the sound in `custom/audio/` - e.g. `custom/audio/ambience/zone_waterfront.ogg` - in the
  project, or in a `custom/audio/` folder next to the exported game (Windows / Linux). It is read when the game
  starts: restart after adding or changing a file. Nothing else to change: no code, no import.
- Formats: OGG Vorbis (preferred), WAV (PCM) or MP3. If two exist for one sound, `.ogg` wins, then `.wav`, then `.mp3`.
  A file that cannot be read is skipped with a warning and the shipped sound (or silence, for a hook) is heard.
- Several recordings of one zone sound (a bed, a one-shot, a cue): number them - `zone/residential_dog_1.wav` ...
  `_12` (gaps allowed). The game
  picks one at random each time and never the same one twice running. The plain name (`residential_dog.wav`)
  counts as one more.
- Night and day: `ambience/zone_residential_night.wav` and `ambience/zone_residential_day.wav` (each may be numbered
  too). A file with neither is for any time; with only one of them, it is heard at both. The beds cross-fade
  with the daylight (`AudioZones.daylight`); the game's nights (19:30 - 05:30) are all night.
- Other names: a few hooks also take the names recordings were made under (`AudioVariants.ALIASES`), shown as
  *Also* below - e.g. `zone/dog_barking_1.wav` serves `zone/residential_dog`.
- Your files in `custom/audio/` always come first: when any of them supplies a sound, nothing that ships is used
  for it.
- A *template* is a synthesised placeholder: your file replaces it. A *user's recording* ships under its own name
  (the originals stay untouched in `assets/audio/_inbox/`); a file in `custom/audio/` replaces it the same way.
  *Generated (ElevenLabs)* ships under its own name too (originals, prompts and credits in
  `assets/audio/_inbox/elevenlabs/`). A *hook* is wired into the game and silent until a file exists.
- Loops repeat over the whole file: make them seamless, with no silence at either end (a WAV bed whose ends do
  not meet is blended over half a second where it is played: `LoopSeam`). One-shots: trim the silence at the
  start. One-shots heard from a place in the street are best mono (the game places them).
- Levels: the game sets each sound's level, its fall-off and its muffling indoors; master at a normal, even level
  (peaks about -1 dBFS, no heavy limiting) and let the Audio Debug's readout show how it sits in the mix. Quiet
  recordings are never raised; a few loud one-shots are trimmed (`AudioZones.TRIM_DB`).
- Volume levels: each sound plays on one of the player's levels (Music, Ambience, Effects, Voice, Engine; and
  Master over all) and follows its setting.
- Listening: switch the developer tools on (Esc > Developer tools) - the *Hear:* pages play any sound as its
  file is now on disk (no restart needed to audition a replacement), each numbered variation and day / night
  version on its own; *Sound: the zones* puts a zone around Danny and switches the beds between night and day;
  *Sound: mute a layer* / *hear one layer alone* and the on-screen readout isolate what you are working on;
  *Back to the normal mix* undoes it all.

## Summary

211 sounds in 13 groups:
- template: 64
- user's recording: 8
- generated (ElevenLabs): 14
- hook - no file: 114
- custom file: 11

## Music

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `music/paradise_band` | loop, from a place | Music | template | M015.12: the Paradise Ballroom's dance band - an original synthesised foxtrot (sixteen bars, about 33 s, loops whole). Played from the bandstand: full in the ballroom, low-passed and quieter outside; the bandleader's requests change its pace; silent after three. |
| `music/copper_owl_jazz` | loop | Music | user's recording | The Copper Owl's singer, "Leave the Lights Low" (the user's recording, cleaned). One continuous player: full inside the club, low-passed and quieter through its walls outside. Loops whole; keep both ends quiet. |
| `music/record_scratch` | one-shot | Music | template | M006: the needle dragged off the record when Danny interrupts the Bird (under 1 s). Heard through the club's walls like the song. |

## Recorded voices

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `voice/danny_opening` | one-shot | Voice | user's recording | Danny's opening monologue on a new game (the user's recording, unaltered; about 23 s). The subtitles follow the shipped recording. |
| `voice/augie_greeting` | one-shot | Voice | user's recording | Augie, the first time Danny talks to him (about 9.5 s). |
| `voice/rourke_greeting` | one-shot | Voice | user's recording | Rourke, the first time Danny sits down with him after years away (about 21 s). |
| `voice/eddie_greeting` | one-shot | Voice | user's recording | Eddie, the first time Danny talks to him (about 11 s). |
| `voice/eddie_sales` | one-shot | Voice | user's recording | Eddie, the first time Danny asks to see what he sells (about 4.5 s). |
| `voice/bird_greeting` | one-shot | Voice | user's recording | The Bird introducing herself, the first time Danny talks to her (about 12 s). |
| `voice/bird_interrupted` | one-shot | Voice | user's recording | The Bird, every time Danny interrupts her song (about 10 s). |

## Street, weather and places

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `ambience/street_night` | loop | Ambience | template | The street's bed at night: distant traffic, the city beyond the corner. Quieter after midnight; dull indoors. |
| `ambience/alley` | loop | Ambience | template | Back alleys: dripping water, the city a murmur behind the walls. |
| `ambience/rain` | loop | Ambience | template | M010: steady rain on the street: a hiss, the gutters' rush, drops ticking on tin and puddles. Louder with the rain, dull indoors. |
| `ambience/downpour` | loop | Ambience | template | M012: a downpour over the rain: a heavier hiss and rush, water sheeting off gutters and awnings, drops drumming on tin (12 s loop). Comes up with each downpour, dull indoors. |
| `weather/thunder_far` | one-shot | Ambience | template | M012: distant thunder rolling over the roofs (about 7 s). Now and then in a downpour; dull indoors. |
| `weather/thunder_near` | one-shot | Ambience | template | M012: thunder close by: a tearing crack, a heavy roll and its echoes off the walls (about 6 s). Rarer than the far roll. |
| `ambience/river` | loop | Ambience | template | By the river: water against the quay, a factory's drone across it. **Overlap:** Steps back where a supplied `ambience/zone_waterfront` is strong. |
| `ambience/horn` | one-shot, from a place (mono) | Ambience | template | A car horn a few streets away (now and then; rarer late at night). **Overlap:** Shares its job with the hook `zone/nightlife_taxi` once that is supplied. |
| `ambience/foghorn` | one-shot, from a place (mono) | Ambience | template | A tug's whistle out on the river (heard near the water). **Overlap:** Shares its job with the hook `zone/waterfront_horn` once that is supplied. |
| `ambience/clatter` | one-shot, from a place (mono) | Ambience | template | A lid or a can clattering somewhere down an alley. |
| `fx/el_train` | loop, from a place | Ambience | template | M015: the El going over Canal Market: a low steel roar, the deck drumming, wheels clattering over the rail joints two by two, a squeal now and then (6 s loop). Played from the train while it runs, by distance. |

## The clubs and back rooms

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `ambience/club_crowd` | loop | Ambience | template | The Copper Owl's room: chatter, glasses, footsteps. Muffled with the music outside. |
| `ambience/gaming_room` | loop | Ambience | template | M011: the back rooms' bed (the card room and the gaming room): smoky room tone, a few quiet voices talking over each other (no words), a chip or a card now and then. A seamless loop, about 24 s; keep it low and even (the game's sounds sit over it). |
| `gaming/laugh` | one-shot, from a place (mono) | Ambience | template | M011: a short laugh across the back room, muffled (about 1 s; no words). Played now and then at a spot in the room. |
| `gaming/chips_stack` | one-shot, from a place (mono) | Ambience | template | M011: someone stacking and riffling chips (under 1 s). |
| `gaming/murmur` | one-shot, from a place (mono) | Ambience | template | M013: two of the gaming room's regulars exchanging a few words (voiced murmurs, no words; about 2.5 s), played where they stand. |
| `gaming/shuffle` | one-shot, from a place (mono) | Ambience | template | M011: a riffle shuffle somewhere in the room (about 1 s). |
| `gaming/glass` | one-shot, from a place (mono) | Ambience | template | M011: two glasses touching, one set down (about 1 s). |
| `gaming/chair` | one-shot, from a place (mono) | Ambience | template | M011: a chair pushed back on the boards, a creak (about 1 s). |

## The tables

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `poker/chips` | one-shot | Effects | template | M010: chips pushed into the pot at the back-room card table (under 0.5 s). |
| `poker/cards` | one-shot | Effects | template | M010: a card dealt across the baize (a flick and a slide). |
| `roulette/spin` | one-shot, from a place (mono) | Effects | template | M011: the wheel spun and the ball sent round the track, slowing (about 4 s, fading out before the ball drops at 62% of the spin). |
| `roulette/ball_drop` | one-shot, from a place (mono) | Effects | template | M011: the ball off the track, bouncing over the deflectors and frets, settling (about 2.5 s). |
| `roulette/ball_rest` | one-shot, from a place (mono) | Effects | template | M011: the ball's last knock into its pocket (a short one-shot). |
| `roulette/chips` | one-shot | Effects | template | M011: a chip set down on the layout (under 0.3 s). |
| `roulette/cue` | one-shot | Effects | template | M011: the croupier's call bell as the number is marked (one ring; no speech). |
| `roulette/win` | one-shot | Effects | template | M011: winnings pushed across the felt (a run of chips, about 1 s). |
| `roulette/lose` | one-shot | Effects | template | M011: the rake drawing the lost chips off (under 1 s). |
| `slots/lever` | one-shot | Effects | template | M011: a machine's lever pulled: ratchet, spring, a heavy clunk (under 1 s). |
| `slots/reels` | loop | Effects | template | M011: the reels running: a mechanical whirr with the detents' clicks (a seamless loop of about 1 s, stopped when the last reel stops). |
| `slots/stop` | one-shot | Effects | template | M011: one reel stopping: a metallic clunk (played for each reel). |
| `slots/coin` | one-shot | Effects | template | M011: one coin dropping into the payout cup (played for each coin paid). |
| `slots/bell` | one-shot | Effects | template | M011: the machine's win bell for a good payout (about 2 s; mechanical, no electronics). |
| `slots/hold` | one-shot | Effects | template | M013: a HOLD latch thrown over a reel (a brass catch snapping home; about 0.2 s). |
| `slots/release` | one-shot | Effects | template | M013: the latches springing back off the reels (about 0.4 s). |
| `slots/lamp` | one-shot | Effects | template | M013: the HOLD lamps lighting (a relay's click, a soft tap on the bell; about 0.7 s). |
| `poker/shuffle` | one-shot | Effects | template | M011: the dealer's riffle before each hand at the card table (about 1.3 s). |
| `poker/pot` | one-shot | Effects | template | M011: the pot pushed to the winner (about 1 s). |
| `poker/reveal` | one-shot | Effects | template | M011: hole cards turned over at a showdown (two flips). |

## Cars

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `vehicles/engine_loop` | loop, from a place | Engine | template | Engine foundation loop (pitch follows speed). |
| `vehicles/engine_load` | loop | Engine | template | Engine load layer, louder while accelerating. |
| `vehicles/tire_squeal` | loop | Effects | template | Tyre squeal while sliding. |
| `vehicles/impact_car` | one-shot | Effects | template | Car hits car, under 1 s. |
| `vehicles/impact_wall` | one-shot | Effects | template | Car hits a wall or kerb object, under 1 s. |
| `vehicles/door` | one-shot | Effects | template | Getting into or out of a car: the handle and a heavy door shutting. |

## Guns, fights and the police

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `weapons/pistol_shot` | one-shot | Effects | template | A .45 shot in a brick street, about 1 s with its echo. |
| `weapons/thompson_shot` | one-shot | Effects | template | M010: one round from the Thompson, played for every round of a burst (short tail, under 0.5 s). |
| `weapons/pistol_reload` | one-shot | Effects | template | Magazine out and in, slide racked. |
| `weapons/bullet_impact` | one-shot | Effects | template | A bullet striking brick. |
| `police/whistle` | one-shot | Effects | template | The officer's whistle when he spots you. |
| `fight/punch_landed` | one-shot | Effects | template | M007: Danny's punch lands in a fistfight (under 0.5 s). |
| `fight/punch_taken` | one-shot | Effects | template | M007: Danny takes a punch (under 0.5 s; no voice). |

## Doors, dealings and events

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `fx/blast` | one-shot | Effects | template | M010: the parcel going off under a parked car: crack, a rolling boom, glass and debris falling (about 4.5 s). |
| `fx/fire` | loop, from a place | Effects | template | M010: a car burning at the kerb: flame roar and crackle (seamless loop). |
| `emergency/siren` | one-shot, from a place (mono) | Effects | template | M010: a police car's hand-cranked siren rising and falling (one-shot, about 3.6 s). |
| `emergency/bell` | one-shot, from a place (mono) | Effects | template | M010: a fire engine's brass bell clanged by hand (one-shot, about 2.6 s). |
| `places/door` | one-shot | Effects | template | Going in or out by a door: latch, hinges, the door falling to. |
| `places/shop_bell` | one-shot | Effects | template | The bell over a shop door (barber, grocer, hardware). |
| `places/cleaver` | one-shot, from a place (mono) | Effects | template | M015.12: a cleaver into a block - the Canal Market Hall's night butcher, now and then (0.35 s). |
| `places/cup` | one-shot, from a place (mono) | Effects | template | M015.12: a cup set down on its saucer - the market's coffee urn, the Golden Lantern's tables (0.4 s). |
| `places/register` | one-shot | Effects | template | A shop's till when money changes hands. |
| `places/bottles` | one-shot | Effects | template | Bottles of rye changing hands. |

## Zone and room beds (hooks)

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | Files in use (source, time) | What it is |
| --- | --- | --- | --- | --- | --- |
| `ambience/zone_residential` | loop | Ambience | **custom file** | 2 variations: `custom/audio/ambience/zone_residential_night.wav` (user's recording, night)<br>`custom/audio/ambience/zone_residential_day.wav` (user's recording, day) | Zone bed, residential: a quiet block of flats at night: a radio through a window, a baby, a door, distant traffic (loop, 30-90 s) **Overlap:** Sits over `ambience/street_night` (the city's distant traffic, everywhere outdoors): leave general traffic hum out of it. |
| `ambience/zone_commercial` | loop | Ambience | **custom file** | 2 variations: `custom/audio/ambience/zone_commercial_night.wav` (user's recording, night)<br>`custom/audio/ambience/zone_commercial_day.wav` (user's recording, day) | Zone bed, commercial: shopfronts and the market after dark: shutters, a cart, voices at a counter (loop, 30-90 s) **Overlap:** Sits over `ambience/street_night`: leave general traffic hum out of it. |
| `ambience/zone_industrial` | loop | Ambience | **custom file** | 2 variations: `custom/audio/ambience/zone_industrial_night.wav` (user's recording, night)<br>`custom/audio/ambience/zone_industrial_day.wav` (user's recording, day) | Zone bed, industrial: the yards: a shed's machinery, steam, iron on iron, far off (loop, 30-90 s) **Overlap:** Sits over `ambience/street_night`: leave general traffic hum out of it. |
| `ambience/zone_waterfront` | loop | Ambience | **custom file** | 2 variations: `custom/audio/ambience/zone_waterfront_night.wav` (user's recording, night)<br>`custom/audio/ambience/zone_waterfront_day.wav` (user's recording, day) | Zone bed, waterfront: the river and the canal: water against pilings, a rope creaking, a gull (loop, 30-90 s) **Overlap:** Takes over from `ambience/river` where it is strong: the river's bed steps back as this one comes in (never both at full). |
| `ambience/zone_nightlife` | loop | Ambience | **custom file** | `custom/audio/ambience/zone_nightlife_night.wav` (user's recording, night) | Zone bed, nightlife: outside the clubs and hotels: muffled music, a crowd, cabs pulling up (loop, 30-90 s) **Overlap:** Near the Copper Owl its song and crowd come through the walls, near the Paradise its band: keep music out of this bed or it will clash with them. |
| `ambience/zone_railway` | loop | Ambience | **custom file** | `custom/audio/ambience/zone_railway.wav` (user's recording, any time) | Zone bed, railway: by the tracks and under the El: a hum in the rails, a signal bell, far-off wheels (loop, 30-90 s) **Overlap:** In Canal Market the El has its own rumble (`fx/el_train`) when a train passes: keep this bed to the rails' hum and signals. The zone follows the streetcar tracks in the ward, Halloran Square and elsewhere only faintly and close by (AudioZones.STREETCAR_WEIGHT): this bed as a low hum there, the railway one-shots only by the yards' sidings and the El. |
| `ambience/room_business` | loop | Ambience | **custom file** | `custom/audio/ambience/zone_room_business.wav` (user's recording, any time) | Room bed, business: inside an ordinary shop, lunchroom, office or workshop: a clock, a radiator, the street through the glass (loop) *Also:* `ambience/zone_room_business` |
| `ambience/room_apartment` | loop | Ambience | **custom file** | `custom/audio/ambience/zone_apartment.wav` (user's recording, any time) | Room bed, apartment: inside a tenement hall or a flat: pipes, a neighbour through the wall, a creaking stair (loop) *Also:* `ambience/zone_apartment`, `ambience/zone_room_apartment` |

## Zone one-shots (hooks)

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | Files in use (source, time) | What it is |
| --- | --- | --- | --- | --- | --- |
| `zone/residential_dog` | one-shot, from a place (mono) | Ambience | **custom file** | 4 variations: `custom/audio/zone/dog_barking_1.wav` (user's recording, any time)<br>`custom/audio/zone/dog_barking_2.wav` (user's recording, any time)<br>`custom/audio/zone/dog_barking_3.wav` (user's recording, any time)<br>`custom/audio/zone/dog_barking_4.wav` (user's recording, any time) | Residential zone: a dog barks a street away *Also:* `zone/dog_barking` |
| `zone/residential_window` | one-shot, from a place (mono) | Ambience | **custom file** | 4 variations: `custom/audio/zone/windows_slam_1.wav` (user's recording, any time)<br>`custom/audio/zone/windows_slam_2.wav` (user's recording, any time)<br>`custom/audio/zone/windows_slam_3.wav` (user's recording, any time)<br>`custom/audio/zone/windows_slam_4.wav` (user's recording, any time) | Residential zone: a window slams *Also:* `zone/windows_slam`, `zone/window_slam` |
| `zone/residential_radio` | one-shot, from a place (mono) | Ambience | **custom file** | 4 variations: `custom/audio/zone/radio_playing_1.wav` (user's recording, any time)<br>`custom/audio/zone/radio_playing_2.wav` (user's recording, any time)<br>`custom/audio/zone/radio_playing_3.wav` (user's recording, any time)<br>`custom/audio/zone/radio_playing_4.wav` (user's recording, any time) | Residential zone: a few bars of a dance band from an upstairs radio **Overlap:** A dance band from a window: keep it short and thin so it never competes with the clubs' music. *Also:* `zone/radio_playing` |
| `zone/commercial_shutter` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/commercial_shutter.ogg` (ElevenLabs, any time) | Commercial zone: a shop's shutter rolled down |
| `zone/commercial_cart` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/commercial_cart.ogg` (ElevenLabs, any time) | Commercial zone: a handcart's wheels on cobbles |
| `zone/industrial_clank` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/industrial_clank.ogg` (ElevenLabs, any time) | Industrial zone: iron dropped in a shed |
| `zone/industrial_steam` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/industrial_steam.ogg` (ElevenLabs, any time) | Industrial zone: a burst of steam |
| `zone/industrial_whistle` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/industrial_whistle.ogg` (ElevenLabs, any time) | Industrial zone: a shift whistle, far off |
| `zone/waterfront_horn` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/waterfront_horn.ogg` (ElevenLabs, any time) | Waterfront zone: a tug's horn on the river **Overlap:** The same idea as `ambience/foghorn` (a tug on the river; the template still plays): make the two alike or replace both. |
| `zone/waterfront_splash` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/waterfront_splash.ogg` (ElevenLabs, any time) | Waterfront zone: something heavy into the water |
| `zone/nightlife_laugh` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/nightlife_laugh.ogg` (ElevenLabs, any time) | Nightlife zone: a burst of laughter from a doorway |
| `zone/nightlife_taxi` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/nightlife_taxi.ogg` (ElevenLabs, any time) | Nightlife zone: a cab's horn and a door **Overlap:** Close to `ambience/horn` (a car horn streets away), which still plays: vary them. |
| `zone/railway_whistle` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/railway_whistle.ogg` (ElevenLabs, any time) | Railway zone: a locomotive's whistle |
| `zone/railway_couplings` | one-shot, from a place (mono) | Ambience | generated (ElevenLabs) | `assets/audio/zone/railway_couplings.ogg` (ElevenLabs, any time) | Railway zone: boxcars bumping together |

## Event cues (hooks)

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | Files in use (source, time) | What it is |
| --- | --- | --- | --- | --- | --- |
| `cues/cab_away` | one-shot | Effects | generated (ElevenLabs) | `assets/audio/cues/cab_away.ogg` (ElevenLabs, any time) | the cab pulls away after setting Danny down (Travel) |
| `cues/light_switch` | one-shot | Effects | generated (ElevenLabs) | `assets/audio/cues/light_switch.ogg` (ElevenLabs, any time) | a light switched in an ordinary room (Buildings) |
| `cues/journal_follow` | one-shot | Effects | generated (ElevenLabs) | `assets/audio/cues/journal_follow.ogg` (ElevenLabs, any time) | a pencil mark: a job followed in the Journal (Casework) |
| `cues/arrived` | one-shot | Effects | **hook - no file** | none | the followed job's door reached (RouteGuide) |

## Street voices (hooks)

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `voice/street/about_curious_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.1/1 (a): "Ain't that Dimes Mercer?" - a loud whisper, impressed |
| `voice/street/about_curious_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.1/2 (b): "Don't stare, Edie." - low, embarrassed |
| `voice/street/about_curious_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.2/1 (a): "That's Rourke's fella. The one from the Copper Owl." - matter-of-fact |
| `voice/street/about_curious_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.2/2 (b): "Looks like anybody else." - unimpressed |
| `voice/street/about_curious_2_3` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.2/3 (a): "That's the idea." - knowing |
| `voice/street/about_curious_3_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.3/1 (a): "My cousin says he's all right. Pays his tab." - defending him |
| `voice/street/about_curious_3_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.curious.3/2 (b): "Your cousin says a lot of things." - dry |
| `voice/street/about_wary_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.1/1 (a): "Cross the street." - urgent, quiet |
| `voice/street/about_wary_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.1/2 (b): "Why? Oh. Him." - catching on, scared |
| `voice/street/about_wary_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.2/1 (a): "That's the one they're talking about." - barely audible |
| `voice/street/about_wary_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.2/2 (b): "Keep walking. Don't look." - tight |
| `voice/street/about_wary_3_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.3/1 (a): "I heard what he did." - nervous |
| `voice/street/about_wary_3_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.wary.3/2 (b): "You didn't hear nothing." - firm, scared |
| `voice/street/about_stranger_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.stranger.1/1 (a): "Who's the sharp dresser?" - idle curiosity |
| `voice/street/about_stranger_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.stranger.1/2 (b): "Search me. Not from round here." - shrug |
| `voice/street/about_stranger_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | about.stranger.2/1 (a): "Fella's got a walk on him like he owns the block." - amused |
| `voice/street/about_stranger_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | about.stranger.2/2 (b): "Maybe he does." - half-joking |
| `voice/street/greet_familiar_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.familiar.1/1 (a): "Evening, Dimes." - easy, neighbourly |
| `voice/street/greet_familiar_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.familiar.1/2 (danny): "Evening." - a nod |
| `voice/street/greet_familiar_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.familiar.2/1 (a): "Out late again, Dimes?" - teasing |
| `voice/street/greet_familiar_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.familiar.2/2 (danny): "Somebody's got to be." - dry |
| `voice/street/greet_warm_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.warm.1/1 (a): "Dimes! Good to see you, pal." - genuinely pleased |
| `voice/street/greet_warm_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.warm.1/2 (danny): "Keep your nose clean, kid." - friendly |
| `voice/street/greet_warm_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.warm.2/1 (a): "Thanks again for the other night, Mr. Mercer." - grateful |
| `voice/street/greet_warm_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.warm.2/2 (danny): "Forget it." - brushing it off |
| `voice/street/greet_admiring_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.admiring.1/1 (a): "Evening, Mr. Mercer. Anything you need, you ask." - eager, a little in awe |
| `voice/street/greet_admiring_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.admiring.1/2 (danny): "I'll remember." - cool |
| `voice/street/greet_admiring_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.admiring.2/1 (a): "They're saying you're going places, Mr. Mercer." - admiring |
| `voice/street/greet_admiring_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.admiring.2/2 (danny): "They talk too much." - flat |
| `voice/street/greet_curious_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.curious.1/1 (a): "Evening, Mr. Mercer." - polite, a touch nervous |
| `voice/street/greet_curious_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.curious.1/2 (danny): "Evening." - short |
| `voice/street/greet_respect_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.respect.1/1 (a): "Mercer." - a nod between equals |
| `voice/street/greet_respect_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.respect.1/2 (danny): "How's business?" - level |
| `voice/street/greet_respect_1_3` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.respect.1/3 (a): "Can't complain. Wouldn't do no good." - wry |
| `voice/street/greet_compete_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.compete.1/1 (a): "Rourke's errand boy. Out for a stroll?" - needling |
| `voice/street/greet_compete_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | greet.compete.1/2 (danny): "Out for air. Yours smells." - cold |
| `voice/street/pair_late_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.late.1/1 (a): "Ain't you got a home to go to?" - joshing |
| `voice/street/pair_late_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.late.1/2 (b): "Not one I like." - rueful |
| `voice/street/pair_late_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.late.2/1 (a): "What time you make it?" - squinting |
| `voice/street/pair_late_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.late.2/2 (b): "Late. Later'n yesterday." - tired |
| `voice/street/pair_early_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.early.1/1 (a): "We'll miss the picture." - hurrying |
| `voice/street/pair_early_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.early.1/2 (b): "So we'll see the next one." - unbothered |
| `voice/street/pair_rain_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.rain.1/1 (a): "Some weather." - grumbling |
| `voice/street/pair_rain_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.rain.1/2 (b): "Lake's coming down to see us." - wry |
| `voice/street/pair_rain_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.rain.2/1 (a): "My good shoes, too." - despairing |
| `voice/street/pair_rain_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.rain.2/2 (b): "Should've worn your bad ones." - deadpan |
| `voice/street/pair_money_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.money.1/1 (a): "They laid off forty at the box works." - worried |
| `voice/street/pair_money_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.money.1/2 (b): "Forty more for the breadline." - bitter |
| `voice/street/pair_money_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.money.2/1 (a): "Lend us a nickel?" - hopeful |
| `voice/street/pair_money_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.money.2/2 (b): "Lend you a nickel? Lend me a dime." - scoffing |
| `voice/street/pair_dry_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.dry.1/1 (a): "They'll vote it wet by next year, you watch." - confident |
| `voice/street/pair_dry_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.dry.1/2 (b): "And put half this town out of work." - dark joke |
| `voice/street/pair_dry_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.dry.2/1 (a): "Copper Owl's busy tonight." - envious |
| `voice/street/pair_dry_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | pair.dry.2/2 (b): "Copper Owl's always busy. That's the trick of it." - knowing |
| `voice/street/work_yards_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.1/1 (a): "Foreman wants the hides out by two." - weary |
| `voice/street/work_yards_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.1/2 (b): "Foreman can carry them himself." - grumbling |
| `voice/street/work_yards_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.2/1 (a): "Union says we hold out for the six." - determined |
| `voice/street/work_yards_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.2/2 (b): "Union don't pay my rent." - sour |
| `voice/street/work_yards_2_3` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.2/3 (a): "Neither does the six, the way they dock it." - sardonic |
| `voice/street/work_yards_3_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.3/1 (a): "Boxcar from Omaha's late again." - resigned |
| `voice/street/work_yards_3_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.yards.3/2 (b): "Good. Gives my back a rest." - relieved |
| `voice/street/work_market_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.market.1/1 (a): "Ice wagon's not been." - anxious |
| `voice/street/work_market_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.market.1/2 (b): "Then sell the fish quick." - practical |
| `voice/street/work_any_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.any.1/1 (a): "Double shift?" - sympathetic |
| `voice/street/work_any_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.any.1/2 (b): "Triple, if you count the walk." - exhausted joke |
| `voice/street/work_any_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | work.any.2/1 (a): "Foreman's nephew got the job." - resentful |
| `voice/street/work_any_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | work.any.2/2 (b): "Foreman's nephew gets every job." - bitter laugh |
| `voice/street/shop_open_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | shop.open.1/1 (a): "Still open? Thank God." - relieved |
| `voice/street/shop_open_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | shop.open.2/1 (a): "Prices in there'd make a bishop swear." - grumbling |
| `voice/street/shop_open_3_1` | one-shot, from a place (mono) | Voice | **hook - no file** | shop.open.3/1 (a): "Who keeps a shop open at this hour?" - puzzled |
| `voice/street/shop_open_3_2` | one-shot, from a place (mono) | Voice | **hook - no file** | shop.open.3/2 (b): "Somebody who needs the money." - plain |
| `voice/street/cop_watch_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.watch.1/1 (a): "Evening, Mercer. Behaving yourself?" - dry, unfriendly |
| `voice/street/cop_watch_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.watch.1/2 (danny): "Always, officer." - too polite |
| `voice/street/cop_watch_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.watch.2/1 (a): "Give my regards to Rourke." - sour |
| `voice/street/cop_watch_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.watch.2/2 (danny): "He'll be touched." - deadpan |
| `voice/street/cop_suspect_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.suspect.1/1 (a): "I've got my eye on you, Mercer." - hard |
| `voice/street/cop_suspect_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.suspect.1/2 (danny): "Lucky eye." - insolent |
| `voice/street/cop_suspect_2_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.suspect.2/1 (a): "Where were you around midnight, Mercer?" - probing |
| `voice/street/cop_suspect_2_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.suspect.2/2 (danny): "Home. Ask my landlady." - smooth |
| `voice/street/cop_suspect_2_3` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.suspect.2/3 (a): "I might." - unconvinced |
| `voice/street/cop_hostile_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.hostile.1/1 (a): "One of these nights, Mercer. One of these nights." - quiet menace |
| `voice/street/cop_hostile_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.hostile.1/2 (danny): "Not tonight, though." - cool |
| `voice/street/cop_stranger_1_1` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.stranger.1/1 (a): "Move along, mister." - routine |
| `voice/street/cop_stranger_1_2` | one-shot, from a place (mono) | Voice | **hook - no file** | cop.stranger.1/2 (danny): "Moving." - unbothered |

## Card players' taunts (hooks)

| File (`custom/audio/<name>.ogg`) | Plays | Level | Status | What it is |
| --- | --- | --- | --- | --- |
| `voice/poker/irv_fold_1` | one-shot | Voice | **hook - no file** | irv, fold: "Too rich for a careful man." - dry, closing his cards with one finger |
| `voice/poker/irv_raise_1` | one-shot | Voice | **hook - no file** | irv, raise: "I'll make it a little dearer." - quiet, almost apologetic |
| `voice/poker/irv_bluff_1` | one-shot | Voice | **hook - no file** | irv, bluff: "Numbers don't lie. Mostly." - a thin smile, not looking up |
| `voice/poker/irv_win_1` | one-shot | Voice | **hook - no file** | irv, win: "Into the ledger it goes." - satisfied, stacking chips neatly |
| `voice/poker/irv_lose_1` | one-shot | Voice | **hook - no file** | irv, lose: "Hm. A rounding error." - pained, under his breath |
| `voice/poker/irv_complain_1` | one-shot | Voice | **hook - no file** | irv, complain: "The odds on that were eleven to one. Eleven!" - aggrieved, tapping the table |
| `voice/poker/irv_danny_1` | one-shot | Voice | **hook - no file** | irv, at_danny: "You play loose for a man in your line, Mercer." - polite, wary |
| `voice/poker/red_fold_1` | one-shot | Voice | **hook - no file** | red, fold: "Bah. Take it." - gruff, tossing the cards |
| `voice/poker/red_raise_1` | one-shot | Voice | **hook - no file** | red, raise: "Raise. Let's see some spine." - loud, leaning over the table |
| `voice/poker/red_raise_2` | one-shot | Voice | **hook - no file** | red, raise: "That's my money talking." - a growl, chips slapped down |
| `voice/poker/red_bluff_1` | one-shot | Voice | **hook - no file** | red, bluff: "Go on. Call me. I dare ya." - too loud, grinning |
| `voice/poker/red_win_1` | one-shot | Voice | **hook - no file** | red, win: "Come to papa!" - a bark of a laugh, raking the pot |
| `voice/poker/red_lose_1` | one-shot | Voice | **hook - no file** | red, lose: "Lousy cards all night." - sour, low |
| `voice/poker/red_complain_1` | one-shot | Voice | **hook - no file** | red, complain: "On the river? Somebody's dealing from the bottom!" - furious, half out of his chair |
| `voice/poker/red_danny_1` | one-shot | Voice | **hook - no file** | red, at_danny: "Rourke pay you to rob honest workingmen too?" - needling, half a joke |
| `voice/poker/pete_fold_1` | one-shot | Voice | **hook - no file** | pete, fold: "Next stop, the next hand!" - cheerful, a conductor's call |
| `voice/poker/pete_raise_1` | one-shot | Voice | **hook - no file** | pete, raise: "All aboard - raise!" - sing-song |
| `voice/poker/pete_bluff_1` | one-shot | Voice | **hook - no file** | pete, bluff: "I got a feeling about this one." - breezy, winking at nobody |
| `voice/poker/pete_win_1` | one-shot | Voice | **hook - no file** | pete, win: "Lucky Pete rides again!" - delighted, slapping the felt |
| `voice/poker/pete_lose_1` | one-shot | Voice | **hook - no file** | pete, lose: "Easy come, easy go." - shrugging, unbothered |
| `voice/poker/pete_complain_1` | one-shot | Voice | **hook - no file** | pete, complain: "Aw, that's a crime, that is." - mock-wounded |
| `voice/poker/pete_danny_1` | one-shot | Voice | **hook - no file** | pete, at_danny: "Mercer, you're a regular card shark!" - admiring, friendly |
| `voice/poker/moe_fold_1` | one-shot | Voice | **hook - no file** | moe, fold: "Not with these, no." - tired, off the late streetcar |
| `voice/poker/moe_raise_1` | one-shot | Voice | **hook - no file** | moe, raise: "So, a little more." - measured, a tailor's precision |
| `voice/poker/moe_bluff_1` | one-shot | Voice | **hook - no file** | moe, bluff: "Who knows? Maybe I have it." - deadpan, eyebrows up |
| `voice/poker/moe_win_1` | one-shot | Voice | **hook - no file** | moe, win: "A good night after all." - quietly pleased |
| `voice/poker/moe_lose_1` | one-shot | Voice | **hook - no file** | moe, lose: "Such is life." - resigned |
| `voice/poker/moe_complain_1` | one-shot | Voice | **hook - no file** | moe, complain: "I should have stayed on the streetcar." - rueful, shaking his head |
| `voice/poker/moe_danny_1` | one-shot | Voice | **hook - no file** | moe, at_danny: "You I should have watched closer." - dry respect |

## Generated with ElevenLabs

Sound effects for hooks that had no recording, made with the ElevenLabs sound-generation API (one candidate each;
a second only where the first could not be used). The originals (MP3, 44.1 kHz) and their record are in
`assets/audio/_inbox/elevenlabs/` (not imported by Godot); the game plays mono OGG copies with the leading silence
trimmed, under `assets/audio/zone/` and `assets/audio/cues/`. Credits are as ElevenLabs reported for each request.

| Hook | Requested | Credits | Prompt | Original | Note |
| --- | --- | --- | --- | --- | --- |
| zone/commercial_shutter | 3.0 s | 33 | A metal roll-down shop shutter pulled down and closing with a rattle and a clunk, heard across a city street at night | `zone__commercial_shutter.mp3` | used |
| zone/commercial_cart | 4.0 s | 44 | A wooden handcart with iron-rimmed wheels rolling past over cobblestones | `zone__commercial_cart.mp3` | used |
| zone/industrial_clank | 2.5 s | 28 | A heavy iron bar dropped onto a concrete floor inside a large factory shed, metallic clang with reverb, heard from outside | `zone__industrial_clank.mp3` | used |
| zone/industrial_steam | 2.5 s | 28 | A short burst of steam venting from an industrial pipe in a factory yard, hiss | `zone__industrial_steam.mp3` | used |
| zone/industrial_whistle | 4.0 s | 44 | A distant 1930s factory shift whistle, a single long steam whistle blast | `zone__industrial_whistle.mp3` | used |
| zone/waterfront_horn | 4.0 s | 44 | A distant tugboat horn on a river at night, one long low blast | `zone__waterfront_horn.mp3` | used |
| zone/waterfront_splash | 2.0 s | 22 | A heavy object falling from a wooden dock into river water, deep splash | `zone__waterfront_splash.mp3` | used |
| zone/nightlife_laugh | 3.0 s | 33 | A short burst of laughter from a small group of adults in a doorway on a night street, slightly muffled | `zone__nightlife_laugh.mp3` | used |
| zone/nightlife_taxi | 4.0 s | 44 | A 1930s taxi cab pulls up to the curb with a short horn toot, then a car door shuts | `zone__nightlife_taxi.mp3` | used |
| zone/railway_whistle | 4.0 s | 44 | A distant steam locomotive whistle at night, two blasts | `zone__railway_whistle.mp3` | used |
| zone/railway_couplings | 3.0 s | 33 | Railroad freight boxcars bumping together in a yard, heavy metal coupling clank | `zone__railway_couplings.mp3` | used |
| cues/cab_away | 3.0 s | 33 | A 1930s car engine revs and the car pulls away from the curb and drives off down the street | `cues__cab_away.mp3` | used |
| cues/light_switch | 0.5 s | 6 | A single click of an old 1930s toggle light switch | `cues__light_switch.mp3` | candidate 1: near-silent (peak -57 dBFS), technically unusable - not used |
| cues/journal_follow | 1.0 s | 11 | A pencil making a quick check mark on paper | `cues__journal_follow.mp3` | used |
| cues/light_switch | 1.0 s | 11 | A sharp, clear mechanical click of an old toggle light switch being flipped, close up, single click | `cues__light_switch_candidate2.mp3` | candidate 2 (the first was unusable) |

Total: 458 credits.

## Known limitations

- Nothing here has been listened to by the tools: the development container has no sound output. Levels, trims
  and intervals are set from the files' measured levels; the listening checks are in
  `tests/manual/city_has_a_voice_checklist.md`.
- The user's recordings in `custom/audio/` are overrides: an exported game hears them only with its `custom/`
  folder copied next to the executable (as every override). Packaging them into the game is a separate step.
- The zone beds are WAV files kept in memory once read (about 5 MB each; the day's only when daylight first comes).
- The game is night only: the day's beds and the daylight cross-fade are heard only with the developer tools' time
  of day (Sound: the zones) until daylight play exists.
- `cues/arrived` (the followed job's door reached) has no recording: no sound was clearly right for it; it stays a
  silent hook. No zone has a day-only one-shot, and the nightlife zone has no day bed (the night's is heard).
