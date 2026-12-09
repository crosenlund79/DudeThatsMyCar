# Character baker

Bakes Chicago's people from low-poly 3D models into the game's 2D sheets (`assets/graphics/people/`).
How they are used: `src/pilot/` and `docs/CHARACTER_PILOT.md` ("Character art").

```bash
xvfb-run -a godot --path tools/character_baker --rendering-driver opengl3 -s bake.gd -- <raw_dir> [--only=mercer,cop] [--tilt=10]
python3 tools/character_baker/paint.py <raw_dir> assets/graphics/people
godot --headless --path . --import
```

- `bake.gd` builds each appearance in `APPEARANCES` (25: Mercer, the patrolman, Lefty, two hoods,
  working men, gentlemen, clerks, women by day and in evening dress, and the trades) from shapes on
  joints (`Rig`): build, skin, hair, hat, coat or suit (cut, length, belt, buttons, collar, lapels,
  pockets, pattern woven by `Weave`), shirt and tie, trousers or skirt, shoes, extras. It poses idle,
  an eight-frame walk and seated (10 columns), the .45 held out and the Thompson at the hip (9 columns,
  for those who carry them) and lying on the back, and renders 16 directions with an orthographic
  camera 10 degrees off straight down (`TILT`, the final angle; 20, then 15 before it, see
  `docs/CHARACTER_PILOT.md`; `--tilt=N` for another angle). 256 px raw cells. About a minute for all
  of them.
- The developer tools' angle comparison: bake with `--tilt=15` and `--tilt=20` (`--only=mercer,cop,worker_a,lady_a`),
  paint, and save each sheet as `template_<id>[_kind]_t<angle>.png` (no `_down`).
- `paint.py` finishes them at the render's resolution - a thin, soft outline tinted by the figure's
  own colour, a little darkening inside the edge, a light warm / cool mottle - halves them to 128 px
  cells and crops them (`CROP`: the feet stay where `PilotLook.SHEETS` expects them). `--measure`
  reports how far the figures reach in their cells.
- A new appearance: add it to `APPEARANCES`, bake and paint it, list it in `Appearances.ALL` (and in
  `BY_LOOK` / `BY_PERSON` where it should be used) and add its `people/` entries to `AssetCatalog`.
- Its own Godot project: `tools/` is ignored by the game.
