#!/usr/bin/env python3
"""Original procedural art for Bubble Sky (task 2.1).

Generates glossy symbol bubbles, the sky background, launcher base and
app icon with PIL. All artwork is original code-drawn shapes; no
external assets. Run from the project root: python3 tools/generate_art.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SS = 4  # supersampling factor for bubbles / launcher / icon

BUBBLES = [
    ("red", (240, 68, 79), "heart"),      # #F0444F
    ("blue", (47, 128, 237), "drop"),     # #2F80ED
    ("green", (39, 174, 96), "leaf"),     # #27AE60
    ("yellow", (242, 201, 76), "star"),   # #F2C94C
    ("purple", (155, 81, 224), "moon"),   # #9B51E0
    ("orange", (242, 153, 74), "sun"),    # #F2994A
]


def shade(color, factor):
    return tuple(max(0, min(255, int(c * factor))) for c in color)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# ---------------------------------------------------------------- symbols
def draw_symbol(d, kind, cx, cy, r, fill):
    """White symbol centred at (cx, cy), roughly radius r."""
    if kind == "heart":
        pts = []
        for i in range(81):
            t = math.pi * 2 * i / 80
            x = 16 * math.sin(t) ** 3
            y = (13 * math.cos(t) - 5 * math.cos(2 * t)
                 - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((cx + x / 17.0 * r, cy - y / 17.0 * r))
        d.polygon(pts, fill=fill)
    elif kind == "drop":
        pts = []
        for i in range(81):
            t = math.pi * 2 * i / 80
            # Teardrop: narrow at top, round at bottom.
            x = math.sin(t) * (0.72 - 0.28 * math.cos(t))
            y = -math.cos(t)
            pts.append((cx + x * r * 0.82, cy + y * r))
        d.polygon(pts, fill=fill)
    elif kind == "leaf":
        # Two quadratic arcs meeting at tip and base, tilted.
        pts = []
        for i in range(41):
            t = i / 40
            x = -r + 2 * r * t
            y = r - 2 * r * t - math.sin(t * math.pi) * r * 0.85
            pts.append((cx + x * 0.8, cy + y * 0.8))
        for i in range(40, -1, -1):
            t = i / 40
            x = -r + 2 * r * t
            y = r - 2 * r * t + math.sin(t * math.pi) * r * 0.30
            pts.append((cx + x * 0.8, cy + y * 0.8))
        d.polygon(pts, fill=fill)
        # Vein cut in bubble colour is drawn by caller via overlay;
        # here a stem line in fill colour extends the leaf.
        d.line([(cx - r * 0.8, cy + r * 0.8),
                (cx - r * 1.02, cy + r * 1.02)],
               fill=fill, width=max(2, int(r * 0.14)))
    elif kind == "star":
        pts = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            rad = r if i % 2 == 0 else r * 0.46
            pts.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
        d.polygon(pts, fill=fill)
    elif kind == "moon":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
        # Caller punches the crescent with the bubble colour overlay.
    elif kind == "sun":
        for i in range(8):
            ang = i * math.pi / 4
            x1, y1 = cx + r * 0.62 * math.cos(ang), cy + r * 0.62 * math.sin(ang)
            x2, y2 = cx + r * 1.0 * math.cos(ang), cy + r * 1.0 * math.sin(ang)
            d.line([(x1, y1), (x2, y2)], fill=fill,
                   width=max(2, int(r * 0.30)))
        d.ellipse([cx - r * 0.55, cy - r * 0.55,
                   cx + r * 0.55, cy + r * 0.55], fill=fill)


def make_bubble(color, symbol, size=192):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    cx = cy = s / 2
    radius = s / 2 - 3 * SS
    # Radial glossy gradient: light offset upper-left, deep rim.
    grad = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    px = grad.load()
    light = mix(color, (255, 255, 255), 0.55)
    dark = shade(color, 0.62)
    lx, ly = cx - radius * 0.38, cy - radius * 0.42
    for y in range(s):
        for x in range(s):
            dx, dy = x - cx, y - cy
            dist = math.hypot(dx, dy)
            if dist > radius:
                continue
            t = min(1.0, math.hypot(x - lx, y - ly) / (radius * 1.9))
            if t < 0.45:
                c = mix(light, color, t / 0.45)
            else:
                c = mix(color, dark, (t - 0.45) / 0.55)
            # Rim darkening near the edge.
            edge = dist / radius
            if edge > 0.88:
                c = mix(c, shade(color, 0.5), (edge - 0.88) / 0.12 * 0.8)
            px[x, y] = c + (255,)
    img.alpha_composite(grad)
    d = ImageDraw.Draw(img, "RGBA")
    # Bottom inner glow (reflected light).
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([cx - radius * 0.62, cy + radius * 0.30,
                cx + radius * 0.62, cy + radius * 0.98],
               fill=(255, 255, 255, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(10 * SS))
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius], fill=255)
    img.paste(Image.alpha_composite(img, glow), (0, 0), mask)
    d = ImageDraw.Draw(img, "RGBA")
    # Symbol with soft shadow for contrast on every colour.
    sr = radius * 0.46
    draw_symbol(d, symbol, cx, cy + 3 * SS, sr, (0, 0, 0, 55))
    draw_symbol(d, symbol, cx, cy, sr, (255, 255, 255, 242))
    if symbol == "moon":
        # Punch crescent: overlay bubble-toned circle.
        ox, oy = cx + sr * 0.48, cy - sr * 0.30
        d.ellipse([ox - sr * 0.82, oy - sr * 0.82,
                   ox + sr * 0.82, oy + sr * 0.82],
                  fill=shade(color, 0.92) + (255,))
    if symbol == "leaf":
        d.line([(cx - sr * 0.62, cy + sr * 0.62),
                (cx + sr * 0.62, cy - sr * 0.62)],
               fill=shade(color, 0.85) + (200,), width=max(2, int(3 * SS)))
    # Gloss highlight.
    hl = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.ellipse([cx - radius * 0.68, cy - radius * 0.80,
                cx - radius * 0.05, cy - radius * 0.34],
               fill=(255, 255, 255, 165))
    hd.ellipse([cx + radius * 0.34, cy - radius * 0.66,
                cx + radius * 0.52, cy - radius * 0.48],
               fill=(255, 255, 255, 110))
    hl = hl.filter(ImageFilter.GaussianBlur(4 * SS))
    img.paste(Image.alpha_composite(img, hl), (0, 0), mask)
    # Crisp rim.
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
              outline=shade(color, 0.45) + (160,), width=2 * SS)
    return img.resize((size, size), Image.LANCZOS)


# ---------------------------------------------------------------- background
def make_background(w=1080, h=1920):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img, "RGBA")
    top, mid, bot = (86, 178, 240), (143, 213, 249), (205, 240, 253)
    for y in range(h):
        t = y / h
        c = mix(top, mid, t / 0.55) if t < 0.55 else mix(mid, bot, (t - 0.55) / 0.45)
        d.line([(0, y), (w, y)], fill=c)
    # Soft sun glow top-right.
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([w - 430, -260, w + 190, 360], fill=(255, 244, 190, 120))
    img.paste(Image.alpha_composite(img.convert("RGBA"),
              glow.filter(ImageFilter.GaussianBlur(90))), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(20261229)

    def cloud(cx, cy, scale, alpha):
        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for dx, dy, r in [(-90, 10, 62), (-30, -22, 82), (45, -14, 74),
                          (105, 12, 56), (0, 22, 88)]:
            ld.ellipse([cx + (dx - r) * scale, cy + (dy - r * 0.62) * scale,
                        cx + (dx + r) * scale, cy + (dy + r * 0.62) * scale],
                       fill=(255, 255, 255, alpha))
        return layer.filter(ImageFilter.GaussianBlur(6))

    for cx, cy, sc, al in [(150, 330, 1.0, 120), (930, 520, 0.85, 105),
                           (90, 900, 0.8, 80), (990, 1120, 0.95, 85),
                           (180, 1420, 0.7, 65), (920, 1560, 0.75, 60),
                           (540, 250, 0.6, 55)]:
        img.paste(Image.alpha_composite(img.convert("RGBA"),
                  cloud(cx, cy, sc, al)), (0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    # Distant festival balloons near the edges, kept subtle.
    balloon_cols = [(240, 68, 79), (242, 201, 76), (155, 81, 224),
                    (47, 128, 237), (242, 153, 74), (39, 174, 96)]
    for i, (bx, by, br) in enumerate([(70, 620, 34), (1015, 760, 40),
                                      (55, 1180, 28), (1030, 1330, 30),
                                      (120, 1650, 24), (975, 290, 26)]):
        c = balloon_cols[i % len(balloon_cols)]
        d.ellipse([bx - br, by - br * 1.15, bx + br, by + br * 1.15],
                  fill=c + (105,))
        d.ellipse([bx - br * 0.55, by - br * 0.85,
                   bx - br * 0.05, by - br * 0.35],
                  fill=(255, 255, 255, 90))
        d.polygon([(bx - 6, by + br * 1.15), (bx + 6, by + br * 1.15),
                   (bx, by + br * 1.32)], fill=shade(c, 0.7) + (105,))
        pts = [(bx + math.sin(t / 22.0) * 7, by + br * 1.32 + t)
               for t in range(0, 90, 6)]
        d.line(pts, fill=(90, 110, 140, 90), width=2)
    # Bunting strings across the top corners.
    for x0, x1, sag in [(-20, 430, 95), (650, 1100, 95)]:
        pts = []
        for i in range(41):
            t = i / 40
            x = x0 + (x1 - x0) * t
            y = 6 + sag * 4 * t * (1 - t)
            pts.append((x, y))
        d.line(pts, fill=(255, 255, 255, 150), width=3)
        for i in range(1, 8):
            t = i / 8
            x = x0 + (x1 - x0) * t
            y = 6 + sag * 4 * t * (1 - t)
            c = balloon_cols[(i + (0 if x0 < 0 else 3)) % len(balloon_cols)]
            d.polygon([(x - 21, y), (x + 21, y), (x, y + 44)],
                      fill=c + (165,))
    # Gentle cloud bank along the bottom.
    bank = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bank)
    for cx in range(-60, w + 80, 130):
        r = rng.randint(85, 135)
        bd.ellipse([cx - r, h - r - 26, cx + r, h + r], fill=(255, 255, 255, 150))
    img.paste(Image.alpha_composite(img.convert("RGBA"),
              bank.filter(ImageFilter.GaussianBlur(10))), (0, 0))
    return img


# ---------------------------------------------------------------- launcher
def make_launcher(w=360, h=240):
    s_w, s_h = w * SS, h * SS
    img = Image.new("RGBA", (s_w, s_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    cx, base_y = s_w / 2, s_h * 0.52
    ring_r = 66 * SS
    # Cloud puff base (drawn first, ring nest sits on top of it).
    for dx, dy, r in [(-105, 52, 58), (-48, 30, 72), (20, 22, 78),
                      (88, 40, 64), (128, 60, 46), (-140, 68, 42)]:
        x, y = cx + dx * SS, base_y + dy * SS
        d.ellipse([x - r * SS, y - r * 0.66 * SS,
                   x + r * SS, y + r * 0.66 * SS],
                  fill=(255, 255, 255, 255))
    # Soft blue shading under the cloud.
    shade_layer = Image.new("RGBA", (s_w, s_h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade_layer)
    sd.ellipse([cx - 150 * SS, base_y + 62 * SS,
                cx + 150 * SS, base_y + 112 * SS], fill=(140, 190, 235, 110))
    img.alpha_composite(shade_layer.filter(ImageFilter.GaussianBlur(8 * SS)))
    d = ImageDraw.Draw(img, "RGBA")
    # Coral ring nest: filled ellipse behind the bubble (texture is
    # drawn before the bubble), bright front lip over the cloud.
    d.ellipse([cx - ring_r, base_y - ring_r * 0.50,
               cx + ring_r, base_y + ring_r * 0.50],
              fill=(240, 68, 79, 255))
    d.ellipse([cx - ring_r * 0.84, base_y - ring_r * 0.38,
               cx + ring_r * 0.84, base_y + ring_r * 0.38],
              fill=(178, 42, 54, 255))
    d.arc([cx - ring_r, base_y - ring_r * 0.50,
           cx + ring_r, base_y + ring_r * 0.50],
          start=10, end=170, fill=(255, 130, 140, 255), width=9 * SS)
    # Little stars on the cloud.
    for dx, dy in [(-92, 66), (70, 76), (118, 44)]:
        draw_symbol(d, "star", cx + dx * SS, base_y + dy * SS, 13 * SS,
                    (242, 201, 76, 255))
    return img.resize((w, h), Image.LANCZOS)


# ---------------------------------------------------------------- icon
def make_icon(size=512):
    bg = make_background(size, size)
    img = bg.convert("RGBA")
    red = make_bubble((240, 68, 79), "heart", 340)
    blue = make_bubble((47, 128, 237), "drop", 190)
    yellow = make_bubble((242, 201, 76), "star", 160)
    img.alpha_composite(blue, (18, 300))
    img.alpha_composite(yellow, (338, 322))
    img.alpha_composite(red, (86, 58))
    return img


def main():
    bubbles_dir = os.path.join(ROOT, "assets/art/bubbles")
    bg_dir = os.path.join(ROOT, "assets/art/backgrounds")
    ui_dir = os.path.join(ROOT, "assets/art/ui")
    for path in (bubbles_dir, bg_dir, ui_dir):
        os.makedirs(path, exist_ok=True)
    for name, color, symbol in BUBBLES:
        out = os.path.join(bubbles_dir, "bubble_%s.png" % name)
        make_bubble(color, symbol).save(out)
        print("wrote", out)
    bg = os.path.join(bg_dir, "sky_festival.png")
    make_background().save(bg)
    print("wrote", bg)
    launcher = os.path.join(ui_dir, "launcher_base.png")
    make_launcher().save(launcher)
    print("wrote", launcher)
    icon = os.path.join(ROOT, "icon.png")
    make_icon().save(icon)
    print("wrote", icon)


if __name__ == "__main__":
    main()
