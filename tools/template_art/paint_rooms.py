"""M016: furniture for the city's ordinary rooms (the reusable interior templates), seen from straight above
like the other interiors; the wall side at the top unless said otherwise.

interiors/mailboxes  - a row of brass tenement mailboxes on a board, names on cards (wall at the top).
interiors/radiator   - a cast-iron radiator under a window (wall at the top).
interiors/wardrobe   - a plain wardrobe, a mirror in its door (wall at the top).
interiors/booth      - a lunchroom booth: a small table between two padded benches (the wall at the top).
interiors/workbench  - a workbench: a vise, tools, a coffee can of nails, shavings (wall at the top).
interiors/cue_rack   - a wall rack of billiard cues and a chalk cup (wall at the top).
interiors/pew        - a church pew, its back at the bottom (the people in it face the top).
interiors/altar      - an altar under its cloth, two candlesticks, an open book (wall at the top)."""
import random

from PIL import Image, ImageDraw

from paintkit import *

OUT = (24, 18, 15)
BRASS = "#c9a24e"


def mailboxes(seed=1601):
    w, h = 140, 40
    img = new(w, h)
    soft_blob(img, S(w / 2), S(22), S(w / 2 - 6), S(14), "#000000", 90, 3 * SS)
    paint_shape(img, SP(rrect_pts(4, 4, w - 4, 34, 2)), "#4a3020", seed, outline=OUT, ow=1.0, wob=0.05, tex=0.25)
    for k in range(6):
        x0 = 9 + k * 21
        paint_shape(img, SP(rrect_pts(x0, 8, x0 + 18, 30, 1)), BRASS, seed + k, outline=(70, 52, 20), ow=0.7, wob=0.03,
                    light=(0.3, -1, 0.6))
        paint_shape(img, SP(rrect_pts(x0 + 3, 11, x0 + 15, 16, 0.5)), "#efe6cc", seed + 10 + k, outline=None, wob=0.02)
        line(img, [S(x0 + 4, 24), S(x0 + 14, 24)], "#3a2a14", 1.0 * SS, 200)
    return finish(grain(img, 3, seed), w, h)


def radiator(seed=1611):
    w, h = 96, 28
    img = new(w, h)
    soft_blob(img, S(w / 2), S(16), S(w / 2 - 4), S(10), "#000000", 90, 3 * SS)
    paint_shape(img, SP(rrect_pts(4, 6, w - 4, 24, 3)), "#6b6458", seed, outline=OUT, ow=1.0, wob=0.04, tex=0.3,
                light=(0.3, -1, 0.5))
    for k in range(11):
        x = 9 + k * 8
        line(img, [S(x, 8), S(x, 22)], "#4a443c", 1.4 * SS, 220)
    paint_shape(img, SP(ellipse_pts(w - 8, 15, 3, 3)), BRASS, seed + 1, outline=OUT, ow=0.5, wob=0.02)
    return finish(grain(img, 4, seed), w, h)


def wardrobe(seed=1621):
    w, h = 100, 52
    img = new(w, h)
    soft_blob(img, S(w / 2), S(28), S(w / 2 - 4), S(22), "#000000", 110, 4 * SS)
    paint_shape(img, SP(rrect_pts(4, 4, w - 4, 46, 2)), "#5a3a22", seed, outline=OUT, ow=1.2, wob=0.05, tex=0.3,
                strokes_n=14, stroke_cols=["#6a4628", "#432716"], light=(0.3, -1, 0.4))
    line(img, [S(w / 2, 8), S(w / 2, 44)], "#2e1c10", 1.2 * SS, 230)
    paint_shape(img, SP(rrect_pts(w / 2 + 6, 12, w - 12, 40, 1)), "#9fb0b4", seed + 1, outline=(60, 50, 40), ow=0.6,
                wob=0.02, light=(0.3, -1, 0.8))  # the mirror
    for x in (w / 2 - 5, w / 2 + 3):
        paint_shape(img, SP(ellipse_pts(x, 28, 1.6, 1.6)), BRASS, seed + int(x), outline=None, wob=0.01)
    return finish(grain(img, 3, seed), w, h)


def booth(seed=1631):
    w, h = 120, 72
    img = new(w, h)
    soft_blob(img, S(w / 2), S(38), S(w / 2 - 4), S(32), "#000000", 100, 4 * SS)
    for y0, y1 in ((4, 20), (52, 68)):  # the benches either side, their backs to the outside
        paint_shape(img, SP(rrect_pts(8, y0, w - 8, y1, 4)), "#7a2a24", seed + y0, outline=OUT, ow=1.0, wob=0.06, tex=0.3,
                    light=(0.3, -1, 0.4))
        line(img, [S(12, (y0 + y1) / 2), S(w - 12, (y0 + y1) / 2)], "#5a1c18", 1.0 * SS, 160)
    paint_shape(img, SP(rrect_pts(14, 24, w - 14, 48, 2)), "#c8b89a", seed + 1, outline=(80, 60, 40), ow=0.9, wob=0.04,
                tex=0.15, light=(0.3, -1, 0.6))  # the table, oilcloth
    paint_shape(img, SP(ellipse_pts(40, 36, 6, 6)), "#f0ece0", seed + 2, outline=(90, 80, 70), ow=0.5, wob=0.02)  # a cup
    paint_shape(img, SP(rrect_pts(70, 30, 92, 42, 1)), "#e8e0c8", seed + 3, outline=(90, 80, 70), ow=0.5, wob=0.02)  # a plate
    return finish(grain(img, 3, seed), w, h)


