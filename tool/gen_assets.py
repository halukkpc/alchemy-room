"""Geçici ses efektlerini ve uygulama ikonunu üretir.

Kullanım: python tool/gen_assets.py          (sesler + ikon)
          python tool/gen_assets.py --sfx    (yalnızca sesler)
"""
import math, random, struct, sys, wave, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 22050

# ---------------- SES ----------------
# Çan: (frekans oranı, genlik, kendi sönümü) kısmi tonları; uyumsuz oranlar
# metalik tınıyı verir.
BELL = [(1, 1, 0), (2, .6, 1.5), (2.76, .45, 2.5), (4.07, .3, 3.5), (5.4, .2, 5)]

def synth(notes, path, wave_kind='sine', vol=0.55, release=0.0):
    """notes: (başlangıç sn, süre sn, freq0, freq1[, dalga, sönüm, kazanç]).
    Dalga verilmezse [wave_kind]; sönüm 4.2, kazanç 1. [release] > 0 ise her
    nota son [release] saniyesinde yumuşakça sıfıra iner; yoksa uzun çınlayan
    notalar süre bitince duyulur biçimde kesilir."""
    random.seed(1)  # 'noise' her üretimde aynı çıksın
    total = max(s + d for s, d, *_ in notes) + 0.05
    buf = [0.0] * int(total * SR)
    for start, dur, f0, f1, *opt in notes:
        kind = opt[0] if len(opt) > 0 else wave_kind
        decay = opt[1] if len(opt) > 1 else 4.2
        gain = opt[2] if len(opt) > 2 else 1
        n = int(dur * SR); phase = 0.0
        for i in range(n):
            t = i / n
            f = f0 + (f1 - f0) * t
            phase += 2 * math.pi * f / SR
            if kind == 'saw':
                v = 2 * ((phase / (2 * math.pi)) % 1) - 1
            elif kind == 'tri':
                v = 2 * abs(2 * ((phase / (2 * math.pi)) % 1) - 1) - 1
            elif kind == 'noise':
                v = random.uniform(-1, 1)
            elif kind == 'bell':
                v = sum(a * math.sin(phase * r) * math.exp(-d * t) for r, a, d in BELL)
            else:
                v = math.sin(phase) + 0.25 * math.sin(2 * phase)
            env = min(1, i / (0.006 * SR)) * math.exp(-decay * t)
            left = (n - i) / SR
            if release and left < release:
                env *= .5 - .5 * math.cos(math.pi * left / release)
            j = int(start * SR) + i
            buf[j] += v * env * gain
    peak = max(abs(x) for x in buf) or 1
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(x / peak * vol * 32767)) for x in buf))

sfx = os.path.join(ROOT, 'assets', 'sfx')
synth([(0, .05, 700, 700)], f'{sfx}/tap.wav', 'tri', .4)
synth([(0, .09, 480, 820)], f'{sfx}/pop.wav', 'sine', .55)
synth([(0, .12, 392, 392), (.08, .18, 523, 523)], f'{sfx}/merge.wav', 'tri', .6)
synth([(0, .18, 200, 130), (.1, .22, 150, 95)], f'{sfx}/fail.wav', 'saw', .35)
synth([(0, .14, 700, 200)], f'{sfx}/delete.wav', 'tri', .4)
synth([(i * .1, .5, f, f) for i, f in enumerate([523, 659, 784, 1047])], f'{sfx}/discover.wav', 'sine', .7)
synth([(i * .13, .7, f, f) for i, f in enumerate([523, 659, 784, 1047, 1319, 1568])], f'{sfx}/win.wav', 'sine', .7)
synth([(0, .25, 880, 880), (.1, .35, 1320, 1320)], f'{sfx}/hint.wav', 'sine', .55)
# Rütbe "mührü": .45 sn'de tok darbe + toz hışırtısı, ardından çan ve
# yüksek bir çan yankısı; çanlar uzun çınlar ve yavaşça söner. Darbe,
# ekrandaki mühür basma anına denk gelir (rank_screen.dart: _impact × _slow).
synth([(.45, .45, 140, 42, 'sine', 6, 1.4),
       (.45, .09, 0, 0, 'noise', 12, .45),
       (.48, 3.6, 523, 523, 'bell', 2.6, .7),
       (1.17, 3.0, 784, 784, 'bell', 2.8, .35)], f'{sfx}/rank.wav', 'sine', .8,
      release=1.4)

if '--sfx' in sys.argv:
    print('ok')
    sys.exit()

from PIL import Image, ImageDraw, ImageFilter

# ---------------- İKON ----------------
S = 2048  # süper örnekleme; sonunda 1024'e iner

def flask_mask(size, inset):
    m = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(m)
    k = size / 1024
    i = inset * k
    cx, cy, r = 512 * k, 655 * k, 250 * k - i
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    nx0, nx1 = 440 * k + i, 584 * k - i
    d.polygon([(nx0, 250 * k), (nx1, 250 * k), (nx1, 430 * k), (cx + r * .83, cy - r * .55),
               (cx - r * .83, cy - r * .55), (nx0, 430 * k)], fill=255)
    d.rounded_rectangle([408 * k + i * .4, 205 * k + i * .4, 616 * k - i * .4, 262 * k], radius=26 * k, fill=255)
    return m

