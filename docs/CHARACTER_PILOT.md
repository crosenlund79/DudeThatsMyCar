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
  - Size: 100 / 115 / 130 %.
  - View: tilted 30° or straight down.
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
