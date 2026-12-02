"""PROTOTYPE (layered 2D car): one 1932 sedan cut into separately painted parts,
each with intact / damaged / wrecked looks, plus the pieces that come off.

Standalone - not part of make_all.py. Run:
    python3 tools/template_art/paint_layered_sedan.py assets/graphics/prototype/layered_sedan [preview_dir]

Every car layer is a full 216 x 86 transparent canvas, nose pointing right
(+X), so all layers line up at the car's centre with no offsets. Loose pieces
(wheels, debris) are small images with their own centre. layers.json is the
manifest the Godot prototype reads (draw order, image per state, anchors).
Top of the image (small y) is the car's LEFT side (driver's side).
"""
import json
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paintkit import *  # noqa: E402,F401

W, H = 216, 86
CY = H / 2
CHROME = "#d4d6d6"
CHROME_DARK = "#7b8083"
TYRE = "#151414"
OUT = (22, 17, 17)
BODY = "#7b2326"       # oxblood
BODY_DARK = shade(BODY, 0.72)
FENDER = "#4f1618"     # wings a deeper shade of the body (black wings vanish on night asphalt)
ROOF_INSERT = "#4a3631"
PIN = "#e7d6a8"        # cream coachline
PRIMER = "#8c6f63"
METAL = "#c9c4bc"
RUST = "#7a3f22"
GLASS = "#86a9bd"
SOOT = "#120f0e"


def my(pts):
    """Mirror template points to the car's right side (bottom of the image)."""
    return [(x, H - y) for x, y in pts]


def side_pts(pts, side):
    return pts if side < 0 else list(reversed(my(pts)))


def sy(y, side):
    return y if side < 0 else H - y


# ---------------------------------------------------------------- damage marks
def dent(img, cx, cy, rx, ry, rot=0.0, depth=1.0):
    """A dent: a dark hollow with a bright lip on the far rim (light comes from the top)."""
    soft_blob(img, S(cx), S(cy + ry * 0.15), S(rx), S(ry), "#000000", int(95 * depth), 1.6 * SS, rot)
    soft_blob(img, S(cx), S(cy - ry * 0.35), S(rx * 0.75), S(ry * 0.4), "#ffffff", int(45 * depth), 1.2 * SS, rot)
    soft_blob(img, S(cx + rx * 0.2), S(cy + ry * 0.55), S(rx * 0.6), S(ry * 0.25), "#ffffff", int(35 * depth), 0.8 * SS, rot)


def crease(img, pts, depth=1.0):
    """A sharp fold in the metal: dark line with a light line beside it."""
    line(img, SP(pts), "#000000", 1.3 * SS, int(150 * depth), blur=0.35)
    line(img, SP([(x + 0.6, y - 0.9) for x, y in pts]), "#ffffff", 0.9 * SS, int(70 * depth), blur=0.3)


def scrape(img, x0, y0, x1, y1, seed, n=6, metal=True):
    """Paint scraped off along a stroke: primer, and bright metal in the deepest scratches."""
    r = random.Random(seed)
    for _ in range(n):
        t0 = r.random() * 0.3
        t1 = 0.6 + r.random() * 0.4
        dy = r.uniform(-1.4, 1.4)
        a = (x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0 + dy)
        b = (x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1 + dy + r.uniform(-0.6, 0.6))
        line(img, SP([a, b]), PRIMER, r.uniform(0.9, 1.6) * SS, r.randint(140, 210), blur=0.25)
        if metal and r.random() < 0.6:
            line(img, SP([a, b]), METAL, 0.6 * SS, r.randint(140, 230), blur=0.15)


def chips(img, x0, y0, x1, y1, seed, n=8, col=PRIMER):
    r = random.Random(seed)
    for _ in range(n):
        cx, cy = r.uniform(x0, x1), r.uniform(y0, y1)
        rr = r.uniform(0.5, 1.4)
        soft_blob(img, S(cx), S(cy), S(rr), S(rr * r.uniform(0.6, 1.0)), col, 200, 0.2 * SS, r.random() * 3)


def rust(img, x0, y0, x1, y1, seed, n=6):
    r = random.Random(seed)
    for _ in range(n):
        cx, cy = r.uniform(x0, x1), r.uniform(y0, y1)
        soft_blob(img, S(cx), S(cy), S(r.uniform(1.0, 2.6)), S(r.uniform(0.8, 1.8)), RUST, r.randint(90, 160), 0.8 * SS)
        soft_blob(img, S(cx), S(cy), S(0.6), S(0.5), "#3a1a0e", 160, 0.3 * SS)


def bullet_holes(img, pts, seed):
    """Tommy-gun holes: a dark puncture, a ring of bare metal, a few chips."""
    r = random.Random(seed)
    for x, y in pts:
        soft_blob(img, S(x), S(y), S(1.25), S(1.25), PRIMER, 200, 0.25 * SS)
        soft_blob(img, S(x - 0.25), S(y - 0.3), S(0.9), S(0.9), METAL, 120, 0.2 * SS)
        soft_blob(img, S(x), S(y), S(0.8), S(0.8), "#070505", 255, 0.15 * SS)
        for _ in range(2):
            a = r.random() * math.tau
            line(img, SP([(x + math.cos(a) * 1.2, y + math.sin(a) * 1.2), (x + math.cos(a) * 2.4, y + math.sin(a) * 2.4)]),
                 PRIMER, 0.5 * SS, 160, blur=0.1)


def cracks(img, cx, cy, radius, seed, n=9, rings=2, alpha=210):
    """A spider-web crack in glass around an impact point."""
    r = random.Random(seed)
    spokes = []
    for i in range(n):
        a = i / n * math.tau + r.uniform(-0.25, 0.25)
        ln = radius * r.uniform(0.6, 1.0)
        pts = [(cx, cy)]
        for k in range(1, 4):
            d = ln * k / 3
            pts.append((cx + math.cos(a) * d + r.uniform(-0.6, 0.6), cy + math.sin(a) * d + r.uniform(-0.6, 0.6)))
        spokes.append(pts)
        line(img, SP(pts), "#f2f8fb", 0.6 * SS, alpha, blur=0.12)
    for ring in range(1, rings + 1):
        f = ring / (rings + 1)
        for i in range(n):
            a = spokes[i][min(3, ring)]
            b = spokes[(i + 1) % n][min(3, ring)]
            ax, ay = cx + (a[0] - cx) * f * 1.4, cy + (a[1] - cy) * f * 1.4
            bx, by = cx + (b[0] - cx) * f * 1.4, cy + (b[1] - cy) * f * 1.4
            if r.random() < 0.8:
                line(img, SP([(ax, ay), (bx, by)]), "#e9f2f6", 0.5 * SS, int(alpha * 0.8), blur=0.12)
    soft_blob(img, S(cx), S(cy), S(1.3), S(1.3), "#ffffff", 220, 0.3 * SS)


def erase(img, pts):
    """Cuts a hole (transparent) through everything painted so far."""
    mask = Image.new("L", img.size, 255)
    ImageDraw.Draw(mask).polygon(SP(pts), fill=0)
    mask = mask.filter(ImageFilter.GaussianBlur(0.4 * SS))
    a = img.getchannel("A")
    a = Image.fromarray((np.asarray(a, dtype=np.float32) * np.asarray(mask, dtype=np.float32) / 255).astype(np.uint8))
    img.putalpha(a)


