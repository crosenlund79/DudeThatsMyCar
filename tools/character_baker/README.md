# Character baker (character pilot)

Bakes the pilot's low-poly 3D people into the game's 2D sheets. See `docs/CHARACTER_PILOT.md`.

```bash
xvfb-run -a godot --path tools/character_baker --rendering-driver opengl3 -s bake.gd -- <raw_dir>
python3 tools/character_baker/paint.py <raw_dir> assets/graphics/pilot
godot --headless --path . --import
```

- `bake.gd` builds each person from shapes on joints (`Rig`), poses the 18 columns (0 idle, 1-8 walk,
  9 gun out, 10-17 gun out walking) and renders 16 directions with a camera tilted 30 degrees off
  straight down, plus a flat straight-down row. 256 px raw cells.
- `paint.py` brings them to 128 px cells with an outline, a light mottle and a little more colour.
- `--tilt=20` bakes the tilted sheets at another angle (the scale check's `template_pilot_<who>_t20.png`:
  bake to a folder of its own, paint, and copy the four tilted sheets in under that name).
- `scale_sheets.py` lays out the scale check's shots (`tests/support/pilot_scale_shots.gd`) side by side.
- Its own Godot project: `tools/` is ignored by the game. Takes about 15 s.
