// QA Aşama 4: arayüz ve etkileşim stresi. Aynı karede iki bırakma, kutlama
// açılırken süren sürükleme, birleşmenin ortasında arka plana alma, Büyük
// Eser evresinin açıldığı birleştirme, geri tuşu seli, 250+ parça, çok küçük
// ve çok büyük ekranlar, her dilde en uzun adlar ve evre unvanları.

import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/craft_screen.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/start_screen.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../edge_widget_test.dart' show centers, collectErrors, setSize;
import '../helpers.dart';
import 'report.dart';
import '../layout_test.dart' show loadRealFonts, tour;

final notes = <String>[];

WorkbenchState bench(WidgetTester t) => t.state(find.byType(Workbench));

/// Sürüklemeyi kare kare yapar: [from]'dan [to]'ya [steps] adımda.
Future<TestGesture> drag(
  WidgetTester t,
  Offset from,
  Offset to, {
  int pointer = 1,
  int steps = 10,
  bool release = true,
}) async {
  final g = await t.startGesture(from, pointer: pointer);
  for (var i = 1; i <= steps; i++) {
    await g.moveTo(Offset.lerp(from, to, i / steps)!);
    await t.pump(const Duration(milliseconds: 16));
  }
  if (release) await g.up();
  return g;
}

/// Uygulama yaşam döngüsünü geçerli sırayla [to]'ya götürür.
void lifecycle(WidgetTester t, List<AppLifecycleState> path) {
  for (final s in path) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
}

