# PROTOTYPE: layered 2D sedan with directional destruction (Chicago, 1932)

This is an isolated visual experiment, not a game feature. Nothing in the game uses it, and it changes no production car, driving, collision or damage code.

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

| Keys | Showroom (two layered cars) | Drive |
|---|---|---|
| **1 / 2 / 3 / 4** | intact / damaged / wrecked / totalled | same |
| **I / K / J / L** | hit front / rear / left / right (about one level) | same |
| **H** | hit a random side | — |
| **R** | repair everything | repair, and the engine runs again |
| arrows / WASD, Space | — | drive, handbrake |
| **T / Z / N** | turntable / zoom / night | **N** night |
| **G** | — | gameplay or larger scale |
| **Tab** | drive | back to the showroom |

The HUD shows the stage, each zone's damage level and the side of the last blow. In drive mode it also shows the engine state and the coasting speed.

## Directional damage

Damage is kept per zone (front, rear, left, right) as a number that only grows. Each zone reaches a level 1 / 2 / 3 at 0.2 / 0.5 / 0.85. Every part follows one zone:

| Zone | Parts |
|---|---|
| Front | hood halves, grille, headlamps, front bumper, windscreen |
| Rear | trunk, rear bumper, spare wheel, rear window, tail lamps on the rear wings |
| Left / right | door, running board, side panel overlay |

- **Corner parts feel both their zones.** A wing takes its end's level, or its side's level minus one, whichever is higher. A wheel comes off when its corner is crushed: one of its zones at 3, the other at 2 or more.
- **Hard side hits crack the glass too.**
- **The stage follows the worst zone:** damaged, then wrecked. A car is totalled when any zone reaches 3, or when its damage adds up to 2.4 over all zones.
- **In drive mode the zone comes from the real collision.** The `Car.wall_hit` normal, turned into the car's own frame, gives the side that struck. The closing speed sets the blow: below 45 px/s is a bump, and a full-speed head-on is about two levels.
- **Detached parts fly from where they sat.** Each keeps 70 % of the car's momentum.

| Level | Front | Rear | Side |
|---|---|---|---|
| 2 | bumper, left hood panel and left headlamp go | lid sprung | door goes |
| 3 | right headlamp goes | rear bumper blade and spare wheel go | running board goes |

## Totalled

- **Looks:**
  - the struck end is crushed hardest (hood folded back, grille driven into the radiator, wings crumpled, or the tail stove in with its lid peaked);
  - the roof is caved;
  - the paint is blistered and sooted.
- **Effects:**
  - bigger fires in every wrecked zone, the engine always;
  - darker, heavier smoke blown away behind the car, so the wreck stays visible;
  - a flash of flame at the moment the car goes.
- **Vehicle failure in drive mode:**
  1. The engine dies at once: no throttle and no reverse.
  2. The car keeps its momentum on the same `CarModel`. Rolling resistance (`coast_deceleration`), grip and walls all still apply.
  3. A prototype drag builds while it rolls: 0.15/s, growing 0.55/s each second, up to 2.5/s.
  4. Steering is scaled down with speed, on top of the model's own low-speed steering loss.
  5. Under 3 px/s the car has stopped and stays parked (`driven = false`).
  6. **R** repairs it and brings the engine back.

## Layering

- **Each part is a full-canvas 216 x 86 transparent PNG,** with the nose pointing right, all lined up at the car's centre. The art comes from `tools/template_art/paint_layered_sedan.py` (standalone, using `paintkit`).
- **The manifest `layers.json`** lists each part's zone, its image per level (`null` means gone) and its `detach` (debris image, start point, throw direction). It also holds the zones' spark, smoke and fire points and the stage presets.
- **`part_image` reads the manifest the same way in the painter's preview and in the game.**
- **Overrides:** every image loads through `AssetResolver`, so `custom/graphics/prototype/layered_sedan/<name>.png` replaces one part, also next to the exported game.
