#!/usr/bin/env python3
"""Standard Issue app icon: Florida-noir shield badge, gold on deep teal.
Palmetto fronds + sunset stripes + gator silhouette + star. Original art."""
import math, os, pathlib
from PIL import Image, ImageDraw, ImageFilter

# Project root is the parent of tools/, so this runs from any checkout.
# Set SI_ICON_OUT to write the preview sheet somewhere other than the repo.
ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = pathlib.Path(os.environ.get("SI_ICON_OUT", ROOT))
SS = 4  # supersample

TEAL_TOP = (7, 42, 51)      # deep teal-navy
TEAL_BOT = (13, 74, 74)
GOLD = (232, 184, 75)
GOLD_DK = (176, 128, 38)
CREAM = (250, 240, 214)
SUNSET = [(244, 162, 97), (238, 120, 84), (214, 84, 84)]
GREEN = (74, 180, 110)
GREEN_DK = (38, 120, 72)
INK = (6, 30, 36)

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def background(size):
    img = Image.new("RGB", (size, size), TEAL_TOP)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(size):
        d.line([(0, y), (size, y)], fill=lerp(TEAL_TOP, TEAL_BOT, y / size))
    # sunset stripes low
    for i, c in enumerate(SUNSET):
        y0 = int(size * (0.66 + i * 0.075))
        d.rectangle([0, y0, size, y0 + int(size * 0.038)], fill=c + (210,))
    # subtle vignette dots (stars)
    for (x, y, r) in [(0.14,0.16,0.008),(0.86,0.12,0.010),(0.78,0.30,0.007),(0.20,0.34,0.006),(0.90,0.44,0.006)]:
        d.ellipse([size*(x-r), size*(y-r), size*(x+r), size*(y+r)], fill=CREAM + (160,))
    return img

def _bez(p0, p1, p2, n=14):
    pts=[]
    for i in range(n+1):
        t=i/n
        x=(1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0]
        y=(1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]
        pts.append((x,y))
    return pts

def shield_points(cx, cy, w, h):
    top=(cx, cy-h/2)
    tl=(cx-w/2, cy-h/2+h*0.12); tr=(cx+w/2, cy-h/2+h*0.12)
    ml=(cx-w/2, cy+h*0.10); mr=(cx+w/2, cy+h*0.10)
    bot=(cx, cy+h/2)
    pts=[top, tr, mr]
    pts+=_bez(mr, (cx+w/2, cy+h*0.34), bot)[1:]
    pts+=_bez(bot, (cx-w/2, cy+h*0.34), ml)[1:]
    pts+=[tl]
    return pts

