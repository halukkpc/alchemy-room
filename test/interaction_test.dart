// Hızlı ve tuhaf etkileşimler: art arda basmak, çok sayıda parça, ekranın
// dışına sürüklemek, kutlamada geri tuşu.
import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/screens/craft_screen.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/start_screen.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Bir karelik aralıkla (≈16 ms) yapılan ikinci dokunuş.
Future<void> doubleTap(WidgetTester tester, Finder f) async {
  final at = tester.getCenter(f);
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 16));
  await tester.tapAt(at);
}

/// Parçaların merkezleri.
List<Offset> centers(WidgetTester tester) => [
  for (final e in tester.widgetList<PieceView>(find.byType(PieceView)))
    tester.getCenter(find.byWidget(e)),
];

void main() {
  testWidgets('oyna düğmesine art arda basmak tek tezgâh açar', (tester) async {
    final game = await newGame(found: ['steam']);
    await openApp(tester, game);
    await doubleTap(tester, find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(CraftScreen, skipOffstage: false), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.byType(CraftScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('ansiklopedi ve ayarlara art arda basmak tek ekran açar', (
    tester,
  ) async {
    final game = await newGame();
    await openApp(tester, game);
    for (final icon in [Icons.menu_book_rounded, Icons.settings_rounded]) {
      await doubleTap(tester, find.byIcon(icon));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget, reason: '$icon');
      expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    }
  });

  group('kutlama', () {
    /// Tezgâhta sıraya iki kutlama koyup ilkini açar.
    Future<GameState> celebrating(WidgetTester tester) async {
      final game = await newGame();
      await openCraft(tester, game);
      for (final id in ['steam', 'mud']) {
        game
          ..discover(id)
          ..celebrate(Celebration(book.items[id]!));
      }
      showCelebrations(tester.element(find.byType(CraftScreen)), game);
      await tester.pumpAndSettle();
      expect(find.byType(DiscoveryScreen), findsOneWidget);
      return game;
    }

    testWidgets('geri tuşu sıradakine geçer, sonra tezgâhta kalır', (
      tester,
    ) async {
      final game = await celebrating(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(DiscoveryScreen), findsOneWidget, reason: 'ikincisi');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(DiscoveryScreen), findsNothing);
      expect(find.byType(CraftScreen), findsOneWidget);
      expect(game.celebrating, isFalse);
      expect(game.hasCelebrations, isFalse);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(StartScreen), findsOneWidget);
    });

    testWidgets('kutlamaya çift dokunmak tezgâhtan çıkarmaz', (tester) async {
      final game = await celebrating(tester);
      for (var i = 0; i < 2; i++) {
        await doubleTap(tester, find.byType(DiscoveryScreen));
        await tester.pumpAndSettle();
      }
      expect(find.byType(DiscoveryScreen), findsNothing);
      expect(game.hasCelebrations, isFalse);
      expect(
        find.byType(CraftScreen),
        findsOneWidget,
        reason: 'ikinci dokunuş alttaki tezgâhı kapattı',
      );
    });
  });

  testWidgets('tezgâhta çok sayıda parça: hepsi alanda, temizle kaldırır', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    const ids = ['air', 'fire', 'water', 'earth'];
    for (var i = 0; i < 60; i++) {
      await tester.tap(find.byKey(ValueKey('chip-${ids[i % 4]}')));
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(seconds: 1));
    final all = centers(tester);
    expect(all, hasLength(60));
    final drawer = tester.getTopLeft(
      find.byKey(const ValueKey('drawer-handle')),
    );
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    for (final c in all) {
      expect(c.dx, inInclusiveRange(0, screen.width), reason: '$c');
      expect(c.dy, inInclusiveRange(0, drawer.dy), reason: '$c');
    }
    expect(game.found.length, book.baseItems.length, reason: 'birleşme yok');

    await tester.tap(find.text('🧹'));
    // Parçalar sönerek, bir zamanlayıcıyla kalkar.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PieceView), findsNothing);
  });

  testWidgets('sürüklerken ekranın dışına çıkmak parçayı kaybettirmez', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final drawer = tester.getTopLeft(
      find.byKey(const ValueKey('drawer-handle')),
    );

    // Yukarıdan ekranın dışına: parça alanın içine döner.
    var g = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('chip-fire'))),
    );
    for (final dy in [-100.0, -300, -600, -1200]) {
      await g.moveTo(Offset(screen.width / 2, drawer.dy + dy));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(centers(tester), hasLength(1));
    final c = centers(tester).single;
    expect(c.dy, inInclusiveRange(0, drawer.dy));

    // Sürükleme iptal olursa (ör. bildirim perdesi açıldı) parça kalır.
    g = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('chip-water'))),
    );
    await g.moveBy(const Offset(0, -150));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveBy(const Offset(0, -150));
    await tester.pump(const Duration(milliseconds: 16));
    await g.cancel();
    await tester.pump(const Duration(milliseconds: 500));
    expect(centers(tester), hasLength(2));
    for (final c in centers(tester)) {
      expect(c.dy, inInclusiveRange(0, drawer.dy), reason: '$c');
      expect(c.dx, inInclusiveRange(0, screen.width), reason: '$c');
    }
    expect(tester.takeException(), isNull);
  });
}
