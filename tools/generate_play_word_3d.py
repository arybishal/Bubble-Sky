#!/usr/bin/env python3
"""PLAY / LEVEL as bare 3D words, no button/pill background.

Owner order 2026-12-30: remove the complete PLAY/LEVEL
buttons; just the word, designed in 3D like the Bubble Sky
logo -- chunky glossy letters, Bubble blue + Sky orange,
thick white outline, depth shadow, sparkles, swoosh under
the word. Transparent PNGs; LEVEL digits are separate art
so the real level number stays dynamic.
"""
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SS = 3
OUT = "assets/art/home"
FONT = "assets/fonts/Fredoka.ttf"
NAVY = (8, 45, 110)
# (top gloss, mid, bottom, depth) per logo colour family
BLUE = ((150, 225, 255), (25, 150, 250), (5, 95, 215),
        (5, 55, 140))
BLUE2 = ((170, 235, 255), (45, 175, 255), (10, 115, 230),
         (8, 70, 155))
ORANGE = ((255, 215, 120), (255, 150, 25), (240, 95, 5),
          (165, 58, 0))
ORANGE2 = ((255, 200, 90), (255, 135, 15), (235, 80, 0),
           (150, 48, 0))


def font(size):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([700, 105])
    except Exception:
        pass
    return f


def letter_mask(ch, size):
    """Tight mask for one glyph at supersampled size."""
    f = font(size)
    pad = size // 3
    img = Image.new("L", (size + pad * 2, size + pad * 2), 0)
    d = ImageDraw.Draw(img)
    d.text((pad, pad), ch, font=f, fill=255, anchor="la",
           stroke_width=max(4, size // 30), stroke_fill=255)
    bbox = img.getbbox()
    return img.crop(bbox) if bbox else img


def dilate(mask, radius):
    if radius <= 0:
        return mask
    # blur+threshold = rounded dilation (MaxFilter is square)
    grown = mask.filter(ImageFilter.GaussianBlur(radius * 0.62))
    return grown.point(lambda v: 255 if v > 42 else 0)


def gradient(size, palette):
    top, mid, bot, _ = palette
    w, h = size
    small = Image.new("RGB", (1, 128))
    px = small.load()
    for y in range(128):
        t = y / 127
        if t < 0.42:
            a, b, k = top, mid, t / 0.42
        else:
            a, b, k = mid, bot, (t - 0.42) / 0.58
        px[0, y] = tuple(int(a[i] + (b[i] - a[i]) * k)
                         for i in range(3))
    return small.resize((w, h)).convert("RGBA")


def glyph(ch, size, palette, outline=15, depth=13):
    """One chunky glossy 3D glyph, transparent, with white
    outline and extruded depth, logo style."""
    raw = letter_mask(ch, size)
    # pad before dilating, else outline clips at glyph bbox
    pad0 = outline + depth + 12
    mask = Image.new("L", (raw.width + pad0 * 2,
                           raw.height + pad0 * 2), 0)
    mask.paste(raw, (pad0, pad0))
    w, h = mask.size
    pad = 6
    W, H = w + pad * 2, h + pad * 2
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # soft drop shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh.paste((3, 35, 85, 140), (pad, pad + depth + 8),
             dilate(mask, outline))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(9)))
    # extruded depth (dark shade of the letter colour)
    depth_mask = dilate(mask, outline)
    for dy in range(depth, 0, -1):
        img.paste(palette[3] + (255,), (pad, pad + dy),
                  depth_mask)
    # thick white outline
    img.paste((255, 255, 255, 255), (pad, pad), depth_mask)
    # glossy gradient face = the glyph itself, so the dilated
    # white outline shows evenly on every side and counters
    # (P, 6, 8...) stay open
    face_mask = mask
    grad = gradient(face_mask.size, palette)
    img.paste(grad, (pad, pad), face_mask)
    # top gloss clipped to the face
    gloss = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(gloss).ellipse(
        (pad, pad - h * 0.25, pad + w, pad + h * 0.42),
        fill=(255, 255, 255, 105))
    gloss = gloss.filter(ImageFilter.GaussianBlur(10))
    clip = Image.new("L", (W, H), 0)
    clip.paste(face_mask, (pad, pad))
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, H), (0, 0, 0, 0)), clip))
    return img


def sparkle(d, cx, cy, r):
    pts = []
    for i in range(8):
        ang = i * math.pi / 4
        rad = r if i % 2 == 0 else r * 0.30
        pts.append((cx + math.cos(ang) * rad,
                    cy + math.sin(ang) * rad))
    d.polygon(pts, fill=(255, 255, 255, 240))