def jag(pts, amount, seed, every=1):
    """Roughens an outline (torn, crumpled metal)."""
    r = random.Random(seed)
    out = []
    for i, (x, y) in enumerate(pts):
        if i % every == 0:
            out.append((x + r.uniform(-amount, amount), y + r.uniform(-amount, amount)))
        else:
            out.append((x, y))
    return out


def push(pts, cx, cy, radius, dx, dy):
    """Pushes outline points near (cx, cy) by (dx, dy), fading with distance: an impact."""
    out = []
    for x, y in pts:
        d = math.hypot(x - cx, y - cy)
        f = max(0.0, 1.0 - d / radius) ** 1.5
        out.append((x + dx * f, y + dy * f))
    return out


def densify(pts, step=3.0):
    out = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
        for k in range(n):
            out.append((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n))
    return out


def sheen(img, pts, alpha=60, blur=2.0):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(layer).polygon(SP(pts), fill=rgba("#ffffff", alpha))
    img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur * SS)))


def done(img, w=W, h=H, g=3, seed=0):
    return finish(grain(img, g, seed), w, h)


# ---------------------------------------------------------------- shapes
BODY_PTS = [(12, 31), (14, 21), (21, 14), (36, 11), (66, 10), (118, 10), (128, 11.5), (135, 16), (139, 24),
            (139, 62), (135, 70), (128, 74.5), (118, 76), (66, 76), (36, 75), (21, 72), (14, 65), (12, 55)]
ROOF = (56, 15.5, 121, 70.5)
WINDSCREEN = [(121.5, 17.5), (131, 19.5), (131, 66.5), (121.5, 68.5)]
REAR_WINDOW = [(47, 31), (54, 28.5), (54, 57.5), (47, 55)]
DOOR = [(68, 9.6), (110, 9.6), (111, 17.4), (68, 17.4)]  # left side; mirror for the right
HOOD = [(137, 24.5), (160, 26.5), (184, 28.2), (195, 29.6), (196.5, 43), (137, 43)]  # left half
FRONT_FENDER = [(126, 11.6), (134, 7.0), (147, 3.6), (162, 2.2), (177, 2.4), (190, 4.4), (200, 8.2), (205.5, 13.2),
                (204.5, 17.0), (197, 18.0), (184, 17.6), (166, 17.2), (148, 16.0), (134, 14.2)]
REAR_FENDER = [(66, 11.4), (60, 6.6), (50, 3.4), (36, 2.6), (25, 4.0), (17, 7.6), (13.0, 12.0), (14.0, 15.4),
               (28, 15.6), (48, 15.2), (63, 14.2)]
FRONT_WHEEL = (172, 9.2)
REAR_WHEEL = (42, 9.6)
LAMP = (198.5, 21.5)
GRILLE = [(191, 28), (200, 30.5), (205.5, 43), (200, 55.5), (191, 58)]


def body_shell(state, seed=21):
    img = new(W, H)
    pts = BODY_PTS
    if state == 2:  # the left rear corner caved in, the roof line pushed in on the left
        pts = push(densify(BODY_PTS, 2.5), 18, 15, 18, 5.5, 4.5)
        pts = push(pts, 90, 10, 26, 0, 2.2)
        pts = jag(pts, 0.5, seed)
    paint_shape(img, SP(pts), BODY, seed, outline=OUT, ow=1.8, wob=0.3, tex=0.14, strokes_n=18,
                stroke_cols=[shade(BODY, 1.1), shade(BODY, 0.92)], light=(0.25, -1, 0.5), inner_shadow=0.38)
    # trunk: lid seam and handle, the tail slopes away (darker)
    soft_blob(img, S(20), S(CY), S(10), S(26), "#000000", 60, 4 * SS)
    lid = [(22, 20), (44, 18), (44, 68), (22, 66)]
    line(img, SP(lid + [lid[0]]), BODY_DARK, 0.9 * SS, 200)
    line(img, SP([(24, CY - 3), (24, CY + 3)]), CHROME, 1.0 * SS, 230)
    # roof with its leatherette insert
    x0, y0, x1, y1 = ROOF
    roof = rrect_pts(x0, y0, x1, y1, 11)
    if state == 2:
        roof = push(densify(roof, 2.5), 92, 16, 30, 0, 3.0)
    paint_shape(img, SP(roof), shade(BODY, 1.08), seed + 1, outline=OUT, ow=1.3, wob=0.2, tex=0.1, strokes_n=10,
                light=(0.1, -1, 0.55), inner_shadow=0.22)
    insert = rrect_pts(70, 27, 107, 59, 7)
    paint_shape(img, SP(insert), ROOF_INSERT, seed + 2, outline=(30, 22, 20), ow=0.9, wob=0.15, tex=0.35, light=(0.2, -1, 0.45))
    for x in range(73, 105, 3):  # the grain of the fabric
        line(img, SP([(x, 29), (x + 0.5, 57)]), "#4a4440", 0.5 * SS, 55, blur=0.2)
    # cowl and its vent between the windscreen and the hood
    line(img, SP([(134, 30), (134, 56)]), CHROME_DARK, 1.0 * SS, 220)
    # cream coachline along the belt
    for side in (-1, 1):
        line(img, SP([(30, sy(13.2, side)), (64, sy(11.8, side)), (118, sy(11.8, side)), (136, sy(19.5, side))]), PIN, 0.8 * SS, 200, 0.2)
    # glass openings: cut through, then frame them
    erase(img, WINDSCREEN)
    erase(img, REAR_WINDOW)
    for w in (WINDSCREEN, REAR_WINDOW):
        line(img, SP(w + [w[0]]), "#191514", 1.4 * SS, 230, blur=0.2)
        line(img, SP(w + [w[0]]), CHROME_DARK, 0.6 * SS, 160, blur=0.1)
    # spare wheel on the tail: tyre with a whitewall lip and a painted cover
    spare = rrect_pts(0.8, 27, 11.5, 59, 4.5)
    paint_shape(img, SP(spare), TYRE, seed + 3, outline=OUT, ow=1.1, wob=0.15, tex=0.25)
    paint_shape(img, SP(rrect_pts(3.5, 29.5, 10.5, 56.5, 3.2)), shade(BODY, 0.85), seed + 4, outline=OUT, ow=0.8, wob=0.1,
                light=(0, -1, 0.5))
    line(img, SP([(1.6, 31), (1.6, 55)]), "#e6dfcf", 0.9 * SS, 210)
    # wet-paint highlights
    sheen(img, [(70, 19.5), (108, 19.5), (108, 23), (70, 23)], 55, 1.6)
    sheen(img, [(26, 23), (42, 22), (42, 26), (26, 27)], 40, 1.6)
    if state >= 1:
        # rear left quarter dented and scraped (a car door-to-door, or a lamp post)
        dent(img, 30, 15.5, 7, 3.2, 0.1, 0.9 if state == 1 else 1.3)
        scrape(img, 30, 12.5, 70, 11.5, seed + 5, 10)
        line(img, SP([(36, 12.2), (52, 11.6), (64, 11.4)]), METAL, 1.4 * SS, 220, blur=0.2)
        chips(img, 20, 13, 60, 22, seed + 6, 6)
        bullet_holes(img, [(28, 38), (31, 43.5), (34.5, 49)], seed + 7)
        sheen(img, [(14, 26), (20, 18), (22, 19), (16, 28)], 30, 0.8)
    if state == 2:
        # the roof folded down the middle, a tommy-gun burst along trunk and roof, rust, burnt cowl
        crease(img, [(60, 19), (78, 30), (96, 33), (116, 27)], 1.3)
        crease(img, [(72, 64), (90, 52), (104, 41)], 1.0)
        dent(img, 86, 28, 13, 6, -0.2, 1.4)
        dent(img, 106, 60, 8, 4, 0.3, 1.0)
        crease(img, [(15, 33), (24, 30), (30, 22)], 1.3)
        dent(img, 22, 24, 8, 6, 0.6, 1.5)
        bullet_holes(img, [(39, 52), (44, 55), (49, 59.5), (60, 62), (66, 58.5), (72, 63), (79, 57)], seed + 8)
        scrape(img, 66, 74.5, 118, 74.5, seed + 9, 5)
        scrape(img, 22, 70, 60, 72.5, seed + 10, 6)
        chips(img, 14, 14, 136, 72, seed + 11, 22)
        rust(img, 14, 14, 60, 30, seed + 12, 7)
        soft_blob(img, S(134), S(CY), S(8), S(22), SOOT, 150, 3 * SS)
        # trunk lid sprung: a dark gap along its edge
        line(img, SP([(44, 19), (44.6, 40), (45.4, 66)]), "#060404", 1.6 * SS, 230)
    return done(img, seed=seed)


