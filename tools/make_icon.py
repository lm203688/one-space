"""Draw the 1024x1024 opaque app icon for Compile Errors: One Space."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "icon.png"
FONTS = ROOT / "assets" / "fonts"

W = H = 1024
img = Image.new("RGB", (W, H), "#070b18")
d = ImageDraw.Draw(img)

# Vertical indigo gradient
for y in range(H):
    t = y / (H - 1)
    r = int(7 + (16 - 7) * t)
    g = int(11 + (27 - 11) * t)
    b = int(24 + (58 - 24) * t)
    d.line([(0, y), (W, y)], fill=(r, g, b))

# Faint blueprint grid
for x in range(0, W, 64):
    d.line([(x, 0), (x, H)], fill=(18, 30, 58), width=2)
for y in range(0, H, 64):
    d.line([(0, y), (W, y)], fill=(18, 30, 58), width=2)

# Alarm glow
glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for rad, alpha in [(430, 12), (340, 16), (260, 22), (190, 28)]:
    gd.ellipse([W // 2 - rad, H // 2 - rad + 20, W // 2 + rad, H // 2 + rad + 20], fill=(255, 77, 95, alpha))
img = Image.alpha_composite(img.convert("RGBA"), glow).convert("RGB")
d = ImageDraw.Draw(img)

# Terminal window
margin = 112
top = 142
bottom = 880
d.rounded_rectangle([margin, top, W - margin, bottom], radius=74, fill="#0f1930", outline="#36507d", width=12)
d.rounded_rectangle([margin + 8, top + 8, W - margin - 8, top + 105], radius=58, fill="#162341")
d.rectangle([margin + 8, top + 62, W - margin - 8, top + 105], fill="#162341")
for i, col in enumerate(["#ff4d5f", "#ffc857", "#5eead4"]):
    cx = margin + 68 + i * 52
    d.ellipse([cx - 17, top + 44, cx + 17, top + 78], fill=col)
d.text((margin + 224, top + 42), "master.json", font=ImageFont.truetype(str(FONTS / "ShareTechMono-Regular.ttf"), 44), fill="#8ea3c6")

# Brace pair and red cursor
brace_font = ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 430)
b1 = "{"
b2 = "}"
d.text((178, 282), b1, font=brace_font, fill="#67e8f9")
d.text((632, 282), b2, font=brace_font, fill="#67e8f9")
# Missing space / alarm cursor between the braces
d.rounded_rectangle([474, 420, 550, 620], radius=10, fill="#ff4d5f")
d.rounded_rectangle([458, 654, 566, 690], radius=10, fill="#ffc857")
# Small red caret ticks under cursor
d.polygon([(452, 726), (512, 690), (572, 726)], fill="#ff8b96")

d.text((W // 2, 838), "ONE SPACE", font=ImageFont.truetype(str(FONTS / "Lato-Black.ttf"), 58), fill="#e7eefb", anchor="mm")

img.save(OUT, "PNG")
print("wrote", OUT, img.size, img.mode)