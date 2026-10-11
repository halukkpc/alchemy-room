"""Dışarıda üretilmiş öğe ikonlarını (şeffaf PNG) oyuna alır.

Her ikonun boş kenarını kırpar, nesneyi madalyon dairesine sığacak en büyük
boyuta getirir, ortalar ve 320 px olarak assets/items/<id>.png'ye yazar.
Ardından recipes.json'da o öğeye "icon" alanını ekler.

Kullanım: python tool/import_icons.py <zip ya da klasör> [--no-json]
"""
import io, json, math, os, sys, zipfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'items')
S = 320
LONG = .84   # nesnenin uzun kenarı en fazla tuvalin bu oranı
RADIUS = .47  # ve hiçbir piksel merkezden bu orandan uzak olmamalı (madalyona sığsın)


def sources(path):
    if zipfile.is_zipfile(path):
        z = zipfile.ZipFile(path)
        for n in z.namelist():
            if n.lower().endswith('.png') and not n.endswith('/'):
                yield os.path.splitext(os.path.basename(n))[0], Image.open(io.BytesIO(z.read(n)))
    else:
        for n in sorted(os.listdir(path)):
            if n.lower().endswith('.png'):
                yield os.path.splitext(n)[0], Image.open(os.path.join(path, n))


def fit(im):
    im = im.convert('RGBA')
    mask = im.getchannel('A').point(lambda v: 255 if v > 8 else 0)
    im = im.crop(mask.getbbox())
    mask = mask.crop(mask.getbbox())
    w, h = im.size
    # Kırpılmış nesnenin merkezine en uzak opak piksel (köşe yerine gerçek silüet).
    small = mask.resize((max(1, w // 8), max(1, h // 8)))
    sw, sh = small.size
    px = small.load()
    far = max((math.hypot((x + .5) / sw - .5, ((y + .5) / sh - .5) * h / w) * w
               for y in range(sh) for x in range(sw) if px[x, y]), default=max(w, h) / 2)
    k = min(LONG * S / max(w, h), RADIUS * S / far)
    big = 4  # süper örneklemeyle küçült
    im = im.resize((round(w * k * big), round(h * k * big)), Image.LANCZOS)
    canvas = Image.new('RGBA', (S * big, S * big))
    canvas.alpha_composite(im, ((S * big - im.width) // 2, (S * big - im.height) // 2))
    return canvas.resize((S, S), Image.LANCZOS)


def main():
    sys.stdout.reconfigure(encoding='utf-8')  # Windows'ta yönlendirilen çıktı cp1252 olur, Türkçe harfte çöker
    src = sys.argv[1]
    done = []
    for name, im in sources(src):
        fit(im).save(os.path.join(OUT, name + '.png'), optimize=True)
        done.append(name)
    print(len(done), 'ikon yazıldı')
    if '--no-json' in sys.argv:
        return
    path = os.path.join(ROOT, 'recipes.json')
    with open(path, encoding='utf-8') as f:
        text = f.read()
    data = json.loads(text)
    ids = {i['id'] for i in data['items']}
    missing = [n for n in done if n not in ids]
    if missing:
        sys.exit('recipes.json\'da olmayan id: ' + ', '.join(missing))
    linked = 0
    for item in data['items']:
        if item['id'] in done and item.get('icon') != f'assets/items/{item["id"]}.png':
            item['icon'] = f'assets/items/{item["id"]}.png'
            linked += 1
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        if text.endswith('\n'):
            f.write('\n')
    print(linked, 'öğeye icon bağlandı')


if __name__ == '__main__':
    main()