def draw_emblem(d, size, mono=False):
    cx, cy = size/2, size*0.52
    w, h = size*0.62, size*0.72
    gold = (255,255,255) if mono else GOLD
    gold_dk = (255,255,255) if mono else GOLD_DK
    cream = (255,255,255) if mono else CREAM
    green = (255,255,255) if mono else GREEN
    green_dk = (255,255,255) if mono else GREEN_DK
    ink = (0,0,0,0) if mono else INK
    # shield fill + double gold rim
    outer = shield_points(cx, cy, w, h)
    if not mono:
        d.polygon(outer, fill=(9, 52, 58, 255))
    d.line(outer + [outer[0]], fill=gold, width=int(size*0.028), joint="curve")
    inner = shield_points(cx, cy, w*0.88, h*0.90)
    d.line(inner + [inner[0]], fill=gold_dk, width=int(size*0.012), joint="curve")
    # sun disc with sunset bands (clipped roughly by drawing inside shield width)
    sx, sy, sr = cx, cy - h*0.10, size*0.155
    if not mono:
        for i, c in enumerate([(250,205,110)] + SUNSET):
            d.pieslice([sx-sr, sy-sr, sx+sr, sy+sr], start=180, end=360, fill=c+(255,))
            # band stripes across lower sun
        for i, c in enumerate(SUNSET):
            yy = sy - sr*0.15 + i*sr*0.34
            half = math.sqrt(max(0.0, sr*sr - (yy-sy)**2))
            d.rectangle([sx-half, yy, sx+half, yy+sr*0.20], fill=c+(255,))
        d.arc([sx-sr, sy-sr, sx+sr, sy+sr], 180, 360, fill=gold, width=int(size*0.014))
    else:
        d.arc([sx-sr, sy-sr, sx+sr, sy+sr], 180, 360, fill=gold, width=int(size*0.02))
    # palmetto trunk
    tx, ty = cx, cy + h*0.30
    d.line([(tx, ty), (cx, sy - sr*0.25)], fill=green_dk, width=int(size*0.030))
    # fronds: arcing tapered strokes from crown
    crown = (cx, sy - sr*0.30)
    for ang_deg, length, droop in [(-80,0.26,0.08),(-50,0.30,0.14),(-22,0.32,0.20),(6,0.32,0.22),
                                    (34,0.31,0.18),(60,0.28,0.12),(86,0.23,0.07)]:
        ang = math.radians(ang_deg - 90)
        pts = []
        for t in [i/16 for i in range(17)]:
            x = crown[0] + math.cos(ang) * size*length*t
            y = crown[1] + math.sin(ang) * size*length*t + size*droop*t*t
            pts.append((x, y))
        for i in range(len(pts)-1):
            wd = max(2, int(size*0.030*(1 - i/len(pts)*0.7)))
            d.line([pts[i], pts[i+1]], fill=green, width=wd)
        # leaflets
        for t in [0.55, 0.8]:
            bx = crown[0] + math.cos(ang)*size*length*t
            by = crown[1] + math.sin(ang)*size*length*t + size*droop*t*t
            for sgn in (-1, 1):
                la = ang + sgn*0.9
                d.line([(bx, by), (bx + math.cos(la)*size*0.055, by + math.sin(la)*size*0.055)],
                       fill=green, width=max(2, int(size*0.010)))
    # coconuts
    for dx in (-0.035, 0.035):
        r = size*0.026
        d.ellipse([crown[0]+size*dx-r, crown[1]+size*0.01-r, crown[0]+size*dx+r, crown[1]+size*0.01+r], fill=gold_dk)
    # gator silhouette along shield base (side profile, tail left, snout right)
    gy = cy + h*0.315
    g = [(cx-w*0.34, gy), (cx-w*0.26, gy-size*0.028), (cx-w*0.10, gy-size*0.040),
         (cx+w*0.06, gy-size*0.044), (cx+w*0.16, gy-size*0.058), (cx+w*0.24, gy-size*0.052),
         (cx+w*0.35, gy-size*0.030), (cx+w*0.36, gy-size*0.012), (cx+w*0.24, gy-size*0.004),
         (cx+w*0.18, gy+size*0.012), (cx+w*0.10, gy+size*0.012), (cx+w*0.08, gy+size*0.034),
         (cx+w*0.03, gy+size*0.034), (cx+w*0.01, gy+size*0.012), (cx-w*0.16, gy+size*0.012),
         (cx-w*0.18, gy+size*0.034), (cx-w*0.23, gy+size*0.034), (cx-w*0.25, gy+size*0.010)]
    if mono:
        d.polygon(g, fill=(255,255,255,255))
    else:
        d.polygon(g, fill=(28, 96, 66, 255))
        # back ridges + eye
        for i in range(5):
            rx = cx - w*0.20 + i*w*0.09
            d.polygon([(rx, gy-size*0.042), (rx+size*0.016, gy-size*0.062), (rx+size*0.032, gy-size*0.042)], fill=green_dk)
        er = size*0.011
        ex, ey = cx + w*0.205, gy - size*0.046
        d.ellipse([ex-er, ey-er, ex+er, ey+er], fill=GOLD)
    # star above shield peak
    star_c = (cx, cy - h/2 - size*0.005)
    # (kept inside: small gold star at top inside rim)
    sc = (cx, cy - h*0.415)
    R, r2 = size*0.034, size*0.014
    pts = []
    for i in range(10):
        ang = -math.pi/2 + i*math.pi/5
        rad = R if i % 2 == 0 else r2
        pts.append((sc[0] + math.cos(ang)*rad, sc[1] + math.sin(ang)*rad))
    d.polygon(pts, fill=gold)

