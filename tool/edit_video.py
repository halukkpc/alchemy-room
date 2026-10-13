"""capture_video.py kayıtlarını kurgular ve her platform için dışa aktarır.

python tool/edit_video.py --sheet [dil ...]   kesim noktalarını seçmek için zaman damgalı kareler
python tool/edit_video.py [dil ...]           kurgu + dışa aktarım (varsayılan: tr en)

Kesim noktaları (CUTS) yalnızca o kayda göre geçerlidir: yeniden çekimden
sonra build/video/sheet/<dil>_<sahne>.png karelerine bakıp güncelleyin.
Çıktılar videos/ altına yazılır:
  instagram_reels_tr (1080×1920) ve instagram_gonderi_tr (1080×1350), 30 fps,
    sonunda iki mağazalı kapanış kartı;
  appstore_onizleme_<dil> (886×1920, 6.9"/6.5" iPhone), 30 fps, kartsız:
    Apple 15–30 sn ister ve başka mağaza adına izin vermez;
  google_play_youtube_<dil> (1080×1920), 60 fps, yalnız Google Play kartlı;
    Play dosya değil YouTube bağlantısı ister.
Durum ve gezinme çubukları kırpılır; oran farkı videonun bulanık hâliyle
doldurulur. ffmpeg gerekir (`winget install Gyan.FFmpeg`).
"""
import os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import video_card

ROOT = video_card.ROOT
WORK = os.path.join(ROOT, 'build', 'video')
RAW, OUT = os.path.join(WORK, 'raw'), os.path.join(WORK, 'out')
FINAL = os.path.join(ROOT, 'videos')
TOP, BOTTOM = 98, 144  # durum çubuğu, gezinme çubuğu (1080×2340)

# (sahne, başlangıç sn, bitiş sn, hız) — 2026-10-13 kaydına göre
CUTS = {
    'tr': [('a', 4.5, 6.0, 1), ('a', 6.0, 22.5, 4), ('a', 22.5, 28.3, 1), ('a', 28.3, 33.0, 1),
           ('b', 4.0, 9.8, 1), ('c', 4.0, 11.2, 1)],
    'en': [('a', 2.5, 4.2, 1), ('a', 4.2, 21.0, 4), ('a', 21.0, 26.3, 1), ('a', 26.3, 31.0, 1),
           ('b', 4.0, 9.8, 1), ('c', 4.0, 11.2, 1)],
}
QUIET = ['-hide_banner', '-loglevel', 'error', '-y']


def ffmpeg(*args):
    subprocess.run(['ffmpeg', *QUIET, *args], check=True)


def raw(lang, scene):
    return os.path.join(RAW, lang, scene + '.mkv')


def sheet(lang):
    os.makedirs(os.path.join(WORK, 'sheet'), exist_ok=True)
    for scene in 'abc':
        out = os.path.join(WORK, 'sheet', f'{lang}_{scene}.png')
        ffmpeg('-i', raw(lang, scene), '-vf',
               "fps=2,scale=160:-1,drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='%{pts\\:hms}'"
               ':x=4:y=h-60:fontsize=22:fontcolor=yellow:box=1:boxcolor=black,tile=12x6',
               '-frames:v', '1', out)
        print(out)


