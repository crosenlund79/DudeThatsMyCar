# The City Has a Voice - listening checklist

Nothing below has been heard by the tools: the development container has no sound output. Levels, trims,
intervals and the cross-fades were set from the files' measured levels and checked by numbers in tests. Play with
speakers or headphones, from the project (the user's recordings are in its `custom/audio/`). Switch the developer
tools on (Esc > Developer tools > Enter); the sound pages are at the end. *Sound: what is there > Show the sound
readout* shows each layer, the file playing, its level, the zones here and the time of day.

## Your recordings in place

- [ ] *Sound: what is there > Count every sound*: "11 replaced or supplied in custom/audio/" (8 beds, 3 one-shots with
      four recordings each) and 14 generated with ElevenLabs.
- [ ] *Hear: zone hooks*: each bed and each numbered recording has its own row (e.g. `dog_barking_3.wav`) - play a few.
      `ambience/zone_commercial` night version: listen across the loop point (about 27 s) - no jump or click (its ends
      are blended).
- [ ] Walk from Danny's door down Marlowe Avenue: a faint residential bed, the commercial one near the open shops, the
      nightlife bed outside the Copper Owl; the change is gradual, never a cut or a restart.
- [ ] Is each block's own bed heard enough over the street's general hum, and not too much? (The quiet beds are
      brought part way up: residential, nightlife, waterfront and the rooms. Tune in `BedLevel` / `AudioZones`.)

## Neighbourhoods

- [ ] A quiet residential street (the ward's flats, Lincoln Terrace): mostly quiet; now and then a dog, a window, a
      radio a street away - not on and on (a dog at most about every one and a half to two minutes).
- [ ] Canal Market: the commercial bed, a shutter, a handcart now and then.
- [ ] Riverfront Yards: distant machinery, a clank or steam now and then, a shift whistle rarely; freight couplings and
      a locomotive whistle near the sidings.
- [ ] By the river: water and boats; a tug's horn rarely, a splash; the river's own bed gives way under yours.
- [ ] Outside the Copper Owl / the Paradise / the Belvedere: people and muffled music, laughter, a cab. Does the
      nightlife bed's music clash with the club's own song or the band? (Backlog.)
- [ ] Marlowe Avenue's streetcar tracks: at most a low hum near them, never a locomotive whistle.
- [ ] Rain: the beds step back under it; thunder still comes through.

## Indoors, in the car, under speech

- [ ] Into an ordinary shop: the street's beds dull (low-pass) and drop; the shop's own room bed comes up; out
      again: they open up, no restart. Same in a tenement hall (the home bed).
- [ ] At the wheel: the zones dull like the street.
- [ ] Talk to Augie or hear a street exchange: the beds and one-shots step back; dialogue, gunfire, sirens and the
      Effects stay on top.
- [ ] The Ambience level on the Sound page moves the beds and one-shots; Effects moves the cues.

## Cues (Effects)

- [ ] A light switch in an ordinary room (E at the switch): a click (was the door's latch).
- [ ] A cab ride: the cab pulling away after setting Danny down.
- [ ] Follow a job in the Journal (T): a pencil mark - also with the menu open.

## Night and day (ready for daylight play)

- [ ] *Sound: the zones > Zone beds by day*: over about three seconds the residential, commercial, industrial and
      waterfront beds cross-fade to their day versions (railway and the rooms keep their one file; nightlife keeps the
      night's). *Zone beds by night*: back. *Zone beds by the clock* (or *Back to the normal mix*): night again.
- [ ] Day versions: busier than the night's, and right for each place?

## Generated sounds (ElevenLabs) - keep or replace?

Listen to each on *Hear: zone hooks* and in the street: `zone/commercial_shutter`, `commercial_cart`,
`industrial_clank`, `industrial_steam`, `industrial_whistle`, `waterfront_horn`, `waterfront_splash`,
`nightlife_laugh`, `nightlife_taxi`, `railway_whistle`, `railway_couplings`, `cues/cab_away`, `cues/light_switch`,
`cues/journal_follow`.

- [ ] Each fits 1932 Chicago and its place; none stands out of the street too loudly (trims in `AudioZones.TRIM_DB`).
- [ ] `railway_couplings`, `nightlife_taxi`, `industrial_clank`: any crackle (a few clipped samples in the generation)?
- [ ] To replace one: put your file at `custom/audio/zone/<name>.ogg` (or numbered `_1`, `_2`...) and restart - yours
      wins and the generated one is no longer used.
