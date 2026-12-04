"""Character pilot: turns the baker's raw renders into the game's sheets.

    python3 tools/character_baker/paint.py <raw_dir> <out_dir>

Each raw sheet (256 px cells) is brought down to 128 px cells and given the look of the
game's painted cars: a soft dark outline, colour gently broken up like brushwork, a touch
more saturation. Writes <out_dir>/template_pilot_<who>.png and template_pilot_<who>_flat.png.
"""
import sys
import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

WHO = ["mercer", "man", "cop", "woman"]
OUTLINE = (24, 17, 14)


def paint(src: Image.Image) -> Image.Image:
    w, h = src.size
    img = src.resize((w // 2, h // 2), Image.LANCZOS)
    a = np.asarray(img).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3:4] / 255.0
    # brushwork: a low-frequency mottle of light and dark, a little warm/cool drift
    rng = np.random.default_rng(1932)
    noise = rng.normal(0.0, 1.0, (h // 8 + 2, w // 8 + 2)).astype(np.float32)
    mottle = np.asarray(Image.fromarray(((noise * 40) + 128).clip(0, 255).astype(np.uint8)).resize(
        (w // 2, h // 2), Image.BICUBIC)).astype(np.float32) / 128.0 - 1.0
    rgb = rgb * (1.0 + mottle[..., None] * 0.07)
    rgb[..., 0] += mottle * 3.0
    rgb[..., 2] -= mottle * 3.0
    # un-premultiply the dark fringe Godot leaves at the edges
    out = np.concatenate([rgb.clip(0, 255), alpha * 255.0], axis=-1).astype(np.uint8)
    fig = Image.fromarray(out, "RGBA")
    fig = ImageEnhance.Color(fig).enhance(1.12)
    # the outline: the figure's silhouette grown by a pixel, softened, drawn underneath
    sil = fig.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    grown = sil.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
    line = Image.new("RGBA", fig.size, OUTLINE + (0,))
    line.putalpha(grown.point(lambda v: int(v * 0.92)))
    line.alpha_composite(fig)
    return line


def main() -> None:
    raw, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    for who in WHO:
        for suffix in ("", "_flat"):
            src = Image.open(os.path.join(raw, f"raw_{who}{suffix}.png")).convert("RGBA")
            paint(src).save(os.path.join(out, f"template_pilot_{who}{suffix}.png"), optimize=True)
            print("painted", who + suffix)


if __name__ == "__main__":
    main()
