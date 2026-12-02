# Soundscape Preparation - listening checklist

The development container has no sound output: everything below was checked by levels, routing and timing in
tests only, never by ear. Play with speakers or headphones. Switch the developer tools on first (Esc > Developer
tools > Enter); the sound pages are at the end of the list (Left from the first page).

## Nothing changed until files are supplied

- [ ] A new game, no files in `custom/audio/`: the street, the rain, the river, the Copper Owl (inside and through
      its walls), the back rooms and the Paradise sound as they did in M016.
- [ ] Open and close the menu while walking: everything pauses under the menu and comes back without a jump.

## The Audio Debug

- [ ] *Sound: what is there > Show the sound readout*: close the menu - a panel at the left lists the playing layers,
      each sound's level and how loud it comes out ("->"), the volume levels, the zones here. Walk into the Copper Owl
      and out: the song's line changes from "ClubMusic LP ... Hz" to "Music" and back.
- [ ] *Hear: street, weather and places*: pick `ambience/street_night` - heard at once with the menu open, alone, at
      its recorded level; a loop keeps going until *Stop the preview*. Pick a hook (`ambience/zone_waterfront`):
      silence and a note where to put the file.
- [ ] Change the Ambience level on the Sound page and preview an ambience sound: the level follows it. Same for Music
      (`music/copper_owl_jazz`), Voice (`voice/augie_greeting`) and Effects (`places/door`).
- [ ] *Sound: mute a layer > Mute: Street beds*: the street's hum goes, the rest stays. Unmute: it comes back as it was.
- [ ] *Sound: hear one layer alone > Hear only: The club's room*: only the club's crowd (through the walls); doors,
      the game's other effects and the car are silent too. *Back to the normal mix*: everything returns, and the
      levels on the Sound page are as you set them.
- [ ] Mute Effects on the Sound page yourself, use any test, then *Back to the normal mix*: Effects stays muted (yours).

## Supplying a file (any test loop or one-shot will do)

- [ ] Put a loop at `custom/audio/ambience/zone_waterfront.ogg` without restarting: its row in *Hear: zone hooks* says
      "custom (next start)" and *Hear* plays it. Restart: the row says "custom".
- [ ] Walk to the river (*Sound: the zones > Go where the waterfront zone is strongest*): the bed rises as you near the
      water and the old river bed steps back under it (never both at full); away from the water both fade; inside a
      building it is muffled like the street's own bed, through the door at the door's pace (no jump); in a car it is
      dulled; in heavy rain it is covered; under a recorded line (Augie's greeting) it steps back with everything else.
- [ ] *Sound: the zones > Hear the residential zone here* with two or three files in `custom/audio/zone/` (e.g.
      `residential_dog`, `residential_window`): the one-shots come in turn every few seconds, from a little way off,
      never two starting together, never on top of thunder. *The zones as they are* ends it.
- [ ] A street voice: `custom/audio/voice/street/about_curious_1_1.ogg` longer than three seconds - when the exchange
      comes up (walk Marlowe Avenue at night), the line is said to the end before the answer.
- [ ] A cue: `custom/audio/cues/journal_follow.ogg` - following a job in the Journal (T) plays it at once with the menu
      open; `cues/light_switch` - switching an ordinary shop's lights; never doubled when pressed quickly.
- [ ] A broken file (rename a text file to `.ogg` in `custom/audio/`): no error on screen, the row says "unreadable",
      the shipped sound (or silence) is heard.
- [ ] *Sound: what is there > Write the list of every sound to a file*: the file named on screen lists every sound with
      what is in your `custom/audio/` now.

## Worth a listen (decisions for the sound design)

- [ ] The waterfront horn hook and the template foghorn tell the same story; the nightlife cab horn and the template
      street horn too - both may sound on one night.
- [ ] The railway zone also follows the streetcar tracks down Marlowe Avenue (the ward's high street), not only the
      yards and the El.
- [ ] Zone beds sit over the street's own bed (distant traffic everywhere outdoors): a bed with its own traffic hum
      will double it.
