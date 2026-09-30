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

/// `assets/sfx/*.wav` dosyalarını (geçici, sentezlenmiş sesler) küçük bir oynatıcı havuzuyla çalar.
class AudioSoundPlayer implements SoundPlayer {
  static const _poolSize = 6;
  final List<AudioPlayer> _pool = [];
  int _next = 0;
  bool _failed = false;

  AudioPlayer _acquire() {
    if (_pool.length < _poolSize) {
      final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
      return p;
    }
    return _pool[_next++ % _poolSize];
  }

  @override
  void play(Sfx sfx) {
    if (_failed) return;
    try {
      _acquire()
          .play(
            AssetSource('sfx/${sfx.name}.wav'),
            volume: sfx == Sfx.tap ? .5 : .9,
          )
          .catchError((Object e) => debugPrint('Ses çalınamadı ($sfx): $e'));
    } catch (e) {
      _failed = true;
      debugPrint('Ses devre dışı: $e');
    }
  }
}
