"""Oynanış videosu için ham sahneleri telefondan sesli kaydeder.

python tool/capture_video.py <dil> [sahne ...] [--dry]

Sahneler: a (ana ekran → tezgâh → Kertenkele + Hava = Ejderha → ansiklopedi
maddesi), b (Albedo + Zaman = Citrinitas), c (Rubedo + Taş = Felsefe Taşı).
Kayıtlar build/video/raw/<dil>/<sahne>.mkv'ye yazılır; --dry kayıt yapmadan
oynatır ve kilit anların ekran görüntüsünü aynı klasöre koyar.

capture_shots.py'deki hazır kayıt ve koordinatları kullanır, aynı hata
ayıklanabilir `.shots` sürümünü gerektirir (adımlar orada). Ses ve görüntü
scrcpy ile alınır (Android 11+; `winget install Genymobile.scrcpy`). Kayıttan
önce telefonda Rahatsız Etmeyin'i açın; gelen arama ya da bildirim kayda girer.
"""
import json, os, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import capture_shots as cs
from capture_shots import tap, drag, slot, launch, found_list, MIDDLE, CONTINUE, FRONT, BENCH, LAST

RAW = os.path.join(cs.ROOT, 'build', 'video', 'raw')


def write_save(found, opus_shown, lang):
    """capture_shots.write_save'in sesi açık hâli."""
    data = {
        'found': found, 'fresh': [], 'opusShown': opus_shown,
        'hints': {'charges': 3, 'progress': 4},
        'adFree': True, 'adsSinceOffer': 0,
        'settings': {'sound': True, 'haptic': 'off', 'reduce': False,
                     'lang': lang, 'size': 'm', 'sort': 'found'},
    }
    esc = (json.dumps(data, ensure_ascii=False).replace('&', '&amp;').replace('<', '&lt;')
           .replace('>', '&gt;').replace('"', '&quot;'))
    xml = ("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n"
           f'    <string name="flutter.simya.v1">{esc}</string>\n'
           '    <boolean name="flutter.simya.adFree" value="true" />\n</map>\n')
    cs.adb('shell', 'am', 'force-stop', cs.PKG)
    cs.adb('shell', f'run-as {cs.PKG} sh -c "mkdir -p shared_prefs && cat > shared_prefs/FlutterSharedPreferences.xml"',
           input=xml.encode('utf-8'))


class Rec:
    """scrcpy kaydı; mkv, süreç öldürülse de okunabilir kalır."""

    def __init__(self, out, name, dry):
        self.path = os.path.join(out, name + '.mkv')
        self.dry, self.p = dry, None

    def __enter__(self):
        if self.dry:
            return self
        self.p = subprocess.Popen(['scrcpy', '--no-window', '--no-control', '--record', self.path,
                                   '--video-bit-rate=20M', '--max-fps=60', '--audio-codec=aac',
                                   '--audio-bit-rate=256K'],
                                  stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # scrcpy'nin açılışı birkaç saniye sürebilir: dosya büyümeye başlayana kadar bekle
        for _ in range(60):
            time.sleep(0.25)
            if os.path.exists(self.path) and os.path.getsize(self.path) > 200_000:
                break
        time.sleep(1)
        return self

    def __exit__(self, *a):
        if self.p:
            time.sleep(0.5)
            self.p.terminate()
            self.p.wait()
            print(self.path)


def scene_a(lang, out, dry):
    write_save(found_list(FRONT, [], ['dragon']), 2, lang)
    launch(6)
    with Rec(out, 'a', dry):
        time.sleep(2)
        tap(*CONTINUE, wait=1.8)
        for k, (x, y) in BENCH:
            tap(*slot(k), wait=1.0)
            drag(*MIDDLE, x, y, ms=700, wait=0.4)
        tap(*slot(LAST), wait=1.2)
        drag(200, 800, 880, 820, ms=1100, wait=4.5)  # tezgâhta Kertenkele'yi Hava'nın üstüne
        if dry: cs.shot().save(os.path.join(out, 'a_discovery.png'))
        tap(540, 1745, wait=3)  # Ansiklopedide oku
        drag(540, 1700, 540, 1100, ms=1500, wait=2.5)  # maddeyi yavaşça kaydır
        if dry: cs.shot().save(os.path.join(out, 'a_entry.png'))


def scene_b(lang, out, dry):
    write_save(found_list(['albedo', 'time'], [], ['citrinitas']), 2, lang)
    launch(6)
    with Rec(out, 'b', dry):
        time.sleep(0.5)
        tap(*CONTINUE, wait=1.8)
        tap(*slot(0), wait=1.2)
        drag(*slot(1), MIDDLE[0], MIDDLE[1] + 102, ms=1300, wait=5)
        if dry: cs.shot().save(os.path.join(out, 'b_stage.png'))


def scene_c(lang, out, dry):
    write_save(found_list(['rubedo', 'stone'], ['citrinitas'], ['philosopher_stone']), 4, lang)
    launch(6)
    with Rec(out, 'c', dry):
        time.sleep(0.5)
        tap(*CONTINUE, wait=1.8)
        tap(*slot(0), wait=1.2)
        drag(*slot(1), MIDDLE[0], MIDDLE[1] + 102, ms=1300, wait=7)
        if dry: cs.shot().save(os.path.join(out, 'c_stone.png'))


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--dry']
    if not args:
        sys.exit(__doc__)
    lang, dry = args[0], '--dry' in sys.argv
    out = os.path.join(RAW, lang)
    os.makedirs(out, exist_ok=True)
    for s in args[1:] or ['a', 'b', 'c']:
        globals()['scene_' + s](lang, out, dry)
