"""Mağaza görselleri için ham ekran görüntülerini telefondan çeker.

python tool/capture_shots.py <çıktı klasörü> [dil ...]

Hata ayıklanabilir bir sürüm gerekir (run-as ile kayıt yazılır):
android/app/build.gradle.kts'te debug'a geçici applicationIdSuffix = ".shots"
ekleyip `flutter build apk --debug` ile derleyin ve adb ile kurun; Play
sürümüne dokunulmaz. Her sahne için hazır bir kayıt yazılır, oyun açılır,
gerekli birleştirme adb dokunuşlarıyla yapılır ve ekran çekilir. Üstteki
durum çubuğu kırpılır. Koordinatlar 1080×2340 ekran (SM-S911B) içindir.
"""
import io, json, os, subprocess, sys, time
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADB = os.path.expandvars(r'%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe')
PKG = 'com.bobigames.alchemyroom.shots'
LANGS = ['tr', 'en', 'de', 'el', 'es', 'fr', 'it', 'ja', 'pt', 'ru']
STATUS_BAR, NAV_BAR = 98, 144  # kırpılan sistem çubukları
COUNT = 170  # sahnelerin başındaki keşif sayısı


def adb(*args, binary=False, input=None):
    out = subprocess.run([ADB, *args], capture_output=True, input=input, check=True).stdout
    return out if binary else out.decode('utf-8', 'replace')


def tap(x, y, wait=0.8):
    adb('shell', 'input', 'tap', str(x), str(y))
    time.sleep(wait)


def drag(x0, y0, x1, y1, ms=900, wait=0.8):
    adb('shell', 'input', 'swipe', str(x0), str(y0), str(x1), str(y1), str(ms))
    time.sleep(wait)


def shot():
    return Image.open(io.BytesIO(adb('exec-out', 'screencap', '-p', binary=True))).convert('RGB')


def save(img, path):
    img.crop((0, STATUS_BAR, img.width, img.height - NAV_BAR)).save(path, optimize=True)
    print(path)


# ---------------- hazır kayıtlar ----------------

BOOK = json.load(open(os.path.join(ROOT, 'recipes.json'), encoding='utf-8'))
ITEMS = [i['id'] for i in BOOK['items']]


def _closure(targets):
    """[targets]'a ve atalarına giden en kısa tarif zinciri."""
    made = {i['id'] for i in BOOK['items'] if i.get('base')}
    via = {}
    changed = True
    while changed:  # her öğe için ilk bulunan (en sığ) tarif
        changed = False
        for rc in BOOK['recipes']:
            if rc['a'] in made and rc['b'] in made and rc['result'] not in made:
                made.add(rc['result']); via[rc['result']] = (rc['a'], rc['b']); changed = True
    need, stack = [], list(targets)
    while stack:
        t = stack.pop()
        if t in need:
            continue
        need.append(t)
        stack.extend(via.get(t, ()))
    return set(need)


def _bfs():
    made = [i['id'] for i in BOOK['items'] if i.get('base')]
    seen = set(made)
    changed = True
    while changed:
        changed = False
        for rc in BOOK['recipes']:
            if rc['a'] in seen and rc['b'] in seen and rc['result'] not in seen:
                seen.add(rc['result']); made.append(rc['result']); changed = True
    return made


# 170 keşifte zamanla açılmış olması gerekenler (auto_unlock_at ≤ 170);
# eksik kalırlarsa oyun açılışta kutlamayla verir.
TIMED = ['time', 'nigredo', 'albedo']


def found_list(front, have, lack, count=COUNT):
    """Çekmecede başta [front] duran, [have]'i, [TIMED]'ı (ve atalarını)
    içeren, [lack]'i içermeyen [count] öğelik keşif sırası."""
    need = _closure(set(front) | set(have) | set(TIMED)) - set(lack)
    rest = [i for i in _bfs() if i not in need and i not in lack
            and not any(i == x for x in ('nigredo', 'albedo', 'citrinitas', 'rubedo', 'philosopher_stone'))]
    bfs = _bfs()
    body = [i for i in bfs + sorted(need - set(bfs)) if i in need and i not in front]
    body += rest[:max(0, count - len(front) - len(body))]
    return front + body


