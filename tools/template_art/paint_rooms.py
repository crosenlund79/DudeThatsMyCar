"""M016: furniture for the city's ordinary rooms (the reusable interior templates), seen from straight above
like the other interiors; the wall side at the top unless said otherwise.

interiors/mailboxes  - a row of brass tenement mailboxes on a board, names on cards (wall at the top).
interiors/radiator   - a cast-iron radiator under a window (wall at the top).
interiors/wardrobe   - a plain wardrobe, a mirror in its door (wall at the top).
interiors/booth      - a lunchroom booth: a small table between two padded benches (the wall at the top).
interiors/workbench  - a workbench: a vise, tools, a coffee can of nails, shavings (wall at the top).
interiors/cue_rack   - a wall rack of billiard cues and a chalk cup (wall at the top).
interiors/pew        - a church pew, its back at the bottom (the people in it face the top).
interiors/altar      - an altar under its cloth, two candlesticks, an open book (wall at the top).

Danny's home (M016.4):
props/canopy_home    - a small iron-and-glass canopy over the Marlowe Flats' street door, a lamp under it (wall side
                       at the top), with its light image props/canopy_home_lit.
decals/parking_bay   - his space at the kerb, painted on the road in worn whitewash: corner marks, PRIVATE and
                       D. MERCER stencilled at its ends (flat on the ground; the kerb at the top).

The Journal's marks (M016.5), shared by the street, the minimap and the city map:
ui/work_available    - work on offer: a cream calling card pinned with a brass tack, two pencilled lines.
ui/work_hunch        - work he only suspects: the same card, paler, a pencilled question mark.
ui/work_active       - work under way: a brass lozenge with a pencil stroke across it.
ui/work_tracked      - the job he has chosen to follow: the brass lozenge ringed in red pencil.

The cab stands (M016.7):
props/taxi_sign      - a round enamel sign on a post at the kerb: TAXI on cream inside a black-and-amber checker ring
                       (raised; seen from above it floats over its post).

The Good Night Build:
interiors/stair_flight - a narrow flight of stairs going up (the top at the top): treads darkening as they climb into
                         the stairwell, a red runner with brass rods, a banister down the open side, a newel post at
                         the foot. Turned over (rot PI), the same flight seen from the landing going down."""
import math
import random

TAU = math.tau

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


def canopy_home(seed=1681):
    """An iron-and-glass canopy over a tenement door (wall side at the top):
    a black iron frame, wired-glass panes, a brass lamp at its front, and a
    painted house number on the frame's edge."""
    w, h = 120, 56
    img = new(w, h)
    lit = new(w, h)
    soft_blob(img, S(60), S(30), S(56), S(24), "#000000", 80, 4 * SS)
    paint_shape(img, SP(rrect_pts(6, 3, w - 6, 44, 3)), "#1e1d1c", seed, outline=OUT, ow=1.4, wob=0.08, tex=0.2,
                light=(0, 1, 0.4))  # the iron frame
    for k in range(4):  # four panes of wired glass
        x0 = 11 + k * 25
        paint_shape(img, SP(rrect_pts(x0, 7, x0 + 22, 38, 1)), "#3c4a4e", seed + 1 + k, outline=None, wob=0.04, tex=0.35,
                    light=(0.2, 1, 0.6))
        for y in range(11, 38, 6):
            line(img, [S(x0 + 1, y), S(x0 + 21, y)], "#55676a", 0.5 * SS, 140)
    paint_shape(img, SP(rrect_pts(10, 40, w - 10, 47, 1.5)), "#2a2622", seed + 7, outline=OUT, ow=0.8, wob=0.04)  # front edge
    text(img, (60, 43.6), "2461", 5.5, "#c9b27a", font="/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf")
    paint_shape(img, SP(ellipse_pts(60, 51, 4.6, 4.0)), BRASS, seed + 8, outline=OUT, ow=0.7, wob=0.02, light=(0.3, -1, 0.7))
    paint_shape(img, SP(ellipse_pts(60, 51, 2.4, 2.0)), "#fff0c0", seed + 9, outline=None, wob=0.01)
    soft_blob(lit, S(60), S(51), S(9), S(7), "#ffd890", 230, 2 * SS)
    soft_blob(lit, S(60), S(46), S(26), S(10), "#ffc870", 90, 5 * SS)
    return {"props/canopy_home": finish(grain(img, 3, seed), w, h), "props/canopy_home_lit": finish(lit, w, h)}


