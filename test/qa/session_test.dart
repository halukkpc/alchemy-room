// QA Aşama 5: uzun oturum ve sızıntılar.
// - Bütün ekranları dolaşan ve birleştiren testler leak_tracker ile izlenir:
//   dispose edilmeyen ya da dispose edildiği halde bırakılmayan nesneler.
// - Sahte saatle 1 saatlik oturum: her 2 saniyede bir rastgele hamle (parça
//   koy, birleştir, çekmece, ipucu, ekran değiştir). Ağaçtaki eleman sayısı,
//   görüntü önbelleği ve süreç belleği (RSS) zaman içinde izlenir.
// Sonuçlar qa/asama5_oturum.md'ye yazılır.
import 'dart:io';
import 'dart:math';

import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import '../helpers.dart';
import 'report.dart';
import '../layout_test.dart' show tour;

final out = <String>[];

int elementCount() {
  var n = 0;
  void visit(Element e) {
    n++;
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return n;
}

int pieces() => find
    .byType(PieceView)
    .evaluate()
    .where((e) => !(e.widget as PieceView).data.gone)
    .length;

void main() {
  LeakTesting.enable();
  final leaks = <String>[];
  LeakTesting.collectedLeaksReporter = (l) {
    for (final type in LeakType.values) {
      for (final r in l.byType[type] ?? const <LeakReport>[]) {
        leaks.add('${type.name}: ${r.type} (${r.trackedClass})');
      }
    }
  };

  tearDownAll(() {
    writeReport(
      'qa/asama5_oturum.md',
      '# Aşama 5 – Uzun oturum ve sızıntılar (otomatik çıktı)\n\n'
          '`flutter test test/qa/session_test.dart --dart-define=QA_REPORT=true` üretir.\n\n'
          '${out.map((l) => '- $l').join('\n')}\n\n'
          '## leak_tracker\n\n'
          '${leaks.isEmpty ? 'Sızıntı yok.' : leaks.toSet().map((l) => '- $l').join('\n')}\n',
    );
  });

  final tracked = LeakTesting.settings.withTrackedAll();

  testWidgets(
    'sızıntı: bütün ekranları dolaşma (animasyonlar açık)',
    experimentalLeakTesting: tracked,
    (tester) async {
      final problems = await tour(
        tester,
        lang: 'tr',
        size: const Size(375, 812),
        scale: 1.0,
        animate: true,
      );
      expect(problems, isEmpty);
    },
  );

  testWidgets(
    'sızıntı: 40 birleştirme, kutlamalar, tezgâha girip çıkma',
    experimentalLeakTesting: tracked,
    (tester) async {
      final game = await newGame(reduceMotion: false);
      await openApp(tester, game);
      for (var round = 0; round < 4; round++) {
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await play(tester, 1);
        for (var i = 0; i < 10; i++) {
          final h = game.findHint();
          if (h == null) break;
          tester
              .state<WorkbenchState>(find.byType(Workbench))
              .placePair(h.a.id, h.b.id);
          await tester.pump(const Duration(milliseconds: 400));
          final ps = find.byType(PieceView).evaluate().toList();
          await tester.dragFrom(
            tester.getCenter(find.byWidget(ps[ps.length - 2].widget)),
            tester.getCenter(find.byWidget(ps.last.widget)) -
                tester.getCenter(find.byWidget(ps[ps.length - 2].widget)),
          );
          await play(tester, 1.5);
          while (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
            await tester.tap(find.byType(DiscoveryScreen));
            await play(tester, 1);
          }
        }
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await play(tester, 1);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('1 saatlik oturum (sahte saat): bellek ve ağaç büyümesi', (
    tester,
  ) async {
    final rnd = Random(2026);
    final game = await newGame(reduceMotion: false);
    await openApp(tester, game);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await play(tester, 1);

    final samples = <String>[];
    var simulated = Duration.zero;
    var actions = 0, merges = 0, screens = 0;
    final rss0 = ProcessInfo.currentRss;
    final el0 = elementCount();

    Future<void> wait(int ms) async {
      await tester.pump(Duration(milliseconds: ms));
      simulated += Duration(milliseconds: ms);
    }

    while (simulated < const Duration(hours: 1)) {
      actions++;
      // Açık kutlama varsa önce kapat.
      if (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
        await tester.tap(find.byType(DiscoveryScreen).last);
        await wait(400);
        continue;
      }
      final onBench = find.byType(Workbench).evaluate().isNotEmpty;
      if (!onBench) {
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await wait(1000);
        continue;
      }
      final bench = tester.state<WorkbenchState>(find.byType(Workbench));
      final r = rnd.nextInt(100);
      if (r < 45) {
        // İpucu çiftini ya da rastgele iki öğeyi koyup birleştir.
        final h = rnd.nextBool() ? game.findHint() : null;
        final a = h?.a.id ?? game.found[rnd.nextInt(game.found.length)];
        final b = h?.b.id ?? game.found[rnd.nextInt(game.found.length)];
        bench.placePair(a, b);
        await wait(400);
        final ps = find.byType(PieceView).evaluate().toList();
        if (ps.length >= 2) {
          final from = tester.getCenter(
            find.byWidget(ps[ps.length - 2].widget),
          );
          final to = tester.getCenter(find.byWidget(ps.last.widget));
          await tester.dragFrom(from, to - from);
          merges++;
        }
        await wait(1600);
      } else if (r < 60) {
        bench.spawnCenter(game.found[rnd.nextInt(game.found.length)]);
        await wait(2000);
      } else if (r < 70) {
        bench.clear();
        await wait(2000);
      } else if (r < 80) {
        await tester.tap(
          find.byKey(const ValueKey('drawer-handle')),
          warnIfMissed: false,
        );
        await wait(2000);
      } else if (r < 85) {
        await tester.tap(find.byKey(const ValueKey('hint-button')));
        await wait(800);
        await tester.tapAt(const Offset(180, 80)); // pencereyi kapat
        await wait(1200);
      } else if (r < 92) {
        // Ana ekrana dön, ansiklopediye bak, geri gel.
        screens++;
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await wait(800);
        if (find.byIcon(Icons.menu_book_rounded).evaluate().isNotEmpty) {
          await tester.tap(find.byIcon(Icons.menu_book_rounded));
          await wait(800);
          final list = find.byType(Scrollable);
          if (list.evaluate().isNotEmpty) {
            await tester.drag(
              list.first,
              const Offset(0, -600),
              warnIfMissed: false,
            );
          }
          await wait(800);
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await wait(800);
        }
      } else {
        await wait(2000); // oyuncu düşünüyor
      }
      if (bench.mounted && pieces() > 40) bench.clear();

      if (actions % 150 == 0) {
        samples.add(
          '${simulated.inMinutes} dk: eleman ${elementCount()}, parça '
          '${pieces()}, keşif ${game.found.length}, görüntü önbelleği '
          '${PaintingBinding.instance.imageCache.currentSizeBytes ~/ 1024} KB, '
          'RSS ${ProcessInfo.currentRss ~/ (1 << 20)} MB',
        );
      }
    }
    expect(tester.takeException(), isNull);
    out.add(
      '1 saatlik oturum: $actions hamle, $merges birleştirme denemesi, '
      '$screens ekran değişimi, ${game.found.length} keşif. Başta eleman '
      '$el0, RSS ${rss0 ~/ (1 << 20)} MB.',
    );
    out.addAll(samples.map((s) => '  - $s'));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
