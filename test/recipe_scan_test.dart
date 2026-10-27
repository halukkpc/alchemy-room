// Tarif kitabının bütün çiftleri ve gerçek oyun kurallarıyla baştan sona
// bir oyun: Taş'a ulaşılır mı, kilit sınırları doğru mu.
import 'package:alchemy_room/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Oyunu kurallarıyla oynar: her adımda eşikleri açar, sonra eldekilerle
/// yapılabilen ilk yeni tarifi birleştirir. Bulunan sırayı döner.
List<String> playThrough(GameState game, {void Function()? afterStep}) {
  final order = <String>[];
  for (var progressed = true; progressed;) {
    progressed = false;
    order.addAll(game.unlockDue().map((i) => i.id));
    for (final r in book.recipes.entries) {
      final [a, b] = r.key.split('|');
      if (game.has(r.value) || !game.has(a) || !game.has(b)) continue;
      final res = game.combine(a, b);
      if (res == null) continue; // keşif sayısı kilidi
      expect(res, r.value);
      expect(game.discover(res), isTrue);
      order.add(res);
      afterStep?.call();
      progressed = true;
      break;
    }
  }
  return order;
}

void main() {
  test('bütün çiftler: sıradan bağımsız, sonuç geçerli öğe ya da hiç', () {
    final ids = book.items.keys.toList();
    var hits = 0, selfHits = 0;
    for (final a in ids) {
      for (final b in ids) {
        final r = book.combine(a, b);
        expect(book.combine(b, a), r, reason: '$a+$b ile $b+$a farklı');
        if (r == null) continue;
        expect(book.items.containsKey(r), isTrue, reason: '$a+$b → $r');
        expect(r, isNot(anyOf(a, b)), reason: '$a+$b kendini verir');
        hits++;
        if (a == b) selfHits++;
      }
    }
    // Her farklı çift iki yönden, kendisiyle olan bir kez sayılır.
    expect((hits - selfHits) ~/ 2 + selfHits, book.recipes.length);
    expect(selfHits, greaterThan(0));
  });

  test('tanımsız ya da bilinmeyen kimlikli çift sonuç vermez, çökmez', () {
    expect(book.combine('fire', 'philosopher_stone_x'), isNull);
    expect(book.combine('', ''), isNull);
    expect(book.combine('a|b', 'c'), isNull);
    expect(book.combine('İ', 'ı'), isNull);
  });

  test('kurallarla oynanan oyun Taş dahil bütün öğeleri bulur', () async {
    final game = await newGame();
    final order = playThrough(game);
    expect(game.won, isTrue);
    expect(
      book.items.keys.where((id) => !game.has(id)),
      isEmpty,
      reason: 'oyuncu takılır',
    );
    // Evreler sırayla gelir; Taş en son evreden sonra.
    final opus = [
      for (final id in order)
        if (book.items[id]!.opus) id,
    ];
    expect(opus, book.opus.map((i) => i.id));
    expect(game.opusLevel, 5);
  });

  test('her keşiften sonra kayıt yeniden açılınca aynı durum gelir', () async {
    final game = await newGame();
    final prefs = await SharedPreferences.getInstance();
    var steps = 0;
    playThrough(
      game,
      afterStep: () {
        // Uygulama burada öldürülürse diskteki kayıt eldekiyle aynı olmalı.
        if (++steps % 25 != 0) return;
        final again = GameState(book, prefs);
        expect(again.found, game.found, reason: '$steps. adım');
        expect(again.hintCharges, game.hintCharges);
      },
    );
    expect(steps, greaterThan(300));
  });

  group('Kararma kilidi (en az 50 keşif)', () {
    /// [n] öğe bulunmuş, külle pota elde bir oyun.
    Future<GameState> withFound(int n) async {
      final game = await newGame(found: ['ash', 'crucible']);
      for (final i in book.itemList) {
        if (game.found.length >= n) break;
        if (i.opus || i.autoUnlockAt != null) continue;
        game.discover(i.id);
      }
      expect(game.found.length, n);
      return game;
    }

    test('49 keşifte "henüz erken", 50 keşifte Kararma çıkar', () async {
      final early = await withFound(49);
      expect(early.combine('ash', 'crucible'), isNull);
      expect(early.lockedUntil('crucible', 'ash'), 50);

      final ready = await withFound(50);
      expect(ready.lockedUntil('ash', 'crucible'), isNull);
      expect(ready.combine('crucible', 'ash'), 'nigredo');
    });

    test('74 keşifte yeni bir öğe Kararma\'yı kendiliğinden açar', () async {
      final game = await withFound(74);
      expect(game.unlockDue(), isEmpty);
      game.discover(
        book.itemList
            .firstWhere(
              (i) => !game.has(i.id) && !i.opus && i.autoUnlockAt == null,
            )
            .id,
      );
      expect(game.unlockDue().map((i) => i.id), ['nigredo']);
      expect(game.found.length, 76);
    });
  });

  test(
    'Taş\'tan sonra oyun sürer: Taş\'lı tarifler ve ipucu çalışır',
    () async {
      final game = await newGame();
      playThrough(game);
      // Taş bulunduktan sonraki durumu kur: Taş'lı tarif sonuçları henüz yok.
      final rest = await newGame(
        found: [
          for (final id in game.found)
            if (id != 'gold' && id != 'elixir') id,
        ],
      );
      expect(rest.won, isTrue);
      expect(rest.findHint(), isNotNull);
      expect(rest.combine('philosopher_stone', 'water'), 'elixir');
      expect(rest.combine('metal', 'philosopher_stone'), 'gold');
    },
  );
}
