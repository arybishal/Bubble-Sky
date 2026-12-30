#!/usr/bin/env python3
"""PLAY / LEVEL faces in the Bubble Sky logo pattern.

Owner order 2026-12-30: completely redesign PLAY and LEVEL
using the logo colours and design pattern -- glossy Bubble
blue, glossy Sky orange, blue+orange swoosh sweeping under
the letters, thick white outline, sparkles and bubbles.
Faces only; PLAY/LEVEL text stays real Godot labels.
"""
import math
from PIL import Image, ImageDraw, ImageFilter

SS = 3
OUT = "assets/art/home"
BLUE_TOP = (90, 200, 255)
BLUE_MID = (20, 140, 245)
BLUE_BOT = (8, 90, 205)
ORANGE_TOP = (255, 190, 60)
ORANGE_MID = (255, 140, 20)
ORANGE_BOT = (240, 95, 5)
NAVY = (8, 45, 110)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def diag_grad(w, h, pressed=False):
    """Bubble-blue (top-left) sweeping to Sky-orange
    (bottom-right), like the two logo words."""
    small_w, small_h = 160, 64
    img = Image.new("RGB", (small_w, small_h))
    px = img.load()
    for y in range(small_h):
        for x in range(small_w):
            t = (x / small_w) * 0.72 + (y / small_h) * 0.28
            if t < 0.42:
                c = lerp(BLUE_MID, (35, 165, 250), t / 0.42)
            elif t < 0.58:
                c = lerp((35, 165, 250), (255, 165, 30),
                         (t - 0.42) / 0.16)
            else:
                c = lerp((255, 165, 30), ORANGE_MID,
                         (t - 0.58) / 0.42)
            # vertical gloss shading
            v = y / small_h
            if v < 0.45:
                c = lerp(c, (255, 255, 255), (0.45 - v) * 0.55)
            else:
                c = lerp(c, NAVY if t < 0.5 else (160, 55, 0),
                         (v - 0.45) * 0.55)
            if pressed:
                c = lerp(c, (30, 40, 70), 0.18)
            px[x, y] = c
    return img.resize((w, h), Image.BICUBIC).convert("RGBA")


def swoosh(d, box, y_base, amp, thick, color, phase=0.0):
    """One tapered swoosh ribbon sweeping across box."""
    x0, y0, x1, y1 = box
    w = x1 - x0
    top, bot = [], []
    for i in range(61):
        t = i / 60
        x = x0 + w * t
        y = y_base - math.sin(t * math.pi + phase) * amp \
            - t * amp * 0.55
        th = thick * math.sin(min(t * 1.15, 1.0) * math.pi) ** 0.6
        top.append((x, y - th / 2))
        bot.append((x, y + th / 2))
    d.polygon(top + bot[::-1], fill=color + (255,))


def sparkle(d, cx, cy, r):
    pts = []
    for i in range(8):
        ang = i * math.pi / 4
        rad = r if i % 2 == 0 else r * 0.32
        pts.append((cx + math.cos(ang) * rad,
                    cy + math.sin(ang) * rad))
    d.polygon(pts, fill=(255, 255, 255, 235))


def bubble(d, cx, cy, r):
    d.ellipse((cx - r, cy - r, cx + r, cy + r),
              outline=(255, 255, 255, 190), width=max(2, r // 5))
    d.ellipse((cx - r * 0.45, cy - r * 0.62,
               cx - r * 0.05, cy - r * 0.25),
              fill=(255, 255, 255, 210))


def mask_full(mask, inner, size):
    full = Image.new("L", size, 0)
    full.paste(mask, (inner[0], inner[1]))
    return full


def play_face(w=760, h=220, pressed=False):
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pad, depth_h = 14 * SS, 16 * SS
    face = (pad, pad, W - pad, H - pad - depth_h)
    radius = (face[3] - face[1]) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        (pad, pad + depth_h + 6 * SS, W - pad, H - pad + 4 * SS),
        radius, fill=(3, 40, 90, 130))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8 * SS)))
    d = ImageDraw.Draw(img)
    # depth edge: navy under blue side, burnt orange right --
    # approximated with navy band + orange right cap
    d.rounded_rectangle((face[0], face[1] + depth_h, face[2],
                         face[3] + depth_h), radius,
                        fill=(150, 60, 0, 255))
    d.rounded_rectangle((face[0], face[1] + depth_h,
                         face[0] + (face[2] - face[0]) * 0.62,
                         face[3] + depth_h), radius,
                        fill=NAVY + (255,))
    # thick white rim like logo outline
    d.rounded_rectangle(face, radius, fill=(255, 255, 255, 255))
    rim = 14 * SS
    inner = (face[0] + rim, face[1] + rim,
             face[2] - rim, face[3] - rim)
    ir = (inner[3] - inner[1]) // 2
    grad = diag_grad(inner[2] - inner[0], inner[3] - inner[1],
                     pressed)
    mask = Image.new("L", grad.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, grad.size[0], grad.size[1]), ir, fill=255)
    img.paste(grad, (inner[0], inner[1]), mask)
    # logo swoosh ribbons sweeping under the letters:
    # orange ribbon over a blue ribbon, white keyline between
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    yb = inner[1] + (inner[3] - inner[1]) * 0.80
    swoosh(ld, inner, yb + 13 * SS, 16 * SS, 20 * SS,
           (255, 255, 255))
    swoosh(ld, inner, yb + 10 * SS, 16 * SS, 15 * SS,
           ORANGE_MID)
    swoosh(ld, inner, yb + 24 * SS, 14 * SS, 11 * SS,
           BLUE_MID)
    img.alpha_composite(Image.composite(
        layer, Image.new("RGBA", (W, H), (0, 0, 0, 0)),
        mask_full(mask, inner, (W, H))))
    # top gloss
    gloss = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gw = int((inner[2] - inner[0]) * 0.70)
    gx = inner[0] + ((inner[2] - inner[0]) - gw) // 2
    ImageDraw.Draw(gloss).ellipse(
        (gx, inner[1] + 6 * SS, gx + gw,
         inner[1] + int((inner[3] - inner[1]) * 0.40)),
        fill=(255, 255, 255, 70 if pressed else 95))
    gloss = gloss.filter(ImageFilter.GaussianBlur(10 * SS))
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, H), (0, 0, 0, 0)),
        mask_full(mask, inner, (W, H))))
    d = ImageDraw.Draw(img)
    sparkle(d, inner[0] + (inner[2] - inner[0]) * 0.085,
            inner[1] + (inner[3] - inner[1]) * 0.30, 13 * SS)
    sparkle(d, inner[0] + (inner[2] - inner[0]) * 0.925,
            inner[1] + (inner[3] - inner[1]) * 0.24, 10 * SS)
    bubble(d, inner[0] + (inner[2] - inner[0]) * 0.155,
           inner[1] + (inner[3] - inner[1]) * 0.62, 10 * SS)
    bubble(d, inner[0] + (inner[2] - inner[0]) * 0.875,
           inner[1] + (inner[3] - inner[1]) * 0.58, 8 * SS)
    return img.resize((w, h), Image.LANCZOS)