def bubble(d, cx, cy, r):
    d.ellipse((cx - r, cy - r, cx + r, cy + r),
              outline=(255, 255, 255, 200), width=max(2, r // 5))
    d.ellipse((cx - r * 0.45, cy - r * 0.62,
               cx - r * 0.05, cy - r * 0.25),
              fill=(255, 255, 255, 215))


def swoosh(img, x0, x1, y_base, amp, thick, color):
    d = ImageDraw.Draw(img)
    top, bot = [], []
    for i in range(61):
        t = i / 60
        x = x0 + (x1 - x0) * t
        y = y_base - math.sin(t * math.pi) * amp - t * amp * 0.7
        th = thick * math.sin(min(t * 1.12, 1.0) * math.pi) ** 0.6
        top.append((x, y - th / 2))
        bot.append((x, y + th / 2))
    d.polygon(top + bot[::-1], fill=color + (255,))


def triangle(size, palette):
    """Glossy 3D play triangle matching the letters."""
    W = size
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    pts = [(0.28 * W, 0.14 * W), (0.28 * W, 0.86 * W),
           (0.88 * W, 0.50 * W)]
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).polygon(
        [(x * 0.86 + W * 0.07, y * 0.86 + W * 0.07)
         for x, y in pts], fill=255)
    outline = dilate(mask, 13)
    for dy in range(12, 0, -1):
        img.paste(palette[3] + (255,), (0, dy), outline)
    img.paste((255, 255, 255, 255), (0, 0), outline)
    face = mask
    img.paste(gradient((W, W), palette), (0, 0), face)
    gloss = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(gloss).ellipse(
        (0.2 * W, 0.05 * W, 0.75 * W, 0.45 * W),
        fill=(255, 255, 255, 110))
    gloss = gloss.filter(ImageFilter.GaussianBlur(9))
    clip = Image.new("L", (W, W), 0)
    clip.paste(face, (0, 0))
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, W), (0, 0, 0, 0)), clip))
    return img


def word(text, palettes, size, tracking=-0.04, tilts=None,
         yoffs=None, outline=15, depth=13):
    """Compose chunky letters with playful tilt/offset."""
    glyphs = [glyph(ch, size, palettes[i % len(palettes)],
                    outline, depth)
              for i, ch in enumerate(text)]
    if tilts:
        glyphs = [g.rotate(tilts[i], resample=Image.BICUBIC,
                           expand=True)
                  for i, g in enumerate(glyphs)]
    overlap = int(size * tracking)
    W = sum(g.width for g in glyphs) + overlap * (len(glyphs) - 1)
    H = max(g.height for g in glyphs) + 30
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    x = 0
    for i, g in enumerate(glyphs):
        y = (H - g.height) // 2 + (yoffs[i] if yoffs else 0)
        img.alpha_composite(g, (x, y))
        x += g.width + overlap
    return img


def play_art():
    # Triangle + PLAY, blue letters into orange like the logo
    tri = triangle(300, ORANGE)
    letters = word("PLAY", [BLUE, BLUE2, ORANGE, ORANGE2],
                   330, tracking=-0.17, tilts=[-3, 2, -2, 3],
                   yoffs=[6, -8, 4, -6], outline=25, depth=16)
    W = tri.width + letters.width - 40
    H = max(tri.height, letters.height) + 120
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # swoosh ribbons under the word, logo underline style
    yb = H - 62
    swoosh(img, 90, W - 30, yb + 26, 34, 30, (255, 255, 255))
    swoosh(img, 90, W - 30, yb + 18, 34, 22, (255, 140, 20))
    swoosh(img, 130, W - 70, yb + 46, 28, 16, (20, 140, 245))
    img.alpha_composite(tri, (0, (H - tri.height) // 2 - 34))
    img.alpha_composite(letters,
                        (tri.width - 40,
                         (H - letters.height) // 2 - 40))
    d = ImageDraw.Draw(img)
    sparkle(d, 120, 58, 30)
    sparkle(d, W - 90, 84, 24)
    sparkle(d, W * 0.55, 40, 18)
    bubble(d, W - 46, 190, 24)
    bubble(d, 66, H - 150, 19)
    return img.resize((920, int(920 * H / W)), Image.LANCZOS)


def level_art():
    letters = word("LEVEL", [BLUE, BLUE2, BLUE, BLUE2, BLUE],
                   190, tracking=-0.13, tilts=[-2, 1.5, -1.5, 1.5, -2],
                   yoffs=[4, -5, 3, -4, 4], outline=19, depth=12)
    W, H = letters.width + 40, letters.height + 74
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    yb = H - 40
    swoosh(img, 40, W - 20, yb + 16, 20, 20, (255, 255, 255))
    swoosh(img, 40, W - 20, yb + 10, 20, 14, (255, 140, 20))
    swoosh(img, 70, W - 50, yb + 28, 16, 10, (20, 140, 245))
    img.alpha_composite(letters, (20, 0))
    d = ImageDraw.Draw(img)
    sparkle(d, W - 44, 52, 18)
    return img.resize((560, int(560 * H / W)), Image.LANCZOS)


def digit_art(ch):
    g = glyph(ch, 190, ORANGE, outline=19, depth=12)
    return g.resize((int(g.width * 0.62), int(g.height * 0.62)),
                    Image.LANCZOS)


def main():
    play_art().save(f"{OUT}/word_play_3d.png")
    level_art().save(f"{OUT}/word_level_3d.png")
    for ch in "0123456789":
        digit_art(ch).save(f"{OUT}/word_digit_{ch}.png")
    print("wrote word_play_3d, word_level_3d, word_digit_0-9")


if __name__ == "__main__":
    main()