def chassis(seed=40):
    """What lies under the panels: frame, floor, engine, interior, running boards, axle stubs."""
    img = new(W, H)
    # floor pan and frame rails
    paint_shape(img, SP(rrect_pts(14, 14, 140, 72, 10)), "#26221f", seed, outline=None, wob=0.2, tex=0.3)
    for y0 in (29, 52):
        paint_shape(img, SP(rrect_pts(8, y0, 208, y0 + 5, 1.5)), "#1a1817", seed + 1, outline=OUT, ow=0.8, wob=0.1, tex=0.3,
                    light=(0, -1, 0.3))
    # cabin: leather seats, dash, the steering wheel on the left
    for x0, x1 in ((64, 78), (94, 110)):
        paint_shape(img, SP(rrect_pts(x0, 14, x1, 72, 4)), "#6b4228", seed + 2 + x0, outline=OUT, ow=0.9, wob=0.2, tex=0.25,
                    strokes_n=6, light=(0.4, -1, 0.5))
        for y in range(18, 70, 6):
            line(img, SP([(x0 + 1.5, y), (x1 - 1.5, y)]), "#4a2c1b", 0.6 * SS, 160)
    paint_shape(img, SP(rrect_pts(116, 16, 124, 70, 2)), "#3b2a20", seed + 5, outline=OUT, ow=0.8, wob=0.1, tex=0.2)
    paint_shape(img, SP(ellipse_pts(114, 29, 2.2, 8)), "#151211", seed + 6, outline=None, wob=0.05)
    paint_shape(img, SP(ellipse_pts(114, 29, 1.2, 6.5)), "#2e2722", seed + 7, outline=None, wob=0.05)
    # engine: green block, head with spark-plug leads, air cleaner, rusty manifold, fan and radiator back
    paint_shape(img, SP(rrect_pts(142, 30, 186, 56, 3)), "#4c5c4e", seed + 8, outline=OUT, ow=1.0, wob=0.15, tex=0.3,
                light=(0.2, -1, 0.5))
    paint_shape(img, SP(rrect_pts(146, 34, 182, 52, 2.5)), "#5c6e5e", seed + 9, outline=OUT, ow=0.8, wob=0.1, tex=0.2,
                light=(0.2, -1, 0.5))
    for x in range(150, 180, 8):
        soft_blob(img, S(x), S(CY), S(1.3), S(1.3), "#d8d2c0", 230, 0.2 * SS)
        line(img, SP([(x, CY), (x + 2, 36)]), "#1a1010", 0.6 * SS, 200)
    paint_shape(img, SP(ellipse_pts(150, 52, 5, 4.5)), CHROME_DARK, seed + 10, outline=OUT, ow=0.8, wob=0.05,
                light=(0.5, -1, 0.5))
    paint_shape(img, SP(rrect_pts(146, 26.5, 180, 30.5, 1.5)), RUST, seed + 11, outline=OUT, ow=0.7, wob=0.1, tex=0.4)
    paint_shape(img, SP(rrect_pts(186, 30, 190, 56, 1)), "#202020", seed + 12, outline=OUT, ow=0.6, wob=0.05, tex=0.3)
    # splash aprons between the hood and the front wings, and the lamp bar
    for side in (-1, 1):
        ap = side_pts([(132, 12), (196, 15), (200, 22), (196, 29.5), (138, 27.5)], side)
        paint_shape(img, SP(ap), "#2b2523", seed + 20, outline=OUT, ow=0.8, wob=0.15, tex=0.35, light=(0.3, -1, 0.35))
    line(img, SP([(197.5, 19), (197.5, 67)]), CHROME_DARK, 1.6 * SS, 230)
    # running boards: ribbed rubber, a chrome edge
    for side in (-1, 1):
        rb = side_pts([(64, 5.2), (134, 5.2), (134, 11.5), (64, 11.5)], side)
        paint_shape(img, SP(rb), "#181717", seed + 13, outline=OUT, ow=1.0, wob=0.15, tex=0.3)
        for x in range(67, 132, 3):
            line(img, SP([(x, sy(6.4, side)), (x, sy(10.4, side))]), "#3a3938", 0.6 * SS, 200)
        line(img, SP([(64.5, sy(5.6, side)), (133.5, sy(5.6, side))]), CHROME, 0.8 * SS, 220)
    # axle stubs and brake drums where wheels sit (seen when a wheel is gone)
    for x, y in (FRONT_WHEEL, REAR_WHEEL):
        for s in (-1, 1):
            yy = sy(y, s)
            paint_shape(img, SP(ellipse_pts(x, yy, 6.5, 3.2)), "#2a2523", seed + 14, outline=OUT, ow=0.8, wob=0.1, tex=0.3)
            soft_blob(img, S(x), S(yy), S(2.0), S(1.6), RUST, 200, 0.3 * SS)
    # exhaust pipe out the back on the right
    line(img, SP([(60, 58), (8, 62), (3, 62)]), "#2b2522", 1.8 * SS, 240)
    return done(img, seed=seed)


def shadow():
    img = new(W, H)
    soft_blob(img, S(108), S(CY), S(104), S(38), "#000000", 150, 4.5 * SS)
    soft_blob(img, S(108), S(CY), S(90), S(30), "#000000", 70, 3 * SS)
    return finish(img, W, H)


