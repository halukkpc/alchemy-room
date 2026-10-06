"""Emoji fontunu oyunda kullanılan emojilere indirir.

Tam Noto Color Emoji ~25 MB; oyun birkaç yüz emoji kullanır. Bu betik
recipes.json'daki öğe emojilerini ve lib/ altındaki koddaki emojileri toplar,
tool/fonts/NotoColorEmoji-Full.ttf'den yalnızca onları içeren bir alt küme
üretip assets/fonts/NotoColorEmoji-Regular.ttf'ye yazar.

Yeni bir emoji eklendiğinde (öğe ya da arayüz) yeniden çalıştırın:
    pip install fonttools
    python tool/subset_emoji.py
"""
import glob, json, os, re, sys

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FULL = os.path.join(ROOT, 'tool', 'fonts', 'NotoColorEmoji-Full.ttf')
OUT = os.path.join(ROOT, 'assets', 'fonts', 'NotoColorEmoji-Regular.ttf')


def used_text():
    chars = set()
    with open(os.path.join(ROOT, 'recipes.json'), encoding='utf-8') as f:
        for item in json.load(f)['items']:
            chars.update(item['emoji'])
    # Koddaki her ASCII dışı karakter: emojiler ve birleştiricileri (ZWJ,
    # FE0F). Türkçe harfler de gelir ama fontta yoklar, yok sayılır.
    # lib/l10n/ atlanır: yalnızca çeviri metni var, emoji yok; binlerce
    # Japonca/Yunanca/Kiril harf "fontta olmayan" uyarısını boğardı.
    for path in glob.glob(os.path.join(ROOT, 'lib', '**', '*.dart'), recursive=True):
        if os.path.join('lib', 'l10n') in path:
            continue
        with open(path, encoding='utf-8') as f:
            chars.update(c for c in f.read() if ord(c) > 0x7F)
    chars.update('‍️')
    return ''.join(sorted(chars))


def main():
    text = used_text()
    opts = subset.Options()
    opts.layout_features = ['*']  # ZWJ dizileri ve bayraklar GSUB ile çizilir
    opts.name_IDs = ['*']
    opts.name_languages = ['*']
    opts.notdef_outline = True
    opts.glyph_names = False
    font = TTFont(FULL)
    # Flutter (Skia) emojileri COLR tablosundan çizer; ~20 MB'lık SVG
    # tablosunu kullanmaz.
    if 'SVG ' in font:
        del font['SVG ']
    s = subset.Subsetter(opts)
    s.populate(text=text)
    s.subset(font)
    font.save(OUT)
    missing = [c for c in text if ord(c) > 0x2000 and ord(c) not in font.getBestCmap()
               and c not in '‍️' and not ('‘' <= c <= '‧')]
    print(f'{len(text)} karakter, {os.path.getsize(OUT) / 1024:.0f} KB -> {OUT}')
    if missing:
        print('Fontta olmayan karakterler:', ' '.join(f'U+{ord(c):04X}' for c in missing))


if __name__ == '__main__':
    sys.exit(main())
