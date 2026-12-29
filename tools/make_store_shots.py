#!/usr/bin/env python3
"""Compose App Store frames for Compile Errors: One Space.

Outputs into store/:
    iphone-01..08.png   1320x2868  (iPhone 6.9")
    ipad-01..06.png     2064x2752  (iPad 13")
Raw captures: shots_tall/ (360x780) and shots_wide/ (480x640).
Palette: midnight indigo, terminal cyan, alert red, amber.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "web", "fonts")
F_BLACK = os.path.join(FONT_DIR, "Lato-Black.ttf")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_SEMI = os.path.join(FONT_DIR, "Lato-Semibold.ttf")
F_MONO = os.path.join(FONT_DIR, "ShareTechMono-Regular.ttf")

BG_TOP = (5, 8, 20)
BG_MID = (14, 26, 58)
BG_BOT = (5, 8, 20)
TEXT = (231, 238, 251)
CYAN = (103, 232, 249)
TEAL = (94, 234, 212)
AMBER = (255, 200, 87)
RED = (255, 77, 95)
RED_SOFT = (255, 139, 150)
VIOLET = (196, 181, 253)
MUTED = (142, 163, 198)

SHOTS_IPHONE = [
    ("01_title.png", "COMPILE ERRORS  /  VOLUME II", "ONE WRONG\nCHARACTER.\nONE WAY BACK.", CYAN),
    ("02_archive_01_fresh.png", "EIGHTY BROKEN FILES", "FIND THE\nBROKEN TOKEN.", AMBER),
    ("03_archive_01_cursor.png", "THREE REPAIRS", "ONE OF THEM\nIS EXACT.", CYAN),
    ("04_archive_01_solved.png", "NO MISSES  /  NO HINTS", "FIRST TRY.\nONE-LINE FIX.", TEAL),
    ("05_archive_02_validator.png", "STUCK AT 02:17", "THE VALIDATOR\nPOINTS TO\nTHE LINE.", RED_SOFT),
    ("06_archive_02_solved.png", "NO LIVES  /  NO TIMER", "JUST READ\nTHE FILE.", AMBER),
    ("10_six_shifts.png", "SIX SHIFTS  /  80 ARCHIVES", "ONE LONG\nNIGHT SHIFT.", CYAN),
    ("11_error_codex.png", "EIGHT SYNTAX FAULTS", "LEARN EVERY\nBROKEN TOKEN.", VIOLET),
]
SHOTS_IPAD = [
    ("01_title.png", "COMPILE ERRORS  /  VOLUME II", "ONE WRONG\nCHARACTER.\nONE WAY BACK.", CYAN),
    ("10_six_shifts.png", "SIX SHIFTS  /  80 ARCHIVES", "ONE LONG\nNIGHT SHIFT.", CYAN),
    ("09_archive_56_wrong_bracket.png", "A CLOSING BRACE OUT OF PLACE", "COUNT THE\nOPENS.\nCHECK THE CLOSE.", AMBER),
    ("11_error_codex.png", "EIGHT SYNTAX FAULTS", "LEARN EVERY\nBROKEN TOKEN.", VIOLET),
    ("12_daily_alert.png", "A FRESH DAILY ALERT", "ONE FAULT\nEVERY DAY.", TEAL),
    ("14_settings.png", "QUIET BY DESIGN", "OFFLINE.\nNO ADS. NO IAP.", TEAL),
]
FOOTER = "OFFLINE  /  NO ADS  /  NO IAP  /  NO ACCOUNT"


def font(path, size):
    return ImageFont.truetype(path, size)


def vertical_gradient(w, h, top, mid, bottom):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        d.line([(0, y), (w, y)], fill=c)
    return img


def add_grid(img, step, color):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for x in range(0, w, step):
        d.line([(x, 0), (x, h)], fill=color, width=2)
    for y in range(0, h, step):
        d.line([(0, y), (w, y)], fill=color, width=2)
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def add_glow(img, cx, cy, rx, ry, color, strength):
    w, h = img.size
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=color + (int(255 * strength),))
    ov = ov.filter(ImageFilter.GaussianBlur(max(rx, ry) * 0.45))
    return Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")


def draw_spaced(draw, text, x, y, fnt, fill, spacing):
    for ch in text:
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += draw.textlength(ch, font=fnt) + spacing
    return x


def draw_block(draw, text, x, y, fnt, fill, line_gap):
    for line in text.split("\n"):
        draw.text((x, y), line, font=fnt, fill=fill)
        y += fnt.size + line_gap
    return y


def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


def compose(raw_path, kicker, head, accent, out_size, layout):
    W, H = out_size
    base = vertical_gradient(W, H, BG_TOP, BG_MID, BG_BOT)
    base = add_grid(base, layout["grid"], (24, 40, 78, 90))
    base = add_glow(base, W * 0.08, H * 0.08, W * 0.42, W * 0.42, (45, 160, 190), 0.20)
    base = add_glow(base, W * 0.94, H * 0.72, W * 0.40, W * 0.38, (200, 45, 65), 0.12)
    draw = ImageDraw.Draw(base)

    x0 = layout["margin"]
    fk = font(F_MONO, layout["kicker"])
    fh = font(F_BLACK, layout["head"])
    ff = font(F_MONO, layout["footer"])

    # Alert bar + kicker
    draw.rectangle([x0, layout["kicker_y"] - 2, x0 + layout["bar_w"], layout["kicker_y"] + layout["kicker"] + 2], fill=accent)
    draw_spaced(draw, kicker, x0 + layout["bar_w"] + 26, layout["kicker_y"], fk, accent, layout["kicker_sp"])

    # Headline
    end_y = draw_block(draw, head, x0 - 4, layout["head_y"], fh, TEXT, layout["line_gap"])
    # Short cyan rule under headline
    ry = end_y + 18
    draw.rectangle([x0, ry, x0 + layout["rule"], ry + layout["rule_h"]], fill=accent)

    shot = Image.open(raw_path).convert("RGB")
    sw = layout["shot_w"]
    sh = int(round(sw * shot.size[1] / shot.size[0]))
    shot = shot.resize((sw, sh), Image.LANCZOS)
    sx = (W - sw) // 2
    sy = max(ry + layout["rule_h"] + layout["shot_gap"], layout["shot_min_y"])

    # Offset terminal card behind the device
    back = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(back)
    bd.rounded_rectangle([sx - layout["frame"], sy + 26, sx + sw + layout["frame"], sy + sh + 26],
                         radius=layout["radius"] + 10, fill=(15, 25, 48, 235), outline=(54, 80, 125, 255), width=4)
    base = Image.alpha_composite(base.convert("RGBA"), back).convert("RGB")

    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([sx + 8, sy + 30, sx + sw + 8, sy + sh + 30], radius=layout["radius"], fill=(0, 0, 0, 225))
    shadow = shadow.filter(ImageFilter.GaussianBlur(32))
    base = Image.alpha_composite(base.convert("RGBA"), shadow).convert("RGB")

    mask = rounded_mask((sw, sh), layout["radius"])
    base.paste(shot, (sx, sy), mask)
    draw = ImageDraw.Draw(base)
    draw.rounded_rectangle([sx - 2, sy - 2, sx + sw + 1, sy + sh + 1], radius=layout["radius"] + 2,
                           outline=(231, 238, 251, 90), width=layout["border"])
    draw.rounded_rectangle([sx - 7, sy - 7, sx + sw + 6, sy + sh + 6], radius=layout["radius"] + 7,
                           outline=accent + (190,), width=layout["border"])

    # Footer
    fy = H - layout["footer_y"]
    draw.line([(x0, fy - 30), (W - x0, fy - 30)], fill=(54, 80, 125, 255), width=3)
    draw_spaced(draw, FOOTER, x0, fy, ff, MUTED, layout["footer_sp"])
    # Tiny right-side status lamp
    draw.rectangle([W - x0 - 64, fy + 2, W - x0 - 24, fy + 28], fill=accent)
    return base


LAYOUT_IPHONE = dict(
    margin=78, grid=72, bar_w=14, kicker=36, kicker_y=84, kicker_sp=7,
    head=120, head_y=146, line_gap=0, rule=188, rule_h=14,
    shot_w=842, shot_gap=58, shot_min_y=720, radius=64, border=7, frame=24,
    footer=30, footer_y=94, footer_sp=5,
)
LAYOUT_IPAD = dict(
    margin=108, grid=104, bar_w=20, kicker=46, kicker_y=96, kicker_sp=10,
    head=148, head_y=172, line_gap=2, rule=250, rule_h=18,
    shot_w=1180, shot_gap=68, shot_min_y=796, radius=80, border=9, frame=30,
    footer=36, footer_y=92, footer_sp=8,
)


def main():
    tall = os.path.join(ROOT, "shots_tall")
    wide = os.path.join(ROOT, "shots_wide")
    out = os.path.join(ROOT, "store")
    os.makedirs(out, exist_ok=True)
    made = 0
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPHONE, 1):
        img = compose(os.path.join(tall, name), kicker, head, accent, (1320, 2868), LAYOUT_IPHONE)
        p = os.path.join(out, "iphone-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    for i, (name, kicker, head, accent) in enumerate(SHOTS_IPAD, 1):
        img = compose(os.path.join(wide, name), kicker, head, accent, (2064, 2752), LAYOUT_IPAD)
        p = os.path.join(out, "ipad-%02d.png" % i)
        img.save(p)
        made += 1
        print("wrote", p, img.size)
    print("frames:", made)


if __name__ == "__main__":
    main()