def door(side, state, seed=60):
    img = new(W, H)
    pts = side_pts(DOOR, side)
    if state >= 1:
        pts = push(densify(pts, 2), 86, sy(9.6, side), 14, 0, -side * 1.6)
    paint_shape(img, SP(pts), BODY, seed, outline=OUT, ow=1.3, wob=0.15, tex=0.14, light=(0.2, -1, 0.45), inner_shadow=0.2)
    glass = side_pts([(71, 13.6), (108, 13.6), (108.5, 16.6), (71, 16.6)], side)
    paint_shape(img, SP(glass), GLASS, seed + 1, outline=(25, 22, 22), ow=0.7, wob=0.05, tex=0.08, light=(1, -1, 0.5))
    line(img, SP([(72, sy(14.4, side)), (106, sy(14.4, side))]), "#f0f7fb", 0.6 * SS, 150)
    line(img, SP([(70, sy(12.2, side)), (73.5, sy(12.2, side))]), CHROME, 1.0 * SS, 240)  # handle
    line(img, SP([(68.5, sy(11.8, side)), (110, sy(11.8, side))]), PIN, 0.7 * SS, 180, 0.2)
    if state >= 1:
        dent(img, 86, sy(11.5, side), 7, 2.2, 0, 1.1)
        scrape(img, 69, sy(10.6, side), 109, sy(10.8, side), seed + 2, 6)
        bullet_holes(img, [(80, sy(11.4, side)), (92, sy(12.0, side))], seed + 3)
        cracks(img, 95, sy(15.1, side), 7, seed + 4, n=7, rings=1)
    return done(img, seed=seed)


def door_opening(side, seed=64):
    """Where a door was: the dark cabin, a seat edge, the sill, a torn hinge."""
    img = new(W, H)
    paint_shape(img, SP(side_pts([(68, 10), (110.5, 10), (110.5, 17.5), (68, 17.5)], side)), "#0d0a09", seed,
                outline=None, wob=0.4, tex=0.2)
    paint_shape(img, SP(side_pts([(72, 13.5), (78, 13.5), (78, 17.5), (72, 17.5)], side)), "#6b4228", seed + 1,
                outline=None, wob=0.2, tex=0.3)
    paint_shape(img, SP(side_pts([(94, 13.5), (108, 13.5), (108, 17.5), (94, 17.5)], side)), "#6b4228", seed + 2,
                outline=None, wob=0.2, tex=0.3)
    line(img, SP([(68, sy(10.2, side)), (110.5, sy(10.2, side))]), METAL, 0.9 * SS, 200)
    for y in (11.5, 15.5):
        line(img, SP([(110.5, sy(y, side)), (113, sy(y - 0.8, side))]), METAL, 0.9 * SS, 230)
    return done(img, seed=seed)


def hood(side, state, seed=70):
    img = new(W, H)
    pts = side_pts(HOOD, side)
    if state == 1:
        pts = push(densify(pts, 2), 176, sy(29, side), 16, -1.5, -side * 2.2)
    if state == 2:
        pts = push(densify(pts, 2), 194, sy(36, side), 26, -10, -side * 1.5)
        pts = jag(pts, 0.7, seed)
    paint_shape(img, SP(pts), BODY, seed, outline=OUT, ow=1.4, wob=0.15, tex=0.14, strokes_n=8,
                light=(0.3, -1 if side < 0 else -0.3, 0.5), inner_shadow=0.25)
    # louvres down the side
    for i, x in enumerate(range(144, 184, 4)):
        if state == 2 and x > 176:
            continue
        a, b = (x, sy(27.5, side)), (x + 2, sy(32.5, side))
        line(img, SP([a, b]), "#1a0807", 1.3 * SS, 220, blur=0.2)
        line(img, SP([(a[0] + 0.8, a[1]), (b[0] + 0.8, b[1])]), shade(BODY, 1.4), 0.6 * SS, 120, blur=0.15)
    line(img, SP([(138, sy(42.4, side)), (195, sy(42.4, side))]), CHROME, 1.2 * SS, 230, blur=0.2)  # hinge
    sheen(img, side_pts([(146, 35), (188, 36.5), (188, 38.5), (146, 38)], side), 50, 1.3)
    if state == 1:
        crease(img, [(170, sy(30, side)), (178, sy(36, side)), (184, sy(41, side))], 1.0)
        dent(img, 178, sy(33, side), 6, 3, 0.6, 1.0)
        chips(img, 160, sy(30, side), 190, sy(40, side), seed + 1, 5)
    if state == 2:
        crease(img, [(160, sy(28, side)), (168, sy(36, side)), (174, sy(42, side))], 1.4)
        crease(img, [(176, sy(30, side)), (180, sy(38, side))], 1.4)
        dent(img, 172, sy(36, side), 9, 4, 0.5, 1.4)
        scrape(img, 150, sy(33, side), 184, sy(39, side), seed + 2, 6)
        chips(img, 140, sy(28, side), 186, sy(41, side), seed + 3, 10)
        soft_blob(img, S(170), S(sy(37, side)), S(14), S(6), SOOT, 120, 2.5 * SS)
    return done(img, seed=seed)


