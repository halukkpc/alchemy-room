"""Kenney ses paketlerinden seçilen efektleri assets/sfx/*.wav olarak yazar.

Paketler (ikisi de CC0, https://kenney.nl/assets): Interface Sounds ve
Music Jingles. ZIP'leri bir klasöre açıp:

    pip install soundfile numpy
    python tool/import_sfx.py <paketlerin açıldığı klasör>

iOS OGG çalamadığı için dosyalar mono 16 bit WAV'a çevrilir, tepe seviyesi
eşitlenir ve sondaki sessizlik kırpılır.
"""
import os, sys
import numpy as np
import soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# efekt: (paket klasörü, dosya adı)
PICKS = {
    'tap':      ('kenney_interface-sounds', 'click_001.ogg'),
    'pop':      ('kenney_interface-sounds', 'drop_002.ogg'),
    'delete':   ('kenney_interface-sounds', 'close_001.ogg'),
    'fail':     ('kenney_interface-sounds', 'error_007.ogg'),
    'merge':    ('kenney_interface-sounds', 'confirmation_001.ogg'),
    'hint':     ('kenney_interface-sounds', 'question_002.ogg'),
    'discover': ('kenney_music-jingles', 'jingles_STEEL02.ogg'),
}

SR = 44100         # Kenney paketlerinin hepsi
PEAK = .9          # sesler arası düzey farkını sfx.dart'taki hacim belirler
SILENCE = 10 ** (-50 / 20)  # tepeye göre -50 dB altı "sessizlik"

# Büyük Eser sesi ("göksel çanlar"): cam çan (glass_001, ana tonu A#6) D
# majör arpejle yavaşça yükselir; altında usulca kabaran bir ses halısı,
# üstünde uzun bir yankı. Rastgelelik sabit tohumlu: her üretim aynı çıkar.
D4, FS4, A4 = 293.66, 369.99, 440.0
ARP = [-8, -4, -1, 4, 8]   # A#6'dan D6 F#6 A6 D7 F#7'ye yarım ton
ARP_START, ARP_STEP = .15, .28


def find(base, pack, name):
    for dirpath, _, files in os.walk(os.path.join(base, pack)):
        if name in files:
            return os.path.join(dirpath, name)
    sys.exit(f'Bulunamadı: {pack}/{name}')


def load(base, pack, name):
    data, sr = sf.read(find(base, pack, name), dtype='float32', always_2d=True)
    if sr != SR:
        sys.exit(f'{name}: {sr} Hz beklenmiyordu')
    return data.mean(axis=1)


def fade_out(x, sec):
    n = min(len(x), int(SR * sec))
    x[len(x) - n:] *= np.linspace(1, 0, n)
    return x


def shift(x, semis):
    """Yeniden örnekleyerek perde kaydırır (perde yükselince ses kısalır)."""
    r = 2 ** (semis / 12)
    return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)


def mix(parts):
    """(başlangıç sn, ses) parçalarını üst üste bindirir."""
    m = np.zeros(max(int(a * SR) + len(x) for a, x in parts))
    for a, x in parts:
        i = int(a * SR)
        m[i:i + len(x)] += x
    return m


def pad(rng, freqs, dur, attack, release, gain, bright=1.6):
    """Hafif akortsuz üç sesli, titreşimli toplamsal akor; yavaş kabarır."""
    t = np.arange(int(dur * SR)) / SR
    y = np.zeros_like(t)
    for f in freqs:
        for cents in (-7, 0, 7):
            vib = 1 + .003 * np.sin(2 * np.pi * 5 * t + rng.uniform(0, 6))
            ph = 2 * np.pi * np.cumsum(f * 2 ** (cents / 1200) * vib) / SR
            for k in range(1, 7):
                y += np.sin(k * ph + rng.uniform(0, 6)) / k ** bright
    env = (np.minimum(1, t / attack) * np.minimum(1, (dur - t) / release).clip(0)) ** 2
    return y * env / (np.abs(y).max() or 1) * gain


def reverb(rng, x, rt60, wet):
    """Sönümlü gürültüyle evrişim: koyu, uzun bir yankı."""
    n = int(SR * rt60)
    ir = rng.standard_normal(n) * np.exp(-6.9 * np.arange(n) / SR / rt60)
    for _ in range(3):
        ir = np.convolve(ir, np.ones(6) / 6, 'same')
    attack = int(.02 * SR)
    ir[:attack] *= np.linspace(0, 1, attack)
    size = len(x) + n
    N = 1 << (size - 1).bit_length()
    w = np.fft.irfft(np.fft.rfft(x, N) * np.fft.rfft(ir, N), N)[:size]
    dry = np.pad(x, (0, n))
    return (1 - wet) * dry / np.abs(dry).max() + wet * w / np.abs(w).max()


def win(base):
    rng = np.random.default_rng(7)
    glass = load(base, 'kenney_interface-sounds', 'glass_001.ogg')
    shimmer = load(base, 'kenney_interface-sounds', 'glass_004.ogg')
    parts = [(0, pad(rng, [D4 / 2, A4 / 2, D4, FS4], 3.2, 1.0, 1.6, .35))]
    for i, semis in enumerate(ARP):
        parts.append((ARP_START + i * ARP_STEP, shift(glass, semis) * (.8 + .05 * i)))
    parts.append((ARP_START + 4 * ARP_STEP, shimmer * .3))
    return reverb(rng, mix(parts), 3.2, .5)


def write(out, sfx, mono, source, fade=.005):
    loud = np.nonzero(np.abs(mono) > SILENCE * np.abs(mono).max())[0]
    if len(loud):
        mono = mono[:loud[-1] + 1]
    # Kırpılan yerde tık sesi olmasın.
    fade_out(mono, fade)
    mono *= PEAK / (np.abs(mono).max() or 1)
    sf.write(os.path.join(out, f'{sfx}.wav'), mono, SR, subtype='PCM_16')
    print(f'{sfx:9} <- {source} ({len(mono) / SR:.2f} sn)')


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    base = sys.argv[1]
    out = os.path.join(ROOT, 'assets', 'sfx')
    for sfx, (pack, name) in PICKS.items():
        write(out, sfx, load(base, pack, name), f'{pack}/{name}')
    write(out, 'win', win(base), 'goksel canlar (glass_001 + glass_004)', .05)


if __name__ == '__main__':
    main()