def render(size, mode):
    big = size * SS
    if mode == "background":
        img = background(big).convert("RGBA")
    elif mode == "foreground":
        img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        # adaptive safe zone: emblem within centre ~66%
        draw_emblem(d, big, mono=False)
    elif mode == "monochrome":
        img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        d = ImageDraw.Draw(img, "RGBA")
        draw_emblem(d, big, mono=True)
    else:  # main: bg + emblem slightly larger
        img = background(big).convert("RGBA")
        d = ImageDraw.Draw(img, "RGBA")
        draw_emblem(d, big, mono=False)
    return img.resize((size, size), Image.LANCZOS)

if __name__ == "__main__":
    render(512, "main").save(ROOT / "icon.png")
    render(432, "foreground").save(ROOT / "icon_foreground.png")
    render(432, "background").save(ROOT / "icon_background.png")
    render(432, "monochrome").save(ROOT / "icon_monochrome.png")
    # preview sheet 2400x1080: masks + sizes
    W, H = 2400, 1080
    sheet = Image.new("RGB", (W, H), (18, 24, 28))
    d = ImageDraw.Draw(sheet, "RGBA")
    main = render(512, "main")
    fg = render(432, "foreground"); bg = render(432, "background")
    adaptive = bg.copy(); adaptive.alpha_composite(fg)
    def masked(img, shape, size):
        im = img.resize((size, size), Image.LANCZOS).convert("RGBA")
        mask = Image.new("L", (size*4, size*4), 0)
        md = ImageDraw.Draw(mask)
        if shape == "circle":
            md.ellipse([0, 0, size*4, size*4], fill=255)
        elif shape == "squircle":
            md.rounded_rectangle([0, 0, size*4, size*4], radius=int(size*4*0.38), fill=255)
        else:
            md.rounded_rectangle([0, 0, size*4, size*4], radius=int(size*4*0.18), fill=255)
        mask = mask.resize((size, size), Image.LANCZOS)
        out = Image.new("RGBA", (size, size), (0,0,0,0))
        out.paste(im, (0, 0), mask)
        return out
    labels = []
    x = 90
    for shape, lab in [("circle", "adaptive / circle"), ("squircle", "adaptive / squircle"), ("rounded", "legacy rounded")]:
        sheet.paste(masked(adaptive if shape != "rounded" else main, shape, 430), (x, 150), masked(adaptive if shape != "rounded" else main, shape, 430))
        labels.append((x + 215, 620, lab)); x += 520
    # sizes row on light + dark
    d.rectangle([90, 720, 2310, 1010], fill=(235, 238, 240))
    sx = 140
    for sz in (192, 144, 96, 72, 48, 36, 24):
        sheet.paste(masked(adaptive, "circle", sz), (sx, 760), masked(adaptive, "circle", sz))
        labels.append((sx + sz//2, 962, f"{sz}px")); sx += sz + 90
    try:
        from PIL import ImageFont
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 44)
        small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 34)
    except Exception:
        font = small = None
    d.text((90, 60), "Standard Issue — app icon (Florida-noir shield, palmetto, sunset, gator)", fill=(240,240,240), font=font)
    for (lx, ly, lab) in labels:
        d.text((lx, ly), lab, fill=(200,205,210) if ly < 700 else (40,45,50), font=small, anchor="ma")
    sheet.save(OUT / "screenshot-v0.3-icon-sheet.png")
    print("icon assets written")
