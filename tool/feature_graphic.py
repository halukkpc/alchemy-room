"""Play Store öne çıkan görselini (1024×500) üretir.

python feature_graphic.py <çıktı.png> "<slogan>"

Solda altın "Alchemy Room" başlığı ve slogan, sağda Büyük Eser'in dört
evresinden Felsefe Taşı'na çıkan küreler. Play bu görselin ortasına bazen
oynatma düğmesi koyar ve kenarlarını kırpabilir; yazılar bu yüzden sol
yarıda, kenarlardan uzakta durur. Slogan her dil için ayrı verilebilir.
Fontlar store_shot.py ile ortaktır (Japoncada Yu Gothic).
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from store_shot import SUB, fit, font, gold_text, night

ITEMS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'items')
W, H = 1024, 500


def item(name, size):
    return Image.open(os.path.join(ITEMS, name + '.png')).convert('RGBA').resize((size, size), Image.LANCZOS)


def halo(img, cx, cy, r, color):
    g = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    img.alpha_composite(g.filter(ImageFilter.GaussianBlur(r * 0.45)))


def feature_graphic(slogan):
    stone_c, stone_r = (790, 235), 120
    bg = night(
        W, H,
        glows=[((stone_c[0] - 260, stone_c[1] - 230, stone_c[0] + 260, stone_c[1] + 250), (170, 110, 255, 80)),
               ((40, 60, 520, 420), (255, 200, 90, 30))],
        star_count=110,
        keep_out=[(50, 120, 520, 390)],
    )

    # --- sağ: dört evre kürelerinden Taş'a yükselen yay ---
    stages = ['nigredo', 'albedo', 'citrinitas', 'rubedo']
    pts = []
    for i in range(len(stages)):
        a = math.radians(205 - i * 40)  # Taş'ın sol altından üstüne
        pts.append((stone_c[0] + 205 * math.cos(a), stone_c[1] - 175 * math.sin(a) + 20))
    line = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(line)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:] + [stone_c]):
        ld.line([(x0, y0), (x1, y1)], fill=(226, 180, 90, 90), width=3)
    bg.alpha_composite(line)
    for (x, y), name in zip(pts, stages):
        s = 74
        halo(bg, round(x), round(y), 46, (255, 220, 160, 50))
        bg.alpha_composite(item(name, s), (round(x - s / 2), round(y - s / 2)))

    halo(bg, *stone_c, stone_r + 40, (255, 120, 80, 90))
    ring = ImageDraw.Draw(bg)
    ring.ellipse((stone_c[0] - stone_r - 14, stone_c[1] - stone_r - 14,
                  stone_c[0] + stone_r + 14, stone_c[1] + stone_r + 14), outline=(226, 180, 90), width=3)
    s = stone_r * 2
    bg.alpha_composite(item('philosopher_stone', s), (stone_c[0] - s // 2, stone_c[1] - s // 2))

    # --- sol: başlık ve slogan ---
    cx = 285
    tf = fit(font('title', ['Alchemy']), 88, ['Alchemy'], 440)
    gold_text(bg, 'Alchemy', tf, cx, 185)
    gold_text(bg, 'Room', tf, cx, 285)
    sf = fit(font('sub', [slogan]), 30, [slogan], 440)
    d = ImageDraw.Draw(bg)
    d.text((cx - d.textlength(slogan, font=sf) / 2, 345), slogan, font=sf, fill=SUB)
    return bg.convert('RGB')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    out, slogan = sys.argv[1:]
    img = feature_graphic(slogan)
    img.save(out, optimize=True)
    print(out, img.size)