def parking_bay(seed=1691):
    """A kerbside space painted on the street (the kerb at the top): worn
    whitewash corner marks and a broken line along the road side, PRIVATE
    and D. MERCER stencilled across its two ends where the car leaves them clear."""
    import numpy as np
    w, h = 256, 96
    img = new(w, h)
    col = "#d8d2bc"
    font = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    for x in (8, w - 8):  # an L at each corner
        line(img, [S(x, 6), S(x, 30)], col, 3.0 * SS, 220, blur=0.6)
        line(img, [S(x, 66), S(x, 90)], col, 3.0 * SS, 220, blur=0.6)
    line(img, [S(8, 6), S(30, 6)], col, 3.0 * SS, 210, blur=0.6)
    line(img, [S(w - 30, 6), S(w - 8, 6)], col, 3.0 * SS, 210, blur=0.6)
    for x0 in range(8, w - 20, 26):  # the road side: a broken line
        line(img, [S(x0, 90), S(x0 + 14, 90)], col, 3.0 * SS, 210, blur=0.6)
    for cx, word, turn in ((28, "PRIVATE", 90), (w - 28, "D. MERCER", -90)):
        layer = new(w, h)
        text(layer, (cx, 48), word, 8.0, col, font=font, spacing=0.6)
        img.alpha_composite(layer.rotate(turn, resample=Image.BICUBIC, center=(S(cx), S(48))))
    # worn: the paint broken up by the street's grain
    a = np.asarray(img).astype(np.float32)
    n = np.asarray(tnoise(img.size[0], img.size[1], 18, seed, octaves=3), dtype=np.float32)
    if n.max() > 1.5:
        n = n / 255.0
    a[..., 3] *= np.clip((n - 0.18) * 1.9, 0.3, 1.0)
    return finish(Image.fromarray(a.astype(np.uint8), "RGBA"), w, h)

def _card(img, seed, pale=False):
    pts = [(15, 18), (49, 14), (52, 46), (17, 50)]  # a card, a little askew
    soft_blob(img, S(34), S(34), S(19), S(18), "#000000", 110, 3 * SS)
    paint_shape(img, SP(pts), "#d9ccaa" if pale else "#efe3c2", seed, outline=OUT, ow=1.4, wob=0.25, tex=0.2,
                light=(0.3, -1, 0.5))
    paint_shape(img, SP(ellipse_pts(32, 18, 4.2, 4.2)), BRASS, seed + 1, outline=OUT, ow=0.8, wob=0.05,
                light=(0.3, -1, 0.8))  # the tack


def work_available(seed=1701):
    w = h = 64
    img = new(w, h)
    _card(img, seed)
    for y, x1 in ((30, 44), (37, 40)):
        line(img, [S(22, y), S(x1, y - 1)], "#4a3a2a", 1.6 * SS, 210)
    return finish(grain(img, 3, seed), w, h)


def work_hunch(seed=1711):
    w = h = 64
    img = new(w, h)
    _card(img, seed, pale=True)
    text(img, (34, 35), "?", 18, "#5a4a36", font="/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf")
    return finish(grain(img, 3, seed), w, h)


def _lozenge(img, seed, cx=32, cy=32, r=15):
    pts = [(cx, cy - r * 1.3), (cx + r, cy), (cx, cy + r * 1.3), (cx - r, cy)]
    soft_blob(img, S(cx + 1), S(cy + 2), S(r), S(r * 1.2), "#000000", 110, 3 * SS)
    paint_shape(img, SP(pts), "#e0b060", seed, outline=OUT, ow=1.6, wob=0.15, tex=0.2, light=(0.3, -1, 0.7))
    line(img, [S(cx - r * 0.45, cy + 1), S(cx + r * 0.45, cy - 1)], "#2a1e12", 1.8 * SS, 220)  # a pencil stroke


def work_active(seed=1721):
    w = h = 64
    img = new(w, h)
    _lozenge(img, seed)
    return finish(grain(img, 3, seed), w, h)


def work_tracked(seed=1731):
    w = h = 64
    img = new(w, h)
    _lozenge(img, seed, r=12)
    rnd = random.Random(seed)
    import math as _m
    pts = []
    for k in range(40):  # a red pencil ring, drawn once round and a little past
        a = -1.9 + k / 39.0 * (2 * _m.pi + 0.5)
        rr = 26 + rnd.uniform(-0.8, 0.8)
        pts.append(S(32 + _m.cos(a) * rr, 32 + _m.sin(a) * rr * 0.96))
    line(img, pts, "#b8322a", 2.4 * SS, 235)
    return finish(grain(img, 3, seed), w, h)


