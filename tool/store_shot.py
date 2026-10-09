"""Ham ekran görüntüsünü Play Store tanıtım görseline çevirir.
python store_shot.py <ham.png> <çıktı.png> "<başlık satır 1>|<satır 2>" "<alt başlık>"
"""
import random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

src, out, title, sub = sys.argv[1:5]
W, H = 1080, 1920
GOLD_HI, GOLD_LO = (255, 226, 150), (214, 160, 60)
F = 'C:/Windows/Fonts/'

# --- arka plan: oyunun mor gecesi, dikey degrade + yumuşak ışık lekeleri ---
bg = Image.new('RGB', (W, H))
top, bot = (52, 28, 104), (12, 8, 34)
px = bg.load()
for y in range(H):
    t = y / (H - 1)
    c = tuple(round(top[i] + (bot[i] - top[i]) * t) for i in range(3))
    for x in range(W):
        px[x, y] = c
glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.ellipse((140, 520, 940, 1500), fill=(170, 110, 255, 70))   # telefonun arkası
gd.ellipse((240, -160, 840, 360), fill=(255, 200, 90, 45))     # başlığın üstü
glow = glow.filter(ImageFilter.GaussianBlur(140))
bg = Image.alpha_composite(bg.convert('RGBA'), glow)

rnd = random.Random(7)
stars = ImageDraw.Draw(bg)
for _ in range(140):
    x, y, r = rnd.randrange(W), rnd.randrange(H), rnd.choice([1, 1, 1, 2, 2, 3])
    if 60 < y < 440 and 30 < x < 1050:  # yazıların üstüne düşmesin
        continue
    a = rnd.randrange(70, 200)
    stars.ellipse((x - r, y - r, x + r, y + r), fill=(255, 245, 220, a))

# --- başlık: altın degrade yazı ---
def gold_text(img, text, font, cy):
    d = ImageDraw.Draw(img)
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    w, h = r - l, b - t
    x, y = (W - w) // 2 - l, cy - h // 2 - t
    mask = Image.new('L', (W, H))
    ImageDraw.Draw(mask).text((x, y), text, font=font, fill=255)
    grad = Image.new('RGBA', (W, H))
    gp = ImageDraw.Draw(grad)
    for yy in range(cy - h, cy + h):
        tt = min(max((yy - (cy - h // 2)) / max(h, 1), 0), 1)
        gp.line([(0, yy), (W, yy)], fill=tuple(round(GOLD_HI[i] + (GOLD_LO[i] - GOLD_HI[i]) * tt) for i in range(3)) + (255,))
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    shadow.paste((255, 190, 80, 110), mask=mask.filter(ImageFilter.GaussianBlur(14)))
    img.alpha_composite(shadow)
    img.paste(grad, mask=mask)

def fit(path, size, texts, maxw=920):
    # En uzun satır genişliğe sığana kadar küçült.
    m = ImageDraw.Draw(Image.new('L', (1, 1)))
    while size > 30:
        f = ImageFont.truetype(path, size)
        if max(m.textlength(t, font=f) for t in texts) <= maxw:
            return f
        size -= 2
    return f

lines = title.split('|')
tf = fit(F + 'georgiab.ttf', 92, lines)
cy = 150
for ln in lines:
    gold_text(bg, ln, tf, cy)
    cy += 112
sf = fit(F + 'segoeui.ttf', 44, [sub], 940)
d = ImageDraw.Draw(bg)
sw = d.textlength(sub, font=sf)
d.text(((W - sw) / 2, cy - 18), sub, font=sf, fill=(214, 200, 245))

# --- telefon çerçevesi ---
shot = Image.open(src).convert('RGBA')
S = 0.70
sw_, sh_ = round(shot.width * S), round(shot.height * S)
shot = shot.resize((sw_, sh_), Image.LANCZOS)
pad, rad = 20, 74
fw, fh = sw_ + pad * 2, sh_ + pad * 2
fx, fy = (W - fw) // 2, H - fh - 70

sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
ImageDraw.Draw(sh).rounded_rectangle((fx, fy + 30, fx + fw, fy + fh + 30), rad, fill=(0, 0, 0, 170))
bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(40)))
fd = ImageDraw.Draw(bg)
fd.rounded_rectangle((fx, fy, fx + fw, fy + fh), rad, fill=(18, 12, 38))
fd.rounded_rectangle((fx, fy, fx + fw, fy + fh), rad, outline=(226, 180, 90), width=4)
fd.rounded_rectangle((fx + 7, fy + 7, fx + fw - 7, fy + fh - 7), rad - 7, outline=(90, 64, 40), width=2)
m = Image.new('L', shot.size)
ImageDraw.Draw(m).rounded_rectangle((0, 0, sw_ - 1, sh_ - 1), rad - pad, fill=255)
bg.paste(shot, (fx + pad, fy + pad), m)

bg.convert('RGB').save(out, optimize=True)
print(out, bg.size)
