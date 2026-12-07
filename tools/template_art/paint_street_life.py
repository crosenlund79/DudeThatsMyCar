"""Streets Alive: the street's small life - rats and pigeons (sheets of frames, seen from
above, facing right), an open food cart with its umbrella, the newsboy's bundle of
papers and a street musician's accordion."""
import math
import random

from PIL import Image

from paintkit import (S, SP, SS, ellipse_pts, finish, grain, line, new, paint_shape, rgba, rrect_pts, soft_blob)

OUT = (34, 26, 22)


def _rat(img, ox, seed, stride):
    """One rat in a 32x16 frame, nose right; `stride` 0..1 bends the tail and the body."""
    bend = math.sin(stride * math.pi * 2) * 1.5
    soft_blob(img, S(ox + 15), S(9.5), S(10), S(4.2), "#000000", 70, 1.2 * SS)
    # the tail: a long thin curve behind
    pts = []
    for k in range(9):
        t = k / 8
        pts.append((S(ox + 7 - t * 7), S(8 + math.sin(t * 3.0 + stride * 6) * (1.6 + bend * 0.4))))
    line(img, pts, "#9a7a70", 0.9 * SS, 230)
    paint_shape(img, SP(ellipse_pts(ox + 15, 8 + bend * 0.2, 8.5, 3.8)), "#5a4c44", seed, outline=OUT, ow=0.8, wob=0.4, tex=0.45,
                light=(0.2, -1, 0.5))
    paint_shape(img, SP(ellipse_pts(ox + 23.5, 8 + bend * 0.1, 3.6, 2.4)), "#6a5a50", seed + 1, outline=OUT, ow=0.7, wob=0.3, tex=0.3,
                light=(0.3, -1, 0.5))
    for ey in (6.2, 9.8):  # ears
        soft_blob(img, S(ox + 21.5), S(ey + bend * 0.1), S(1.3), S(1.1), "#b08a80", 230, 0.2 * SS)
    soft_blob(img, S(ox + 27), S(8 + bend * 0.1), S(0.8), S(0.7), "#d8a0a0", 255, 0.1 * SS)  # the nose
    # legs as dark nubs, moving with the stride
    for k, (lx, side) in enumerate(((19, -1), (19, 1), (12, -1), (12, 1))):
        sh = math.sin(stride * math.pi * 2 + k * math.pi) * 1.4
        soft_blob(img, S(ox + lx + sh), S(8 + side * 4.2), S(1.2), S(0.8), "#3a2e2a", 220, 0.2 * SS)


def rat(seed=2101):
    """Two frames of a rat running (32x16 each)."""
    w, h = 64, 16
    img = new(w, h)
    for f in range(2):
        _rat(img, f * 32, seed + f, f * 0.5)
    return finish(grain(img, 3, seed), w, h)


def _pigeon(img, ox, seed, wings):
    """One pigeon in a 32x32 frame, from above, head right; `wings` 0 folded .. 1 spread."""
    cx, cy = ox + 16, 16
    soft_blob(img, S(cx + 1), S(cy + 2), S(8 + wings * 5), S(4 + wings * 6), "#000000", 60, 1.5 * SS)
    if wings > 0.0:
        span = 5 + wings * 10
        for side in (-1, 1):
            paint_shape(img, SP([(cx - 3, cy), (cx + 3, cy), (cx + 1, cy + side * span), (cx - 5, cy + side * (span - 2))]),
                        "#8a8e98", seed + side, outline=OUT, ow=0.7, wob=0.5, tex=0.4, light=(0.2, -1, 0.5))
            for k in range(3):  # the dark bars
                line(img, [(S(cx - 3 + k * 1.5), S(cy + side * (span * 0.45))), (S(cx - 4 + k * 1.5), S(cy + side * span * 0.8))],
                     "#3a3c44", 0.6 * SS, 200)
    paint_shape(img, SP([(cx - 9, cy - 1.5), (cx - 12, cy), (cx - 9, cy + 1.5)]), "#4a4c56", seed + 3, outline=OUT, ow=0.6, wob=0.2, tex=0.2)
    paint_shape(img, SP(ellipse_pts(cx - 1, cy, 7.5, 4.2)), "#8c909c", seed, outline=OUT, ow=0.8, wob=0.35, tex=0.4, light=(0.2, -1, 0.5))
    soft_blob(img, S(cx + 3), S(cy), S(2.6), S(3.4), "#5a7a70", 200, 0.6 * SS)  # the green-purple neck
    soft_blob(img, S(cx + 3.6), S(cy), S(1.6), S(2.2), "#7a5a80", 120, 0.6 * SS)
    paint_shape(img, SP(ellipse_pts(cx + 6, cy, 2.6, 2.2)), "#6a6e7a", seed + 2, outline=OUT, ow=0.6, wob=0.2, tex=0.2)
    soft_blob(img, S(cx + 8.8), S(cy), S(0.9), S(0.5), "#c8a080", 255, 0.1 * SS)  # the beak


def pigeon(seed=2111):
    """Three frames of a pigeon: on the ground, wings half up, wings spread (32x32 each)."""
    w, h = 96, 32
    img = new(w, h)
    for f, wings in enumerate((0.0, 0.5, 1.0)):
        _pigeon(img, f * 32, seed + f * 7, wings)
    return finish(grain(img, 3, seed), w, h)


