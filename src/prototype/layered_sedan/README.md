# PROTOTYPE: layered 2D sedan (Chicago, 1932)

This is an isolated visual experiment, not a game feature. Nothing in the game uses it, and it changes no driving, collision or damage rules.

## Inspect it

- **Windows build:** run `ChicagoSedanPrototype.exe`. It opens straight into the sandbox.
- **From the project:**

  ```bash
  godot --path . res://src/prototype/layered_sedan/sedan_sandbox.tscn
  ```

- **Screenshots:**

  ```bash
  godot --path . res://src/prototype/layered_sedan/sedan_sandbox.tscn -- --shots=<folder>
  ```

| Mode | Keys |
|---|---|
| Showroom | **1** intact, **2** damaged, **3** wrecked, **H** hit (next stage, animated), **R** repair, **T** turntable, **Z** zoom, **N** night, **Tab** drive |
| Drive | arrows or WASD, **Space** handbrake, **G** switches gameplay / larger scale, **H**, **R**, **N**, **Tab** returns to the showroom |

**Z** cycles through these zooms:

- 1.0;
- 0.9, the game camera at full speed;
- 1.12, the game camera at low speed;
- 2.2, close inspection.

The showroom shows three cars on a Chicago street under the game's own `CityCamera`:

- the current game sedan (80 x 36);
- the layered sedan at the gameplay scale (86 x 34);
- the layered sedan at a larger scale (108 x 43, x1.25).

Drive mode puts the layered sedan on the game's real `Car` / `CarModel` with the stock `sedan.tres` handling and collision capsule (76 x 30), followed by the real camera. Crashing into the crates, barrels and kerbs lowers a prototype-only condition value: under 60 % shows *damaged*, under 25 % shows *wrecked*.

## How the layering works

The art comes from `tools/template_art/paint_layered_sedan.py`, which uses the same `paintkit` as every other Chicago template. It is not part of `make_all.py`. The painted parts live in `assets/graphics/prototype/layered_sedan/`.

- **Every car part is a full-canvas 216 x 86 transparent PNG,** with the nose pointing right. All layers line up at the car's centre, with no offsets to maintain, and are scaled to the car's display length.
- **The manifest `layers.json` drives the stack.** For each part, from the bottom up, it lists the image for intact, damaged and wrecked (`null` means the part is gone). The order is:
  1. shadow and chassis (frame, engine, seats, running boards, axle stubs);
  2. four wheels;
  3. body shell;
  4. glass;
  5. doors and door opening;
  6. two hood halves;
  7. four wings;
  8. grille;
  9. headlamps;
  10. bumpers;
  11. wear.
- **Parts that come off have a `detach` entry,** giving the debris image, the throw direction and a start point. The left door, left hood panel, front bumper, left headlamp and front-left wheel detach.
- **Holes reveal what's underneath.** Glass openings are cut through the body, so the cabin shows when the glass breaks. A missing hood panel shows the engine, and a missing door shows the seat. Nothing is faked with darkening.
- **Debris is visual only** (`sedan_debris.gd`): thrown up and out, it falls, bounces, spins and slides to rest with its own shadow. The wheel rolls away upright, then topples flat. There is no physics body, so a piece can never affect a car.
- **Effects:** steam when damaged; smoke, an engine fire and its glow when wrecked; a glass and chrome burst on each hit; headlamp glow at night, but only from lamps that still work.
- **Overrides:** every image loads through `AssetResolver`, so `custom/graphics/prototype/layered_sedan/<name>.png` (for example `fender_front_l_2.png`) replaces one part's look, also next to an exported game.

The damage is deliberately painted for one story: an impact on the front left plus a tommy-gun burst. A real conversion would choose the side from the hit, by mirroring the damage layers or painting per side.
