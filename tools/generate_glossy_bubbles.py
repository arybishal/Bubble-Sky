#!/usr/bin/env python3
"""Glossy saturated bubble art (v1.0.9, owner reference):
deep colour edge, bright body, strong white highlight,
bottom bounce light. Original procedural art, same gloss
recipe for every colour."""
from PIL import Image, ImageDraw, ImageFilter
import math, os

SIZE = 256
COLORS = {
    "red":    ((255, 92, 92),   (232, 24, 38),   (140, 8, 24)),
    "blue":   ((96, 186, 255),  (16, 104, 232),  (6, 48, 140)),
    "green":  ((130, 245, 140), (24, 196, 74),   (8, 110, 40)),
    "yellow": ((255, 240, 130), (250, 196, 16),  (176, 118, 4)),
    "purple": ((216, 150, 255), (146, 58, 232),  (82, 24, 150)),
    "orange": ((255, 196, 110), (248, 122, 16),  (168, 66, 4)),
}

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def make(name, light, base, deep):
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    px = img.load()
    cx = cy = SIZE / 2
    r = SIZE / 2 - 4
    hx, hy = cx - r * 0.38, cy - r * 0.42  # highlight centre
    for y in range(SIZE):
        for x in range(SIZE):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d > r:
                continue
            # Body: light near highlight -> base -> deep rim.
            hd = math.hypot(x - hx, y - hy) / (r * 1.55)
            if hd < 0.55:
                col = lerp(light, base, hd / 0.55)
            else:
                col = lerp(base, deep, min(1.0, (hd - 0.55) / 0.75))
            # Bottom bounce light.
            bounce = max(0.0, (dy / r - 0.45)) * 0.35
            col = lerp(col, light, min(0.4, bounce))
            # Rim darkening for a crisp edge.
            if d > r - 7:
                col = lerp(col, deep, (d - (r - 7)) / 7 * 0.8)
            alpha = 255 if d < r - 1.5 else int(255 * (r - d) / 1.5)
            px[x, y] = col + (alpha,)
    # Specular highlight: soft white ellipse + hot core.
    hi = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(hi)
    d.ellipse([hx - 34, hy - 22, hx + 34, hy + 22],
              fill=(255, 255, 255, 200))
    hi = hi.filter(ImageFilter.GaussianBlur(10))
    img.alpha_composite(hi)
    d = ImageDraw.Draw(img)
    d.ellipse([hx - 15, hy - 10, hx + 15, hy + 10],
              fill=(255, 255, 255, 235))
    out = os.path.join(os.path.dirname(__file__), "..",
                       "assets", "art", "bubbles",
                       f"bubble_{name}.png")
    img.save(os.path.normpath(out))
    print("wrote", os.path.normpath(out))

if __name__ == "__main__":
    for name, (light, base, deep) in COLORS.items():
        make(name, light, base, deep)