def food_cart(seed=2121):
    """An open food cart from above (red hots, hot chestnuts): a tin-topped box on two
    wheels, a steaming kettle, the handles to the right and a striped umbrella."""
    w, h = 96, 64
    img = new(w, h)
    soft_blob(img, S(44), S(36), S(42), S(26), "#000000", 85, 3 * SS)
    for y in (8, 50):
        paint_shape(img, SP(rrect_pts(28, y, 56, y + 7, 3)), "#1c1a18", seed + y, outline=None, wob=0.1, tex=0.2)
    paint_shape(img, SP(rrect_pts(10, 13, 74, 51, 3)), "#5a3a26", seed, outline=OUT, ow=1.2, wob=0.2, tex=0.35, light=(0.2, -1, 0.5))
    paint_shape(img, SP(rrect_pts(14, 17, 46, 47, 2)), "#9a9a94", seed + 1, outline=(50, 50, 46), ow=0.8, wob=0.15, tex=0.3,
                light=(0.3, -1, 0.6))  # the tin top
    paint_shape(img, SP(ellipse_pts(30, 32, 8, 8)), "#3a3a3c", seed + 2, outline=OUT, ow=0.8, wob=0.1, tex=0.2)  # the kettle
    soft_blob(img, S(30), S(32), S(4), S(4), "#c8b8a0", 120, 1.2 * SS)
    rnd = random.Random(seed)
    for k in range(9):  # buns and chestnuts in their trays
        soft_blob(img, S(rnd.uniform(52, 70)), S(rnd.uniform(18, 46)), S(2.2), S(1.6), rnd.choice(["#c88a4a", "#7a4428", "#d8a060"]), 240,
                  0.3 * SS)
    for y in (24, 40):
        line(img, [(S(74), S(y)), (S(92), S(y))], "#4a3424", 2.0 * SS, 255)
    # the umbrella over the back half, striped red and cream
    cx, cy, r = 34, 30, 22
    for k in range(8):
        a0 = k * math.pi / 4
        a1 = a0 + math.pi / 4
        col = "#b8352c" if k % 2 == 0 else "#e8dcc0"
        paint_shape(img, SP([(cx, cy), (cx + math.cos(a0) * r, cy + math.sin(a0) * r), (cx + math.cos((a0 + a1) / 2) * r * 1.02,
                    cy + math.sin((a0 + a1) / 2) * r * 1.02), (cx + math.cos(a1) * r, cy + math.sin(a1) * r)]), col, seed + 10 + k,
                    outline=(60, 30, 24), ow=0.6, wob=0.3, tex=0.25, light=(0.3, -1, 0.6))
    soft_blob(img, S(cx), S(cy), S(2), S(2), "#2a2420", 255, 0.2 * SS)
    return finish(grain(img, 3, seed), w, h)


def papers(seed=2131):
    """A bundle of newspapers tied with string, a few folded on top (32x32)."""
    w = h = 32
    img = new(w, h)
    soft_blob(img, S(17), S(18), S(12), S(9), "#000000", 70, 1.5 * SS)
    paint_shape(img, SP(rrect_pts(5, 8, 27, 25, 1)), "#d8d2c0", seed, outline=OUT, ow=0.8, wob=0.3, tex=0.4, light=(0.3, -1, 0.6))
    for y in range(11, 24, 3):
        line(img, [(S(7), S(y)), (S(25), S(y + 0.5))], "#7a7468", 0.5 * SS, 160)
    paint_shape(img, SP([(9, 6), (25, 7), (24, 16), (8, 15)]), "#e6e0cc", seed + 1, outline=OUT, ow=0.7, wob=0.4, tex=0.35)
    line(img, [(S(11), S(9)), (S(22), S(9.5))], "#2a2420", 1.2 * SS, 230)  # the masthead
    line(img, [(S(16), S(5)), (S(16), S(27))], "#8a6a40", 0.7 * SS, 230)  # the string
    return finish(grain(img, 3, seed), w, h)


def accordion(seed=2141):
    """A street musician's accordion seen from above, bellows half open (32x24)."""
    w, h = 32, 24
    img = new(w, h)
    soft_blob(img, S(16), S(13), S(13), S(8), "#000000", 60, 1.2 * SS)
    paint_shape(img, SP(rrect_pts(3, 5, 10, 19, 1.5)), "#7a1c1c", seed, outline=OUT, ow=0.8, wob=0.2, tex=0.3, light=(0.3, -1, 0.6))
    paint_shape(img, SP(rrect_pts(22, 5, 29, 19, 1.5)), "#7a1c1c", seed + 1, outline=OUT, ow=0.8, wob=0.2, tex=0.3, light=(0.3, -1, 0.6))
    paint_shape(img, SP(rrect_pts(10, 6, 22, 18, 0.5)), "#1c1a1c", seed + 2, outline=OUT, ow=0.6, wob=0.2, tex=0.2)
    for x in range(11, 22, 2):
        line(img, [(S(x), S(6.5)), (S(x), S(17.5))], "#c8b890", 0.5 * SS, 150)
    for k in range(5):  # the buttons
        soft_blob(img, S(6.5), S(7.5 + k * 2.4), S(0.8), S(0.8), "#ece4d0", 255, 0.1 * SS)
    return finish(grain(img, 3, seed), w, h)


ASSETS = {
    "critters/rat": rat,
    "critters/pigeon": pigeon,
    "props/food_cart": food_cart,
    "props/papers": papers,
    "props/accordion": accordion,
}
