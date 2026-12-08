# Keyboard-only test mode

A development and playtesting aid for remote desktops that cannot capture the mouse, such as Shadow PC in a browser. It is off by default.

When the mode is on, nothing in the game needs the mouse: no clicks, no pointer position and no mouse capture. There is no virtual cursor. The mouse still works if one happens to be available. The standard controls are unchanged while the mode is off.

## Switching it on

Open **Options → Controls** (from the main menu or the pause menu):

- **Keyboard-only test mode:** Off / On.
- **Keyboard look sensitivity:** 50 %, 75 %, 100 %, 150 % or 200 %. This sets how fast the arrows turn the aim.

Both take effect on **Apply**. They are kept in the settings file, in section `game` as `keyboard_only` and `keyboard_look`, beside the other preferences. They are never stored in a save, so they hold across games and restarts.

## The layout

| Where | Key | Does |
|---|---|---|
| **On foot** | W A S D | walk (as ever) |
| | Left Shift (hold) | run |
| | Left / Right (hold) | turn the aim round Danny, slowly at first for small corrections, then about 150° a second at 100 % |
| | Up / Down (hold) | aim further / nearer (70-280 px) |
| | 1, 2 … 9 / 0 | draw the gun in that slot (again: put it away) / put it away (as ever) |
| | **F** | shoot, the gun drawn (hold: the Thompson) - the left button |
| | E | talk, look, go in or out, sit, get in a car (as ever) |
| | 1 - 4 | answer in a talk (as ever) |
| **Driving** | W / S / A D / Space / E | unchanged (the arrows no longer drive) |
| **The city** | M | the city map: **arrows** move it, **= / -** (or Page Up / Page Down) zoom, R back to Danny; with the cab's "where to?" the arrows go through the destinations and Enter / E takes one (as ever) |
| | C, F1 | how Danny is, the controls card |
| **Menus** | Esc | the game menu, or back / close |
| | Tab / Shift+Tab | the next / previous line or control |
| | Up / Down, Left / Right | the same where a page uses them (sound levels, the Journal's cases, sliders) |
| | Enter | choose / activate |
| **The wheel** | arrows | go from one betting place to the next in that direction: numbers, splits, streets, corners, lines and the outside bets (the place is lit, with what it pays) |
| | **F** / **Q** | put the chip down there / take one back - the left and the right button |
| | 1 - 4, Backspace, R, T, Esc | choose a chip, clear, the same again, the pace, leave (as ever) |
| **The cards** | Space, 1 - 4, Up / Down, Enter / Esc | go on, act, size a bet, answer the leave question (as ever) |
| **The machines** | Space, 1 - 3, S, Esc | pull, hold a reel, the stake, leave (as ever) |
| **A fight / a film** | Space / Esc, E, Space | as ever |

### How the aim behaves

- **Gun away:** with no arrow held, the aim swings round to the way Danny walks, so he never walks backwards.
- **Gun in hand:** the aim stays where the arrows put it, so he can back off with the gun levelled, as with the mouse.
- **The reticle** is drawn where the arrows aim.

### Conflicts, and how they were settled

- **The arrows** walk and drive in the standard controls. In this mode they only aim; WASD keeps walking and driving.
- **Q** quits from the game menu in the standard controls. In this mode it is the right button, and Quit is reached through the menu's *Quit Game* line instead.
- **F** is bound only in this mode.
- **Tab** keeps its Journal meaning (the next section) on the Journal page. On the game menu's list it is the next line.
- **Q on foot** does nothing: on foot the game has no right-button action.

The main menu, Options, save and load slots and confirmations were already worked with the keyboard (Tab / Shift+Tab, Enter, Esc). The game menu, the Journal, the developer tools, talks, the card table, the machines, fights and films already had keys. This mode adds keyboard routes for what needed the mouse: aiming and shooting, the reticle, moving and zooming the city map, and choosing a place at the wheel.

## Code

- `CityInput.use_profile` / `use_prefs`: the arrows taken off the walking keys, F added to the fire button, the look actions read by `look_axes()`.
- `KeyboardAim`: the aim the arrows turn (pure).
- `PlayerController.read_devices`: uses `KeyboardAim` when the mode is on.
- `OptionsView`: the Controls page's switch and sensitivity.
- `GameMenu.KEYBOARD_CONTROLS` / `Hud.KEYBOARD_HELP_TEXT`: the layout as the game shows it.
- `Modals`: the map's keys.
- `RouletteView.places` / `next_place`: the wheel's places.

Tests: `tests/unit/test_keyboard_aim.gd`, `tests/integration/test_keyboard_only_mode.gd`. Screenshots: `docs/screenshots/keyboard_mode/` (`tests/support/keyboard_mode_shots.gd`).