const toBackground = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const toForeground = [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

/// Tezgâhta adı ve ekran içi konumu belli parçalar: [ids] yatay bir sırada.
/// Her parça konup hemen yerine taşınır. Sürükleme dokunma eşiği kadar
/// geride kalır; yuvalar iki sırada, komşuya düşmeyecek kadar aralıklı.
Future<Map<String, Offset>> lay(WidgetTester t, List<String> ids) async {
  final screen = t.view.physicalSize / t.view.devicePixelRatio;
  final out = <String, Offset>{};
  for (var i = 0; i < ids.length; i++) {
    bench(t).spawnCenter(ids[i]);
    await t.pump(const Duration(milliseconds: 300));
    final c = t.getCenter(piece(ids[i]).last);
    final to = Offset(
      screen.width * (i + 1) / (ids.length + 1),
      i.isEven ? 220 : 400,
    );
    await drag(t, c, to);
    await t.pump(const Duration(milliseconds: 300));
    out[ids[i]] = t.getCenter(piece(ids[i]).last);
  }
  expect(centers(t), hasLength(ids.length), reason: 'dizerken birleşti');
  return out;
}

int screensOf<T>() => find.byType(T).evaluate().length;

void main() {
  setUpAll(loadRealFonts);
  tearDownAll(() {
    writeReport(
      'qa/asama4_arayuz.md',
      '# Aşama 4 – Arayüz stresi (otomatik çıktı)\n\n'
          '`flutter test test/qa/ui_stress_test.dart --dart-define=QA_REPORT=true` üretir.\n\n'
          '${notes.map((n) => '- $n').join('\n')}\n',
    );
  });

  group('etkileşim yarışları', () {
    testWidgets('iki parmak iki parçayı aynı karede aynı hedefe bırakır', (
      tester,
    ) async {
      final game = await newGame(found: ['steam']);
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'earth', 'water']);
      final g1 = await drag(tester, at['fire']!, at['earth']!, release: false);
      final g2 = await drag(
        tester,
        at['water']!,
        at['earth']!,
        pointer: 2,
        release: false,
      );
      await g1.up();
      await g2.up();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Ateş + Toprak bir kez birleşir; Su sürüklenmemiş olmalı.
      final made = book.combine('fire', 'earth');
      expect(game.has(made!), isTrue);
      expect(game.has(book.combine('water', 'earth')!), isFalse);
      notes.add(
        'Aynı karede iki bırakma: yalnızca ilk parmak birleştirdi '
        '(${book.items[made]!.nameTr}); çökme yok.',
      );
    });

    testWidgets('sonuç belirmeden (120 ms) aynı yere başka parça bırakılır', (
      tester,
    ) async {
      final game = await newGame(found: ['steam']);
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'water', 'air']);
      await drag(tester, at['fire']!, at['water']!);
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        centers(tester),
        hasLength(at.length - 2),
        reason: 'ilk birleşme olmadı (test)',
      );
      // Buhar bilinen sonuç: kutlama yok; 120 ms sonra ortada belirecek.
      await drag(tester, at['air']!, at['water']!, steps: 5);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(centers(tester), hasLength(2), reason: 'buhar + hava');
      final ps = centers(tester);
      notes.add(
        'Sonuç belirmeden aynı yere bırakılan parça: çökme yok; iki parça '
        '${(ps[0] - ps[1]).distance.toStringAsFixed(0)} px aralıkla '
        'duruyor (üst üste binme ${(ps[0] - ps[1]).distance < 30 ? 'VAR' : 'yok'}).',
      );
      // Tezgâhın boş yer ölçüsü: yatayda 1.4, dikeyde 1.6 parça boyu.
      final d = ps[0] - ps[1], s = game.pieceSize;
      expect(
        d.dx.abs() > s * 1.4 || d.dy.abs() > s * 1.6,
        isTrue,
        reason: 'sonuç bırakılan parçanın üstünde belirdi ($d)',
      );
    });

    testWidgets('kutlama ekranı açılırken süren sürükleme alttaki tezgâhta '
        'birleştirme yapmaz', (tester) async {
      final game = await newGame();
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'water', 'earth', 'air']);
      await drag(tester, at['fire']!, at['water']!);
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        centers(tester),
        hasLength(at.length - 2),
        reason: 'ilk birleşme olmadı (test)',
      );
      // Parmak kalktı; 50 ms sonra ikinci parmak alttaki parçayı sürüklemeye
      // başlar, kutlama ekranı (120 ms'de) açılırken sürükleme sürer.
      await tester.pump(const Duration(milliseconds: 50));
      final g = await drag(
        tester,
        at['earth']!,
        at['air']!,
        steps: 30,
        release: false,
      );
      expect(screensOf<DiscoveryScreen>(), 1, reason: 'kutlama açıldı');
      await g.up();
      await tester.pump(const Duration(milliseconds: 500));
      final hidden = book.combine('earth', 'air')!;
      final merged = game.has(hidden);
      notes.add(
        'Kutlama ekranının altında süren sürükleme: '
        '${merged ? '**alttaki tezgâhta birleştirme yaptı** (${book.items[hidden]!.nameTr} '
                  'oyuncu görmeden keşfedildi)' : 'birleştirme yapmadı'}.',
      );
      expect(tester.takeException(), isNull);
      expect(
        merged,
        isFalse,
        reason: 'kutlama örterken ${book.items[hidden]!.nameTr} keşfedildi',
      );
    });

    testWidgets('birleşmenin ortasında arka plana alma ve geri gelme', (
      tester,
    ) async {
      final game = await newGame();
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'water']);
      await drag(tester, at['fire']!, at['water']!);
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        centers(tester),
        hasLength(at.length - 2),
        reason: 'ilk birleşme olmadı (test)',
      );
      lifecycle(tester, toBackground);
      await tester.pump(const Duration(seconds: 5));
      lifecycle(tester, toForeground);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(game.has('steam'), isTrue);
      expect(screensOf<DiscoveryScreen>(), 1);
      await tester.tap(find.byType(DiscoveryScreen));
      await tester.pumpAndSettle();
      expect(screensOf<DiscoveryScreen>(), 0);
      expect(centers(tester), hasLength(1), reason: 'buhar tezgâhta');
    });

    testWidgets('sürüklerken arka plana alma: sürükleme iptal olur, parça '
        'kaybolmaz', (tester) async {
      final game = await newGame();
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'water']);
      final g = await drag(
        tester,
        at['fire']!,
        (at['fire']! + at['water']!) / 2,
        release: false,
      );
      lifecycle(tester, toBackground);
      await tester.pump(const Duration(seconds: 2));
      await g.cancel();
      lifecycle(tester, toForeground);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(centers(tester), hasLength(2));
      // Sürükleme bitti sayılmalı: yeni bir sürükleme çalışır.
      final now = {
        for (final id in ['fire', 'water']) id: tester.getCenter(piece(id)),
      };
      await drag(tester, now['fire']!, now['water']!);
      await tester.pump(const Duration(seconds: 1));
      expect(game.has('steam'), isTrue, reason: 'sürükleme kilitli kaldı');
    });

    testWidgets('evre açan birleştirme: keşif + Kararma kutlaması art arda, '
        'geri tuşu seliyle', (tester) async {
      // 73 keşif (+4 temel = 77 değil): Kararma 75'te kendiliğinden açılır.
      final fill = <String>[];
      final have = {...book.baseItems.map((i) => i.id)};
      for (var grew = true; grew && have.length < 74;) {
        grew = false;
        for (final r in book.recipes.entries) {
          final res = book.items[r.value]!;
          if (have.length >= 74) break;
          if (have.contains(res.id) || res.opus || res.autoUnlockAt != null) {
            continue;
          }
          if (r.key.split('|').every(have.contains)) {
            have.add(res.id);
            fill.add(res.id);
            grew = true;
          }
        }
      }
      final game = await newGame(found: fill);
      expect(game.found.length, 74);
      final open = book.recipes.entries.firstWhere(
        (r) =>
            !game.has(r.value) &&
            !book.items[r.value]!.opus &&
            r.key.split('|').every(game.has),
      );
      final [a, b] = open.key.split('|');
      await openCraft(tester, game);
      final at = await lay(tester, a == b ? [a, b] : [a, b]);
      await drag(tester, at[a]!, at[b]!);
      await tester.pump(const Duration(milliseconds: 200));
      expect(game.has('nigredo'), isTrue, reason: '75. keşifte Kararma');
      // Kutlama rotası ilk karesinde ekran dışında kurulur; o da sayılır.
      final routes = <Object>{};
      for (var i = 0; i < 40; i++) {
        for (final e
            in find.byType(DiscoveryScreen, skipOffstage: false).evaluate()) {
          routes.add((e.widget as DiscoveryScreen).item.id);
        }
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(game.celebrating, isFalse);
      expect(game.hasCelebrations, isFalse);
      expect(routes, containsAll([open.value, 'nigredo']));
      notes.add(
        'Evre açan birleştirme + 40 kez geri tuşu: açılan kutlamalar $routes '
        '(geri tuşu her birini ilk karede kapattı); '
        'son ekran ${screensOf<CraftScreen>() > 0
            ? 'tezgâh'
            : screensOf<StartScreen>() > 0
            ? 'ana ekran'
            : '?'}; '
        'bekleyen kutlama yok.',
      );
    });

    testWidgets('yeni keşiften hemen sonra tezgâhtan çıkış: kutlama ana '
        'ekranda bir kez', (tester) async {
      final game = await newGame();
      await openCraft(tester, game);
      final at = await lay(tester, ['fire', 'water']);
      await drag(tester, at['fire']!, at['water']!);
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        centers(tester),
        hasLength(at.length - 2),
        reason: 'ilk birleşme olmadı (test)',
      );
      await tester.binding.handlePopRoute(); // 120 ms dolmadan
      var seen = 0;
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (screensOf<DiscoveryScreen>() > 0) {
          seen++;
          // Kapanış geçişi bitmeden aynı ekran yeniden sayılmasın.
          await tester.tap(find.byType(DiscoveryScreen));
          await tester.pumpAndSettle();
        }
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(seen, 1, reason: 'kutlama bir kez görünmeli');
      expect(screensOf<StartScreen>(), 1);
    });
  });

  group('kalabalık tezgâh', () {
    testWidgets('260 parça: sürükleme, birleştirme, çekmece, temizleme', (
      tester,
    ) async {
      final ids = book.itemList.take(130).map((i) => i.id).toList();
      final game = await newGame(found: ids);
      await openCraft(tester, game);
      final w = Stopwatch()..start();
      for (var i = 0; i < 260; i++) {
        bench(tester).spawnCenter(ids[i % ids.length]);
        if (i % 20 == 0) await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 400));
      final spawnMs = w.elapsedMilliseconds;
      expect(centers(tester).length, 260);

      // En üstteki parçayı bütün alan boyunca gezdir.
      final frames = <int>[];
      final from = centers(tester).last;
      final g = await tester.startGesture(from);
      for (var i = 0; i < 60; i++) {
        final sw = Stopwatch()..start();
        await g.moveTo(Offset(40 + (i * 5) % 300, 150 + (i * 7) % 400));
        await tester.pump(const Duration(milliseconds: 16));
        frames.add(sw.elapsedMicroseconds);
      }
      await g.up();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const ValueKey('drawer-handle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('drawer-handle')));
      await tester.pumpAndSettle();
      final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
      for (final c in centers(tester)) {
        expect(
          Rect.fromLTWH(0, 0, screen.width, screen.height).contains(c),
          isTrue,
        );
      }
      bench(tester).clear();
      await tester.pump(const Duration(seconds: 1));
      expect(centers(tester), isEmpty);
      expect(tester.takeException(), isNull);
      frames.sort();
      notes.add(
        '260 parça: koyma $spawnMs ms; sürükleme karesi (test ortamı, '
        'cihaz değil) medyan ${frames[30] ~/ 1000} ms, en kötü '
        '${frames.last ~/ 1000} ms; çökme yok.',
      );
    });
  });

  group('ekran boyutları', () {
    for (final (name, size) in [
      ('çok küçük telefon', const Size(240, 320)),
      ('Galaxy Z Fold kapak', const Size(280, 653)),
      ('büyük tablet yatay', const Size(1600, 1000)),
      ('büyük tablet dikey', const Size(1000, 1600)),
    ]) {
      for (final scale in [1.0, 2.0]) {
        for (final lang in languageNames.keys) {
          testWidgets('$name ${size.width.toInt()}×${size.height.toInt()}, '
              'yazı ×$scale, $lang: bütün ekranlarda taşma yok', (
            tester,
          ) async {
            final problems = await tour(
              tester,
              lang: lang,
              size: size,
              scale: scale,
            );
            if (problems.isNotEmpty) {
              notes.add('$name ×$scale $lang: ${problems.join('; ')}');
            }
            expect(problems, isEmpty);
          });
        }
      }
    }
  });

  group('uzun adlar ve evre unvanları', () {
    /// Kesilen (… ya da satır sınırı aşan) metinler.
    List<String> truncated(WidgetTester t) => [
      for (final e in find.byType(RichText).evaluate())
        if ((e.renderObject! as RenderParagraph).didExceedMaxLines)
          (e.widget as RichText).text.toPlainText(),
    ];

    for (final size in [const Size(240, 320), const Size(320, 568)]) {
      for (final lang in languageNames.keys) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()} ×1.3 '
            '$lang: evreler ve en uzun 5 ad kutlamada kesilmez, taşmaz', (
          tester,
        ) async {
          setSize(tester, size);
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final game = await newGame();
          game.update(lang: lang);
          final longest =
              (book.itemList.toList()..sort(
                    (a, b) => b.label(lang).length - a.label(lang).length,
                  ))
                  .take(5);
          final cut = <String>{};
          final errors = await collectErrors(() async {
            await tester.pumpWidget(AlchemyApp(game: game));
            await tester.pump(const Duration(milliseconds: 300));
            final nav = tester.state<NavigatorState>(find.byType(Navigator));
            for (final item in [...book.opus, ...longest]) {
              nav.push(
                celebrationRoute(
                  DiscoveryScreen(
                    game: game,
                    item: item,
                    from: item.opus
                        ? null
                        : (book.items['philosopher_stone']!, item),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              for (final s in truncated(tester)) {
                cut.add('${item.id}: "$s"');
              }
              nav.pop();
              await tester.pumpAndSettle();
            }
          });
          if (cut.isNotEmpty || errors.isNotEmpty) {
            notes.add(
              '${size.width.toInt()}×${size.height.toInt()} $lang kutlama: '
              '${[...errors, ...cut.map((c) => 'kesildi $c')].join('; ')}',
            );
          }
          expect(errors, isEmpty);
          expect(cut, isEmpty, reason: 'kesilen metin');
        });
      }
    }
  });
}