def fender(which, side, state, seed=80):
    """which: 'front' | 'rear'."""
    img = new(W, H)
    base = FRONT_FENDER if which == "front" else REAR_FENDER
    pts = densify(base, 2.0)
    if which == "front":
        if state == 1:
            pts = push(pts, 196, 6, 18, -5.5, 5.0)  # the nose of the wing bent in
        if state == 2:
            # torn: the front of the wing ripped away over the wheel, the rest folded up and out
            tear = [(198, 15.5), (192, 12.0), (186, 14.0), (179, 10.5), (172, 13.5), (166, 9.5), (160, 11)]
            # rebuild: outer rear part of the wing, the jagged tear, the inner edge back
            outer = [p for p in densify(base, 2.0) if p[0] <= 160 and p[1] < 12]
            inner = [p for p in densify(base, 2.0) if p[1] >= 12 and p[0] < 206]
            pts = sorted(outer, key=lambda p: p[0]) + list(reversed(tear)) + [(202, 16.5)] + sorted(inner, key=lambda p: -p[0])
            pts = push(pts, 146, 4, 16, 2, -4.5)  # the torn edge flaps outward
            pts = jag(pts, 0.6, seed)
    else:
        if state == 2:
            pts = push(pts, 16, 9, 14, 5, 4)
            pts = jag(pts, 0.45, seed)
    pts = side_pts(pts, side)
    paint_shape(img, SP(pts), FENDER, seed, outline=(14, 8, 8), ow=1.7, wob=0.2, tex=0.18, strokes_n=8,
                stroke_cols=[shade(FENDER, 1.25), shade(FENDER, 0.8)], light=(0.3, -1 if side < 0 else 1, 0.7))
    # the sweep of light along the crown of the wing
    if which == "front":
        crown = [(136, 10.5), (150, 6.4), (168, 5.0), (186, 6.4), (198, 10)]
    else:
        crown = [(60, 9.5), (48, 6.6), (34, 6.0), (22, 8.2), (16.5, 12)]
    if not (which == "front" and state == 2):
        line(img, SP([(x, sy(y, side)) for x, y in crown]), "#dfe6ea", 1.6 * SS, 130, blur=0.6)
    else:
        line(img, SP([(x, sy(y, side)) for x, y in crown[:2]]), "#cfd8de", 1.3 * SS, 95, blur=0.7)
    if which == "rear":
        # tail lamp on the wing (left side only, as on the period's cheaper cars; both here for the template)
        lx, ly = 18.5, sy(9.5, side)
        if state < 2:
            paint_shape(img, SP(ellipse_pts(lx, ly, 3.2, 2.8)), CHROME, seed + 1, outline=OUT, ow=0.8, wob=0.05)
            soft_blob(img, S(lx - 0.4), S(ly), S(2.0), S(1.8), "#c0221b", 240, 0.25 * SS)
            soft_blob(img, S(lx - 0.8), S(ly - 0.5), S(0.7), S(0.6), "#ffb4a4", 200, 0.2 * SS)
        else:
            paint_shape(img, SP(ellipse_pts(lx, ly, 3.0, 2.6)), CHROME_DARK, seed + 1, outline=OUT, ow=0.8, wob=0.3)
            soft_blob(img, S(lx), S(ly), S(1.6), S(1.4), "#140c0b", 240, 0.2 * SS)
            soft_blob(img, S(lx + 2.5), S(ly + 1), S(0.6), S(0.5), "#d02a20", 220, 0.15 * SS)
    if state == 1:
        if which == "front":
            crease(img, [(184, sy(4.0, side)), (191, sy(8.5, side)), (194, sy(14, side))], 1.5)
            dent(img, 192, sy(9, side), 6, 3.5, 0.6, 1.3)
            scrape(img, 176, sy(3.5, side), 202, sy(9, side), seed + 5, 6)
            chips(img, 180, sy(4, side), 204, sy(16, side), seed + 2, 12, METAL)
            line(img, SP([(178, sy(5, side)), (190, sy(7, side)), (198, sy(12, side))]), METAL, 1.6 * SS, 230, blur=0.2)
        else:
            scrape(img, 22, sy(5.5, side), 62, sy(9, side), seed + 2, 7)
    if state == 2:
        if which == "front":
            # bare metal along the tear, the wing's black underside showing at the edge
            line(img, SP([(x, sy(y, side)) for x, y in [(160, 11), (166, 9.5), (172, 13.5), (179, 10.5), (186, 14), (192, 12), (198, 15.5)]]),
                 METAL, 1.0 * SS, 230, blur=0.15)
            crease(img, [(140, sy(6, side)), (150, sy(10, side)), (154, sy(15, side))], 1.4)
            dent(img, 148, sy(11, side), 6, 3.5, 0.2, 1.2)
            chips(img, 134, sy(4, side), 200, sy(23, side), seed + 3, 10, METAL)
        else:
            crease(img, [(16, sy(12, side)), (24, sy(8, side)), (30, sy(14, side))], 1.4)
            dent(img, 24, sy(10, side), 6, 4, 0.4, 1.3)
            scrape(img, 26, sy(5, side), 60, sy(8, side), seed + 3, 7)
            chips(img, 14, sy(4, side), 60, sy(16, side), seed + 4, 10, METAL)
    return done(img, seed=seed)


def grille(state, seed=100):
    img = new(W, H)
    pts = GRILLE
    if state == 1:
        pts = push(densify(GRILLE, 1.5), 203, 36, 12, -3, 1.5)
    if state == 2:
        pts = push(densify(GRILLE, 1.5), 205, 40, 16, -8, 0.5)
        pts = jag(pts, 0.6, seed)
    paint_shape(img, SP(pts), CHROME, seed, outline=OUT, ow=1.1, wob=0.08, light=(1, -1, 0.45))
    d = ImageDraw.Draw(img)
    xs = [p[0] for p in pts]
    front = max(xs)
    for i, y in enumerate(range(31, 56, 2)):
        if state == 2 and 33 < y < 45:
            # bent and broken slats
            line(img, SP([(192.5, y), (194 + (i % 3), y + 1.6)]), "#2f3335", 0.9 * SS, 230)
            continue
        bend = 0.0
        if state == 1 and y < 42:
            bend = -1.5 * (1 - abs(y - 36) / 8)
        x1 = 192.5 + (front - 192.5) * 0.55 - abs(y - CY) * 0.12 + bend
        line(img, SP([(192.5, y), (x1, y + bend * 0.3)]), "#33383a", 0.9 * SS, 230, blur=0.1)
    if state < 2:
        # radiator cap and its mascot pointing ahead
        paint_shape(img, SP([(185, 41.2), (191.5, 42.3), (194.5, 43), (191.5, 43.7), (185, 44.8)]), "#f1f2f2", seed + 1,
                    outline=OUT, ow=0.6, wob=0.02, light=(1, -1, 0.5))
    else:
        soft_blob(img, S(196), S(40), S(5), S(6), "#000000", 140, 1.2 * SS)
    if state >= 1:
        dent(img, 200, 37, 3.5, 4, 0, 0.9)
    return done(img, seed=seed)


def headlamp(side, state, seed=110):
    img = new(W, H)
    cx, cy = LAMP[0], sy(LAMP[1], side)
    rot = 0.0
    if state == 2:
        cx, cy, rot = cx - 2.5, cy + side * 1.5, -side * 0.5  # knocked back and askew
    bowl = [(cx + math.cos(a) * 4.6 * (1 if math.cos(a) > 0 else 1.6), cy + math.sin(a) * 5.0) for a in
            [i / 40 * math.tau for i in range(40)]]
    if rot:
        bowl = [(cx + (x - cx) * math.cos(rot) - (y - cy) * math.sin(rot), cy + (x - cx) * math.sin(rot) + (y - cy) * math.cos(rot))
                for x, y in bowl]
    if state == 2:
        bowl = push(bowl, cx + 6, cy, 8, -2.5, 0)
    paint_shape(img, SP(bowl), "#b9bdbf", seed, outline=OUT, ow=1.0, wob=0.12, light=(-0.2, -1, 0.7))
    soft_blob(img, S(cx - 2.5), S(cy - 2.2), S(2.4), S(0.9), "#ffffff", 170, 0.3 * SS)  # chrome glint
    gx = cx + 3.2 * math.cos(rot)
    gy = cy + 3.2 * math.sin(rot)
    if state == 0:
        soft_blob(img, S(gx), S(gy), S(1.5), S(4.2), "#f6f0d2", 245, 0.25 * SS, rot)
        soft_blob(img, S(gx + 0.3), S(gy - 1.8), S(0.6), S(1.0), "#ffffff", 230, 0.15 * SS)
    elif state == 1:
        soft_blob(img, S(gx), S(gy), S(1.5), S(4.2), "#d9d3bb", 240, 0.25 * SS, rot)
        cracks(img, gx, gy - 1, 3.5, seed + 1, n=6, rings=1)
        dent(img, cx - 3, cy - 1.5, 2.5, 2, 0, 0.9)
    else:
        soft_blob(img, S(gx), S(gy), S(1.6), S(4.0), "#0e0b0a", 245, 0.25 * SS, rot)
        soft_blob(img, S(gx + 0.4), S(gy + 2), S(0.8), S(0.6), "#e8eef0", 220, 0.1 * SS)
        crease(img, [(cx - 4, cy - 4), (cx - 1, cy + 1), (cx - 3, cy + 4)], 1.0)
    return done(img, seed=seed)


