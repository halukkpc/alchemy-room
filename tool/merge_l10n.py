"""Bir dilin çevirilerini recipes.json ve encyclopedia.json'a yazar.

Kaynak klasörde şu dosyalar olmalı:
    names.json   öğe kimliği -> ad          ({"air": "Luft", ...})
    lore*.json   öğe kimliği -> ansiklopedi metni (birden çok parça olabilir)
    guide.json   Simya sekmesi: [{"title": ..., "items": [...]}, ...]
    sort.json    (isteğe bağlı) öğe kimliği -> sıralama anahtarı; adın harf
                 sırası işe yaramayan dillerde, ör. Japoncada hiragana okunuş

Öğe adları recipes.json'da `name_<dil>` alanına (sıralama anahtarı
`sort_<dil>` alanına), metinler encyclopedia.json'da
her kaydın `<dil>` anahtarına, rehber `guide.<dil>` altına yazılır. Eksik ya
da fazla öğe varsa, rehberin bölüm/madde sayısı İngilizceyle tutmuyorsa hiçbir
şey yazmadan durur. Aynı dili yeniden çalıştırmak eskisinin üzerine yazar.

Yeni dil eklemek için:
    1. lib/l10n/<dil>.dart  (arayüz metinleri, anahtarlar strings.dart ile aynı)
    2. strings.dart: import, `languageNames` ve `_byLang` kayıtları
    3. python tool/merge_l10n.py <dil> <kaynak klasör>
    4. flutter test  (her dilde her öğenin adı ve metni var mı denetlenir)

Yeni bir öğe eklenince tüm dillerde `name_<dil>` ve ansiklopedi metni de
eklenmeli; testler eksik olanı adıyla gösterir.
"""
import glob, json, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def write(path, data, raw):
    # Dosyanın biçimi korunur: 2 boşluk girinti, kaçışsız Unicode, sondaki satır sonu.
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(json.dumps(data, ensure_ascii=False, indent=2) + ('\n' if raw.endswith('\n') else ''))


def short(ids):
    return ids if len(ids) <= 10 else ids[:10] + [f'... +{len(ids) - 10}']


def main(lang, src):
    names = load(os.path.join(src, 'names.json'))
    lore = {}
    for p in sorted(glob.glob(os.path.join(src, 'lore*.json'))):
        part = load(p)
        dup = set(part) & set(lore)
        if dup:
            sys.exit(f'{os.path.basename(p)}: tekrar eden kimlikler {sorted(dup)}')
        lore.update(part)
    guide = load(os.path.join(src, 'guide.json'))
    sp = os.path.join(src, 'sort.json')
    sort = load(sp) if os.path.exists(sp) else None

    # recipes.json: name_<dil>, son name_* alanının hemen arkasına.
    rp = os.path.join(ROOT, 'recipes.json')
    with open(rp, encoding='utf-8') as f:
        raw = f.read()
    book = json.loads(raw)
    ids = [i['id'] for i in book['items']]
    missing = [i for i in ids if not names.get(i, '').strip()]
    extra = [i for i in names if i not in ids]
    if missing or extra:
        sys.exit(f'names.json: eksik {short(missing)}, fazla {short(extra)}')
    if sort is not None:
        missing = [i for i in ids if not sort.get(i, '').strip()]
        extra = [i for i in sort if i not in ids]
        if missing or extra:
            sys.exit(f'sort.json: eksik {short(missing)}, fazla {short(extra)}')
    key, skey = f'name_{lang}', f'sort_{lang}'
    items = []
    for it in book['items']:
        # sort.json verilmezse var olan sort_<dil> olduğu gibi kalır.
        keys = [k for k in it if k != key and (sort is None or k != skey)]
        last = max(i for i, k in enumerate(keys) if k == 'name' or k.startswith('name_'))
        out = {}
        for i, k in enumerate(keys):
            out[k] = it[k]
            if i == last:
                out[key] = names[it['id']].strip()
                if sort is not None:
                    out[skey] = sort[it['id']].strip()
        items.append(out)
    book['items'] = items

    # encyclopedia.json: her kayda <dil>, rehbere guide.<dil>.
    ep = os.path.join(ROOT, 'encyclopedia.json')
    with open(ep, encoding='utf-8') as f:
        eraw = f.read()
    enc = json.loads(eraw)
    missing = [i for i in enc['entries'] if not lore.get(i, '').strip()]
    extra = [i for i in lore if i not in enc['entries']]
    if missing or extra:
        sys.exit(f'lore*.json: eksik {short(missing)}, fazla {short(extra)}')
    ref = enc['guide']['en']
    if len(guide) != len(ref):
        sys.exit(f'guide.json: {len(guide)} bölüm, İngilizcede {len(ref)}')
    for a, b in zip(guide, ref):
        if len(a['items']) != len(b['items']):
            sys.exit(f'guide.json: "{a["title"]}" bölümünde madde sayısı tutmuyor')
    for i, e in enc['entries'].items():
        e[lang] = lore[i].strip()
    enc['guide'][lang] = guide

    write(rp, book, raw)
    write(ep, enc, eraw)
    print(f'{lang}: {len(names)} ad, {len(lore)} madde, {len(guide)} rehber bölümü yazıldı')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('kullanım: python tool/merge_l10n.py <dil> <kaynak klasör>')
    main(sys.argv[1], sys.argv[2])
