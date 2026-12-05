# Character pilot — 3D-baked people at Chicago's scale

A contained visual experiment on its own branch, not a milestone. The question: can the people look
as good as Chicago's cars, at the game's real scale, and still belong to its roads, buildings,
weather and light? The world, its camera and everything people *do* are unchanged. Only how people
are drawn changes, and only while the pilot is switched on.

## What was built

- **The baker** (`tools/character_baker/`). A tiny Godot project builds four low-poly people out of
  simple shapes and renders them into sprite sheets. Blender is not needed. The four:
  - **Mercer:** brown fedora, belted slate-blue overcoat with the collar up, white collar and red tie.
  - **A working man:** flat cap, short tweed jacket, muffler, grey trousers.
  - **A patrolman:** peaked cap, long navy greatcoat with two rows of brass buttons, Sam Browne belt,
    star and nightstick.
  - **A woman of the night town:** a small tilted hat with a feather, a red-brown bob, a fur stole, a
    wine-red coat dress to the calf, gloves, heels and a handbag.

  Each person is posed on joints: idle, an eight-frame walk, the gun held out, and the gun held out
  while walking. The poses are rendered with an orthographic camera tilted **30° off straight down,
  for the characters only**, from 16 directions. `paint.py` then gives the renders the cars'
  finish: a soft dark outline, slight brush mottling and a little more colour. That produces
  18 poses × 16 directions per person, at 128 px per cell.
  - A second **flat** sheet is rendered straight down and turned by the game like today's sprites.
    This is the secondary comparison.
  - The pilot's sheets are in `assets/graphics/pilot/`.
- **In the game** (`src/pilot/`):
  - `PilotLook` draws any `Walker` from a baked sheet. The sheet's row comes from the facing and its
    column from the pose; the sprite itself is never rotated.
  - `PilotLineup` stands the cast side by side on the pavement.
  - `Walker`'s collision, movement, the police, the guns and everything else are untouched. With
    the pilot off, the game is exactly as before.
  - The noir pass keeps colour on the taller figures. It has one new, optional meta for that,
    `noir_offset`.
- **Developer tools → Character pilot**:
  - Danny: 3D-baked or painted.
  - Everybody else: 3D-baked stand-ins or painted. Named people become the man, the woman or the
    patrolman; the Bird keeps her act.
  - Size: 90 / 100 / 115 / 130 %.
  - World scale 100 / 110 / 115 % (visual only; see "Scale and coherence" below).
  - View: tilted 30°, straight down, or tilted 20°.
  - Line up the cast here.
  - Line-up mode: turn, walk, gun out, face the camera, or cycle through them.
  - Clear the line-up.

  Nothing is saved.

## Scale

**100 %** means as broad across the shoulders as today's painted people, about 25 world px with the
arms. Standing up, a tilted 100 % figure is about 46 world px from hat to heel on screen. A sedan is
80 px long.

## How to test

1. Windows build, or `godot --path .`. Start a game.
2. Press Esc, open Developer tools (switch them on first if they are off), then Character pilot.
3. Choose "Line up the cast here" on a pavement, then "Line-up: ... (next)" to step through the poses.
4. Switch Danny and Everybody else to 3D-baked and walk, run and draw the gun.
5. Try each size. Try rain and fog from the Weather page, and noon from the Time page.

Screenshots (`docs/screenshots/character_pilot/`) are made by:

```bash
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/pilot_shots.gd -- --shots=<folder>
```

- `00_comparison_sheet.jpg`: every line-up condition stacked.
- `00_closeup_*`: 2× crops.
- `00_baked_sheets_preview.png`: 8 of the 16 directions; rows per person are idle, walk, walk, gun out.
- `01`–`10`: the line-up at night (clear, rain, fog, rain + fog, noir off) and at noon.
- `11`–`18`: the street at night and by day with Danny and everybody painted, then 3D at 100, 115
  and 130 %.

The smoke check is `tests/integration/test_character_pilot.gd`.

## Findings

- **The tilted 3D figures are a clear step up.**
  - Hats, coats, legs and gait read at once.
  - Front, back and profile are distinct, and so are the gun arm, the brass buttons, the fur collar
    and the hem.
  - The figures sit in the street like the cars do: outline, soft shading and the same light. They
    look right by night, in rain and fog, by day, and with noir on or off.
- **The flat 3D render (straight down) is barely better than the painted sprites.** From directly
  above, a person is a hat and two shoulders. Most of the gain comes from the tilt, not from 3D as
  such.
- **Size.**
  - 100 % already looks bigger than today because the figure stands up.
  - 115 % reads best at 1280×720 and 1080p without crowding the cars.
  - 130 % starts to compete with the cars and doorways.
