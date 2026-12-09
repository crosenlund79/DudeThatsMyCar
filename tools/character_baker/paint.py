"""Chicago's people: turns the baker's raw renders into the game's sheets.

    python3 tools/character_baker/paint.py <raw_dir> <out_dir> [--measure]

Each raw sheet (256 px cells, from bake.gd) gets the finish of the game's painted cars and is
brought down to the game's sheets:
- an outline worked out at the render's own resolution, so it lands about half a pixel wide
  in the sheet: soft, and toned from the figure's own colours (a navy coat gets a dark navy
  edge, a pale one a brown-grey one), never a black cartoon border;
- the silhouette's inner edge a touch darker, as a brush would leave it;
- a low, slow mottle of light and dark with a little warm/cool drift (brushwork), a little more
  colour;
- halved to 128 px cells (premultiplied, so no dark fringe), then each cell cropped to CROP.

Writes <out_dir>/template_<id>.png, template_<id>_aim.png, template_<id>_tommy.png and
template_<id>_down.png. --measure prints how far the figures reach in the cells instead.
"""
import sys
import os
import glob
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

RAW = 256
CELL = 128
# Each kind's cells cropped from the 128 px cell: (x0, y0, width, height). The feet stand at
# (64, 64 + 0.35 / 2.5 * 128) = (64, 81.9) of the uncropped cell (bake.gd FEET_DROP). The gun held
# out reaches further down the cell the nearer straight down the camera looks: the armed crops
# start at 14 so 10 to 20 degrees all fit.
CROP = {"": (24, 30, 80, 90), "aim": (16, 14, 96, 100), "tommy": (16, 14, 96, 100), "down": (0, 0, 128, 128)}
EDGE = np.array([34.0, 26.0, 22.0])


def finish(src: Image.Image, seed: int) -> Image.Image:
    a = np.asarray(src).astype(np.float32)
    rgb, alpha = a[..., :3], a[..., 3] / 255.0
    h, w = alpha.shape
    # un-premultiply what the renderer left at the edges
    safe = np.maximum(alpha, 1e-3)[..., None]
    rgb = np.where(alpha[..., None] > 0.0, np.clip(rgb / np.where(alpha[..., None] < 1.0, safe, 1.0), 0, 255), rgb)
    # the inner edge: a pixel or two inside the silhouette, a little darker
    sil = Image.fromarray((alpha * 255).astype(np.uint8))
    inner = np.asarray(sil.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.0))).astype(np.float32) / 255.0
    rgb = rgb * (0.84 + 0.16 * inner[..., None])
    # brushwork: a slow mottle of light and dark, a little warm/cool drift
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, (h // 16 + 2, w // 16 + 2)).astype(np.float32)
    mottle = np.asarray(Image.fromarray(((noise * 40) + 128).clip(0, 255).astype(np.uint8)).resize(
        (w, h), Image.BICUBIC)).astype(np.float32) / 128.0 - 1.0
    rgb = rgb * (1.0 + mottle[..., None] * 0.06)
    rgb[..., 0] += mottle * 3.0
    rgb[..., 2] -= mottle * 3.0
    rgb = rgb.clip(0, 255)
    # the outline: one render pixel (half a sheet pixel) round the silhouette, softened, in the
    # figure's own colour darkened - spread outwards from the edge by a blur of the colour
    hard = (alpha > 0.25).astype(np.float32)
    grown = np.asarray(Image.fromarray((hard * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))
                       .filter(ImageFilter.GaussianBlur(0.9))).astype(np.float32) / 255.0
    pre = rgb * alpha[..., None]
    blur_rgb = np.stack([np.asarray(Image.fromarray(pre[..., i].astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0)))
                         for i in range(3)], -1).astype(np.float32)
    blur_a = np.asarray(Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0))).astype(np.float32) / 255.0
    local = blur_rgb / np.maximum(blur_a, 1e-3)[..., None]
    edge = local * 0.32 + EDGE * 0.68
    edge_a = grown * 0.78
    # the figure over its outline (straight alpha "over")
    out_a = alpha + edge_a * (1.0 - alpha)
    out_rgb = (rgb * alpha[..., None] + edge * (edge_a * (1.0 - alpha))[..., None]) / np.maximum(out_a, 1e-3)[..., None]
    out = np.concatenate([out_rgb.clip(0, 255), (out_a * 255.0)[..., None]], -1).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    return ImageEnhance.Color(img).enhance(1.1)


def halve(img: Image.Image) -> Image.Image:
    return img.convert("RGBa").resize((img.width // 2, img.height // 2), Image.LANCZOS).convert("RGBA")


def crop_cells(img: Image.Image, kind: str) -> Image.Image:
    x0, y0, cw, ch = CROP[kind]
    cols, rows = img.width // CELL, img.height // CELL
    out = Image.new("RGBA", (cols * cw, rows * ch), (0, 0, 0, 0))
    for r in range(rows):
        for c in range(cols):
            cell = img.crop((c * CELL + x0, r * CELL + y0, c * CELL + x0 + cw, r * CELL + y0 + ch))
            out.paste(cell, (c * cw, r * ch))
    return out


def kind_of(path: str) -> tuple:
    name = os.path.basename(path)[4:-4]  # raw_<id>[_kind]
    for k in ("aim", "tommy", "down"):
        if name.endswith("_" + k):
            return name[: -len(k) - 1], k
    return name, ""


def measure(raw: str) -> None:
    reach = {}
    for path in sorted(glob.glob(os.path.join(raw, "raw_*.png"))):
        who, kind = kind_of(path)
        a = np.asarray(Image.open(path).convert("RGBA"))[..., 3]
        cols, rows = a.shape[1] // RAW, a.shape[0] // RAW
        for r in range(rows):
            for c in range(cols):
                ys, xs = np.nonzero(a[r * RAW:(r + 1) * RAW, c * RAW:(c + 1) * RAW] > 8)
                if len(ys) == 0:
                    continue
                b = reach.setdefault(kind, [999, 999, -1, -1, ""])
                b[0], b[1] = min(b[0], xs.min() / 2), min(b[1], ys.min() / 2)
                b[2], b[3] = max(b[2], xs.max() / 2), max(b[3], ys.max() / 2)
    for kind, b in reach.items():
        x0, y0, cw, ch = CROP[kind]
        ok = b[0] >= x0 + 1 and b[1] >= y0 + 1 and b[2] <= x0 + cw - 2 and b[3] <= y0 + ch - 2
        print(f"{kind or 'base':6} x {b[0]:.0f}-{b[2]:.0f} y {b[1]:.0f}-{b[3]:.0f}  crop {CROP[kind]}  {'fits' if ok else 'CLIPPED'}")


def main() -> None:
    raw, out = sys.argv[1], sys.argv[2]
    if "--measure" in sys.argv:
        measure(raw)
        return
    os.makedirs(out, exist_ok=True)
    for path in sorted(glob.glob(os.path.join(raw, "raw_*.png"))):
        who, kind = kind_of(path)
        src = Image.open(path).convert("RGBA")
        sheet = crop_cells(halve(finish(src, 1932 + len(who))), kind)
        name = f"template_{who}{'_' + kind if kind else ''}.png"
        sheet.save(os.path.join(out, name), optimize=True)
        print("painted", name, sheet.size)


if __name__ == "__main__":
    main()
