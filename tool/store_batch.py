"""Bütün dillerin mağaza görsellerini store_texts.json'dan üretir.

python tool/store_batch.py <ham klasör> <çıktı klasörü> [--ios]

<ham klasör>/<dil>/<sahne>.png (capture_shots.py çıktısı) okunur;
<çıktı klasörü>/<dil>/NN_<sahne adı>.png başlıklı tanıtım görselleri (NN,
store_texts.json'daki "scenes" sırası; mağazalar bu sırayla gösterir) ve Play için
<çıktı klasörü>/<dil>/feature_graphic.png yazılır. --ios ile App Store
boyutu üretilir, öne çıkan görsel atlanır.
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from feature_graphic import feature_graphic
from store_shot import SIZES, store_shot

TEXTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'store_texts.json')

if __name__ == '__main__':
    args = sys.argv[1:]
    ios = '--ios' in args
    args = [a for a in args if a != '--ios']
    if len(args) != 2:
        sys.exit(__doc__)
    raw, out = args
    texts = json.load(open(TEXTS, encoding='utf-8'))
    for lang, t in texts.items():
        if lang.startswith('_') or lang == 'scenes':
            continue
        os.makedirs(os.path.join(out, lang), exist_ok=True)
        for n, scene in enumerate(texts['scenes'], 1):
            title, sub = t[scene]
            dst = os.path.join(out, lang, f'{n:02d}_{scene[3:]}.png')
            store_shot(os.path.join(raw, lang, scene + '.png'), title, sub,
                       *SIZES['ios' if ios else 'play']).save(dst, optimize=True)
            print(dst)
        if not ios:
            dst = os.path.join(out, lang, 'feature_graphic.png')
            feature_graphic(t['feature']).save(dst, optimize=True)
            print(dst)