def bumper_front(state, seed=120):
    """1932 twin-blade bumper, bowed forward."""
    img = new(W, H)
    for k, (back, depth) in enumerate(((205.0, 2.6), (209.0, 3.0))):
        pts_top = []
        pts_bot = []
        for i in range(25):
            y = 12.5 + i * (61 / 24)
            bow = 3.2 * (1 - ((y - CY) / 31) ** 2)
            x = back + bow
            if state == 1 and y < 34:
                x -= 12.0 * ((34 - y) / 21.5) ** 1.3  # the left end bent back
            pts_top.append((x, y))
            pts_bot.append((x + depth, y))
        pts = pts_top + list(reversed(pts_bot))
        paint_shape(img, SP(pts), CHROME, seed + k, outline=OUT, ow=1.0, wob=0.06, light=(1, -1, 0.45))
        line(img, SP([(p[0] + depth * 0.6, p[1]) for p in pts_top[1:-1]]), "#ffffff", 0.6 * SS, 140, blur=0.2)
    for y in (31, 55):  # clamps
        paint_shape(img, SP(rrect_pts(204.5, y - 1.6, 212, y + 1.6, 0.8)), CHROME_DARK, seed + 3 + y, outline=OUT, ow=0.6, wob=0.02)
    if state == 1:
        crease(img, [(203, 26), (206.5, 29)], 1.0)
    return done(img, seed=seed)


def bumper_rear(state, seed=130):
    """Split rear blades either side of the spare wheel."""
    img = new(W, H)
    blades = [(12, 27.5), (58.5, 74)]
    for k, (y0, y1) in enumerate(blades):
        pts = [(0.5, y0), (4.0, y0), (4.6, y1), (1.0, y1)]
        if k == 0 and state == 1:
            pts = [(1.5, y0 + 1), (5.0, y0 + 1.5), (4.6, y1), (1.0, y1)]
        if k == 0 and state == 2:
            # hanging off its one bolt, the end down on the road behind the car
            pts = [(-0.5, y0 + 4), (2.5, y0 + 2), (5.2, y1), (2.2, y1 + 0.5)]
        paint_shape(img, SP(pts), CHROME, seed + k, outline=OUT, ow=0.9, wob=0.05, light=(-1, -1, 0.4))
    if state >= 1:
        crease(img, [(2, 15), (3.6, 19)], 0.8)
    return done(img, seed=seed)


def glass(which, state, seed=140):
    img = new(W, H)
    pts = WINDSCREEN if which == "front" else REAR_WINDOW
    if state < 2:
        paint_shape(img, SP(pts), GLASS, seed, outline=None, wob=0.05, tex=0.08, light=(1, -1, 0.6))
        # a little transparency, the cabin dim behind the glass
        a = np.asarray(img, dtype=np.float32).copy()
        a[..., 3] *= 0.86
        img = Image.fromarray(a.astype(np.uint8), "RGBA")
        xs = [p[0] for p in pts]
        x0, x1 = min(xs), max(xs)
        line(img, SP([(x0 + 1.5, 21), (x1 - 1.0, 30)]), "#f2f9fd", 1.2 * SS, 190, blur=0.35)
        line(img, SP([(x0 + 1.5, 26), (x1 - 2.5, 33)]), "#f2f9fd", 0.6 * SS, 120, blur=0.3)
        if state == 1:
            if which == "front":
                cracks(img, 126, 29, 15, seed + 1, n=12, rings=3, alpha=245)
                soft_blob(img, S(126), S(29), S(5), S(5), "#ffffff", 120, 1.5 * SS)
                cracks(img, 128, 57, 6, seed + 2, n=7, rings=1)
            else:
                cracks(img, 51, 36, 7, seed + 1, n=8, rings=1)
    else:
        # shattered: only shards left in the frame, the cabin dark behind
        r = random.Random(seed)
        xs = [p[0] for p in pts]
        x0, x1 = min(xs), max(xs)
        ys = [p[1] for p in pts]
        y0, y1 = min(ys), max(ys)
        for edge in range(16):
            t = edge / 16
            # shards hanging from the frame's long sides
            for yy, dirn in ((y0 + 1.5, 1), (y1 - 1.5, -1)):
                bx = x0 + 1 + (x1 - x0 - 2) * t
                tri = [(bx, yy - dirn * 1.0), (bx + r.uniform(1.0, 2.6), yy - dirn * 1.0),
                       (bx + r.uniform(0.2, 2.0), yy + dirn * r.uniform(1.5, 5.5))]
                paint_shape(img, SP(tri), GLASS, seed + edge, outline=None, wob=0.0, tex=0.05)
                line(img, SP(tri[:2]), "#eef6fa", 0.4 * SS, 160, blur=0.1)
        for k in range(5):  # a few on the short sides
            yy = y0 + (y1 - y0) * r.random()
            tri = [(x0 + 0.5, yy), (x0 + 0.5, yy + 2.5), (x0 + r.uniform(2, 4), yy + 1.2)]
            paint_shape(img, SP(tri), GLASS, seed + 40 + k, outline=None, wob=0.0, tex=0.05)
    return done(img, seed=seed)


def wear(state, seed=150):
    """Road grime (always), then the battle's marks laid over the panels that stay on."""
    img = new(W, H)
    if state == 0:
        # a little honest city dirt low on the body
        soft_blob(img, S(40), S(13), S(26), S(2.0), "#3c3127", 45, 2 * SS)
        soft_blob(img, S(40), S(73), S(26), S(2.0), "#3c3127", 45, 2 * SS)
        return done(img, seed=seed)
    soft_blob(img, S(40), S(13), S(30), S(2.5), "#3c3127", 70, 2 * SS)
    soft_blob(img, S(40), S(73), S(30), S(2.5), "#3c3127", 70, 2 * SS)
    chips(img, 56, 20, 120, 66, seed + 1, 5 if state == 1 else 12, "#4a3a32")
    if state == 2:
        # glass grit on the roof and hood, soot streaks blown back from the engine
        r = random.Random(seed)
        for _ in range(22):
            x, y = r.uniform(112, 150), r.uniform(26, 66)
            soft_blob(img, S(x), S(y), S(0.4), S(0.3), "#e9f3f8", r.randint(70, 150), 0.05 * SS)
        for y in (48, 54, 60):
            line(img, SP([(196, y), (150, y + 2), (120, y + 4)]), SOOT, 2.2 * SS, 70, blur=1.6)
    return done(img, seed=seed)


# ---------------------------------------------------------------- loose pieces
def wheel_top(seed=160):
    """A tyre seen from above (edge-on): whitewall lips, tread. 40 x 14 -> centred on its hub."""
    w, h = 40, 14
    img = new(w, h)
    paint_shape(img, SP(rrect_pts(1.5, 1.5, 38.5, 12.5, 5)), "#e7e0cf", seed, outline=OUT, ow=1.2, wob=0.12, tex=0.15,
                light=(0, -1, 0.3))
    paint_shape(img, SP(rrect_pts(3.5, 4.2, 36.5, 9.8, 3)), TYRE, seed + 1, outline=None, wob=0.08, tex=0.3)
    for x in range(6, 35, 3):
        line(img, SP([(x, 4.6), (x + 1.2, 9.4)]), "#353333", 0.5 * SS, 220, blur=0.05)
    return done(img, w, h, 2, seed)


