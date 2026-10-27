// Kayıt ve ilerlemenin uç durumları: rastgele bozulmuş kayıtlar, yanlış
// tipte kayıt, aynı anda birden çok evrenin açılması.
import 'dart:convert';
import 'dart:math' as math;

import 'package:alchemy_room/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Rastgele bir JSON değeri; [depth] iç içeliği sınırlar.
Object? junk(math.Random r, [int depth = 0]) {
  final ids = book.items.keys.toList();
  switch (r.nextInt(depth > 2 ? 7 : 9)) {
    case 0:
      return null;
    case 1:
      return r.nextInt(1 << 31) - (1 << 30);
    case 2:
      return r.nextDouble() * 1e12 - 5e11;
    case 3:
      return r.nextBool();
    case 4:
      return ids[r.nextInt(ids.length)];
    case 5:
      return ['', 'İı', '\u0000', 'x' * 10000, 'philosopher_stone'][r.nextInt(
        5,
      )];
    case 6:
      return -1;
    case 7:
      return [for (var i = 0; i < r.nextInt(40); i++) junk(r, depth + 1)];
    default:
      return {
        for (final k in ['found', 'fresh', 'charges', 'progress', 'lang', 'x'])
          if (r.nextBool()) k: junk(r, depth + 1),
      };
  }
}

/// Bozuk de olsa her kaydın sonunda oyun bu kurallara uymalı.
void expectSane(GameState g) {
  expect(g.found.toSet(), hasLength(g.found.length), reason: 'tekrar');
  expect(g.found.every(book.items.containsKey), isTrue);
  expect(g.found, containsAll(book.baseItems.map((i) => i.id)));
  expect(g.fresh.every(g.has), isTrue);
  expect(g.hintCharges, greaterThanOrEqualTo(0));
  expect(g.hintProgress, inInclusiveRange(0, GameState.hintEvery - 1));
  expect(g.opusShown, inInclusiveRange(0, book.opus.length));
}

void main() {
  test('rastgele bozulmuş 500 kayıt: çökmez, oyun tutarlı açılır', () async {
    final r = math.Random(7);
    for (var i = 0; i < 500; i++) {
      final save = <String, Object?>{
        for (final k in [
          'found',
          'fresh',
          'opusShown',
          'hints',
          'adFree',
          'adsSinceOffer',
          'settings',
        ])
          if (r.nextInt(4) > 0) k: junk(r),
      };
      if (r.nextBool()) save['found'] = junk(r, 1) is List ? junk(r, 1) : [];
      SharedPreferences.setMockInitialValues({'simya.v1': jsonEncode(save)});
      final prefs = await SharedPreferences.getInstance();
      final g = GameState(book, prefs);
      expectSane(g);
      // Bozuk kayıttan açılan oyun kaydedilip yeniden açılınca aynı kalır.
      g.update();
      final again = GameState(book, prefs);
      expect(again.found, g.found, reason: jsonEncode(save));
      expect(again.lang, g.lang);
    }
  });

  test('yarım yazılmış ya da yanlış tipte kayıt yeni oyun açar', () async {
    for (final saved in <Object>[
      '{"found":["fire","wat',
      '',
      'null',
      '[]',
      '"found"',
      42,
      true,
      ['fire'],
    ]) {
      SharedPreferences.setMockInitialValues({'simya.v1': saved});
      final g = GameState(book, await SharedPreferences.getInstance());
      expectSane(g);
      expect(g.found.length, book.baseItems.length, reason: '$saved');
    }
  });

  test('çok büyük kayıt (100 bin girdi) hızla ve doğru okunur', () async {
    final ids = book.items.keys.toList();
    final huge = [for (var i = 0; i < 100000; i++) ids[i % ids.length]];
    final watch = Stopwatch()..start();
    final g = await newGame(
      saved: {
        'simya.v1': jsonEncode({'found': huge}),
      },
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    expect(g.found, hasLength(book.total));
    expectSane(g);
  });

  test('eski kayıtta evreler eksikse hepsi birden, sırayla açılır', () async {
    // Örn. eşikler eklenmeden önceki bir sürümde 230 öğe bulmuş oyuncu.
    final plain = [
      for (final i in book.itemList)
        if (!i.opus && i.autoUnlockAt == null) i.id,
    ].take(230).toList();
    final game = await newGame(
      saved: {
        'simya.v1': jsonEncode({'found': plain, 'opusShown': 0}),
      },
    );
    final opened = game.unlockDue().map((i) => i.id).toList();
    expect(opened, containsAll(['time', 'nigredo', 'albedo', 'citrinitas']));
    final opus = opened.where((id) => book.items[id]!.opus).toList();
    expect(opus, ['nigredo', 'albedo', 'citrinitas', 'rubedo']);
    expect(game.opusLevel, 4);
    expect(game.won, isFalse, reason: 'Taş kendiliğinden açılmaz');
    expect(game.unlockDue(), isEmpty);
    // Kalıcı mı?
    expect((await reload()).opusLevel, 4);
  });

  test('Taş\'lı ama evreleri eksik (elle bozulmuş) kayıt çökmez', () async {
    final game = await newGame(
      saved: {
        'simya.v1': jsonEncode({
          'found': ['philosopher_stone'],
          'opusShown': 99,
        }),
      },
    );
    expectSane(game);
    expect(game.won, isTrue);
    expect(game.opusShown, lessThanOrEqualTo(game.opusLevel));
  });
}