def write_save(found, lang, opus_shown):
    data = {
        'found': found, 'fresh': [], 'opusShown': opus_shown,
        'hints': {'charges': 3, 'progress': 4},
        'adFree': True, 'adsSinceOffer': 0,
        'settings': {'sound': False, 'haptic': 'off', 'reduce': False,
                     'lang': lang, 'size': 'm', 'sort': 'found'},
    }
    esc = (json.dumps(data, ensure_ascii=False).replace('&', '&amp;').replace('<', '&lt;')
           .replace('>', '&gt;').replace('"', '&quot;'))
    xml = ("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n"
           f'    <string name="flutter.simya.v1">{esc}</string>\n'
           '    <boolean name="flutter.simya.adFree" value="true" />\n</map>\n')
    adb('shell', 'am', 'force-stop', PKG)
    adb('shell', f'run-as {PKG} sh -c "mkdir -p shared_prefs && cat > shared_prefs/FlutterSharedPreferences.xml"',
        input=xml.encode('utf-8'))


def launch(wait=5):
    adb('shell', 'monkey', '-p', PKG, '-c', 'android.intent.category.LAUNCHER', '1')
    time.sleep(wait)


# ---------------- ekran koordinatları ----------------

CONTINUE = (540, 1802)      # ana ekran: Devam et
ENCYCLOPEDIA = (297, 2007)  # ana ekran: Ansiklopedi
HINT = (815, 193)           # tezgâh: ipucu
BROOM = (977, 193)          # tezgâh: süpür
MIDDLE = (540, 756)         # tezgâhın ortası; dokunulan öğe buraya konur


def slot(k):
    """Çekmecedeki k. öğe (keşif sırasıyla, sütun sütun)."""
    return (152, 411, 668, 927)[k // 2], (1752, 2017)[k % 2]


def back(wait=1.2):
    adb('shell', 'input', 'keyevent', '4')
    time.sleep(wait)


def combine(a, b, wait=3.5):
    """Tezgâhı boşaltır, çekmecedeki a. öğeyi ortaya koyar, b.'yi üstüne
    sürükler. Çekmeceden sürüklenen parça parmağın 34 dp (102 px) üstünde durur."""
    tap(*BROOM)
    tap(*slot(a))
    drag(*slot(b), MIDDLE[0], MIDDLE[1] + 102, ms=1500, wait=wait)


# ---------------- sahneler ----------------

FRONT = ['air', 'fire', 'water', 'earth', 'lizard', 'campfire', 'rainbow', 'electricity']
# Ortaya konan parça sürüklenip bırakılır; ortaya ~300 px'ten yakın kalırsa
# sonraki parça ortaya konmaz (yoğunluk 3.0). Son parça ([LAST]) ortada kalır.
BENCH = [(5, (200, 420)), (7, (540, 330)), (6, (880, 440)), (4, (200, 800)),
         (0, (880, 820)), (2, (540, 1120))]
LAST = 1


def run(lang, out):
    os.makedirs(out, exist_ok=True)
    p = lambda name: os.path.join(out, name + '.png')

    # 01-06: 170 keşif, Ejderha henüz yok
    write_save(found_list(FRONT, [], ['dragon']), lang, 2)
    launch()
    save(shot(), p('01_home'))
    tap(*CONTINUE, wait=2)
    for k, (x, y) in BENCH:
        tap(*slot(k), wait=1.5)  # parça belirmeden sürüklenirse boşa gider
        drag(*MIDDLE, x, y, ms=1200)
    tap(*slot(LAST), wait=1.5)
    save(shot(), p('02_workbench'))
    tap(*HINT, wait=2)
    save(shot(), p('03_hint'))
    back()
    combine(0, 4)  # Hava + Kertenkele = Ejderha
    save(shot(), p('04_discovery'))
    tap(540, 1700, wait=1.5)  # kutlamayı kapat
    drag(*MIDDLE, *MIDDLE, ms=1000, wait=2.5)  # uzun bas: ansiklopedi maddesi
    save(shot(), p('05_encyclopedia_entry'))
    back(); back(); back()
    launch(3)
    tap(*ENCYCLOPEDIA, wait=2)
    save(shot(), p('06_encyclopedia'))

    # 07: Albedo + Zaman = Citrinitas
    write_save(found_list(['albedo', 'time'], [], ['citrinitas']), lang, 2)
    launch()
    tap(*CONTINUE, wait=2)
    combine(0, 1, wait=4)
    save(shot(), p('07_great_work_stage'))

    # 08: Rubedo + Taş = Felsefe Taşı
    write_save(found_list(['rubedo', 'stone'], ['citrinitas'], ['philosopher_stone']), lang, 4)
    launch()
    tap(*CONTINUE, wait=2)
    combine(0, 1, wait=4)
    save(shot(), p('08_philosophers_stone'))


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for lang in sys.argv[2:] or LANGS:
        run(lang, os.path.join(sys.argv[1], lang))
