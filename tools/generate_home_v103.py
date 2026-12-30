#!/usr/bin/env python3
"""v1.0.3 home art fixes (37-error list): no bunting, no clipped
islands/foreground clouds, centred title with nothing over the
letters, plain coin (no star), consistent navy line icons for the
quiet buttons, bigger map pin, bomb/+5-shots booster icons, darker
Play/World-Map skins for white-text contrast, landscape hills
filling the bottom. Original procedural art (PIL).
Run: python3 tools/generate_home_v103.py
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
from PIL import Image, ImageDraw, ImageFilter
from generate_home_3d import (OUT, cloud, extruded, font, skin,
                              sparkle, vgrad)

NAVY = (18, 52, 92, 255)


def background():
    # Tall canvas (1080x2400) stretched to the full rect in code:
    # nothing is ever cropped, whatever the phone height.
    W, H = 1080, 2400
    img = vgrad(W, H, (0, 122, 232), (150, 224, 252)).convert("RGBA")
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([620, -340, 1340, 380],
                                 fill=(255, 242, 180, 100))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(90)))
    d = ImageDraw.Draw(img, "RGBA")
    random.seed(11)
    for _ in range(34):  # sparkles/tiny bubbles, clear of centre UI
        x = random.choice([random.uniform(30, 200),
                           random.uniform(880, 1050),
                           random.uniform(60, 1020)])
        y = random.uniform(240, 2050)
        if 200 < x < 880 and y < 1500:
            continue
        r = random.uniform(6, 14)
        if random.random() < 0.5:
            sparkle(d, x, y, r, (255, 255, 255, 200))
        else:
            d.ellipse([x-r, y-r, x+r, y+r],
                      outline=(255, 255, 255, 140), width=3)
            d.ellipse([x-r*0.45, y-r*0.55, x-r*0.1, y-r*0.2],
                      fill=(255, 255, 255, 180))
    # Small whole clouds inside the margins, background layer only.
    # No baked clouds: drifting cloud sprites are the only ones,
    # so nothing peeks out from behind cards/buttons.
    # Landscape hills fill the bottom (no dead space, no clipping
    # of houses/trees: everything sits inside the frame).
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([-340, 2040, 620, 2620], fill=(96, 208, 112, 255))
    d.ellipse([470, 2000, 1420, 2620], fill=(58, 186, 94, 255))
    d.ellipse([-220, 2220, 720, 2680], fill=(42, 166, 84, 255))
    for tx, ty, s in [(185, 2165, 1.0), (895, 2145, 0.9)]:
        d.rectangle([tx-11*s, ty, tx+11*s, ty+78*s],
                            fill=(122, 78, 42, 255))
        d.ellipse([tx-62*s, ty-100*s, tx+62*s, ty+26*s],
                  fill=(34, 152, 78, 255))
        d.ellipse([tx-40*s, ty-128*s, tx+40*s, ty-44*s],
                  fill=(52, 180, 96, 255))
        d.ellipse([tx-34*s, ty-108*s, tx+6*s, ty-74*s],
                  fill=(120, 220, 140, 160))
    for fx, fy, col in [(150, 2305, (255, 255, 255)),
                        (330, 2360, (255, 196, 40)),
                        (560, 2335, (255, 255, 255)),
                        (760, 2290, (255, 255, 255)),
                        (925, 2365, (245, 90, 120))]:
        for i in range(5):
            a = i * 2 * math.pi / 5
            px, py = fx + 17*math.cos(a), fy + 17*math.sin(a)
            d.ellipse([px-14, py-14, px+14, py+14], fill=col+(255,))
        d.ellipse([fx-11, fy-11, fx+11, fy+11],
                  fill=(255, 176, 32, 255))
    img.convert("RGB").save(os.path.join(OUT, "home_bg.png"))


def title():
    # Both words centre-aligned on one axis; no heart, no sparkle
    # over letters, no swoosh crossing the text.
    img = Image.new("RGBA", (1000, 600), (0, 0, 0, 0))
    bubble = extruded("Bubble", font(240), (130, 215, 255),
                      (22, 118, 242), (16, 62, 180), depth=22,
                      stroke=3)
    sky = extruded("Sky", font(240), (255, 198, 52),
                   (248, 112, 40), (182, 62, 24), depth=22, stroke=3)
    img.alpha_composite(bubble, ((1000 - bubble.width) // 2, 6))
    img.alpha_composite(sky, ((1000 - sky.width) // 2, 292))
    img.save(os.path.join(OUT, "title.png"))


def save(img, name):
    img.save(os.path.join(OUT, f"icon_{name}.png"))


def canvas():
    return Image.new("RGBA", (256, 256), (0, 0, 0, 0))


def icons():
    # Plain gold coin: ring + C, no star (unambiguous currency).
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([30, 38, 226, 234], fill=(205, 128, 8, 255))
    d.ellipse([30, 24, 226, 220], fill=(255, 196, 42, 255))
    d.ellipse([54, 48, 202, 196], fill=(255, 222, 102, 255))
    d.ellipse([54, 48, 202, 196], outline=(232, 158, 22, 255),
              width=7)
    d.text((128, 124), "C", font=font(104), fill=(168, 98, 4, 255),
           anchor="mm")
    d.ellipse([62, 52, 116, 84], fill=(255, 255, 255, 165))
    save(img, "coin")
    # Map: big clear pin over a simple folded map.
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle([24, 96, 232, 224], 20,
                        fill=(126, 224, 140, 255),
                        outline=(255, 255, 255, 255), width=9)
    d.line([(93, 100), (93, 220)], fill=(255, 255, 255, 230),
           width=8)
    d.line([(163, 100), (163, 220)], fill=(255, 255, 255, 230),
           width=8)
    d.line([(42, 200), (100, 162), (148, 186), (212, 146)],
           fill=(255, 248, 190, 255), width=11)
    d.ellipse([82, 8, 174, 100], fill=(244, 62, 62, 255),
              outline=(255, 255, 255, 255), width=8)
    d.polygon([(98, 88), (158, 88), (128, 152)],
              fill=(244, 62, 62, 255))
    d.ellipse([110, 36, 146, 72], fill=(255, 255, 255, 255))
    save(img, "map")
    # Quiet-button icons: one navy line style, same stroke weight.
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")  # cart
    d.line([(24, 44), (58, 44), (84, 166)], fill=NAVY, width=19,
           joint="curve")
    d.polygon([(74, 62), (232, 62), (208, 164), (96, 164)],
              outline=NAVY, width=17)
    d.line([(128, 74), (122, 152)], fill=NAVY, width=11)
    d.line([(172, 74), (168, 152)], fill=NAVY, width=11)
    d.line([(88, 114), (218, 114)], fill=NAVY, width=11)
    for x in (108, 196):
        d.ellipse([x-21, 186, x+21, 228], fill=NAVY)
    save(img, "cart")
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")  # gear (real teeth)
    for i in range(8):
        a = i * math.pi / 4
        cx, cy = 128 + 84*math.cos(a), 128 + 84*math.sin(a)
        pts = []
        for dx, dy in [(-21, -21), (21, -21), (21, 21), (-21, 21)]:
            rx = dx*math.cos(a) - dy*math.sin(a)
            ry = dx*math.sin(a) + dy*math.cos(a)
            pts.append((cx+rx, cy+ry))
        d.polygon(pts, fill=NAVY)
    d.ellipse([50, 50, 206, 206], fill=NAVY)
    d.ellipse([96, 96, 160, 160], fill=(255, 255, 255, 255))
    save(img, "gear")
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")  # help
    d.ellipse([34, 34, 222, 222], outline=NAVY, width=19)
    d.text((128, 130), "?", font=font(138), fill=NAVY, anchor="mm")
    save(img, "help")
    # Booster tile icons: bomb + extra shots.
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([44, 78, 212, 246], fill=(46, 58, 78, 255))
    d.ellipse([66, 96, 118, 132], fill=(255, 255, 255, 120))
    d.rounded_rectangle([104, 52, 152, 92], 10, fill=(46, 58, 78, 255))
    d.line([(128, 56), (176, 24)], fill=(150, 92, 30, 255), width=11)
    for i in range(8):
        a = i * math.pi / 4
        d.line([(188, 22), (188+24*math.cos(a), 22+24*math.sin(a))],
               fill=(255, 190, 35, 255), width=9)
    save(img, "bomb")
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([34, 44, 222, 232], fill=(18, 92, 190, 255))
    d.ellipse([34, 32, 222, 220], fill=(42, 140, 242, 255))
    d.ellipse([60, 54, 122, 92], fill=(255, 255, 255, 175))
    d.text((128, 128), "+5", font=font(96), fill=(255, 255, 255, 255),
           anchor="mm")
    save(img, "shots")
    # grey star for unearned level stars
    img = canvas(); d = ImageDraw.Draw(img, "RGBA")
    pts = []
    for i in range(10):
        r = 92 if i % 2 == 0 else 42
        a = -math.pi/2 + i * math.pi/5
        pts.append((128 + r*math.cos(a), 132 + r*math.sin(a)))
    d.polygon([(x, y+10) for x, y in pts], fill=(168, 180, 196, 255))
    d.polygon(pts, fill=(205, 216, 228, 255))
    save(img, "star_grey")


if __name__ == "__main__":
    background(); title(); icons()
    # Darker faces so white text keeps contrast; same skin geometry
    # (thickness/shadow) as every other button.
    skin("play", (122, 222, 62), (34, 158, 38), (24, 112, 28))
    skin("blue", (72, 172, 250), (14, 98, 218), (10, 62, 162))
    print("v1.0.3 home art ->", OUT)