def taxi_sign(seed=1741):
    """A cab stand's round enamel sign: TAXI in black on cream, a checker ring
    of black and amber round it, chipped at the rim; the post's top under it."""
    import math as _m
    w = h = 64
    img = new(w, h)
    soft_blob(img, S(33), S(35), S(26), S(26), "#000000", 120, 3 * SS)
    paint_shape(img, SP(ellipse_pts(32, 32, 27, 27)), "#141414", seed, outline=OUT, ow=1.2, wob=0.06, tex=0.15)
    for k in range(20):  # the checker ring
        a0 = TAU * k / 20.0
        a1 = TAU * (k + 1) / 20.0
        if k % 2 == 0:
            pts = [(32 + _m.cos(a0) * 26, 32 + _m.sin(a0) * 26), (32 + _m.cos(a1) * 26, 32 + _m.sin(a1) * 26),
                   (32 + _m.cos(a1) * 20, 32 + _m.sin(a1) * 20), (32 + _m.cos(a0) * 20, 32 + _m.sin(a0) * 20)]
            paint_shape(img, SP(pts), "#e0a32a", seed + k, outline=None, wob=0.02, tex=0.1)
    paint_shape(img, SP(ellipse_pts(32, 32, 19, 19)), "#efe4c4", seed + 30, outline=(40, 30, 20), ow=0.8, wob=0.05, tex=0.15,
                light=(0.3, -1, 0.5))
    text(img, (32, 31), "TAXI", 11, "#151210", font="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", spacing=0.5)
    text(img, (32, 41), "STAND", 5, "#5a4a30", font="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", spacing=0.6)
    for k in range(5):  # chips in the enamel
        a = rnd_angle = (seed * 7 + k * 71) % 360 / 360.0 * TAU
        soft_blob(img, S(32 + _m.cos(a) * 24), S(32 + _m.sin(a) * 24), S(1.6), S(1.2), "#3a2e22", 200, 0.3 * SS)
    return finish(grain(img, 3, seed), w, h)


def stair_flight(seed=1751):
    """A narrow flight up (the top at the top): the treads darken as they climb, so it reads which way is up."""
    w, h = 60, 120
    img = new(w, h)
    soft_blob(img, S(30), S(60), S(28), S(58), "#000000", 120, 4 * SS)
    # the stairwell's walls either side (the stringers)
    paint_shape(img, SP(rrect_pts(2, 2, w - 2, h - 2, 1)), "#2a1d14", seed, outline=OUT, ow=0.6, wob=0.02, tex=0.2)
    steps = 11
    for k in range(steps):
        y0 = 4 + k * 10
        up = (steps - 1 - k) / (steps - 1)  # 1 at the top, 0 at the foot
        tread = shade("#b9a684", 0.42 + 0.58 * (1.0 - up))  # darker as it climbs
        paint_shape(img, SP(rrect_pts(6, y0, w - 10, y0 + 10, 0.5)), tread, seed + k, outline=(50, 40, 30), ow=0.5,
                    wob=0.02, tex=0.14)
        line(img, [S(7, y0 + 9.3), S(w - 11, y0 + 9.3)], shade("#efe2c4", 0.55 + 0.45 * (1.0 - up)), 0.9 * SS, 200)  # the nosing
    # the runner and its rods
    paint_shape(img, SP(rrect_pts(17, 4, w - 21, h - 6, 0.5)), "#7a1e22", seed + 40, outline=None, wob=0.02, tex=0.25)
    for k in range(steps):
        y0 = 4 + k * 10
        up = (steps - 1 - k) / (steps - 1)
        soft_blob(img, S((17 + w - 21) / 2), S(y0 + 2.5), S(12), S(2.2), "#000000", int(40 + 80 * up), 0.8 * SS)
        line(img, [S(16, y0 + 9), S(w - 20, y0 + 9)], BRASS, 0.8 * SS, 210)
    # the banister down the open (east) side: a rail on balusters, the newel at the foot
    for k in range(steps):
        y = 8 + k * 10
        line(img, [S(w - 7, y - 3), S(w - 7, y + 3)], "#3a2414", 1.1 * SS, 255)
    line(img, [S(w - 6, 4), S(w - 6, h - 10)], "#5a341c", 2.6 * SS, 255)
    line(img, [S(w - 6.6, 4), S(w - 6.6, h - 10)], "#9a6a3c", 0.8 * SS, 200)
    paint_shape(img, SP(ellipse_pts(w - 6, h - 9, 4.2, 4.2)), "#4a2a16", seed + 50, outline=OUT, ow=0.6, wob=0.02,
                light=(0.3, -1, 0.5))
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
    "props/canopy_home": canopy_home,
    "decals/parking_bay": parking_bay,
    "ui/work_available": work_available,
    "ui/work_hunch": work_hunch,
    "ui/work_active": work_active,
    "ui/work_tracked": work_tracked,
    "props/taxi_sign": taxi_sign,
    "interiors/stair_flight": stair_flight,
}