def vgrad(size, top, bottom, y0=0.0, y1=1.0):
    g = Image.new('RGB', (size, size))
    px = g.load()
    for y in range(size):
        t = min(1, max(0, (y / size - y0) / (y1 - y0)))
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(size):
            px[x, y] = c
    return g

def star(d, cx, cy, r, fill):
    d.polygon([(cx, cy - r), (cx + r * .22, cy - r * .22), (cx + r, cy), (cx + r * .22, cy + r * .22),
               (cx, cy + r), (cx - r * .22, cy + r * .22), (cx - r, cy), (cx - r * .22, cy - r * .22)], fill=fill)

def draw_flask(size):
    """Yarı saydam katman: altın çerçeveli mor iksirli imbik."""
    k = size / 1024
    layer = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    # parıltı
    glow = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([512 * k - 330 * k, 620 * k - 330 * k, 512 * k + 330 * k, 620 * k + 330 * k], fill=(255, 200, 80, 90))
    layer.alpha_composite(glow.filter(ImageFilter.GaussianBlur(70 * k)))
    # altın dış çerçeve
    outer = flask_mask(size, 0)
    gold = vgrad(size, (255, 233, 150), (196, 138, 30), .2, .9).convert('RGBA')
    layer.paste(gold, (0, 0), outer)
    # cam içi
    inner = flask_mask(size, 26)
    glass = Image.new('RGBA', (size, size), (30, 16, 74, 255))
    layer.paste(glass, (0, 0), inner)
    # iksir (alt kısım)
    liquid_mask = Image.new('L', (size, size), 0)
    ImageDraw.Draw(liquid_mask).rectangle([0, 640 * k, size, size], fill=255)
    liquid_mask = Image.composite(inner, Image.new('L', (size, size), 0), liquid_mask)
    liq = vgrad(size, (200, 90, 255), (110, 50, 230), .6, .92).convert('RGBA')
    layer.paste(liq, (0, 0), liquid_mask)
    d = ImageDraw.Draw(layer)
    # sıvı yüzeyi parlaması
    d.ellipse([300 * k, 622 * k, 724 * k, 662 * k], fill=(235, 180, 255, 255))
    # baloncuklar
    for bx, by, br in [(470, 760, 22), (560, 720, 14), (520, 820, 30), (600, 800, 12)]:
        d.ellipse([(bx - br) * k, (by - br) * k, (bx + br) * k, (by + br) * k], fill=(255, 255, 255, 150))
    # cam parlaması
    d.rounded_rectangle([352 * k, 560 * k, 384 * k, 760 * k], radius=16 * k, fill=(255, 255, 255, 70))
    # ağzından yükselen kıvılcımlar
    star(d, 512 * k, 120 * k, 70 * k, (255, 236, 160, 255))
    star(d, 640 * k, 170 * k, 34 * k, (255, 236, 160, 230))
    star(d, 392 * k, 182 * k, 26 * k, (255, 236, 160, 210))
    return layer

def background(size):
    bg = Image.new('RGB', (size, size), (13, 8, 32))
    px = bg.load()
    cx, cy, mx = size * .5, size * .3, size * .95
    for y in range(size):
        for x in range(size):
            t = min(1, math.hypot(x - cx, y - cy) / mx)
            c0, c1, c2 = (66, 38, 140), (30, 18, 72), (13, 8, 32)
            if t < .5:
                u = t / .5; c = tuple(int(c0[i] + (c1[i] - c0[i]) * u) for i in range(3))
            else:
                u = (t - .5) / .5; c = tuple(int(c1[i] + (c2[i] - c1[i]) * u) for i in range(3))
            px[x, y] = c
    d = ImageDraw.Draw(bg)
    k = size / 1024
    for sx, sy, sr in [(120, 140, 5), (880, 110, 4), (940, 520, 5), (90, 600, 4), (200, 900, 4), (860, 880, 6)]:
        d.ellipse([(sx - sr) * k, (sy - sr) * k, (sx + sr) * k, (sy + sr) * k], fill=(255, 255, 255, 200))
    return bg

icon_dir = os.path.join(ROOT, 'assets', 'icon')
small = 1024
bg = background(small)                                   # 1024'te üret (yavaş döngü)
fl = draw_flask(S).resize((small, small), Image.LANCZOS)
full = bg.convert('RGBA'); full.alpha_composite(fl)
full.convert('RGB').save(f'{icon_dir}/icon.png')

# Adaptive ön plan: güvenli alan için %64'e küçült
fg = Image.new('RGBA', (small, small), (0, 0, 0, 0))
scaled = fl.resize((int(small * .64), int(small * .64)), Image.LANCZOS)
fg.paste(scaled, ((small - scaled.width) // 2, (small - scaled.height) // 2 + 10), scaled)
fg.save(f'{icon_dir}/icon_foreground.png')
bg.save(f'{icon_dir}/icon_background.png')
print('ok')
