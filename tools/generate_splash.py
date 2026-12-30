#!/usr/bin/env python3
"""Generate assets/art/splash_logo.png (v1.0.4 splash branding).

Composites the real Bubble Sky title art with glossy bubble
textures, sparkles and a Fredoka tagline pill on transparency,
so the boot splash (sky-blue bg_color) and the animated splash
scene share one logo. Run from the project root:

    python3 tools/generate_splash.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "art" / "splash_logo.png"
SIZE = 1200

# (colour, centre_x, centre_y, diameter, behind_title)
BUBBLES = [
    ("purple", 150, 300, 250, True),
    ("green", 1055, 265, 265, True),
    ("orange", 120, 760, 215, True),
    ("blue", 1075, 745, 235, True),
    ("red", 300, 140, 165, True),
    ("yellow", 905, 120, 175, True),
    ("blue", 160, 555, 120, False),
    ("yellow", 1000, 505, 140, False),
    ("green", 330, 905, 150, False),
    ("red", 875, 915, 155, False),
    ("purple", 600, 985, 110, False),
]
SPARKLES = [(200, 390, 42), (955, 400, 52), (420, 105, 36),
            (790, 955, 40), (130, 955, 34), (1070, 950, 36)]


def bubble(colour: str, diameter: int) -> Image.Image:
    path = ROOT / "assets" / "art" / "bubbles" / f"bubble_{colour}.png"
    return Image.open(path).convert("RGBA").resize(
        (diameter, diameter), Image.LANCZOS)


def sparkle(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int) -> None:
    w = max(4, r // 5)
    draw.polygon([(cx, cy - r), (cx + w, cy - w), (cx + r, cy),
                  (cx + w, cy + w), (cx, cy + r), (cx - w, cy + w),
                  (cx - r, cy), (cx - w, cy - w)],
                 fill=(255, 255, 255, 235))


def main() -> None:
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))

    for colour, cx, cy, d, behind in BUBBLES:
        if behind:
            canvas.alpha_composite(
                bubble(colour, d), (cx - d // 2, cy - d // 2))

    # Soft drop shadow from the title silhouette, then the title.
    title = Image.open(
        ROOT / "assets" / "art" / "home" / "title.png").convert("RGBA")
    title = title.resize((920, 552), Image.LANCZOS)
    shadow = Image.new("RGBA", title.size, (4, 42, 110, 0))
    shadow.putalpha(title.split()[3].point(lambda a: a * 130 // 255))
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    canvas.alpha_composite(shadow, (140, 318))
    canvas.alpha_composite(title, (140, 300))

    for colour, cx, cy, d, behind in BUBBLES:
        if not behind:
            canvas.alpha_composite(
                bubble(colour, d), (cx - d // 2, cy - d // 2))

    draw = ImageDraw.Draw(canvas)
    for cx, cy, r in SPARKLES:
        sparkle(draw, cx, cy, r)

    # Tagline pill in Fredoka, matching the in-game display font.
    font_path = ROOT / "assets" / "fonts" / "Fredoka.ttf"
    font = ImageFont.truetype(str(font_path), 62)
    try:
        font.set_variation_by_axes([650])
    except Exception:
        pass
    text = "AIM  -  POP  -  WIN!"
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    pill_w, pill_h = tw + 110, th + 58
    x0, y0 = (SIZE - pill_w) // 2, 1020
    draw.rounded_rectangle(
        [x0, y0 + 10, x0 + pill_w, y0 + pill_h + 10], radius=pill_h // 2,
        fill=(5, 74, 160, 255))
    draw.rounded_rectangle(
        [x0, y0, x0 + pill_w, y0 + pill_h], radius=pill_h // 2,
        fill=(18, 120, 235, 255), outline=(255, 255, 255, 255), width=6)
    draw.text(((SIZE - tw) // 2 - bbox[0], y0 + (pill_h - th) // 2 - bbox[1]),
              text, font=font, fill=(255, 255, 255, 255))

    canvas.save(OUT)
    print(f"wrote {OUT} {canvas.size}")


if __name__ == "__main__":
    main()
