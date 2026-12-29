#!/usr/bin/env python3
"""Build docs/contact_sheet.png (14 captures at 360x640) for review and delivery."""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT_DIR = os.path.join(ROOT, "web", "fonts")
F_BOLD = os.path.join(FONT_DIR, "Lato-Bold.ttf")
F_REG = os.path.join(FONT_DIR, "Lato-Regular.ttf")

BG = (7, 11, 24)
TEXT = (231, 238, 251)
CYAN = (103, 232, 249)
MUTED = (142, 163, 198)

SHOTS = [
    ("01_title.png", "01 / TITLE"),
    ("02_archive_01_fresh.png", "02 / ARCHIVE 01 FRESH"),
    ("03_archive_01_cursor.png", "03 / CURSOR ON BAD TOKEN"),
    ("04_archive_01_solved.png", "04 / ONE-LINE FIX"),
    ("05_archive_02_validator.png", "05 / VALIDATOR REVEALS LINE"),
    ("06_archive_02_solved.png", "06 / RESTORED"),
    ("07_archive_15_change_window.png", "07 / ARCHIVE 15 CHANGE WINDOW"),
    ("08_archive_31_cursor.png", "08 / ARCHIVE 31 MISSPELLED KEY"),
    ("09_archive_56_wrong_bracket.png", "09 / ARCHIVE 56 WRONG BRACKET"),
    ("10_six_shifts.png", "10 / THE SIX SHIFTS"),
    ("11_error_codex.png", "11 / ERROR CODEX"),
    ("12_daily_alert.png", "12 / DAILY ALERT"),
    ("13_daily_solved.png", "13 / DAILY SOLVED"),
    ("14_settings.png", "14 / SETTINGS"),
]

COLS = 4
CELL_W, CELL_H = 360, 640
PAD = 26
CAP_H = 54


def main():
    rows = (len(SHOTS) + COLS - 1) // COLS
    head_h = 118
    W = PAD + COLS * (CELL_W + PAD)
    H = head_h + rows * (CELL_H + CAP_H + PAD) + PAD
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    fb = ImageFont.truetype(F_BOLD, 34)
    fr = ImageFont.truetype(F_REG, 20)
    title = "ONE SPACE  /  M2 CAPTURE SHEET"
    tw = d.textlength(title, font=fb)
    d.text(((W - tw) / 2, 32), title, font=fb, fill=TEXT)
    sub = "14 captures at 360x640  /  Godot 4.8  /  80 archives + 366 daily alerts  /  English only"
    sw = d.textlength(sub, font=fr)
    d.text(((W - sw) / 2, 78), sub, font=fr, fill=CYAN)
    for i, (name, cap) in enumerate(SHOTS):
        r, c = divmod(i, COLS)
        x = PAD + c * (CELL_W + PAD)
        y = head_h + r * (CELL_H + CAP_H + PAD)
        im = Image.open(os.path.join(ROOT, "shots", name)).convert("RGB")
        sheet.paste(im, (x, y))
        d.rectangle([x - 1, y - 1, x + CELL_W, y + CELL_H], outline=(54, 80, 125))
        cw = d.textlength(cap, font=fr)
        d.text((x + (CELL_W - cw) / 2, y + CELL_H + 14), cap, font=fr, fill=MUTED)
    out = os.path.join(ROOT, "docs", "contact_sheet.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()