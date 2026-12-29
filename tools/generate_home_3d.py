#!/usr/bin/env python3
"""Generate Design-1 (owner-approved) 3D-style home art for Bubble Sky.
Original procedural art (PIL): sky background, extruded title, glossy
button skins (9-slice), wallet pill, icons, cloud sprite.
Run: python3 tools/generate_home_3d.py
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets/art/home")
os.makedirs(OUT, exist_ok=True)
FONT = os.path.join(ROOT, "assets/fonts/Fredoka.ttf")
random.seed(7)

def font(size):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([700])
    except Exception:
        pass
    return f

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def vgrad(w, h, top, bottom):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        d.line([(0, y), (w, y)], fill=lerp(top, bottom, y / max(h - 1, 1)))
    return img

def cloud(w, h, tint=(255, 255, 255), shade=(190, 205, 245), alpha=255):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    blobs = [(0.30, 0.62, 0.24), (0.50, 0.46, 0.30), (0.70, 0.60, 0.24),
             (0.40, 0.70, 0.22), (0.60, 0.72, 0.21)]
    for cx, cy, r in blobs:  # shaded underside
        d.ellipse([w*(cx-r), h*(cy-r*0.72)+h*0.07, w*(cx+r), h*(cy+r*0.72)+h*0.07],
                  fill=shade + (alpha,))
    for cx, cy, r in blobs:
        d.ellipse([w*(cx-r), h*(cy-r*0.72), w*(cx+r), h*(cy+r*0.72)],
                  fill=tint + (alpha,))
    d.ellipse([w*0.34, h*0.16, w*0.66, h*0.48], fill=(255, 255, 255, alpha))
    return img.filter(ImageFilter.GaussianBlur(2))

def sparkle(d, cx, cy, r, color=(255, 255, 255, 230)):
    d.polygon([(cx, cy-r), (cx+r*0.22, cy-r*0.22), (cx+r, cy),
               (cx+r*0.22, cy+r*0.22), (cx, cy+r), (cx-r*0.22, cy+r*0.22),
               (cx-r, cy), (cx-r*0.22, cy-r*0.22)], fill=color)

def bunting(img, y0, sag, x0=-40, x1=1120, n=11):
    d = ImageDraw.Draw(img, "RGBA")
    cols = [(255, 90, 170), (255, 205, 60), (90, 220, 110), (70, 160, 255),
            (255, 140, 60), (180, 110, 255)]
    pts = []
    for i in range(61):
        t = i / 60
        pts.append((x0 + (x1-x0)*t, y0 + sag * 4 * t * (1-t)))
    d.line(pts, fill=(255, 255, 255, 220), width=5)
    for i in range(n):
        t = (i + 0.5) / n
        x = x0 + (x1-x0)*t
        y = y0 + sag * 4 * t * (1-t)
        slope = sag * 4 * (1 - 2*t) / (x1-x0)
        w, h = 62, 86
        d.polygon([(x-w/2, y - slope*w/2), (x+w/2, y + slope*w/2), (x, y+h)],
                  fill=cols[i % len(cols)] + (255,))
        d.polygon([(x-w/2, y - slope*w/2), (x, y+h), (x-w/6, y+h*0.55)],
                  fill=(0, 0, 0, 36))

def island(img, cx, cy, s):
    d = ImageDraw.Draw(img, "RGBA")
    # floating rock
    d.polygon([(cx-150*s, cy), (cx+150*s, cy), (cx+60*s, cy+150*s),
               (cx, cy+210*s), (cx-70*s, cy+140*s)], fill=(150, 120, 105, 255))
    d.polygon([(cx, cy), (cx+150*s, cy), (cx+60*s, cy+150*s), (cx, cy+210*s)],
              fill=(120, 95, 85, 255))
    d.ellipse([cx-165*s, cy-42*s, cx+165*s, cy+42*s], fill=(90, 200, 95, 255))
    d.ellipse([cx-165*s, cy-42*s, cx+165*s, cy+6*s], fill=(125, 225, 120, 255))
    for dx, r in [(-95, 52), (-30, 66), (45, 58), (105, 44)]:  # trees
        d.ellipse([cx+(dx-r)*s, cy-(r+58)*s, cx+(dx+r)*s, cy+(r-58)*s],
                  fill=(60, 180, 90, 255))
        d.ellipse([cx+(dx-r*0.6)*s, cy-(r+70)*s, cx+(dx+r*0.3)*s, cy-(20)*s],
                  fill=(105, 215, 115, 255))
    # little castle towers
    for dx, th in [(-55, 120), (0, 165), (55, 105)]:
        d.rectangle([cx+(dx-24)*s, cy-(60+th)*s, cx+(dx+24)*s, cy-45*s],
                    fill=(245, 225, 235, 255))
        d.polygon([(cx+(dx-32)*s, cy-(60+th)*s), (cx+(dx+32)*s, cy-(60+th)*s),
                   (cx+dx*s, cy-(125+th)*s)], fill=(240, 110, 170, 255))

def background():
    W, H = 1080, 1920
    img = vgrad(W, H, (0, 120, 235), (120, 215, 255)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    # sun glow top-left
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([-260, -320, 520, 460], fill=(255, 245, 190, 110))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(90)))
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(46):  # sparkles + tiny bubbles
        x, y, r = random.uniform(20, 1060), random.uniform(60, 1500), random.uniform(5, 15)
        if random.random() < 0.5:
            sparkle(d, x, y, r)
        else:
            d.ellipse([x-r, y-r, x+r, y+r], outline=(255, 255, 255, 150), width=3)
            d.ellipse([x-r*0.45, y-r*0.55, x-r*0.1, y-r*0.2], fill=(255, 255, 255, 190))
    island(img, 95, 1085, 0.72)
    island(img, 1015, 1150, 0.62)
    for (x, y, w, h, a) in [(-170, 430, 520, 300, 255), (760, 300, 470, 270, 235),
                            (90, 830, 360, 210, 220), (700, 880, 330, 195, 200)]:
        img.alpha_composite(cloud(w, h, alpha=a), (x, y))
    bunting(img, 118, 95)
    bunting(img, 30, 70, x0=560, x1=1160, n=6)
    # foreground clouds bottom + sides (depth frame)
    for (x, y, w, h) in [(-300, 1620, 640, 380), (720, 1580, 640, 400),
                         (-120, 1800, 700, 360), (500, 1820, 700, 360),
                         (-380, 1240, 520, 340), (940, 1300, 500, 330)]:
        img.alpha_composite(cloud(w, h), (x, y))
    img.convert("RGB").save(os.path.join(OUT, "home_bg.png"))

def gradient_text(text, fnt, top, bottom, stroke, stroke_fill):
    pad = stroke * 3 + 30
    tmp = Image.new("RGBA", (10, 10))
    bbox = ImageDraw.Draw(tmp).textbbox((0, 0), text, font=fnt, stroke_width=stroke)
    w, h = bbox[2]-bbox[0]+pad*2, bbox[3]-bbox[1]+pad*2
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).text((pad-bbox[0], pad-bbox[1]), text, font=fnt,
                               fill=255, stroke_width=stroke)
    grad = vgrad(w, h, top, bottom).convert("RGBA")
    # glossy highlight band on upper third
    hl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hl)
    hd.ellipse([-w*0.1, -h*0.55, w*1.1, h*0.42], fill=(255, 255, 255, 70))
    grad.alpha_composite(hl.filter(ImageFilter.GaussianBlur(14)))
    grad.putalpha(mask)
    outline = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(outline).text((pad-bbox[0], pad-bbox[1]), text, font=fnt,
                                 fill=stroke_fill, stroke_width=stroke,
                                 stroke_fill=stroke_fill)
    outline.alpha_composite(grad)
    return outline

def extruded(text, fnt, top, bottom, edge, depth=20, stroke=10):
    face = gradient_text(text, fnt, top, bottom, stroke, (255, 255, 255, 255))
    img = Image.new("RGBA", (face.width+depth, face.height+depth), (0, 0, 0, 0))
    dark = gradient_text(text, fnt, edge, edge, stroke, edge+(255,))
    for i in range(depth, 0, -2):
        img.alpha_composite(dark, (i, i))
    img.alpha_composite(face, (0, 0))
    return img

def title():
    img = Image.new("RGBA", (1000, 600), (0, 0, 0, 0))
    shadow = Image.new("RGBA", (1000, 600), (0, 0, 0, 0))
    bubble = extruded("Bubble", font(246), (120, 210, 255), (25, 125, 245),
                      (18, 65, 185), depth=22, stroke=3)
    sky = extruded("Sky", font(252), (255, 205, 45), (255, 95, 185),
                   (185, 55, 35), depth=22, stroke=3)
    # per-letter tint for Sky would need masks; overlay pink on right half
    img.alpha_composite(bubble, (8, 0))
    img.alpha_composite(sky, (300, 258))
    d = ImageDraw.Draw(img, "RGBA")
    # swoosh under Sky
    d.arc([215, 430, 760, 620], start=15, end=165, fill=(60, 175, 255, 255), width=34)
    d.arc([215, 430, 760, 620], start=15, end=165, fill=(170, 230, 255, 255), width=12)
    # pink heart over the 'b' dip
    hx, hy, s = 402, 92, 46
    d.ellipse([hx-s, hy-s*0.75, hx, hy+s*0.35], fill=(255, 105, 175, 255))
    d.ellipse([hx, hy-s*0.75, hx+s, hy+s*0.35], fill=(255, 105, 175, 255))
    d.polygon([(hx-s*0.92, hy+s*0.05), (hx+s*0.92, hy+s*0.05), (hx, hy+s*1.05)],
              fill=(255, 105, 175, 255))
    d.ellipse([hx-s*0.55, hy-s*0.5, hx-s*0.15, hy-s*0.12], fill=(255, 255, 255, 200))
    sparkle(d, 118, 150, 34); sparkle(d, 905, 300, 26); sparkle(d, 255, 420, 30)
    img.save(os.path.join(OUT, "title.png"))

def skin(name, top, bottom, edge, w=480, h=240, radius=48):
    """Glossy chunky button skin, 9-slice friendly (Godot StyleBoxTexture)."""
    for suffix, dark in [("", 1.0), ("_pressed", 0.82)]:
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        # drop shadow
        sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle([8, 22, w-8, h-4], radius,
                                             fill=(10, 40, 90, 130))
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)))
        d = ImageDraw.Draw(img, "RGBA")
        # thick darker bottom edge (3D depth)
        d.rounded_rectangle([4, 26, w-4, h-14], radius, fill=edge+(255,))
        # face with vertical gradient via mask
        face_h = h - 58
        grad = vgrad(w, face_h, tuple(int(c*dark) for c in top),
                     tuple(int(c*dark) for c in bottom)).convert("RGBA")
        mask = Image.new("L", (w, face_h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([4, 0, w-4, face_h-2], radius, fill=255)
        hl = Image.new("RGBA", (w, face_h), (0, 0, 0, 0))
        ImageDraw.Draw(hl).ellipse([w*0.06, -face_h*0.72, w*0.94, face_h*0.52],
                                   fill=(255, 255, 255, 88))
        grad.alpha_composite(hl.filter(ImageFilter.GaussianBlur(16)))
        grad.putalpha(mask)
        img.alpha_composite(grad, (0, 8 if suffix else 4))
        d = ImageDraw.Draw(img, "RGBA")
        d.rounded_rectangle([4, 4, w-4, face_h+2], radius,
                            outline=(255, 255, 255, 235), width=6)
        img.save(os.path.join(OUT, f"btn_{name}{suffix}.png"))

def pill():
    skin("pill", (90, 185, 255), (25, 105, 225), (15, 65, 165), radius=58)

def icon_canvas():
    return Image.new("RGBA", (256, 256), (0, 0, 0, 0))

def save_icon(img, name):
    img.save(os.path.join(OUT, f"icon_{name}.png"))

def icons():
    # coin with star
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([28, 34, 228, 234], fill=(215, 140, 10, 255))
    d.ellipse([28, 22, 228, 222], fill=(255, 195, 40, 255))
    d.ellipse([52, 44, 204, 200], fill=(255, 220, 95, 255))
    pts = []
    for i in range(10):
        r = 58 if i % 2 == 0 else 26
        a = -math.pi/2 + i * math.pi/5
        pts.append((128 + r*math.cos(a), 122 + r*math.sin(a)))
    d.polygon(pts, fill=(245, 165, 20, 255))
    d.ellipse([62, 52, 118, 86], fill=(255, 255, 255, 170))
    save_icon(img, "coin")
    # heart
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    for dy, col in [(12, (180, 25, 55, 255)), (0, (250, 55, 85, 255))]:
        d.ellipse([34, 52+dy, 128, 146+dy], fill=col)
        d.ellipse([128, 52+dy, 222, 146+dy], fill=col)
        d.polygon([(44, 118+dy), (212, 118+dy), (128, 228+dy)], fill=col)
    d.ellipse([62, 70, 104, 102], fill=(255, 255, 255, 190))
    save_icon(img, "heart")
    # plus badge
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([30, 40, 226, 236], fill=(35, 145, 45, 255))
    d.ellipse([30, 26, 226, 222], fill=(95, 215, 70, 255))
    d.ellipse([30, 26, 226, 222], outline=(255, 255, 255, 255), width=10)
    d.rounded_rectangle([112, 70, 144, 178], 14, fill=(255, 255, 255, 255))
    d.rounded_rectangle([74, 108, 182, 140], 14, fill=(255, 255, 255, 255))
    save_icon(img, "plus")
    # play triangle
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(76, 48), (76, 216), (208, 132)], fill=(20, 110, 35, 110))
    d.polygon([(70, 38), (70, 206), (202, 122)], fill=(255, 255, 255, 255))
    save_icon(img, "play")
    # map + pin
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle([26, 78, 230, 212], 18, fill=(120, 220, 130, 255),
                        outline=(255, 255, 255, 255), width=8)
    d.line([(92, 82), (92, 208)], fill=(255, 255, 255, 220), width=7)
    d.line([(164, 82), (164, 208)], fill=(255, 255, 255, 220), width=7)
    d.line([(40, 185), (95, 150), (140, 172), (205, 128)],
           fill=(255, 250, 200, 255), width=10)
    d.ellipse([96, 18, 172, 94], fill=(245, 60, 60, 255),
              outline=(255, 255, 255, 255), width=7)
    d.polygon([(108, 82), (160, 82), (134, 140)], fill=(245, 60, 60, 255))
    d.ellipse([120, 42, 148, 70], fill=(255, 255, 255, 255))
    save_icon(img, "map")
    # cart
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.line([(28, 52), (62, 52), (88, 168)], fill=(255, 255, 255, 255), width=17)
    d.polygon([(72, 66), (228, 66), (206, 162), (94, 162)], fill=(255, 255, 255, 255))
    for x in (112, 146, 180):
        d.line([(x, 76), (x-8, 152)], fill=(255, 150, 40, 255), width=9)
    d.line([(82, 112), (216, 112)], fill=(255, 150, 40, 255), width=9)
    for x in (104, 192):
        d.ellipse([x-24, 182, x+24, 230], fill=(70, 70, 90, 255),
                  outline=(255, 255, 255, 255), width=7)
    save_icon(img, "cart")
    # gear
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    for i in range(8):
        a = i * math.pi/4
        x, y = 128+82*math.cos(a), 128+82*math.sin(a)
        d.ellipse([x-30, y-30, x+30, y+30], fill=(225, 235, 250, 255))
    d.ellipse([48, 48, 208, 208], fill=(235, 242, 255, 255))
    d.ellipse([48, 48, 208, 208], outline=(160, 180, 215, 255), width=6)
    d.ellipse([94, 94, 162, 162], fill=(150, 80, 220, 255))
    d.ellipse([70, 62, 118, 92], fill=(255, 255, 255, 200))
    save_icon(img, "gear")
    # question badge
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([30, 40, 226, 236], fill=(15, 95, 190, 255))
    d.ellipse([30, 26, 226, 222], fill=(45, 160, 250, 255))
    d.ellipse([30, 26, 226, 222], outline=(255, 255, 255, 255), width=10)
    f = font(150)
    d.text((128, 118), "?", font=f, fill=(255, 255, 255, 255), anchor="mm")
    save_icon(img, "help")
    # chevron
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.line([(92, 52), (172, 128), (92, 204)], fill=(255, 255, 255, 255),
           width=34, joint="curve")
    save_icon(img, "chevron")

def extra_icons():
    # rainbow ball
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    cols = [(245,60,60),(255,140,40),(255,215,60),(80,205,90),(60,150,250),(155,85,225)]
    for i, c in enumerate(cols):
        d.pieslice([30,30,226,226], start=180+i*30, end=210+i*30, fill=c+(255,))
        d.pieslice([30,30,226,226], start=i*30, end=30+i*30, fill=cols[5-i]+(255,))
    d.ellipse([30,30,226,226], outline=(255,255,255,255), width=8)
    d.ellipse([62,52,118,88], fill=(255,255,255,190))
    save_icon(img, "rainbow")
    # flame
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.polygon([(128,18),(168,86),(205,120),(198,185),(160,228),(96,228),(58,185),(52,125),(88,88),(104,52)],
              fill=(250,110,20,255))
    d.polygon([(128,88),(158,132),(172,168),(152,212),(104,212),(84,168),(98,128)],
              fill=(255,180,35,255))
    d.ellipse([104,150,152,216], fill=(255,235,150,255))
    save_icon(img, "flame")
    # lifebuoy
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([28,28,228,228], fill=(255,255,255,255))
    for a in (45,135,225,315):
        import math as m
        x,y=128+72*m.cos(m.radians(a)),128+72*m.sin(m.radians(a))
        d.ellipse([x-34,y-34,x+34,y+34], fill=(245,80,60,255))
    d.ellipse([88,88,168,168], fill=(40,150,245,255))
    d.ellipse([28,28,228,228], outline=(200,220,245,255), width=6)
    save_icon(img, "lifebuoy")
    # green check badge + empty box
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([36,44,220,228], fill=(35,160,55,255))
    d.ellipse([36,30,220,214], fill=(95,215,80,255))
    d.ellipse([36,30,220,214], outline=(255,255,255,255), width=10)
    d.line([(82,126),(116,162),(178,88)], fill=(255,255,255,255), width=30, joint="curve")
    save_icon(img, "check")
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle([52,52,204,204], 28, fill=(255,255,255,255),
                        outline=(190,200,215,255), width=10)
    save_icon(img, "box")
    # gold star
    img = icon_canvas(); d = ImageDraw.Draw(img, "RGBA")
    pts=[]
    for i in range(10):
        r=92 if i%2==0 else 42; a=-math.pi/2+i*math.pi/5
        pts.append((128+r*math.cos(a),132+r*math.sin(a)))
    d.polygon([(x,y+10) for x,y in pts], fill=(215,140,10,255))
    d.polygon(pts, fill=(255,205,55,255))
    save_icon(img, "star")
    # bunting strip for popup top edge
    img = Image.new("RGBA", (920,150), (0,0,0,0))
    bunting(img, 18, 42, x0=-20, x1=940, n=9)
    img.save(os.path.join(OUT, "bunting.png"))


if __name__ == "__main__":
    background(); title(); pill(); icons()
    skin("play", (150, 235, 70), (55, 185, 35), (30, 125, 25))
    skin("blue", (95, 200, 255), (20, 115, 235), (12, 70, 175))
    skin("orange", (255, 190, 70), (250, 120, 15), (195, 80, 5))
    skin("purple", (205, 120, 255), (135, 55, 225), (95, 30, 175))
    skin("teal", (80, 230, 225), (10, 175, 195), (5, 120, 145))
    skin("grey", (205, 220, 235), (140, 160, 185), (105, 125, 155))
    skin("card_pink", (240, 250, 255), (205, 230, 255), (235, 45, 165))
    skin("card_orange", (255, 250, 235), (255, 235, 205), (250, 130, 20))
    extra_icons()
    cloud(560, 340).save(os.path.join(OUT, "cloud.png"))
    print("home 3d art ->", OUT, sorted(os.listdir(OUT)))
