// Tezgâhın uç durumları: birleşir birleşmez temizlemek, iki parmak, yüzlerce
// parça, ekranın daralması (döndürme, katlanabilir), tablet ve kısa ekran,
// her dilde en uzun adlar.
import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/screens/craft_screen.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/start_screen.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';
import 'layout_test.dart' show loadRealFonts;

List<Offset> centers(WidgetTester tester) => [
  for (final e in tester.widgetList<PieceView>(find.byType(PieceView)))
    if (!e.data.gone) tester.getCenter(find.byWidget(e)),
];

/// Ekran boyutunu (mantıksal piksel) değiştirir; test bitince geri alınır.
void setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// [body]'yi çalıştırırken çizimde atılan hataları (taşma vb.) toplar;
/// testi ilk hatada düşürmez.
Future<List<String>> collectErrors(Future<void> Function() body) async {
  final errors = <String>[];
  final old = FlutterError.onError;
  final at = RegExp(r'lib/[\w/]+\.dart:\d+');
  FlutterError.onError = (d) => errors.add(
    '${d.exceptionAsString().split('\n').first} '
    '(${at.firstMatch('$d')?[0] ?? '?'})',
  );
  try {
    await body();
  } finally {
    FlutterError.onError = old;
  }
  return errors;
}

void main() {
  setUpAll(loadRealFonts);
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  testWidgets('birleşir birleşmez temizlenen tezgâhta sonuç belirmez', (
    tester,
  ) async {
    // Buhar zaten bulunmuş: kutlama açılmaz, yalnızca parça gelir.
    final game = await newGame(found: ['steam']);
    await openCraft(tester, game);
    await dragOut(tester, 'fire', const Offset(0, -350));
    await dragOut(tester, 'water', const Offset(120, -350));
    final fire = tester.getCenter(piece('fire'));
    final water = tester.getCenter(piece('water'));
    await tester.dragFrom(water, fire - water);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.text('🧹'));
    await tester.pump(const Duration(seconds: 1));
    expect(centers(tester), isEmpty, reason: 'temizlikten sonra parça kaldı');
  });

  testWidgets('yeni keşif hemen temizlense de kaydedilir ve kutlanır', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    await dragOut(tester, 'fire', const Offset(0, -350));
    await dragOut(tester, 'water', const Offset(120, -350));
    final fire = tester.getCenter(piece('fire'));
    final water = tester.getCenter(piece('water'));
    await tester.dragFrom(water, fire - water);
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tap(find.text('🧹'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1)); // kutlama ekranı çizilsin
    expect(game.has('steam'), isTrue);
    expect(find.byType(DiscoveryScreen), findsOneWidget);
    await tester.tap(find.byType(DiscoveryScreen));
    await tester.pumpAndSettle();
    expect(centers(tester), isEmpty);
  });

  testWidgets('iki parmakla iki parça: yalnızca ilki sürüklenir, çökmez', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    await dragOut(tester, 'fire', const Offset(-80, -350));
    await dragOut(tester, 'water', const Offset(80, -350));
    final fire = tester.getCenter(piece('fire'));
    final water = tester.getCenter(piece('water'));

    final g1 = await tester.startGesture(fire, pointer: 1);
    final g2 = await tester.startGesture(water, pointer: 2);
    for (var i = 1; i <= 10; i++) {
      await g1.moveTo(Offset.lerp(fire, water, i / 10)!);
      await g2.moveTo(water + Offset(0, -10.0 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g1.up();
    await tester.pump(const Duration(milliseconds: 16));
    await g2.moveTo(water + const Offset(0, -150));
    await g2.up();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(game.has('steam'), isTrue, reason: 'ilk parmak birleştirdi');
    expect(game.found.length, book.baseItems.length + 1);
  });

  testWidgets('envanterden sürüklerken ikinci parmak parçayı oynatamaz', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    await dragOut(tester, 'earth', const Offset(0, -350));
    final earth = tester.getCenter(piece('earth'));

    final chip = tester.getCenter(find.byKey(const ValueKey('chip-air')));
    final g1 = await tester.startGesture(chip, pointer: 1);
    final g2 = await tester.startGesture(earth, pointer: 2);
    for (var i = 1; i <= 10; i++) {
      await g1.moveBy(const Offset(16, -30));
      await g2.moveBy(const Offset(10, 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g2.up();
    await g1.up();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(centers(tester), hasLength(2));
    expect(game.found.length, book.baseItems.length);
  });

  testWidgets('çift dokunma seli: 300 parça, alanda kalır, sürüklenebilir', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    await tester.tap(find.byKey(const ValueKey('chip-fire')));
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 150; i++) {
      // İlk parçaya art arda çift dokunma: her biri bir kopya.
      final at = tester.getCenter(piece('fire').first);
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(at);
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(seconds: 1));
    final all = centers(tester);
    expect(all.length, greaterThan(250));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    for (final c in all) {
      expect(c.dx, inInclusiveRange(0, screen.width));
      expect(c.dy, inInclusiveRange(0, screen.height));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('ekran daralınca (döndürme, katlanabilir) parçalar içeride', (
    tester,
  ) async {
    final game = await newGame();
    setSize(tester, const Size(600, 900));
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    // Sağ kenara yakın parçalar (silme bölgesine girmeden)
    final right = tester.getTopRight(find.byType(CraftScreen)).dx;
    for (final (id, dy) in [('fire', 0.0), ('water', -220.0)]) {
      await dragOut(tester, id, const Offset(0, -350));
      final c = tester.getCenter(piece(id));
      await tester.dragFrom(c, Offset(right - 45 - c.dx, dy));
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(centers(tester), hasLength(2));
    expect(centers(tester).every((c) => c.dx > right - 80), isTrue);

    setSize(tester, const Size(320, 900));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final box = tester.getRect(find.byType(CraftScreen));
    for (final c in centers(tester)) {
      expect(
        box.contains(c),
        isTrue,
        reason: '$c ekranın ($box) dışında kaldı',
      );
    }
  });

  for (final (name, size) in [
    ('tablet dikey', const Size(1024, 1366)),
    (
      'tablet yatay (Android 16 yön kilidini yok sayar)',
      const Size(1366, 1024),
    ),
    ('katlanabilir yatay', const Size(882, 600)),
    ('bölünmüş ekran, kısa', const Size(360, 420)),
  ]) {
    testWidgets('$name ${size.width.toInt()}×${size.height.toInt()}: '
        'oyun açılır, taşma yok', (tester) async {
      setSize(tester, size);
      final game = await newGame(found: ['steam', 'mud', 'nigredo']);
      final errors = await collectErrors(() async {
        await tester.pumpWidget(AlchemyApp(game: game));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(StartScreen), findsOneWidget);
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('hint-button')));
        await tester.pumpAndSettle();
        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('drawer-handle')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('drawer-handle')));
        await tester.pumpAndSettle();
        // Konan parça çekmeceye binmemeli: tutamaç ve öğeler kapanır.
        await tester.tap(find.byKey(const ValueKey('chip-fire')));
        await tester.pump(const Duration(milliseconds: 400));
      });
      final drawerTop = tester
          .getTopLeft(find.byKey(const ValueKey('drawer-handle')))
          .dy;
      final p = tester.getRect(piece('fire'));
      expect(
        p.center.dy,
        lessThan(drawerTop),
        reason: 'parça $p çekmecenin (üstü $drawerTop) üstünde',
      );
      expect(errors, isEmpty);
    });
  }

  testWidgets('kısa ekran 360×420: tezgâha ilk konan parça çekmeceye binmez', (
    tester,
  ) async {
    setSize(tester, const Size(360, 420));
    final game = await newGame(found: ['steam', 'mud']);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chip-fire')));
    await tester.pump(const Duration(milliseconds: 400));
    final handle = tester.getRect(find.byKey(const ValueKey('drawer-handle')));
    final p = tester.getRect(piece('fire'));
    expect(
      p.overlaps(handle),
      isFalse,
      reason: 'parça $p çekmece tutamacını ($handle) örtüyor',
    );
  });

  for (final lang in languageNames.keys) {
    testWidgets('$lang: en uzun adlar 320 genişlikte, ×1.3 yazıda taşmaz', (
      tester,
    ) async {
      setSize(tester, const Size(320, 568));
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final longest =
          (book.itemList.toList()
                ..sort((a, b) => b.label(lang).length - a.label(lang).length))
              .take(4)
              .map((i) => i.id)
              .toList();
      final game = await newGame(
        saved: {
          'simya.v1': jsonEncode({
            'found': longest,
            'settings': {'lang': lang, 'reduce': true},
          }),
        },
      );
      final errors = await collectErrors(() async {
        await tester.pumpWidget(AlchemyApp(game: game));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pumpAndSettle();
        for (final id in longest) {
          await tester.tap(find.byKey(ValueKey('chip-$id')));
          await tester.pump(const Duration(milliseconds: 400));
        }
      });
      expect(centers(tester), hasLength(longest.length));
      expect(errors, isEmpty, reason: longest.join(', '));
    });
  }

  testWidgets('hedef öğesi olmayan tarif kitabında ana ekran açılır', (
    tester,
  ) async {
    final raw = jsonDecode(
      File('recipes.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    for (final i in raw['items'] as List) {
      (i as Map).remove('goal');
    }
    SharedPreferences.setMockInitialValues({});
    final game = GameState(
      RecipeBook.fromJson(raw),
      await SharedPreferences.getInstance(),
    );
    await openApp(tester, game);
    expect(tester.takeException(), isNull);
    expect(find.byType(StartScreen), findsOneWidget);
  });
}
