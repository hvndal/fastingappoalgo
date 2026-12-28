# usage (from the repo root): python3 marketing/aso/screenshots/compose.py <folder of simulator captures>
# Composes headline + real capture. Captures are only ever scaled down.
import sys, os
from PIL import Image, ImageDraw, ImageFont
SRC = sys.argv[1]
ROOT = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(ROOT, "../../../Shared/Fonts")
CREAM, INK, EMBER, NIGHT, RUST = "#F2ECE0", "#1F1B18", "#E8722F", "#1B2140", "#9C4410"
# (capture, headline lines, small line, background, headline colour, small-line colour)
SLOTS = [
 ("home-9h", ["A FASTING TIMER", "AT A GLANCE"], "Time since your last meal, in pixel art", CREAM, INK, RUST),
 ("religious-picker", ["RAMADAN, JEWISH", "& CUSTOM FASTS"], "Times worked out on your phone", INK, CREAM, EMBER),
 ("religious-ramadan", ["COUNT DOWN", "TO RAMADAN"], "Suhoor and iftar reminders. Confirm locally.", NIGHT, CREAM, "#FFD46B"),
 ("religious-dry", ["YOUR WINDOW,", "COUNTED DOWN"], "Sunrise, sunset or your own times", EMBER, INK, INK),
 ("religious-jewish", ["JEWISH FAST DAYS", "AHEAD OF TIME"], "Start times for your city. Confirm locally.", CREAM, INK, RUST),
 ("backdate", ["FORGOT TO TAP?", "SET THE TIME"], "Start from your last bite", INK, CREAM, EMBER),
 ("home-eating", ["NO ACCOUNT.", "NO ADS."], "No history kept. Works offline.", EMBER, INK, INK),
]
def font(name, size): return ImageFont.truetype(os.path.join(FONTS, name), size)
def compose(W, H, folder):
    k = W / 1320
    out = os.path.join(ROOT, "en-US", folder); os.makedirs(out, exist_ok=True)
    for n, (cap, lines, small, bg, fg, sub) in enumerate(SLOTS, 1):
        img = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(img)
        head = font("SofiaSansExtraCondensed-ExtraBold.ttf", round(176 * k))
        body = font("InstrumentSans-SemiBold.ttf", round(52 * k))
        for i, t in enumerate(lines):
            assert d.textlength(t, font=head) < W - 80 * k, t
            d.text((W / 2, (78 + i * 158) * k), t, font=head, fill=fg, anchor="ma")
        assert d.textlength(small, font=body) < W - 60 * k, small
        d.text((W / 2, 422 * k), small, font=body, fill=sub, anchor="ma")
        shot = Image.open(os.path.join(SRC, cap + ".png")).convert("RGB")
        sw = round(1040 * k); sh = round(sw * shot.height / shot.width)
        assert sw <= shot.width, "would upscale"
        shot = shot.resize((sw, sh), Image.LANCZOS)
        x, y = (W - sw) // 2, H - sh - round(52 * k)
        r, b = round(108 * k), round(16 * k)
        d.rounded_rectangle((x - b, y - b, x + sw + b, y + sh + b), r + b, fill="#0B0A09")
        mask = Image.new("L", (sw * 4, sh * 4), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw * 4, sh * 4), r * 4, fill=255)
        img.paste(shot, (x, y), mask.resize((sw, sh), Image.LANCZOS))
        img.save(os.path.join(out, f"{n:02d}.png"), optimize=True)
        print(folder, f"{n:02d}", cap, img.size, img.mode, "scale %.3f" % (sw / 1206))
compose(1320, 2868, "iphone")
compose(1206, 2622, "iphone-medium")
w = os.path.join(ROOT, "en-US", "watch"); os.makedirs(w, exist_ok=True)
for n, cap in enumerate(["watch-9h", "watch-dry", "watch-eating"], 1):
    Image.open(os.path.join(SRC, cap + ".png")).convert("RGB").save(os.path.join(w, f"{n:02d}.png"), optimize=True)
