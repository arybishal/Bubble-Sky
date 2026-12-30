#!/usr/bin/env python3
"""Cut AI PLAY/LEVEL/digit word art from green chroma to transparent PNGs.
Raw AI generations live outside the repo; outputs replace word_*_3d assets.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

RAW = Path.home() / "workspace/bubble-sky/mockup/play-word-v2-raw"
OUT = Path(__file__).resolve().parent.parent / "assets/art/home"
PLAY_RAW = RAW / "media-generation-create-one-premium-mobile-game-0-631c54ff-9c50-48a6-ad23-bff12cb940e8.webp"
LEVEL_RAW = RAW / "media-generation-create-one-premium-mobile-game-0-e8a88f63-ac48-4ad3-a01a-cb7bb31478c6.webp"
DIGITS_RAW = RAW / "media-generation-create-a-sprite-sheet-of-the-t-0-4f0a52fa-b4f5-47aa-9183-7163184b867b.webp"


def chroma(path: Path) -> Image.Image:
    im = Image.open(path).convert("RGB")
    a = np.asarray(im).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dom = g - np.maximum(r, b)  # green dominance
    # alpha: fully keyed at dom>=90, opaque at dom<=18, feather between
    alpha = np.clip((90 - dom) / 72.0, 0, 1)
    alpha = (alpha * 255).astype(np.uint8)
    # despill: cap green at max(r,b)+12 on semi/edge pixels
    spill = dom > 12
    g2 = np.where(spill, np.minimum(g, np.maximum(r, b) + 12), g)
    out = np.dstack([r, g2, b]).astype(np.uint8)
    img = Image.fromarray(out, "RGB").convert("RGBA")
    img.putalpha(Image.fromarray(alpha, "L").filter(ImageFilter.GaussianBlur(0.6)))
    return img


def trim(img: Image.Image, pad: int = 14) -> Image.Image:
    bbox = img.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    x0, y0, x1, y1 = bbox
    return img.crop((max(0, x0 - pad), max(0, y0 - pad),
                     min(img.width, x1 + pad), min(img.height, y1 + pad)))


def save(img: Image.Image, name: str, max_w: int) -> None:
    if img.width > max_w:
        img = img.resize((max_w, round(img.height * max_w / img.width)),
                         Image.LANCZOS)
    img.save(OUT / name)
    print(name, img.size)


def main() -> None:
    save(trim(chroma(PLAY_RAW)), "word_play_3d.png", 1400)
    save(trim(chroma(LEVEL_RAW)), "word_level_3d.png", 1200)
    sheet = chroma(DIGITS_RAW)
    alpha = np.asarray(sheet.getchannel("A")) > 24
    col = alpha.any(axis=0)
    # find column runs (digits), merging runs closer than 8px
    runs, start = [], None
    for x, v in enumerate(col):
        if v and start is None:
            start = x
        if not v and start is not None:
            runs.append([start, x]); start = None
    if start is not None:
        runs.append([start, len(col)])
    merged = []
    for run in runs:
        if merged and run[0] - merged[-1][1] < 8:
            merged[-1][1] = run[1]
        else:
            merged.append(run)
    merged = [r for r in merged if r[1] - r[0] > 30]
    if len(merged) != 10:
        # Digit outlines touch: split at alpha column-sum minima
        # near each expected tenth of the sheet width.
        colsum = alpha.sum(axis=0).astype(float)
        smooth = np.convolve(colsum, np.ones(15) / 15, mode="same")
        bounds = [0]
        for k in range(1, 10):
            c = round(k * sheet.width / 10)
            lo, hi = max(0, c - 80), min(sheet.width, c + 80)
            bounds.append(lo + int(np.argmin(smooth[lo:hi])))
        bounds.append(sheet.width)
        merged = [[bounds[i], bounds[i + 1]] for i in range(10)]
    print("digit runs", len(merged), merged)
    # common vertical band so all digits share baseline/height
    rows = np.where(alpha.any(axis=1))[0]
    y0, y1 = int(rows.min()), int(rows.max()) + 1
    for i, (x0, x1) in enumerate(merged):
        digit = sheet.crop((max(0, x0 - 2), max(0, y0 - 10),
                            min(sheet.width, x1 + 2),
                            min(sheet.height, y1 + 10)))
        # Drop neighbour slivers from the split: keep largest blob.
        from scipy import ndimage
        mask = np.asarray(digit.getchannel("A")) > 24
        lab, n = ndimage.label(mask)
        if n > 1:
            sizes = ndimage.sum(mask, lab, range(1, n + 1))
            keep = lab == (int(np.argmax(sizes)) + 1)
            arr = np.asarray(digit).copy()
            arr[..., 3] = np.where(keep, arr[..., 3], 0)
            digit = Image.fromarray(arr, "RGBA")
        save(digit, f"word_digit_{i}.png", 320)


if __name__ == "__main__":
    main()
