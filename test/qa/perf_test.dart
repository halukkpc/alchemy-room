// QA Aşama 5: performans. Test ortamında (masaüstü JIT, cihaz değil) iş
// başına süreler, sürükleme / keşif / boşta karesinde hangi widget'ların
// yeniden kurulduğu ve açılışın parçaları. Sonuçlar qa/asama5_performans.md.
// Mutlak süreler cihazdakinden farklıdır; oranlar ve sayılar karşılaştırılır.
import 'dart:convert';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/emoji_text.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'report.dart';

final out = <String>[];

/// [f]'yi [n] kez çalıştırır; ilk (soğuk) ve ısınmış ortalama, µs.
(int, double) bench(int n, void Function() f) {
  final w = Stopwatch()..start();
  f();
  final cold = w.elapsedMicroseconds;
  w
    ..reset()
    ..start();
  for (var i = 0; i < n; i++) {
    f();
  }
  return (cold, w.elapsedMicroseconds / n);
}

String us(num v) =>
    v >= 1000 ? '${(v / 1000).toStringAsFixed(2)} ms' : '${v.round()} µs';

/// [body] sürerken yeniden kurulan widget türleri ve sayıları.
Future<Map<String, int>> rebuilds(Future<void> Function() body) async {
  final counts = <String, int>{};
  final old = debugOnRebuildDirtyWidget;
  debugOnRebuildDirtyWidget = (e, _) {
    final t = e.widget.runtimeType.toString();
    counts[t] = (counts[t] ?? 0) + 1;
  };
  try {
    await body();
  } finally {
    debugOnRebuildDirtyWidget = old;
  }
  return counts;
}

String top(Map<String, int> m, [int n = 8]) {
  final e = m.entries.toList()..sort((a, b) => b.value - a.value);
  final total = m.values.fold(0, (a, b) => a + b);
  return '$total kurulum; en çok: ${e.take(n).map((e) => '${e.key} ${e.value}').join(', ')}';
}

