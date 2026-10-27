// QA Aşama 2: özellik tabanlı testler. Kendi seed'li üreticimizle (monkey.dart)
// çok sayıda kısa oyun: keşif azalmaz, her keşif kurallarca yapılabilir,
// evre 0–5 arasında ve geri gitmez, kaydet → yükle durumu birebir korur.
import 'package:alchemy_room/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'monkey.dart';

/// [seeds] her biri için [length] hamle oynar; bozulan her seed'i kısaltılmış
/// tekrar adımlarıyla döner.
Future<List<String>> run(Iterable<int> seeds, int length) async {
  final out = <String>[];
  for (final seed in seeds) {
    final m = await Monkey.start(seed);
    final moves = <Move>[];
    try {
      while (moves.length < length) {
        final mv = m.next();
        moves.add(mv);
        await m.apply(mv);
      }
    } on Violation catch (v) {
      final short = await shrink(seed, moves, v);
      out.add(
        'seed $seed: $v\n  en kısa tekrar (${short.length} hamle): '
        '${short.join(' ; ')}',
      );
    }
  }
  return out;
}

void main() {
  test('P1–P3: 300 kısa oyun × 2000 hamle; keşif azalmaz, kurallara uyar, '
      'evre 0–5 ve geri gitmez', () async {
    final bad = await run([for (var s = 1000; s < 1300; s++) s], 2000);
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('P4: 300 rastgele durumda kaydet → yükle birebir, yeniden kayıt aynı '
      'metin', () async {
    final bad = <String>[];
    for (var seed = 5000; seed < 5300; seed++) {
      final m = await Monkey.start(seed);
      final moves = <Move>[];
      final n = m.rnd.nextInt(3000);
      try {
        for (var i = 0; i < n; i++) {
          moves.add(m.next());
          await m.apply(moves.last);
        }
        moves.add(const Move('reload'));
        await m.apply(moves.last);
      } on Violation catch (v) {
        final short = await shrink(seed, moves, v);
        bad.add('seed $seed: $v\n  en kısa tekrar: ${short.join(' ; ')}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test(
    'P4b: harcanmış ipucu uygulama yeniden açılınca yine ücretsiz',
    () async {
      // Gösterilen ipucu çözülene kadar yeniden hak istemez (useHint'in
      // sözleşmesi). Uygulama kapanıp açılınca da öyle olmalı.
      final g = await newGame();
      expect(g.hintAccess, HintAccess.charge);
      final shown = g.useHint()!;
      expect(g.hintCharges, GameState.startHints - 1);
      expect(g.hintAccess, HintAccess.free);

      final again = GameState(book, await SharedPreferences.getInstance());
      expect(again.findHint()?.key, shown.key);
      expect(
        again.hintAccess,
        HintAccess.free,
        reason: 'parası ödenmiş ipucu için yeniden hak isteniyor',
      );
    },
  );

  test('P4c: ipucu hakkı bitmişken yeniden açılış ipucunu kilitler', () async {
    // Hak bitti, ipucu gösterildi; açılıştan sonra aynı ipucu reklam istemeden
    // görülebilmeli.
    final g = await newGame();
    for (var i = 0; i < GameState.startHints; i++) {
      final h = g.useHint()!;
      g.discover(h.result.id);
    }
    expect(g.hintCharges, 0);
    final shown = g.useHint(rewarded: true)!;
    expect(g.hintAccess, HintAccess.free);
    final again = GameState(book, await SharedPreferences.getInstance());
    expect(again.findHint()?.key, shown.key);
    expect(
      again.hintAccess,
      HintAccess.free,
      reason: 'reklamla alınmış ipucu yeniden açılışta tekrar reklam istiyor',
    );
  });

  test('P2b: bulunmamış öğeyle birleştirme yeni öğe vermez', () async {
    // Oyun durumu eldekileri denetlemiyor; tezgâha yalnızca bulunmuş
    // öğelerin konmasına güveniyor. Elde Taş yokken Taş + Su İksir vermemeli.
    final g = await newGame();
    expect(g.has('philosopher_stone'), isFalse);
    expect(g.combine('philosopher_stone', 'water'), isNull);
  });
}
