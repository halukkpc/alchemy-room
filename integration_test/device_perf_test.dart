// QA Aşama 5 (cihaz): profil modunda gerçek kare süreleri ve bellek.
// - B14: tezgâhta 2 / 50 / 100 parça varken 3 sn'lik sürükleme.
// - B13: 150 öğelik oyunda ansiklopediyi 100 kez açıp kapatma; RSS izlenir.
// Çalıştırma: test_driver/perf_driver.dart başındaki komut.
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

int mb() => ProcessInfo.currentRss ~/ (1 << 20);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('cihaz ölçümleri', (tester) async {
    final book = await RecipeBook.load();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final game = GameState(book, prefs, lore: await Lore.load());
    for (final i in book.itemList.where((i) => !i.opus).take(150)) {
      game.discover(i.id);
    }
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(seconds: 2));

    Future<void> closeCelebrations() async {
      while (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
        await tester.tap(find.byType(DiscoveryScreen).last);
        await tester.pump(const Duration(seconds: 1));
      }
    }

    // B13: ansiklopedi 100 kez aç/kapat.
    final rss = <String, int>{'0': mb()};
    for (var i = 1; i <= 100; i++) {
      await tester.tap(find.byIcon(Icons.menu_book_rounded));
      await tester.pump(const Duration(milliseconds: 800));
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, -1500),
        3000,
      );
      await tester.pump(const Duration(milliseconds: 600));
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump(const Duration(milliseconds: 600));
      if (i % 25 == 0) rss['$i'] = mb();
    }
    binding.reportData = {'encyclopedia_rss_mb': rss};

    // B14: sürükleme kare süreleri.
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(seconds: 2));
    await closeCelebrations();
    final bench = tester.state<WorkbenchState>(find.byType(Workbench));
    final ids = game.found.toList();
    for (final n in [2, 50, 100]) {
      bench.clear();
      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < n; i++) {
        bench.spawnCenter(ids[i]);
      }
      await tester.pump(const Duration(seconds: 2));
      final first = find.byType(PieceView).last;
      await binding.traceAction(() async {
        // Daire çizerek 3 sn sürükle, bırakmadan önce boş yere dön.
        final g = await tester.startGesture(tester.getCenter(first));
        await g.moveBy(const Offset(0, -30));
        for (var f = 0; f < 180; f++) {
          await g.moveBy(Offset(f % 60 < 30 ? 6 : -6, f % 90 < 45 ? 4 : -4));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await g.cancel();
        await tester.pump(const Duration(milliseconds: 500));
      }, reportKey: 'drag_$n');
    }
    binding.reportData!['done'] = true;
  });
}
