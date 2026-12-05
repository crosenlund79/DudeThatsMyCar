#!/usr/bin/env python3
"""Character pilot, scale and coherence: comparison sheets from tests/support/pilot_scale_shots.gd.

    python3 tools/character_baker/scale_sheets.py <shots_dir> docs/screenshots/character_pilot/scale

Each scene's six variants are cropped 1:1 around Danny (640 x 540 px of a 1920 x 1080 frame,
the game's own scale at 1080p) and laid out three by two with a caption, so every tile has the
same camera, hour and weather. The A variant's whole frame is kept as well. JPEG, quality 85.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

SCENES = [
    ("1_car", "Beside a car (his sedan at the kerb)"),
    ("2_pavement", "Along a pavement (lamp, mailbox, hydrant)"),
    ("3_door", "At a street door (the vet's, Pruitt Street)"),
    ("4_bar", "Inside: the bar, stools, tables"),
    ("5_stairs", "Inside: the Bohemia's stairs and front desk"),
    ("6_corridor", "Inside: the Bohemia's upstairs corridor"),
]
VARIANTS = [
    ("A", "A  100 % people, world as it is"),
    ("B", "B  90 % people"),
    ("C", "C  world 110 % (100 % people)"),
    ("D", "D  world 115 % (100 % people)"),
    ("E", "E  100 %, tilted 20 deg (diagnostic)"),
    ("P", "Today: the painted people"),
]
TILE = (640, 540)
CAPTION = 34


def font(size, bold=False):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else
                 "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def main():
    shots, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    f_tile, f_head = font(20, True), font(24, True)
    for scene, title in SCENES:
        frames = {v: os.path.join(shots, f"{scene}_{v}.png") for v, _ in VARIANTS}
        if not all(os.path.exists(p) for p in frames.values()):
            print("missing", scene)
            continue
        head = 44
        sheet = Image.new("RGB", (TILE[0] * 3, head + (TILE[1] + CAPTION) * 2), (18, 16, 14))
        draw = ImageDraw.Draw(sheet)
        draw.text((14, 9), title + "  -  same camera, midnight, clear, 1:1 at 1080p", font=f_head, fill=(240, 225, 190))
        for i, (v, label) in enumerate(VARIANTS):
            im = Image.open(frames[v]).convert("RGB")
            w, h = im.size
            box = ((w - TILE[0]) // 2, (h - TILE[1]) // 2, (w + TILE[0]) // 2, (h + TILE[1]) // 2)
            x = (i % 3) * TILE[0]
            y = head + (i // 3) * (TILE[1] + CAPTION)
            draw.rectangle((x, y, x + TILE[0] - 1, y + CAPTION - 1), fill=(36, 30, 24))
            draw.text((x + 10, y + 6), label, font=f_tile, fill=(250, 236, 200) if v != "P" else (190, 205, 230))
            sheet.paste(im.crop(box), (x, y + CAPTION))
            draw.line((x, y, x, y + CAPTION + TILE[1]), fill=(18, 16, 14), width=3)
        sheet.save(os.path.join(out, f"{scene}.jpg"), quality=85)
        Image.open(frames["A"]).convert("RGB").save(os.path.join(out, f"{scene}_A_full.jpg"), quality=82)
        print("sheet", scene)


if __name__ == "__main__":
    main()