def master(lang):
    """Kırpılmış 1080×2098, 60 fps, sesli ana kurgu; hızlandırılan parçada ses perdesi korunur."""
    cuts = CUTS[lang]
    scenes = sorted({c[0] for c in cuts})
    inputs = [a for s in scenes for a in ('-i', raw(lang, s))]
    parts, labels = [], ''
    for i, (s, a, b, sp) in enumerate(cuts):
        k, d = scenes.index(s), (b - a) / sp
        parts.append(f'[{k}:v]trim={a}:{b},setpts=(PTS-STARTPTS)/{sp},fps=60,'
                     f'crop=1080:ih-{TOP + BOTTOM}:0:{TOP},setsar=1[v{i}]')
        tempo = ','.join(['atempo=2'] * {1: 0, 2: 1, 4: 2}[sp]) or 'anull'
        parts.append(f'[{k}:a]atrim={a}:{b},asetpts=PTS-STARTPTS,{tempo},'
                     f'afade=t=in:d=0.03,afade=t=out:st={d - 0.05:.3f}:d=0.05,aresample=48000[a{i}]')
        labels += f'[v{i}][a{i}]'
    total = sum((b - a) / sp for _, a, b, sp in cuts)
    parts += [f'{labels}concat=n={len(cuts)}:v=1:a=1[cv][ca]',
              f'[cv]fade=t=in:d=0.4,fade=t=out:st={total - 0.6:.3f}:d=0.6[vo]',
              f'[ca]afade=t=out:st={total - 0.8:.3f}:d=0.8[ao]']
    out = os.path.join(OUT, f'master_{lang}.mp4')
    ffmpeg(*inputs, '-filter_complex', ';'.join(parts), '-map', '[vo]', '-map', '[ao]',
           '-c:v', 'libx264', '-crf', '14', '-preset', 'slow', '-pix_fmt', 'yuv420p',
           '-c:a', 'aac', '-b:a', '256k', out)
    print(f'{out} ({total:.1f} sn)')
    return out


def with_card(src, lang, stores, secs=3.2):
    """Kurgunun sonuna siyahtan açılan, sessiz kapanış kartı ekler."""
    card = os.path.join(OUT, f'card_{lang}_{stores}.png')
    video_card.make(card, lang, stores)
    out = os.path.join(OUT, f'master_{lang}_{stores}.mp4')
    ffmpeg('-i', src, '-loop', '1', '-framerate', '60', '-t', str(secs), '-i', card,
           '-f', 'lavfi', '-t', str(secs), '-i', 'anullsrc=r=48000:cl=stereo',
           '-filter_complex', '[1:v]format=yuv420p,setsar=1,fade=t=in:d=0.6[c];'
                              '[0:v][0:a][c][2:a]concat=n=2:v=1:a=1[v][a]',
           '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-crf', '14', '-preset', 'slow',
           '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '256k', out)
    return out


def export(src, name, w, h, fps):
    """w×h'ye sığdırır; boşluğu videonun bulanık hâliyle doldurur."""
    vf = (f'[0:v]split[a][b];'
          f'[a]scale={w}:{h}:force_original_aspect_ratio=increase,crop={w}:{h},boxblur=40:2[bg];'
          f'[b]scale={w}:{h}:force_original_aspect_ratio=decrease:flags=lanczos[fg];'
          f'[bg][fg]overlay=(W-w)/2:(H-h)/2,fps={fps},setsar=1,format=yuv420p[v]')
    out = os.path.join(FINAL, name + '.mp4')
    ffmpeg('-i', src, '-filter_complex', vf, '-map', '[v]', '-map', '0:a',
           '-c:v', 'libx264', '-profile:v', 'high', '-level', '4.1', '-crf', '17', '-preset', 'slow',
           '-maxrate', '20M', '-bufsize', '40M', '-c:a', 'aac', '-b:a', '256k', '-ac', '2', '-ar', '48000',
           '-movflags', '+faststart', out)
    print(out)


if __name__ == '__main__':
    langs = [a for a in sys.argv[1:] if not a.startswith('--')] or ['tr', 'en']
    if '--sheet' in sys.argv:
        for lang in langs:
            sheet(lang)
        sys.exit()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(FINAL, exist_ok=True)
    for lang in langs:
        m = master(lang)
        if lang == 'tr':
            both = with_card(m, lang, 'both')
            export(both, 'instagram_reels_tr', 1080, 1920, 30)
            export(both, 'instagram_gonderi_tr', 1080, 1350, 30)
        export(m, f'appstore_onizleme_{lang}', 886, 1920, 30)
        export(with_card(m, lang, 'play'), f'google_play_youtube_{lang}', 1080, 1920, 60)