def workbench(seed=1641):
    w, h = 200, 56
    img = new(w, h)
    soft_blob(img, S(w / 2), S(30), S(w / 2 - 6), S(22), "#000000", 100, 4 * SS)
    paint_shape(img, SP(rrect_pts(4, 6, w - 4, 50, 2)), "#7a5a36", seed, outline=OUT, ow=1.2, wob=0.06, tex=0.35,
                strokes_n=18, stroke_cols=["#8a6a42", "#5a4024"], light=(0.3, -1, 0.4))
    paint_shape(img, SP(rrect_pts(14, 30, 40, 46, 2)), "#4a4c50", seed + 1, outline=OUT, ow=0.8, wob=0.03,
                light=(0.3, -1, 0.6))  # the vise
    for k, (x, col) in enumerate(((70, "#8a8c90"), (92, "#6a4a2a"), (118, "#8a8c90"))):  # a hammer, a mallet, a wrench
        line(img, [S(x, 14), S(x + 18, 40)], col, 2.4 * SS, 240)
    paint_shape(img, SP(ellipse_pts(160, 24, 9, 9)), "#5a5c58", seed + 2, outline=OUT, ow=0.7, wob=0.03)  # a coffee can of nails
    rng = random.Random(seed)
    for _ in range(30):  # shavings
        x, y = rng.uniform(140, 190), rng.uniform(32, 48)
        line(img, [S(x, y), S(x + 3, y + 1)], "#d8b878", 0.8 * SS, 170)
    return finish(grain(img, 4, seed), w, h)


def cue_rack(seed=1651):
    w, h = 100, 28
    img = new(w, h)
    soft_blob(img, S(w / 2), S(15), S(w / 2 - 4), S(9), "#000000", 80, 3 * SS)
    paint_shape(img, SP(rrect_pts(4, 4, w - 4, 12, 1)), "#4a2a16", seed, outline=OUT, ow=0.8, wob=0.03, tex=0.25)
    for k in range(7):
        x = 12 + k * 12
        line(img, [S(x, 6), S(x + 2, 25)], "#c8a070", 1.6 * SS, 240)
        line(img, [S(x + 1.6, 20), S(x + 2, 25)], "#2a1a10", 1.6 * SS, 240)
    paint_shape(img, SP(rrect_pts(w - 14, 14, w - 6, 22, 1)), "#3a5a8a", seed + 1, outline=OUT, ow=0.5, wob=0.02)  # chalk
    return finish(grain(img, 3, seed), w, h)


def pew(seed=1661):
    w, h = 220, 40
    img = new(w, h)
    soft_blob(img, S(w / 2), S(22), S(w / 2 - 6), S(14), "#000000", 100, 3 * SS)
    paint_shape(img, SP(rrect_pts(4, 6, w - 4, 24, 2)), "#6a4426", seed, outline=OUT, ow=1.0, wob=0.04, tex=0.3,
                strokes_n=16, stroke_cols=["#7a5230", "#4a2c16"], light=(0.3, -1, 0.5))  # the seat
    paint_shape(img, SP(rrect_pts(4, 24, w - 4, 34, 2)), "#553419", seed + 1, outline=OUT, ow=1.0, wob=0.04, tex=0.3,
                light=(0.3, -1, 0.3))  # the back
    for x in (4, w - 4):
        paint_shape(img, SP(rrect_pts(x - 4, 4, x + 4, 36, 2)), "#4a2c16", seed + x, outline=OUT, ow=0.8, wob=0.03)
    paint_shape(img, SP(rrect_pts(60, 9, 76, 19, 1)), "#2a2a3a", seed + 2, outline=(60, 50, 40), ow=0.5, wob=0.02)  # a hymnal
    return finish(grain(img, 3, seed), w, h)


def altar(seed=1671):
    w, h = 160, 60
    img = new(w, h)
    soft_blob(img, S(w / 2), S(32), S(w / 2 - 6), S(24), "#000000", 110, 4 * SS)
    paint_shape(img, SP(rrect_pts(6, 6, w - 6, 50, 2)), "#d8d0bc", seed, outline=OUT, ow=1.0, wob=0.05, tex=0.15,
                light=(0.3, -1, 0.6))  # the cloth
    paint_shape(img, SP(rrect_pts(6, 40, w - 6, 50, 1)), "#7a1e22", seed + 1, outline=None, wob=0.03, tex=0.2)  # its border
    for x in (26, w - 26):  # candlesticks
        paint_shape(img, SP(ellipse_pts(x, 24, 6, 6)), BRASS, seed + x, outline=OUT, ow=0.6, wob=0.02, light=(0.3, -1, 0.7))
        paint_shape(img, SP(ellipse_pts(x, 24, 2.4, 2.4)), "#f4ecd0", seed + x + 1, outline=None, wob=0.01)
        soft_blob(img, S(x), S(24), S(9), S(9), "#ffd890", 90, 4 * SS)
    paint_shape(img, SP(rrect_pts(w / 2 - 18, 16, w / 2 + 18, 34, 1)), "#f0e6cc", seed + 2, outline=(90, 70, 50), ow=0.6,
                wob=0.02)  # the open book
    line(img, [S(w / 2, 16), S(w / 2, 34)], "#8a7050", 0.8 * SS, 200)
    return finish(grain(img, 3, seed), w, h)


ASSETS = {
    "interiors/mailboxes": mailboxes,
    "interiors/radiator": radiator,
    "interiors/wardrobe": wardrobe,
    "interiors/booth": booth,
    "interiors/workbench": workbench,
    "interiors/cue_rack": cue_rack,
    "interiors/pew": pew,
    "interiors/altar": altar,
}
