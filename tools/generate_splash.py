#!/usr/bin/env python3
"""Generate assets/art/splash_logo.png (v1.0.5 simple splash).

ONE clean composed logo: the real Bubble Sky 3D title art with
a soft drop shadow on transparency. No bubble cluster, no
sparkles, no tagline pill (owner order: opening was too much).
Boot splash (sky-blue bg_color) and the splash scene share it.
Run from the project root:

    python3 tools/generate_splash.py
"""
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "art" / "splash_logo.png"
SIZE = 1200
TITLE_W = 1080


def main() -> None:
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    title = Image.open(
        ROOT / "assets" / "art" / "home" / "title.png").convert("RGBA")
    title = title.resize(
        (TITLE_W, round(title.height * TITLE_W / title.width)),
        Image.LANCZOS)
    x = (SIZE - title.width) // 2
    y = (SIZE - title.height) // 2

    shadow = Image.new("RGBA", title.size, (4, 42, 110, 0))
    shadow.putalpha(title.getchannel("A").point(lambda a: a * 110 // 255))
    shadow = shadow.filter(ImageFilter.GaussianBlur(14))
    canvas.alpha_composite(shadow, (x, y + 18))
    canvas.alpha_composite(title, (x, y))
    canvas.save(OUT)
    print("wrote", OUT, canvas.size)


if __name__ == "__main__":
    main()
