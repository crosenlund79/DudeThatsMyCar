# Audio hooks - sounds the city is ready for

Generated from `src/audio/audio_zones.gd` by `tests/support/audio_hooks_writer.gd`; do not edit by hand.

M016 lays the foundation for the city's sound by place: six outdoor zones (residential, commercial,
industrial, waterfront, nightlife, railway), worked out from each district's own places (the water's
edges, the rails and the El, the clubs and hotels, the open shops, the workshops and sheds, the flats)
and blended at the listener with distance, the hour (quieter after one and after three), indoors or out
and the rain; and two kinds of ordinary room (a business, a home). The sounds below are optional: none
ships and nothing is synthesised for them, so until a file exists the game plays exactly what it did
before (the street's, alley's and river's beds, the rain, the clubs and rooms are unchanged).

To supply one, put a file named for it in `custom/audio/` - e.g. `custom/audio/ambience/zone_waterfront.ogg`
(`.ogg`, `.wav` or `.mp3`) - next to the exported game or in the project. It is picked up at the next
start; a bed loops over its whole length. A file that cannot be read is skipped with a warning.

How they sit in the mix: the zone beds and one-shots play through the street's bus, so a room's walls and a
car's body dull them like the street's own bed (glided at the door); they step back under speech with the
rest; a supplied waterfront bed takes over from the river's bed where it is strong; the one-shots keep to the
street's traffic rules (never two starting together, two at most at once, the same one not again within
12 s); the cues play from a small pool. To audition them, see the developer tools' Audio Debug
(`docs/AUDIO_MANIFEST.md`, which lists every sound in the game with what ships and what is a hook).

The street's short exchanges have their own list of lines to record: `docs/STREET_VOICES.md`.

## Zone beds

a zone's bed - loops under the street wherever that zone is strong (Ambience level).

| File (`custom/audio/...`) | Zone / event | What it is |
| --- | --- | --- |
| `ambience/zone_residential` | residential | a quiet block of flats at night: a radio through a window, a baby, a door, distant traffic (loop, 30-90 s) |
| `ambience/zone_commercial` | commercial | shopfronts and the market after dark: shutters, a cart, voices at a counter (loop, 30-90 s) |
| `ambience/zone_industrial` | industrial | the yards: a shed's machinery, steam, iron on iron, far off (loop, 30-90 s) |
| `ambience/zone_waterfront` | waterfront | the river and the canal: water against pilings, a rope creaking, a gull (loop, 30-90 s) |
| `ambience/zone_nightlife` | nightlife | outside the clubs and hotels: muffled music, a crowd, cabs pulling up (loop, 30-90 s) |
| `ambience/zone_railway` | railway | by the tracks and under the El: a hum in the rails, a signal bell, far-off wheels (loop, 30-90 s) |

## Room beds

a room's bed - loops inside an ordinary room of that kind (Ambience level).

| File (`custom/audio/...`) | Zone / event | What it is |
| --- | --- | --- |
| `ambience/room_business` | business | inside an ordinary shop, lunchroom, office or workshop: a clock, a radiator, the street through the glass (loop) |
| `ambience/room_apartment` | apartment | inside a tenement hall or a flat: pipes, a neighbour through the wall, a creaking stair (loop) |

## Zone one-shots

a one-shot heard now and then a little way off where that zone is strongest (Ambience level, falls off with distance).

| File (`custom/audio/...`) | Zone / event | What it is |
| --- | --- | --- |
| `zone/residential_dog` | residential | a dog barks a street away |
| `zone/residential_window` | residential | a window slams |
| `zone/residential_radio` | residential | a few bars of a dance band from an upstairs radio |
| `zone/commercial_shutter` | commercial | a shop's shutter rolled down |
| `zone/commercial_cart` | commercial | a handcart's wheels on cobbles |
| `zone/industrial_clank` | industrial | iron dropped in a shed |
| `zone/industrial_steam` | industrial | a burst of steam |
| `zone/industrial_whistle` | industrial | a shift whistle, far off |
| `zone/waterfront_horn` | waterfront | a tug's horn on the river |
| `zone/waterfront_splash` | waterfront | something heavy into the water |
| `zone/nightlife_laugh` | nightlife | a burst of laughter from a doorway |
| `zone/nightlife_taxi` | nightlife | a cab's horn and a door |
| `zone/railway_whistle` | railway | a locomotive's whistle |
| `zone/railway_couplings` | railway | boxcars bumping together |

## Event cues

an event's sound, played when it happens (Effects level).

| File (`custom/audio/...`) | Zone / event | What it is |
| --- | --- | --- |
| `cues/cab_away` | cab_away | the cab pulls away after setting Danny down (Travel) |
| `cues/light_switch` | light_switch | a light switched in an ordinary room (Buildings) |
| `cues/journal_follow` | journal_follow | a pencil mark: a job followed in the Journal (Casework) |
| `cues/arrived` | arrived | the followed job's door reached (RouteGuide) |

Suggested lengths: beds 30-90 s, seamless; one-shots 1-4 s; cues under 2 s. Levels: the game sets them
(beds about -15 to -34 dB by the zone's weight); master them at a normal level without limiting.
