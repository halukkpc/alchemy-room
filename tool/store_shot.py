"""Ham ekran görüntüsünü mağaza tanıtım görseline çevirir.

python store_shot.py [--ios] <ham.png> <çıktı.png> "<başlık satır 1>|<satır 2>" "<alt başlık>"

Varsayılan Play Store boyutu 1080×1920. --ios ile App Store'un 6.9" iPhone
boyutu 1290×2796 üretilir; aynı ham görüntü daha uzun tuvale ortalanır.
Gece arka planı, altın yazı ve fontlar feature_graphic.py ile ortaktır.
Japonca metinde Georgia/Segoe UI yerine Yu Gothic kullanılır.
"""
import random, re, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

GOLD_HI, GOLD_LO = (255, 226, 150), (214, 160, 60)
SUB = (214, 200, 245)
F = 'C:/Windows/Fonts/'
SIZES = {'play': (1080, 1920), 'ios': (1290, 2796)}


def font(kind, texts):
    """Başlık ('title') ya da alt yazı ('sub') fontu. Georgia ve Segoe UI'da
    Japonca yok; metinde kana/kanji varsa Yu Gothic kullanılır."""
    cjk = any(re.search('[぀-ヿ一-鿿]', t) for t in texts)
    if cjk:
        return F + ('YuGothB.ttc' if kind == 'title' else 'YuGothM.ttc')
    return F + ('georgiab.ttf' if kind == 'title' else 'segoeui.ttf')


def night(W, H, glows, star_count, keep_out=()):
    """Oyunun mor gecesi: dikey degrade, yumuşak ışık lekeleri ve yıldızlar.
    glows: (kutu, renk) listesi; keep_out: yıldız düşmeyecek kutular."""
    bg = Image.new('RGB', (W, H))
    top, bot = (52, 28, 104), (12, 8, 34)
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(round(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for box, color in glows:
        gd.ellipse(box, fill=color)
    glow = glow.filter(ImageFilter.GaussianBlur(min(W, H) * 0.13))
    bg = Image.alpha_composite(bg.convert('RGBA'), glow)

    rnd = random.Random(7)
    stars = ImageDraw.Draw(bg)
    for _ in range(star_count):
        x, y, r = rnd.randrange(W), rnd.randrange(H), rnd.choice([1, 1, 1, 2, 2, 3])
        if any(l < x < r_ and t < y < b for l, t, r_, b in keep_out):
            continue
        a = rnd.randrange(70, 200)
        stars.ellipse((x - r, y - r, x + r, y + r), fill=(255, 245, 220, a))
    return bg


def gold_text(img, text, font, cx, cy):
    """[text]'i (cx, cy) merkezli, altın degrade ve hafif hale ile yazar."""
    W, H = img.size
    d = ImageDraw.Draw(img)
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    w, h = r - l, b - t
    x, y = cx - w // 2 - l, cy - h // 2 - t
    mask = Image.new('L', (W, H))
    ImageDraw.Draw(mask).text((x, y), text, font=font, fill=255)
    grad = Image.new('RGBA', (W, H))
    gp = ImageDraw.Draw(grad)
    for yy in range(max(cy - h, 0), min(cy + h, H)):
        tt = min(max((yy - (cy - h // 2)) / max(h, 1), 0), 1)
        gp.line([(0, yy), (W, yy)], fill=tuple(round(GOLD_HI[i] + (GOLD_LO[i] - GOLD_HI[i]) * tt) for i in range(3)) + (255,))
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    shadow.paste((255, 190, 80, 110), mask=mask.filter(ImageFilter.GaussianBlur(max(h // 6, 4))))
    img.alpha_composite(shadow)
    img.paste(grad, mask=mask)


def fit(path, size, texts, maxw):
    """En uzun satır [maxw]'ye sığana kadar küçülen font."""
    m = ImageDraw.Draw(Image.new('L', (1, 1)))
    while size > 20:
        f = ImageFont.truetype(path, size)
        if max(m.textlength(t, font=f) for t in texts) <= maxw:
            return f
        size -= 2
    return f


def store_shot(src, title, sub, W, H):
    k = W / 1080  # her şey Play boyutuna göre çizilip ölçeklenir
    lines = title.split('|')
    head_bottom = round((150 + 112 * len(lines) + 40) * k)
    bg = night(
        W, H,
        glows=[((W * .13, H * .27, W * .87, H * .78), (170, 110, 255, 70)),  # telefonun arkası
               ((W * .22, -160 * k, W * .78, 360 * k), (255, 200, 90, 45))],  # başlığın üstü
        star_count=round(140 * H / 1920),
        keep_out=[(30 * k, 60 * k, W - 30 * k, head_bottom)],
    )

    # --- başlık ---
    tf = fit(font('title', lines), round(92 * k), lines, 920 * k)
    cy = round(150 * k)
    for ln in lines:
        gold_text(bg, ln, tf, W // 2, cy)
        cy += round(112 * k)
    sf = fit(font('sub', [sub]), round(44 * k), [sub], 940 * k)
    d = ImageDraw.Draw(bg)
    d.text(((W - d.textlength(sub, font=sf)) / 2, cy - 18 * k), sub, font=sf, fill=SUB)

    # --- telefon çerçevesi: başlığın altında kalan yere sığan en büyük boy ---
    shot = Image.open(src).convert('RGBA')
    pad, rad = round(20 * k), round(74 * k)
    top, bottom, side = cy + round(92 * k), round(70 * k), round(60 * k)
    S = min((H - top - bottom - 2 * pad) / shot.height, (W - 2 * side - 2 * pad) / shot.width)
    sw_, sh_ = round(shot.width * S), round(shot.height * S)
    shot = shot.resize((sw_, sh_), Image.LANCZOS)
    fw, fh = sw_ + pad * 2, sh_ + pad * 2
    fx = (W - fw) // 2
    fy = H - fh - bottom - max(0, (H - top - bottom - fh) // 2)  # boşluk kalırsa ortala

    sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((fx, fy + 30 * k, fx + fw, fy + fh + 30 * k), rad, fill=(0, 0, 0, 170))
    bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(40 * k)))
    fd = ImageDraw.Draw(bg)
    fd.rounded_rectangle((fx, fy, fx + fw, fy + fh), rad, fill=(18, 12, 38))
    fd.rounded_rectangle((fx, fy, fx + fw, fy + fh), rad, outline=(226, 180, 90), width=round(4 * k))
    e = round(7 * k)
    fd.rounded_rectangle((fx + e, fy + e, fx + fw - e, fy + fh - e), rad - e, outline=(90, 64, 40), width=round(2 * k))
    m = Image.new('L', shot.size)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, sw_ - 1, sh_ - 1), rad - pad, fill=255)
    bg.paste(shot, (fx + pad, fy + pad), m)
    return bg.convert('RGB')


if __name__ == '__main__':
    args = sys.argv[1:]
    size = 'ios' if '--ios' in args else 'play'
    args = [a for a in args if a != '--ios']
    if len(args) != 4:
        sys.exit(__doc__)
    src, out, title, sub = args
    img = store_shot(src, title, sub, *SIZES[size])
    img.save(out, optimize=True)
    print(out, img.size)