- **Known costs and limits of the prototype.**
  - **Depth sorting:** a standing figure overlaps whatever is just north of it. Production needs
    y-sorting of people, cars and props.
  - **Aim direction:** 16 directions put the drawn gun up to 11° off the shot's line. Use 24–32
    directions for the gun poses, or a separate arm layer.
  - **Lying down:** a downed or knocked-down person falls back to the flat render.
  - **Missing animations:** there is no running set (the walk plays faster), and no sitting,
    fighting, falling or car entry.
  - **Lighting:** lamp light is the game's 2D light over a baked key light. Baking normal maps would
    let lamps light people from the side.
  - **Sheet size:** about 1 MB per person.
  - **Viewpoint:** characters are always seen from the south, while buildings lean away from the
    screen's centre. At the top and bottom of the screen the two viewpoints differ slightly. It did
    not jar in any shot.

## Recommendation

- **Yes, this improves the game.** People finally match the cars and the city.
- **Size:** 115 %, with 100 % for crowded rooms if needed.
- **Method:** 3D-to-2D is the right path, as long as it is tilted. The tilt is what makes the
  difference.
  - Model properly in Blender, or with the baker loading `.glb` files.
  - Keep the bake → paint → sheet pipeline and the `template_` / `custom/` overrides.
- **Keep the current top-down framing of the world**, and tilt only the people.

## Scale and coherence (follow-up)

The question: the 3D people at 100 % look a little oversized against Chicago. Is it their size,
the world's scale, the perspective or their proportions? Four variants were compared, plus one
diagnostic:

- **A:** 100 % people, the world as it is.
- **B:** 90 % people.
- **C:** 100 % people, the world about 10 % larger.
- **D:** 100 % people, the world about 15 % larger.
- **E (diagnostic):** 100 % people baked 20° off straight down instead of 30°.

The painted people of today are shown alongside for reference.

### Method

- C and D are shown, not built. The camera zooms in by 1.10 or 1.15 and the people are drawn
  smaller by the same factor. On screen that is exactly a world enlarged by that factor with
  people unchanged; the buildings' perspective matches too, because the eye height follows the
  zoom.
- Nothing in the world moves. Coordinates, collision, speeds and interaction distances are
  untouched.
- To try them in the game: Developer tools → Character pilot → "World scale 110 %" and
  "World scale 115 %".
- Every shot has the same camera on Danny (as in play), at midnight, in clear weather, with
  noir on and the HUD off. Each tile is cropped 1:1 from a 1080p frame, which is the game's own
  scale at that resolution (1.8 screen px per world px).
