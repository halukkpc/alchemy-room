import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sfx { tap, pop, merge, fail, delete, discover, win, hint }

/// Ses çalma arayüzü; testlerde sessiz sürümü kullanılır.
abstract class SoundPlayer {
  void play(Sfx sfx);
}

class SilentSoundPlayer implements SoundPlayer {
  const SilentSoundPlayer();
  @override
  void play(Sfx sfx) {}
}

/// `assets/sfx/*.wav` dosyalarını (Kenney'nin CC0 sesleri,
/// `tool/import_sfx.py`) çalar.
///
/// Her efekt açılışta bir kez yüklenir ve birkaç hazır oynatıcıda bekler:
/// çalarken dosya yeniden yüklenmez (hızlı oynayınca seslerin geriden
/// gelmesinin nedeni buydu) ve aynı ses üst üste çalabilir. Efektler ses
/// odağı istemez; yoksa her yeni efekt çalmakta olanı susturabiliyordu.
class AudioSoundPlayer implements SoundPlayer {
  AudioSoundPlayer() {
    _load();
  }

  /// Aynı efektin aynı anda çalabilecek kopya sayısı.
  static const _voices = 3;

  final _players = <Sfx, List<AudioPlayer>>{};
  final _next = <Sfx, int>{};

  static double _volume(Sfx s) => s == Sfx.tap ? .5 : .9;

  Future<void> _load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    } catch (e) {
      debugPrint('Ses bağlamı ayarlanamadı: $e');
    }
    for (final s in Sfx.values) {
      final voices = <AudioPlayer>[];
      for (var i = 0; i < _voices; i++) {
        final p = AudioPlayer();
        try {
          try {
            // Android'de SoundPool: kısa efektler için gecikmesiz.
            await p.setPlayerMode(PlayerMode.lowLatency);
          } catch (_) {
            // Desteklenmeyen platformda normal oynatıcı kalır.
          }
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setVolume(_volume(s));
          await p.setSource(AssetSource('sfx/${s.name}.wav'));
          voices.add(p);
        } catch (e) {
          // Yüklenemeyen oynatıcı yerel kaynak tutmasın.
          debugPrint('Ses yüklenemedi ($s): $e');
          p.dispose();
          break;
        }
      }
      // Bir efekt yüklenemezse yalnızca o susar, diğerleri çalar.
      if (voices.isNotEmpty) _players[s] = voices;
    }
  }

  @override
  void play(Sfx sfx) {
    // Yükleme bitmeden istenen ses atlanır: sonradan çalmak, tam da
    // seslerin geriden gelmesi olurdu.
    final voices = _players[sfx];
    if (voices == null) return;
    final i = _next[sfx] = ((_next[sfx] ?? -1) + 1) % voices.length;
    final p = voices[i];
    // Önce durdur: düşük gecikme modunda biten ses "çalıyor" sayılır ve
    // durdurulmadan yeniden başlamaz.
    p
        .stop()
        .then((_) => p.resume())
        .catchError((Object e) => debugPrint('Ses çalınamadı ($sfx): $e'));
  }
}