void main() {
  tearDownAll(() {
    writeReport(
      'qa/asama5_performans.md',
      '# Aşama 5 – Performans (otomatik çıktı)\n\n'
          '`flutter test test/qa/perf_test.dart --dart-define=QA_REPORT=true` üretir. Test ortamı: masaüstü '
          'JIT, gerçek çizim yok; cihaz ölçümü değildir.\n\n'
          '${out.map((l) => '- $l').join('\n')}\n',
    );
  });

  test('açılışın parçaları: tarif kitabı, ansiklopedi, kayıt', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final w = Stopwatch()..start();
    final recipesText = await rootBundle.loadString('recipes.json');
    final tRecipesLoad = w.elapsedMicroseconds;
    w.reset();
    final loreText = await rootBundle.loadString('encyclopedia.json');
    final tLoreLoad = w.elapsedMicroseconds;

    final (rCold, rWarm) = bench(
      20,
      () =>
          RecipeBook.fromJson(jsonDecode(recipesText) as Map<String, dynamic>),
    );
    final (lCold, lWarm) = bench(
      20,
      () => Lore.fromJson(jsonDecode(loreText) as Map<String, dynamic>),
    );
    // Bitmiş bir oyunun kaydı.
    SharedPreferences.setMockInitialValues({});
    final full = await newGame(found: [...book.items.keys]);
    final save = (await SharedPreferences.getInstance()).getString('simya.v1')!;
    final prefs = await SharedPreferences.getInstance();
    final (gCold, gWarm) = bench(20, () {
      prefs.setString('simya.v1', save);
      GameState(book, prefs);
    });
    out.add(
      'Açılış: recipes.json ${recipesText.length ~/ 1024} KB okuma '
      '${us(tRecipesLoad)}, ayrıştırma ilk ${us(rCold)} / ısınmış ${us(rWarm)}; '
      'encyclopedia.json ${loreText.length ~/ 1024} KB okuma ${us(tLoreLoad)}, '
      'ayrıştırma ilk ${us(lCold)} / ısınmış ${us(lWarm)}; '
      'tam kayıttan GameState ilk ${us(gCold)} / ısınmış ${us(gWarm)}. '
      'Ansiklopedi açılışta, ilk kareden önce yükleniyor (GameState.create).',
    );
    expect(full.won, isTrue);
  });

  test('oyun mantığı: birleştirme, keşif + kayıt, ipucu araması', () async {
    final g = await newGame();
    final pairs = [
      for (final r in book.recipes.keys.take(500)) r.split('|'),
      ['fire', 'nope'],
    ];
    var i = 0;
    final (_, combine) = bench(20000, () {
      final p = pairs[i++ % pairs.length];
      g.combine(p[0], p[1]);
    });

    // Keşif her seferinde bütün kaydı JSON'a çevirip yazar; her ölçüm
    // farklı, henüz bulunmamış bir öğe.
    final ids = book.items.keys.toList();
    Future<double> discoverAt(int n) async {
      final g = await newGame(found: ids.take(n).toList());
      var k = n;
      final (_, warm) = bench(3, () => g.discover(ids[k++]));
      expect(g.found.length, n + 4);
      return warm;
    }

    final discoverEarly = await discoverAt(10);
    final discoverLate = await discoverAt(370);

    final mid = await newGame(found: ids.take(190).toList());
    final (_, hintStart) = bench(200, () => (g..misses = 0).findHint());
    final (_, hintMid) = bench(200, mid.findHint);
    final done = await newGame(found: ids);
    final (_, hintDone) = bench(200, done.findHint);
    out.add(
      'Birleştirme ${us(combine)}; keşif (kayıt dahil) 10 öğede '
      '${us(discoverEarly)}, 370 öğede ${us(discoverLate)}; ipucu araması '
      'başta ${us(hintStart)}, ortada ${us(hintMid)}, oyun bitince '
      '${us(hintDone)} (bitince 1718 tarifin hepsi dolaşılıyor). '
      'Birleştirme başına süre 16 ms kare bütçesinin çok altında.',
    );
    expect(combine, lessThan(1000));
  });

  testWidgets('yeniden kurulumlar: sürükleme, keşif, boşta ana ekran', (
    tester,
  ) async {
    final ids = book.items.keys.take(150).toList();
    final game = await newGame(found: ids, reduceMotion: false);
    usePhoneView(tester);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 500));

    final idle = await rebuilds(() async {
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    });
    out.add('Ana ekran boşta 60 kare (animasyonlar açık): ${top(idle)}');

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    // Animasyonlar sürekli: pumpAndSettle bitmez.
    await play(tester, 1);
    // 150 öğeyle eşikleri geçmiş kayıt: tezgâha girince evreler açılır ve
    // kutlanır; ölçümden önce kapatılır.
    while (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
      await tester.tap(find.byType(DiscoveryScreen));
      await play(tester, 1);
    }
    final bench = tester.state<WorkbenchState>(find.byType(Workbench));
    bench.placePair('fire', 'earth');
    await tester.pump(const Duration(milliseconds: 400));
    final from = tester.getCenter(piece('fire'));
    final to = tester.getCenter(piece('earth'));

    late TestGesture g;
    final drag = await rebuilds(() async {
      g = await tester.startGesture(from);
      // İlk hareket dokunma eşiğini geçsin: sürükleme hemen başlasın.
      await g.moveBy(const Offset(0, -30));
      await tester.pump(const Duration(milliseconds: 16));
      for (var i = 1; i <= 60; i++) {
        await g.moveTo(
          Offset.lerp(from, from + const Offset(0, -200), i / 60)!,
        );
        await tester.pump(const Duration(milliseconds: 16));
      }
    });
    expect(
      (tester.getCenter(piece('fire')) - from).distance,
      greaterThan(150),
      reason: 'sürükleme başlamadı (test)',
    );
    out.add('Tezgâhta 60 karelik sürükleme (2 parça): ${top(drag)}');

    final merge = await rebuilds(() async {
      await g.moveTo(to);
      await tester.pump(const Duration(milliseconds: 16));
      await g.up();
      await tester.pump(const Duration(milliseconds: 16));
    });
    final discovered = game.found.length > ids.length;
    out.add(
      'Bırakma + birleştirme karesi (${discovered ? 'yeni keşif' : 'bilinen'}): '
      '${top(merge)}',
    );
    // Sürüklerken yalnızca tezgâh katmanı kurulmalı (workbench.dart belgesi).
    expect(drag.keys, isNot(contains('InventoryDrawer')));
    expect(drag.keys, isNot(contains('CraftScreen')));
  });

  testWidgets('sürükleme karesi parça sayısıyla nasıl büyüyor', (tester) async {
    final ids = book.items.keys.take(100).toList();
    final game = await newGame(found: ids);
    await openCraft(tester, game);
    while (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
      await tester.tap(find.byType(DiscoveryScreen));
      await tester.pumpAndSettle();
    }
    final bench = tester.state<WorkbenchState>(find.byType(Workbench));
    final rows = <String>[];
    final perFrame = <int, int>{};
    for (final n in [2, 25, 50, 100]) {
      bench.clear();
      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < n; i++) {
        bench.spawnCenter(ids[i]);
      }
      await tester.pump(const Duration(seconds: 1));
      final from = tester.getCenter(piece(ids[0]));
      final counts = await rebuilds(() async {
        final g = await tester.startGesture(from);
        await g.moveBy(const Offset(0, -30));
        await tester.pump(const Duration(milliseconds: 16));
        for (var i = 0; i < 30; i++) {
          await g.moveBy(const Offset(2, -2));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await g.cancel();
        await tester.pump(const Duration(milliseconds: 16));
      });
      final total = counts.values.fold(0, (a, b) => a + b);
      perFrame[n] = total ~/ 32;
      rows.add(
        '$n parça → kare başına ${total ~/ 32} widget kurulumu '
        '(PieceView ${(counts['PieceView'] ?? 0) ~/ 32})',
      );
    }
    out.add('Sürüklerken kare başına kurulum (B14): ${rows.join('; ')}.');
    // Duran parçalar yeniden kurulmamalı: 100 parçada da 2 parçadaki kadar.
    expect(perFrame[100]!, lessThanOrEqualTo(perFrame[2]! + 20));
  });

  test('emoji basamağı: madalyon 3x ekranda 160, büyükler 192', () {
    expect(emojiTier(54 * 1.0), 96);
    expect(emojiTier(54 * 2.0), 160);
    expect(emojiTier(54 * 3.0), 160, reason: 'madalyon, %5 büyütme');
    expect(emojiTier(54 * 3.5), 192);
    expect(emojiTier(95 * 3.0), 192, reason: 'keşif ekranı');
  });

  testWidgets('B15: emoji önbelleği taşınca eskiyenler bırakılır, ekrandakiler '
      'bozulmaz', (tester) async {
    // 383 öğe × iki basamak (20 ve 120 dp) = 766 > 480: önbellek baştan boşaltır.
    Widget grid(double size) => Directionality(
      textDirection: TextDirection.ltr,
      child: Wrap(
        children: [
          for (final i in book.itemList) EmojiText(i.emoji, size: size),
        ],
      ),
    );
    await tester.pumpWidget(
      Column(
        children: [
          Expanded(child: grid(20)),
          Expanded(child: grid(120)),
        ],
      ),
    );
    await tester.pump();
    // İlk (artık önbellekte olmayan) emojiler yeniden çizilir ve istenir.
    await tester.pumpWidget(grid(20));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