def level_face(w=560, h=150):
    """White glossy pill, navy rim/depth, blue+orange swoosh
    ribbons along the bottom like the logo underline."""
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pad, depth_h = 12 * SS, 13 * SS
    face = (pad, pad, W - pad, H - pad - depth_h)
    radius = (face[3] - face[1]) // 2
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        (pad, pad + depth_h + 5 * SS, W - pad, H - pad + 3 * SS),
        radius, fill=(3, 40, 90, 120))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(7 * SS)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((face[0], face[1] + depth_h, face[2],
                         face[3] + depth_h), radius,
                        fill=NAVY + (255,))
    d.rounded_rectangle(face, radius, fill=(255, 255, 255, 255))
    rim = 11 * SS
    inner = (face[0] + rim, face[1] + rim,
             face[2] - rim, face[3] - rim)
    ir = (inner[3] - inner[1]) // 2
    # white-to-pale-blue face with orange glow at right
    gw, gh = inner[2] - inner[0], inner[3] - inner[1]
    small = Image.new("RGB", (140, 40))
    px = small.load()
    for y in range(40):
        for x in range(140):
            t = x / 140
            c = lerp((255, 255, 255), (215, 238, 255), y / 40)
            c = lerp(c, (255, 225, 185), max(0.0, t - 0.55) * 0.9)
            px[x, y] = c
    grad = small.resize((gw, gh), Image.BICUBIC).convert("RGBA")
    mask = Image.new("L", grad.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, gw, gh), ir, fill=255)
    img.paste(grad, (inner[0], inner[1]), mask)
    # navy inner keyline
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(inner, ir, outline=NAVY + (255,),
                        width=5 * SS)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    yb = inner[1] + (inner[3] - inner[1]) * 0.86
    swoosh(ld, inner, yb, 9 * SS, 13 * SS, ORANGE_MID)
    swoosh(ld, inner, yb + 11 * SS, 8 * SS, 9 * SS, BLUE_MID)
    img.alpha_composite(Image.composite(
        layer, Image.new("RGBA", (W, H), (0, 0, 0, 0)),
        mask_full(mask, inner, (W, H))))
    d = ImageDraw.Draw(img)
    sparkle(d, inner[0] + (inner[2] - inner[0]) * 0.93,
            inner[1] + (inner[3] - inner[1]) * 0.30, 9 * SS)
    bubble(d, inner[0] + (inner[2] - inner[0]) * 0.065,
           inner[1] + (inner[3] - inner[1]) * 0.34, 8 * SS)
    return img.resize((w, h), Image.LANCZOS)


def triangle(size=256):
    """Glossy white 3D play triangle, navy outline (logo)."""
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    pts = [(0.30 * W, 0.16 * W), (0.30 * W, 0.84 * W),
           (0.86 * W, 0.50 * W)]
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon(
        [(x, y + 10 * SS) for x, y in pts], fill=(8, 45, 110, 150))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6 * SS)))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(255, 255, 255, 255),
              outline=NAVY + (255,), width=10 * SS)
    gloss = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(gloss).ellipse(
        (0.30 * W, 0.14 * W, 0.72 * W, 0.46 * W),
        fill=(190, 230, 255, 130))
    gloss = gloss.filter(ImageFilter.GaussianBlur(8 * SS))
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, W), (0, 0, 0, 0)), m))
    return img.resize((size, size), Image.LANCZOS)


def main():
    play_face().save(f"{OUT}/btn_play_logo.png")
    play_face(pressed=True).save(f"{OUT}/btn_play_logo_pressed.png")
    level_face().save(f"{OUT}/pill_level_logo.png")
    triangle().save(f"{OUT}/icon_play_logo.png")
    print("wrote btn_play_logo, btn_play_logo_pressed, "
          "pill_level_logo, icon_play_logo")


if __name__ == "__main__":
    main()
