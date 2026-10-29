// QA Aşama 2: uzun maymun koşuları. Her seed 100.000 hamle; bozulan seed'ler
// kısaltılmış tekrar adımlarıyla qa/asama2_maymun.md'ye yazılır.
//
// Daha çok seed: flutter test test/qa/monkey_test.dart --dart-define=QA_SEEDS=50

import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'report.dart';
import 'monkey.dart';

const seeds = int.fromEnvironment('QA_SEEDS', defaultValue: 10);
const length = 100000;

void main() {
  test('$seeds seed × $length hamle maymun', () async {
    final rows = <String>[];
    final bad = <String>[];
    for (var seed = 1; seed <= seeds; seed++) {
      final watch = Stopwatch()..start();
      final m = await Monkey.start(seed);
      final moves = <Move>[];
      var wins = 0, resets = 0, maxFound = 0;
      var wasWon = false;
      try {
        while (moves.length < length) {
          final mv = m.next();
          moves.add(mv);
          await m.apply(mv);
          if (mv.kind == 'reset') resets++;
          if (m.game.won && !wasWon) wins++;
          wasWon = m.game.won;
          if (m.game.found.length > maxFound) maxFound = m.game.found.length;
        }
      } on Violation catch (v) {
        final short = await shrink(seed, moves, v);
        bad.add(
          '- seed $seed: $v\n  - en kısa tekrar (${short.length} '
          'hamle): `${short.join(' ; ')}`',
        );
      }
      rows.add(
        '| $seed | ${moves.length} | $wins | $resets | $maxFound/'
        '${book.total} | ${watch.elapsedMilliseconds} |',
      );
    }
    writeReport(
      'qa/asama2_maymun.md',
      '# Aşama 2 – Maymun koşuları (otomatik çıktı)\n\n'
          '`flutter test test/qa/monkey_test.dart --dart-define=QA_REPORT=true` üretir.\n\n'
          '| seed | hamle | Taş | sıfırlama | en çok keşif | ms |\n'
          '|---|---|---|---|---|---|\n'
          '${rows.join('\n')}\n\n'
          '## Bozulmalar\n\n${bad.isEmpty ? 'Yok.' : bad.join('\n')}\n',
    );
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