def wheel_flat(seed=165):
    """A wheel lying on its side after it came off: whitewall, spokes, hubcap. 36 x 36."""
    w = h = 36
    img = new(w, h)
    paint_shape(img, SP(ellipse_pts(18, 18, 16.5, 16.5)), TYRE, seed, outline=OUT, ow=1.2, wob=0.1, tex=0.3,
                light=(0.3, -1, 0.3))
    paint_shape(img, SP(ellipse_pts(18, 18, 13, 13)), "#e7e0cf", seed + 1, outline=None, wob=0.08, tex=0.15)
    paint_shape(img, SP(ellipse_pts(18, 18, 10, 10)), "#2a2523", seed + 2, outline=OUT, ow=0.8, wob=0.05, tex=0.3)
    for i in range(16):  # wire spokes
        a = i / 16 * math.tau
        line(img, SP([(18 + math.cos(a) * 3.5, 18 + math.sin(a) * 3.5), (18 + math.cos(a + 0.4) * 9.6, 18 + math.sin(a + 0.4) * 9.6)]),
             "#bfc3c3", 0.5 * SS, 210, blur=0.05)
    paint_shape(img, SP(ellipse_pts(18, 18, 4.2, 4.2)), CHROME, seed + 3, outline=OUT, ow=0.7, wob=0.03, light=(0.6, -1, 0.5))
    sheen(img, [(10, 9), (22, 5), (23, 7), (11, 11)], 60, 0.8)
    return done(img, w, h, 2, seed)


def door_flat(seed=170):
    """The left door lying on the road, outside face up: 52 x 46 (car px scale)."""
    w, h = 52, 46
    img = new(w, h)
    outline = [(3, 4), (46, 3), (49, 8), (49, 41), (45, 43.5), (4, 43), (2, 38)]
    outline = push(densify(outline, 2), 26, 30, 14, 0, -2.5)
    paint_shape(img, SP(outline), BODY, seed, outline=OUT, ow=1.6, wob=0.25, tex=0.16, strokes_n=10, light=(0.3, -1, 0.5),
                inner_shadow=0.3)
    # window frame with its glass mostly gone
    frame = [(7, 7), (44, 6.5), (44.5, 20), (7, 20.5)]
    paint_shape(img, SP(frame), "#151110", seed + 1, outline=OUT, ow=1.2, wob=0.1, tex=0.2)
    r = random.Random(seed)
    for k in range(9):
        bx = 8 + k * 4
        tri = [(bx, 20), (bx + r.uniform(1.5, 3.5), 20), (bx + r.uniform(0.5, 2.5), 20 - r.uniform(2, 7))]
        paint_shape(img, SP(tri), GLASS, seed + 2 + k, outline=None, wob=0.0, tex=0.05)
    line(img, SP([(4, 24), (47, 23.5)]), PIN, 0.8 * SS, 190, 0.2)
    paint_shape(img, SP(rrect_pts(38, 26, 45, 28.5, 1)), CHROME, seed + 12, outline=OUT, ow=0.6, wob=0.02)
    dent(img, 26, 31, 9, 5, 0.2, 1.3)
    crease(img, [(14, 26), (24, 33), (34, 37)], 1.2)
    scrape(img, 5, 38, 46, 39, seed + 13, 7)
    bullet_holes(img, [(16, 30), (30, 27)], seed + 14)
    for y in (12, 34):  # torn hinges
        line(img, SP([(1.5, y), (-0.5, y + 1.5)]), METAL, 1.2 * SS, 230)
    return done(img, w, h, 3, seed)


def hood_flat(seed=175):
    """The left hood panel lying flat, louvres up: 64 x 26."""
    w, h = 64, 26
    img = new(w, h)
    pts = [(2, 4), (60, 3), (62, 6), (61, 22), (3, 23), (1.5, 19)]
    pts = jag(push(densify(pts, 2), 50, 4, 14, -1, 3), 0.4, seed)
    paint_shape(img, SP(pts), BODY, seed, outline=OUT, ow=1.4, wob=0.2, tex=0.16, strokes_n=8, light=(0.3, -1, 0.5),
                inner_shadow=0.25)
    for x in range(10, 54, 4):
        line(img, SP([(x, 8), (x + 1.5, 18)]), "#1a0807", 1.2 * SS, 220, blur=0.2)
        line(img, SP([(x + 0.8, 8), (x + 2.3, 18)]), shade(BODY, 1.4), 0.6 * SS, 120, blur=0.15)
    line(img, SP([(3, 22), (60, 21.5)]), CHROME, 1.1 * SS, 230)
    crease(img, [(40, 4), (46, 12), (50, 21)], 1.3)
    chips(img, 4, 5, 60, 20, seed + 2, 10)
    soft_blob(img, S(52), S(13), S(10), S(7), SOOT, 120, 2 * SS)
    return done(img, w, h, 3, seed)


def bumper_flat(seed=180):
    """The front bumper torn off: two bent blades, 70 x 14."""
    w, h = 70, 14
    img = new(w, h)
    for k, y in enumerate((3.0, 8.0)):
        pts_top = [(2 + i * 66 / 24, y + 1.6 * math.sin(i / 24 * math.pi) + (2.5 if i > 18 else 0) * (i - 18) / 6) for i in range(25)]
        pts = pts_top + [(x, yy + 2.6) for x, yy in reversed(pts_top)]
        paint_shape(img, SP(pts), CHROME, seed + k, outline=OUT, ow=1.0, wob=0.08, light=(0, -1, 0.45))
        line(img, SP([(x, yy + 0.7) for x, yy in pts_top[1:-1]]), "#ffffff", 0.6 * SS, 140, blur=0.2)
    crease(img, [(50, 2), (53, 12)], 1.1)
    return done(img, w, h, 2, seed)


def headlamp_flat(seed=185):
    """A headlamp knocked off: chrome bowl, glass broken. 18 x 16."""
    w, h = 18, 16
    img = new(w, h)
    paint_shape(img, SP(ellipse_pts(9, 8, 7.5, 6.6)), CHROME, seed, outline=OUT, ow=1.0, wob=0.12, light=(0.6, -1, 0.5))
    soft_blob(img, S(10), S(8), S(4.5), S(4.2), "#16110f", 240, 0.3 * SS)
    for k in range(4):
        a = k / 4 * math.tau + 0.4
        tri = [(10 + math.cos(a) * 4.4, 8 + math.sin(a) * 4.0), (10 + math.cos(a + 0.5) * 4.4, 8 + math.sin(a + 0.5) * 4.0),
               (10 + math.cos(a + 0.25) * 2.0, 8 + math.sin(a + 0.25) * 1.8)]
        paint_shape(img, SP(tri), "#e4ddc2", seed + k, outline=None, wob=0.0, tex=0.05)
    return done(img, w, h, 2, seed)


def shard(seed=190):
    """A glint of broken glass / chrome for the particle bursts. 8 x 8."""
    w = h = 8
    img = new(w, h)
    paint_shape(img, SP([(1, 3), (6.5, 1), (7, 6), (3, 7)]), "#eef6fa", seed, outline=None, wob=0.0, tex=0.0)
    return finish(img, w, h)


# ---------------------------------------------------------------- manifest
STATE_NAMES = ["intact", "damaged", "wrecked"]


