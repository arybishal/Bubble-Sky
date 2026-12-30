#!/usr/bin/env python3
"""Chunky glossy 3D PLAY / LEVEL button faces for Sky Island home.

Owner order 2026-12-30: PLAY and LEVEL redesigned like the 3D
Bubble Sky logo above them (thick white outline, glossy face,
bottom depth edge, soft shadow). Faces only -- PLAY/LEVEL text
stays real Godot labels so data/functions are unchanged.
Nine-patch friendly: corners carry the rim/depth, centre stretches.
"""
from PIL import Image, ImageDraw, ImageFilter

SS = 3  # supersample
OUT = "assets/art/home"


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def vgrad(size, top, mid, bottom):
    w, h = size
    img = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(h - 1, 1)
        c = lerp(top, mid, t * 2) if t < 0.5 else lerp(mid, bottom, (t - 0.5) * 2)
        img.putpixel((0, y), c)
    return img.resize((w, h))


def pill(w, h, face_top, face_mid, face_bot, rim, depth, gloss_a=150,
         sparkle=True):
    """Glossy 3D pill: soft shadow, depth edge, thick rim, gradient
    face, top gloss, inner bottom shade, tiny bubbles/sparkles."""
    W, H = w * SS, h * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    pad = 14 * SS
    depth_h = 16 * SS
    face_box = (pad, pad, W - pad, H - pad - depth_h)
    radius = (face_box[3] - face_box[1]) // 2

    # Soft drop shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle(
        (pad, pad + depth_h + 6 * SS, W - pad, H - pad + 4 * SS),
        radius, fill=(3, 40, 90, 130))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8 * SS)))

    d = ImageDraw.Draw(img)
    # Bottom depth edge (darker band peeking under the face)
    d.rounded_rectangle(
        (face_box[0], face_box[1] + depth_h, face_box[2],
         face_box[3] + depth_h), radius, fill=depth + (255,))
    # Thick rim (white like the logo outline)
    d.rounded_rectangle(face_box, radius, fill=rim + (255,))
    # Gradient face inset inside the rim
    rim_w = 14 * SS
    inner = (face_box[0] + rim_w, face_box[1] + rim_w,
             face_box[2] - rim_w, face_box[3] - rim_w)
    ir = (inner[3] - inner[1]) // 2
    grad = vgrad((inner[2] - inner[0], inner[3] - inner[1]),
                 face_top, face_mid, face_bot).convert("RGBA")
    mask = Image.new("L", grad.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, grad.size[0], grad.size[1]), ir, fill=255)
    img.paste(grad, (inner[0], inner[1]), mask)
    d = ImageDraw.Draw(img)
    # Inner bottom shade for roundness
    shade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.rounded_rectangle(
        (inner[0], inner[3] - 34 * SS, inner[2], inner[3]),
        ir, fill=(0, 60, 30, 46))
    shade = shade.filter(ImageFilter.GaussianBlur(12 * SS))
    img.alpha_composite(Image.composite(
        shade, Image.new("RGBA", (W, H), (0, 0, 0, 0)),
        Image.merge("L", [mask]).resize((W, H)) if False else
        _mask_full(mask, inner, (W, H))))
    d = ImageDraw.Draw(img)
    # Top gloss highlight
    gloss = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gloss)
    gw = int((inner[2] - inner[0]) * 0.72)
    gx = inner[0] + ((inner[2] - inner[0]) - gw) // 2
    gd.ellipse((gx, inner[1] + 8 * SS, gx + gw,
                inner[1] + int((inner[3] - inner[1]) * 0.52)),
               fill=(255, 255, 255, gloss_a))
    gloss = gloss.filter(ImageFilter.GaussianBlur(10 * SS))
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, H), (0, 0, 0, 0)),
        _mask_full(mask, inner, (W, H))))
    d = ImageDraw.Draw(img)
    if sparkle:
        for cx, cy, r in [(0.10, 0.30, 7), (0.90, 0.26, 6),
                          (0.84, 0.66, 5), (0.16, 0.68, 5)]:
            x = inner[0] + (inner[2] - inner[0]) * cx
            y = inner[1] + (inner[3] - inner[1]) * cy
            rr = r * SS
            d.ellipse((x - rr, y - rr, x + rr, y + rr),
                      outline=(255, 255, 255, 170), width=2 * SS)
            d.ellipse((x - rr * 0.35, y - rr * 0.55,
                       x + rr * 0.05, y - rr * 0.15),
                      fill=(255, 255, 255, 200))
    return img.resize((w, h), Image.LANCZOS)


def _mask_full(mask, inner, size):
    full = Image.new("L", size, 0)
    full.paste(mask, (inner[0], inner[1]))
    return full


def triangle(size=256):
    """Glossy white 3D play triangle with navy outline + shadow."""
    W = size * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    pts = [(0.30 * W, 0.16 * W), (0.30 * W, 0.84 * W),
           (0.86 * W, 0.50 * W)]
    sh = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(sh).polygon(
        [(x, y + 10 * SS) for x, y in pts], fill=(2, 70, 35, 150))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6 * SS)))
    d = ImageDraw.Draw(img)
    d.polygon(pts, fill=(255, 255, 255, 255),
              outline=(4, 90, 45, 255), width=10 * SS)
    # gloss
    gloss = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ImageDraw.Draw(gloss).ellipse(
        (0.30 * W, 0.14 * W, 0.72 * W, 0.46 * W),
        fill=(255, 255, 255, 120))
    gloss = gloss.filter(ImageFilter.GaussianBlur(8 * SS))
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    img.alpha_composite(Image.composite(
        gloss, Image.new("RGBA", (W, W), (0, 0, 0, 0)), m))
    return img.resize((size, size), Image.LANCZOS)


def main():
    play = pill(760, 220, (110, 230, 95), (40, 200, 60),
                (18, 160, 52), (255, 255, 255), (10, 110, 40))
    play.save(f"{OUT}/btn_play_3d.png")
    pressed = pill(760, 220, (105, 215, 95), (32, 175, 52),
                   (12, 135, 42), (240, 250, 240), (8, 92, 34),
                   gloss_a=90)
    pressed.save(f"{OUT}/btn_play_3d_pressed.png")
    level = pill(560, 150, (255, 255, 255), (235, 245, 255),
                 (190, 220, 250), (13, 51, 133), (8, 34, 92),
                 gloss_a=0, sparkle=False)
    level.save(f"{OUT}/pill_level_3d.png")
    triangle().save(f"{OUT}/icon_play_3d.png")
    print("wrote btn_play_3d, btn_play_3d_pressed, "
          "pill_level_3d, icon_play_3d")


if __name__ == "__main__":
    main()