- Six scenes, in `docs/screenshots/character_pilot/scale/`:
  1. Beside his sedan at the kerb.
  2. Along a pavement, by a lamp, a mailbox and a hydrant.
  3. A step from a street door (the vet's).
  4. At the Copper Owl's bar, with its stools and tables.
  5. The Hotel Bohemia's stairs and front desk.
  6. The Bohemia's upstairs corridor.

  Each scene has its sheet (`<scene>.jpg`) and the whole A frame (`<scene>_A_full.jpg`).
  `00_closeup_A_B_E.jpg` shows A, B and E at 2×.
- Made by:

  ```bash
  xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s tests/support/pilot_scale_shots.gd -- --shots=<folder>
  python3 tools/character_baker/scale_sheets.py <folder> docs/screenshots/character_pilot/scale
  ```

### What the world is built at (measured from the code)

| Thing | World px | Real size, roughly | px per metre |
|---|---|---|---|
| Sedan (`cars/sedan`) | 80 × 36 | 4.8 × 1.8 m | 17–20 |
| Lamp head (`City.LAMP_HEIGHT`) | 72 high | 4.5 m | 16 |
| Storey (`DistrictLayout.STOREY`) | 44 | 3 m | 15 |
| Street doorway on a facade (`BuildingView.DOOR_HEIGHT`) | 31 high | 2.1 m | 15 |
| Pavement (`RiversideWard.SW`) | 46 wide | 3 m | 15 |
| Avenue / street | 230 / 170 wide | 15 / 11 m | 15 |
| Room doors (partitions, plans) | 26–30 wide | 0.85 m | 31–35 |
| Bar stool, chair | 14, 16 | 0.4, 0.45 m | 36 |
| Bar counter depth | 24 | 0.6 m | 40 |
| Bed | 34 × 62 | 0.95 × 1.95 m | 33–36 |
| Staircase, Bohemia corridor | 30, 32 wide | 0.9–1 m | 31–35 |
| A person's footprint (`Walker.RADIUS` 9) | 18 across | 0.5 m | 36 |
| Painted people, shoulders with arms | 25 | 0.6 m | 40 |
| 3D people at 100 % (the model) | 91 px per 2.5 m | – | 36 |

**The world has two scales.**

- **Streets:** cars, lamps, storeys, facade doors, pavements and roads are drawn at about
  15–20 px per metre.
- **People and rooms:** people, their footprints, furniture, room doors, stairs and corridors
  are drawn at about 33–40 px per metre, roughly twice the street's.

This is a common top-down convention, and it is why the rooms work. The 3D people at 100 % match
the second scale almost exactly: as broad as the painted people, and as broad as the footprint
the collision gives them.

### Findings

- **The cause is mostly perspective, then the world's two scales, not the people's size.**
  - The painted people were already about twice the street's scale. Seen straight down, they
    show no height, so it never showed.
  - The 3D people stand up. At 30° they show about half their height: 40–47 world px from hat to
    heel. A sedan shows none: it is 36 px across and flat.
  - The world shows its own heights much less. Its camera is about 790 world px up at normal
    zoom, so a wall 150 px from Danny shows only about a fifth of its height, and one at the
    screen's top edge (about 300 px away) less than two-fifths. That is the equivalent of a
    10–20° view.
  - So next to a car or a facade, a 30° figure exposes two to three times as much height as
    anything around it. That is the "oversized" feeling.
- **The proportions of the models are not the problem.** Head, coat and legs are lifelike, and
  in the rooms (sheets 4–6) the same figures look right beside stools, the counter, the tables,
  the beds, the stairs and in the corridor, at 100 %.
- **B, C and D hardly differ, and C is B.**
  - Enlarging the world by k with people unchanged gives exactly the proportions of people at
    1/k. So C is people at 91 % with the camera 10 % closer, and D is 87 % with it 15 % closer.
  - The only thing C and D add over B is a closer camera, which shows 10–15 % less of the city.
  - None of them touches a gap of about 2× against the street. All three make the rooms look
    slightly emptier than A.
- **E (20°) helps the most for the least.** The same figures at 100 % are about 20 % shorter on
  screen (Mercer 47 → 38 px) and exactly as broad. They sit lower and more planted beside the
  car and the door, and lose nothing indoors. They keep the look of A: same models, same paint,
  same readability. Only a little less of the coat front shows.
- **The checks:**
  - **Cars and their doors:**
    - A person by the driver's door is about 70 % of the car's width. That is the game's
      convention and it reads well.
    - At 30° the standing figure towers a little; at 20° it does not.
    - Getting in is unchanged: E still works within 26 px of the car (`PlayerController.ENTER_RANGE`).
  - **Pavements:**
    - 46 px fits two people abreast with room, as before.
    - The lamp, mailbox and hydrant are drawn about twice the street's scale already, so they
      sit well with the people.
  - **Street doors:**
    - A facade doorway is 31 px high on a wall the camera foreshortens. Every variant shows a
      figure taller than the doorway's visible height, the painted people included.
    - This is the street-scale part of the world. Only a facade art change (taller painted
      doorways) would fix it, and nothing in this pilot changes art.
  - **Interiors:**
    - Counters, stools, tables, beds, the staircase and the 32 px corridor all fit 100 % people.
      90 % starts to look small.
    - Doors (26–30 px) clear the 18 px footprint, as they always have.
  - **Animation:**
    - Walk cadence is unaffected by size; the stride matches the ground at every size.
    - Driving is unaffected: people are not drawn in cars.
  - **Shadows, light, rain and noir:**
    - The soft shadow at the feet now scales with the figure.
    - Noir keeps colour on the whole figure at every size.
    - Rain and lamp light are unaffected by size; see the first pilot's night, rain and fog
      shots.
  - **Collision and interaction:**
    - Unchanged in every variant: an 18 px footprint, E within 26 px of a car and 40 px of a
      door, and the talk spots' own radii.
    - At 90 % the drawn shoulders (22 px) still cover the footprint. At 87 % (D's equivalent)
      they are 21.7 px.
  - **Readability at normal zoom:**
    - A and E read best at 1280×720 and 1080p.
    - D's closer camera shows noticeably less street ahead when walking and driving.
- **Depth sorting shows up clearly here** (sheet 5): Danny standing just behind the Bohemia's
  front desk is drawn over it and seems to stand on it. A standing figure needs y-sorting
  against furniture and props; that was already a known cost.

### What a real world enlargement would take

It is not a setting. To enlarge the world by 10–15 % in the game proper means changing:

- every hand-placed coordinate in five districts and their rooms: buildings, streets, lamps,
  props, doors, talk spots, routes, lanes, incident spots and named places;
- collision footprints, and the walking and driving navigation grids;
- every speed and range in px: walking, running, the cars' handling, guns, police sight and
  hearing, streaming and audio distances, and interaction radii;
- either every asset's display size or a scaled world root;
- the camera framing;
- the golden master and the layout fingerprint.

It would gain only what B already gives, because the proportions are the same, and it would
leave the rooms bigger than the people they were built for. It is not recommended.

### Recommendation

- **Keep the people at 100 %.** That is the scale their footprint, the rooms, the furniture and
  the interaction distances were designed for, and the rooms show it.
- **Do not enlarge the world** (C, D). It is equivalent to B with a closer camera, a large
  production change, and it does not address the cause.
- **Lower the characters' tilt to about 20°** (E) when this goes into production. It removes
  most of the towering against cars and facades, keeps the width, the look and the readability,
  and changes nothing in play.
  - 20–24° is the range worth judging in the game. Try "View: tilted 20 degrees" in the
    Windows build.
- **Do together with it:**
  - y-sorting of people against furniture, props and cars;
  - later, as art, taller painted street doorways where people use them.
- If the people should still be a touch smaller after that, 95 % at 20° is the next step. Do not
  go below 90 %: the rooms start to look too big.
