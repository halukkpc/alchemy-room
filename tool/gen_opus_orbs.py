"""Büyük Eser evreleri (Nigredo, Albedo, Citrinitas, Rubedo) için ışıltılı
cam küre görsellerini üretir.

Kullanım: python tool/gen_opus_orbs.py   (assets/items/ altına yazar)
"""
import math, os, random
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'items')
S = 320          # çıktı
SS = 2           # süper örnekleme
N = S * SS
R = N * 0.40     # küre yarıçapı
C = N / 2

STAGES = {
    #           koyu           orta             çekirdek          pul            hale
    'nigredo':    ((4, 3, 8),     (52, 34, 78),    (120, 90, 150),   (190, 190, 210), (90, 60, 140)),
    'albedo':     ((120, 132, 160), (228, 234, 248), (255, 255, 255), (170, 200, 255), (200, 215, 255)),
    'citrinitas': ((110, 60, 0),  (236, 170, 24),  (255, 244, 170),  (255, 255, 230), (255, 200, 60)),
    'rubedo':     ((60, 0, 8),    (196, 24, 36),   (255, 130, 80),   (255, 210, 110), (230, 40, 40)),
}


class Noise:
    def __init__(self, seed, size=64):
        rnd = random.Random(seed)
        self.n = size
        self.g = [[rnd.random() for _ in range(size)] for _ in range(size)]

    def at(self, x, y):
        n = self.n
        xi, yi = math.floor(x), math.floor(y)
        fx, fy = x - xi, y - yi
        fx = fx * fx * (3 - 2 * fx)
        fy = fy * fy * (3 - 2 * fy)
        x0, x1, y0, y1 = xi % n, (xi + 1) % n, yi % n, (yi + 1) % n
        g = self.g
        a = g[y0][x0] + (g[y0][x1] - g[y0][x0]) * fx
        b = g[y1][x0] + (g[y1][x1] - g[y1][x0]) * fx
        return a + (b - a) * fy

    def fbm(self, x, y, oct=4):
        v, amp, f, tot = 0, 1, 1, 0
        for _ in range(oct):
            v += amp * self.at(x * f, y * f)
            tot += amp
            amp *= .5
            f *= 2.03
        return v / tot


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def render(name, seed):
    dark, mid, core, fleck, halo = STAGES[name]
    nz = Noise(seed)
    rnd = random.Random(seed * 7)
    flecks = [(rnd.uniform(-.75, .75), rnd.uniform(-.75, .75), rnd.uniform(.004, .012)) for _ in range(60)]
    L = (-.45, -.6, .66)  # ışık yönü
    ln = math.sqrt(sum(c * c for c in L)); L = tuple(c / ln for c in L)
    img = Image.new('RGBA', (N, N))
    px = img.load()
    for j in range(N):
        for i in range(N):
            x, y = (i - C) / R, (j - C) / R
            d2 = x * x + y * y
            if d2 > 1.0:
                continue
            z = math.sqrt(1 - d2)
            # içerideki madde: kıvrılan, alanı bükülmüş gürültü
            sx, sy = x * 2.2, y * 2.2
            ang = math.atan2(y, x) + (1 - math.sqrt(d2)) * 2.4
            r = math.sqrt(d2)
            wx = math.cos(ang) * r * 3 + nz.fbm(sx + 5, sy) * 1.5
            wy = math.sin(ang) * r * 3 + nz.fbm(sx, sy + 9) * 1.5
            m = nz.fbm(wx + 11, wy + 3, 5)
            m = max(0, min(1, (m - .3) * 1.9))
            col = mix(dark, mid, m)
            # çekirdek parıltısı
            glow = math.exp(-d2 * 3.2)
            col = mix(col, core, glow * .75 * (.55 + .45 * m))
            # gölgelenme
            ndl = max(0, x * L[0] + y * L[1] + z * L[2])
            col = tuple(c * (.55 + .55 * ndl) for c in col)
            # kenar (fresnel)
            fr = (1 - z) ** 2.2
            col = mix(col, halo, fr * .55)
            # pullar
            for fx, fy, fr2 in flecks:
                dd = (x - fx) ** 2 + (y - fy) ** 2
                if dd < fr2 * fr2 * 4:
                    t = max(0, 1 - math.sqrt(dd) / (fr2 * 2))
                    col = mix(col, fleck, t * .9 * (.4 + .6 * glow))
            # parlama
            rx, ry, rz = 2 * z * x, 2 * z * y, 2 * z * z - 1  # yansıyan görüş vektörü
            spec = max(0, rx * L[0] + ry * L[1] + rz * L[2]) ** 60
            col = mix(col, (255, 255, 255), min(1, spec * 1.4))
            # alt sağda ikinci, yumuşak yansıma
            b2 = math.exp(-(((x - .45) ** 2 + (y - .55) ** 2) / .03))
            col = mix(col, halo, b2 * .25)
            edge = min(1, (1 - math.sqrt(d2)) * R / 1.2)  # yumuşak kenar
            px[i, j] = tuple(int(max(0, min(255, c))) for c in col) + (int(255 * edge),)
    # dış hale
    glowimg = Image.new('RGBA', (N, N), halo + (0,))
    gp = glowimg.load()
    for j in range(0, N):
        for i in range(0, N):
            d = math.hypot(i - C, j - C) / R
            if d > 1:
                edge = max(0.0, 1 - max(abs(i - C), abs(j - C)) / C)
                a = math.exp(-(d - 1) * 11) * (.35 if name != 'nigredo' else .25) * min(1, edge * 12)
                gp[i, j] = halo + (int(255 * a),)
    glowimg.alpha_composite(img)
    glowimg = glowimg.resize((S, S), Image.LANCZOS)
    glowimg.save(f'{OUT}/{name}.png')


for k, name in enumerate(STAGES):
    render(name, k + 3)
    print(name)