def build():
    imgs = {
        "shadow": shadow(),
        "chassis": chassis(),
        "wheel": wheel_top(),
        "door_opening_l": door_opening(-1),
        "debris_wheel": wheel_flat(),
        "debris_door": door_flat(),
        "debris_hood": hood_flat(),
        "debris_bumper": bumper_flat(),
        "debris_headlamp": headlamp_flat(),
        "shard": shard(),
    }
    for s in range(3):
        imgs[f"body_{s}"] = body_shell(s)
        imgs[f"glass_front_{s}"] = glass("front", s)
        imgs[f"glass_rear_{s}"] = glass("rear", s, 145)
        imgs[f"grille_{s}"] = grille(s)
        imgs[f"wear_{s}"] = wear(s)
        imgs[f"headlamp_r_{s}"] = headlamp(1, s, 112)
        imgs[f"hood_r_{s}"] = hood(1, s, 72)
        imgs[f"bumper_rear_{s}"] = bumper_rear(s)
        for which in ("front", "rear"):
            for side, tag in ((-1, "l"), (1, "r")):
                imgs[f"fender_{which}_{tag}_{s}"] = fender(which, side, s, 80 + (5 if which == "rear" else 0) + (2 if side > 0 else 0))
    for s in range(2):
        imgs[f"door_l_{s}"] = door(-1, s)
        imgs[f"door_r_{s}"] = door(1, s, 62)
        imgs[f"hood_l_{s}"] = hood(-1, s)
        imgs[f"headlamp_l_{s}"] = headlamp(-1, s)
        imgs[f"bumper_front_{s}"] = bumper_front(s)

    # Draw order, bottom first. "states": image for intact / damaged / wrecked
    # (null = not drawn). "detach": the piece flies off when the car reaches
    # that state, drawn as "debris" from "anchor" (template px, car centre at
    # 108, 43), thrown towards "throw" (car space, +x ahead, -y left).
    L = [
        {"name": "shadow", "states": ["shadow"] * 3, "shadow": True},
        {"name": "chassis", "states": ["chassis"] * 3},
        {"name": "wheel_rl", "wheel": True, "at": [REAR_WHEEL[0], REAR_WHEEL[1]], "states": ["wheel"] * 3},
        {"name": "wheel_rr", "wheel": True, "at": [REAR_WHEEL[0], H - REAR_WHEEL[1]], "states": ["wheel"] * 3},
        {"name": "wheel_fl", "wheel": True, "steer": True, "at": [FRONT_WHEEL[0], FRONT_WHEEL[1]],
         "states": ["wheel", "wheel", None], "detach": {"at": 2, "debris": "debris_wheel", "rolling": "wheel", "throw": [0.6, -1.0]}},
        {"name": "wheel_fr", "wheel": True, "steer": True, "at": [FRONT_WHEEL[0], H - FRONT_WHEEL[1]], "states": ["wheel"] * 3},
        {"name": "body", "states": ["body_0", "body_1", "body_2"]},
        {"name": "glass_front", "states": ["glass_front_0", "glass_front_1", "glass_front_2"]},
        {"name": "glass_rear", "states": ["glass_rear_0", "glass_rear_0", "glass_rear_1"]},
        {"name": "door_opening_l", "states": [None, None, "door_opening_l"]},
        {"name": "door_l", "states": ["door_l_0", "door_l_1", None],
         "detach": {"at": 2, "debris": "debris_door", "anchor": [89, 13], "throw": [0.1, -1.0]}},
        {"name": "door_r", "states": ["door_r_0", "door_r_0", "door_r_1"]},
        {"name": "hood_l", "states": ["hood_l_0", "hood_l_1", None],
         "detach": {"at": 2, "debris": "debris_hood", "anchor": [166, 34], "throw": [0.7, -0.8]}},
        {"name": "hood_r", "states": ["hood_r_0", "hood_r_0", "hood_r_2"]},
        {"name": "fender_rear_l", "states": ["fender_rear_l_0", "fender_rear_l_1", "fender_rear_l_2"]},
        {"name": "fender_rear_r", "states": ["fender_rear_r_0", "fender_rear_r_0", "fender_rear_r_1"]},
        {"name": "fender_front_l", "states": ["fender_front_l_0", "fender_front_l_1", "fender_front_l_2"]},
        {"name": "fender_front_r", "states": ["fender_front_r_0", "fender_front_r_0", "fender_front_r_1"]},
        {"name": "grille", "states": ["grille_0", "grille_1", "grille_2"]},
        {"name": "headlamp_l", "states": ["headlamp_l_0", "headlamp_l_1", None],
         "detach": {"at": 2, "debris": "debris_headlamp", "anchor": [LAMP[0], LAMP[1]], "throw": [1.0, -0.5]}},
        {"name": "headlamp_r", "states": ["headlamp_r_0", "headlamp_r_0", "headlamp_r_2"]},
        {"name": "bumper_front", "states": ["bumper_front_0", "bumper_front_1", None],
         "detach": {"at": 2, "debris": "debris_bumper", "anchor": [208, 43], "throw": [1.0, -0.25], "turn": 90}},
        {"name": "bumper_rear", "states": ["bumper_rear_0", "bumper_rear_1", "bumper_rear_2"]},
        {"name": "wear", "states": ["wear_0", "wear_1", "wear_2"]},
    ]
    manifest = {
        "canvas": [W, H],
        "centre": [W / 2, H / 2],
        "states": STATE_NAMES,
        "layers": L,
        "fx": {"smoke": [[176, 40], [134, 36]], "fire": [172, 38], "sparks_at": [200, 30]},
    }
    return imgs, manifest


def composite(imgs, manifest, state, scale=4):
    """Preview: the car assembled for a state (debris not shown)."""
    cw, ch = manifest["canvas"]
    out = Image.new("RGBA", (cw, ch), (70, 72, 74, 255))
    for layer in manifest["layers"]:
        name = layer["states"][state]
        if name is None:
            continue
        im = imgs[name]
        if layer.get("wheel"):
            x, y = layer["at"]
            out.alpha_composite(im, (int(round(x - im.width / 2)), int(round(y - im.height / 2))))
        else:
            out.alpha_composite(im)
    return out.resize((cw * scale, ch * scale), Image.LANCZOS)


def main():
    out = sys.argv[1]
    preview = sys.argv[2] if len(sys.argv) > 2 else None
    os.makedirs(out, exist_ok=True)
    imgs, manifest = build()
    for name, im in imgs.items():
        im.save(os.path.join(out, "template_" + name + ".png"), optimize=True)
    with open(os.path.join(out, "layers.json"), "w") as f:
        json.dump(manifest, f, indent=1)
    print(len(imgs), "images")
    if preview:
        os.makedirs(preview, exist_ok=True)
        sheet = Image.new("RGBA", (W * 4, H * 4 * 3 + 20), (40, 40, 40, 255))
        for s in range(3):
            sheet.alpha_composite(composite(imgs, manifest, s), (0, s * (H * 4 + 10)))
        sheet.save(os.path.join(preview, "states.png"))
        loose = Image.new("RGBA", (260, 60), (70, 72, 74, 255))
        x = 2
        for n in ("debris_door", "debris_hood", "debris_bumper", "debris_wheel", "debris_headlamp", "wheel"):
            loose.alpha_composite(imgs[n], (x, 2))
            x += imgs[n].width + 4
        loose.resize((520, 120), Image.LANCZOS).save(os.path.join(preview, "debris.png"))


if __name__ == "__main__":
    main()
