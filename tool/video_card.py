"""Oynanış videosunun kapanış kartı (1080×2098, kurgunun kırpılmış boyu).

python tool/video_card.py <çıktı.png> <dil: tr|en> <mağazalar: both|play>

both: App Store + Google Play rozeti (Instagram); play: yalnız Google Play
(Play/YouTube; mağazalar videoda rakip mağaza adı istemez). Rozetler
tool/badges/ altında, resmî kaynaklarından değiştirilmeden alındı: Google
Partner Marketing Hub ("Get it on Google Play", SVG) ve Apple'ın
toolbox.marketingtools.apple.com/api/badges/download-on-the-app-store/black/<tr-tr|en-us>
servisi; PNG'ler SVG'lerden Chrome ile 400 px yükseklikte, saydam çizildi.
Kılavuzlar: rozet değiştirilmez/canlandırılmaz, App Store rozeti önce gelir,
Google Play rozeti diğerinden küçük olmaz, çevrede rozet yüksekliğinin
çeyreği kadar boşluk kalır. Pillow ve Windows'un Georgia/Segoe UI fontları.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

TOOL = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TOOL)
BADGES = os.path.join(TOOL, 'badges')
W, H = 1080, 2098
GOLD, LILAC = (240, 196, 92), (190, 172, 230)
TEXT = {
    'tr': {'tag': "FELSEFE TAŞI'NI KEŞFET", 'cta': 'Ücretsiz oyna',
           'legal_both': ["Google Play ve Google Play logosu Google LLC'nin ticari markalarıdır.",
                          "Apple ve Apple logosu Apple Inc.'in ticari markalarıdır;",
                          "App Store, Apple Inc.'in hizmet markasıdır."],
           'legal_play': ["Google Play ve Google Play logosu Google LLC'nin ticari markalarıdır."]},
    'en': {'tag': "FIND THE PHILOSOPHER'S STONE", 'cta': 'Free to play',
           'legal_both': ['Google Play and the Google Play logo are trademarks of Google LLC.',
                          'Apple and the Apple logo are trademarks of Apple Inc.',
                          'App Store is a service mark of Apple Inc.'],
           'legal_play': ['Google Play and the Google Play logo are trademarks of Google LLC.']},
}
F = os.path.join(os.environ.get('WINDIR', r'C:\Windows'), 'Fonts')
serif_b = lambda s: ImageFont.truetype(os.path.join(F, 'georgiab.ttf'), s)
sans = lambda s: ImageFont.truetype(os.path.join(F, 'segoeui.ttf'), s)
sans_b = lambda s: ImageFont.truetype(os.path.join(F, 'segoeuib.ttf'), s)


def spaced(d, cx, y, text, font, fill, track):
    """Harf aralıklı, ortalanmış yazı."""
    widths = [d.textlength(c, font=font) for c in text]
    x = cx - (sum(widths) + track * (len(text) - 1)) / 2
    for c, w in zip(text, widths):
        d.text((x, y), c, font=font, fill=fill)
        x += w + track


def make(out, lang, stores):
    t = TEXT[lang]
    # oyunun arka planı: üstte #1e124e, altta #0a051e
    img = Image.linear_gradient('L').resize((W, H))
    img = Image.merge('RGB', [p.point(lambda v, a=a, b=b: round(a + (b - a) * v / 255))
                              for p, a, b in zip([img] * 3, (30, 18, 78), (10, 5, 30))]).convert('RGBA')

    # simgenin arkasında altın parıltı
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((W / 2 - 330, 700 - 330, W / 2 + 330, 700 + 330), fill=(240, 180, 80, 110))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(110)))

    # altın çerçeveli, yuvarlatılmış simge
    S = 460
    icon = Image.open(os.path.join(ROOT, 'assets', 'icon', 'icon.png')).convert('RGBA').resize((S, S), Image.LANCZOS)
    mask = Image.new('L', (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, S - 1, S - 1), radius=S * 0.22, fill=255)
    ring = Image.new('RGBA', (S + 12, S + 12), (0, 0, 0, 0))
    ImageDraw.Draw(ring).rounded_rectangle((0, 0, S + 11, S + 11), radius=S * 0.22 + 6, fill=GOLD + (255,))
    img.alpha_composite(ring, (W // 2 - S // 2 - 6, 470 - 6))
    img.paste(icon, (W // 2 - S // 2, 470), mask)

    d = ImageDraw.Draw(img)
    spaced(d, W / 2, 1010, 'ALCHEMY', serif_b(118), GOLD, 6)
    spaced(d, W / 2, 1140, 'ROOM', serif_b(118), GOLD, 6)
    spaced(d, W / 2, 1300, t['tag'], sans_b(34), LILAC, 5)
    d.line((W / 2 - 160, 1390, W / 2 + 160, 1390), fill=GOLD, width=2)
    d.regular_polygon((W / 2, 1390, 9), 4, rotation=45, fill=GOLD)
    d.text((W / 2, 1480), t['cta'], font=sans(56), fill=(245, 240, 255), anchor='mt')

    # rozetler aynı yükseklikte; aradaki boşluk yüksekliğin yarısı
    files = ['as_' + lang, 'gp_' + lang] if stores == 'both' else ['gp_' + lang]
    bh = 124 if stores == 'both' else 150
    badges = []
    for f in files:
        b = Image.open(os.path.join(BADGES, f + '.png')).convert('RGBA')
        badges.append(b.resize((round(b.width * bh / b.height), bh), Image.LANCZOS))
    gap = bh // 2
    x = round(W / 2 - (sum(b.width for b in badges) + gap * (len(badges) - 1)) / 2)
    for b in badges:
        img.alpha_composite(b, (x, 1600))
        x += b.width + gap

    d = ImageDraw.Draw(img)
    for k, line in enumerate(t['legal_' + stores]):
        d.text((W / 2, 1915 + k * 34), line, font=sans(24), fill=(140, 128, 175), anchor='mt')
    img.convert('RGB').save(out)


if __name__ == '__main__':
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    make(*sys.argv[1:4])
