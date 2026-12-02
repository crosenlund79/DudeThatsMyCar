# M016 - Every Door Has a Story: manual playtest checklist

Play with the normal controls; the automated tests cover the rules, this list covers the feel. Note anything that
looks wrong, reads badly or feels slow. A new game from the menu, unless a line says otherwise.

## Living buildings (all five districts)

- [ ] Walk Marlowe Avenue: ordinary doors have brass plates - warm where they open now, amber "staff only", pewter where
      shut - and doorways lit or dark to match. Nothing about the street looks cluttered.
- [ ] Walk up to an open shop: its door opens at once when you reach it (no wait, no hitch); inside, a room with its own
      furniture, light and a person or two; E on the price card / menu / register reads it; E on the keeper talks.
- [ ] Two buildings of the same kind (two tenement stair halls, two lunchrooms) look different inside (floor, light,
      people, details). Switch the lights off in one: the other is unaffected.
- [ ] Walk two blocks away and come back: the room is as you left it (lights, what you read, who you met).
- [ ] A home's door, a shut shop, a locked warehouse: "Try the door" says why, and you stay in the street.
- [ ] A staff-only place (a warehouse, a freight office): you can go in, and somebody tells you you shouldn't be there.
- [ ] Save inside an ordinary room and load: back in that room, as it was.
- [ ] In each of the other districts (the yards, Halloran Square, Canal Market, Lincoln Terrace) find at least one
      open door and one restricted one. The handcrafted rooms (the Copper Owl, the Paradise, City Hall...) are unchanged.

## Home and parking

- [ ] The night starts in the front room of the flat; walk through to the bedroom; the bed is there; read the Tribune
      and the photographs. Run out of bed with Shift: nothing in the way.
- [ ] Outside: the iron-and-glass canopy over the street door; the painted space at the kerb (PRIVATE / D. MERCER) with
      the sedan in it; standing in it the location line says "Your parking space".
- [ ] Leave the sedan in another district; sleep; the next evening it is still there and your space is empty. Load a
      save: the same. Park a stolen car in your space: it stays there too.

## The Journal and the marks

- [ ] Esc > Journal: UNDER WAY / AVAILABLE / COMPLETED / THE WORD ON YOU across the top; Tab moves along, Left/Right
      between cases, Up/Down scrolls. Each sheet: things, persons, places, what you know and don't, leads, its status.
- [ ] T follows a job ("FOLLOWING"); T again stops; follow another - only one at a time.
- [ ] In the street: work on offer is a pinned card, a hunch a pale card with "?", work under way a brass lozenge, the
      followed job the lozenge ringed in red - small, not shouting; two cases at one door are one mark.
- [ ] The minimap shows the same marks and small dots for doors open tonight; the followed job sits on its rim when
      off the map. The city map rings the followed job, names it, and has the doors once zoomed to street level; labels
      never print over one another.
- [ ] Settle a followed job: it stops being followed with a short notice.

## Route guidance

- [ ] With a job followed, small light dots lead along the pavement/street towards its door, drifting gently, fading a
      few blocks on. They update as you walk; leave the line and they re-route; they never cut through a building.
- [ ] At the wheel the route keeps to where a car fits.
- [ ] Across a district border: the dots lead to the border, and on to the door once the next district is built.
- [ ] They disappear when you arrive, step indoors, or stop following.
- [ ] Journal G: dotted route -> destination mark only -> off -> back. Off: no dots, no special mark, no forced arrow;
      the Journal and the map still have the job. The choice is kept next time the game starts.

## Taxi

- [ ] Find the TAXI stand (Marlowe Avenue by Wharf Street; one in every district). E: the city map asks "where to?"
      with the places you have found, each with minutes and fare; Up/Down or a click to choose, Enter/E or a second click
      to go, Esc to stay.
- [ ] Ride: a moment of black, the clock moves on, the fare leaves your purse once, you stand on the pavement outside -
      never inside a building. Your own car stays where you left it.
- [ ] With a gun drawn, a copper on your heels, or no money, the cabbie refuses.

## Recognition and the street's talk

- [ ] Walk the ward: now and then two passers-by say something about you, a neighbour says good evening and Danny
      answers, the beat cop has a word. Lines are short, not repeated soon, and nobody talks twice in a night.
- [ ] In the yards or the market at first: strangers don't know you. After work done there (the freight business,
      Kaz Wrobel) they do.
- [ ] Do something violent the ward hears about (a shooting, beating Lefty): passers-by get wary, shopkeepers frightened
      ("We don't want no trouble, Mr. Mercer"), the outfits respectful; THE WORD ON YOU in the Journal says why.
- [ ] Do a shopkeeper a good turn: shopkeepers friendlier.

## Sound (listening checks: the development container has no audio output)

- [ ] Nothing new is heard until you supply files: the street, the rain, the clubs sound exactly as in M015.
- [ ] Put a test file at `custom/audio/ambience/zone_waterfront.ogg` (any loop): near the river it rises, away from it
      it fades, indoors it is muffled, in heavy rain it is covered. Remove it: no error, no sound.
- [ ] Put a recording at `custom/audio/voice/street/about_curious_1_1.ogg`: when that line is shown, it plays from the
      speaker's position on the Voice level.
- [ ] Event cues (`custom/audio/cues/cab_away.ogg`, `light_switch`, `journal_follow`, `arrived`) play at their moments.

## Performance

- [ ] Walking past many doors, entering and leaving rooms, taking a cab across the city: no noticeable pauses on your
      machine. Note any frame hitches with where they happened.
