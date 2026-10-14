// Birleştirme ekranı: sürükleme, birleştirme, envanter çekmecesi ve ipucu.
import 'dart:math' as math;

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/inventory_drawer.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('envanterden sürükle, birleştir, keşfet', (tester) async {
    final game = await newGame();
    await openCraft(tester, game);

    await dragOut(tester, 'fire', const Offset(0, -350));
    await dragOut(tester, 'water', const Offset(120, -350));
    expect(find.byType(PieceView), findsNWidgets(2));

    // Suyu ateşin üstüne bırak
    final fire = tester.getCenter(piece('fire'));
    final water = tester.getCenter(piece('water'));
    await tester.dragFrom(water, fire - water);
    await tester.pump(const Duration(milliseconds: 500));

    expect(game.has('steam'), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(DiscoveryScreen), findsOneWidget); // tam ekran keşif
    expect(find.text('YENİ ÖĞE KEŞFEDİLDİ'), findsOneWidget);
    await tester.tap(find.byType(DiscoveryScreen));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoveryScreen), findsNothing);

    // Yeni öğe envanterin SAĞINA eklenir, soldakiler yerinde kalır
    double x(String id) =>
        tester.getTopLeft(find.byKey(ValueKey('chip-$id'))).dx;
    expect(x('water'), lessThan(x('steam')));
    expect(x('air'), lessThan(x('steam')));

    // Ekranın sol kenarına sürüklenen öğe silinir
    final steam = tester.getCenter(piece('steam'));
    await tester.dragFrom(steam, Offset(-steam.dx + 5, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PieceView), findsNothing);

    // Sağ kenar da siler
    await tester.tap(find.byKey(const ValueKey('chip-earth')));
    await tester.pump(const Duration(milliseconds: 400));
    final earth = tester.getCenter(piece('earth'));
    await tester.dragFrom(earth, Offset(750 / 2 - earth.dx - 3, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PieceView), findsNothing);
  });

  testWidgets('dokunulan öğeler üst üste konmaz', (tester) async {
    final game = await newGame();
    await openCraft(tester, game);
    const ids = ['air', 'fire', 'water', 'earth'];
    for (final id in [...ids, ...ids]) {
      await tester.tap(find.byKey(ValueKey('chip-$id')));
      await tester.pump(const Duration(milliseconds: 400));
    }
    final s = game.pieceSize;
    final centers = [
      for (final e in tester.widgetList<PieceView>(find.byType(PieceView)))
        tester.getCenter(find.byWidget(e)),
    ];
    expect(centers, hasLength(8));
    for (final (i, a) in centers.indexed) {
      for (final b in centers.skip(i + 1)) {
        final d = a - b;
        expect(
          d.dx.abs() > s * 1.4 || d.dy.abs() > s * 1.6,
          isTrue,
          reason: '$a ile $b çakışıyor',
        );
      }
    }
  });

  testWidgets('ikinci parmak başka parçayı oynatamaz', (tester) async {
    final game = await newGame();
    await openCraft(tester, game);
    await dragOut(tester, 'fire', const Offset(-80, -380));
    await dragOut(tester, 'water', const Offset(80, -380));
    final a0 = tester.getCenter(piece('fire'));
    final b0 = tester.getCenter(piece('water'));

    final f1 = await tester.startGesture(a0);
    await f1.moveBy(const Offset(0, 30));
    await tester.pump();
    final f2 = await tester.startGesture(b0, pointer: 7);
    await f2.moveBy(const Offset(0, 30));
    await tester.pump();
    // Birinci parmak oynar: yalnızca kendi parçası gider.
    await f1.moveBy(const Offset(0, 60));
    await tester.pump();
    expect(tester.getCenter(piece('water')), b0);
    expect(tester.getCenter(piece('fire')).dy, greaterThan(a0.dy + 40));
    await f1.up();
    await f2.up();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PieceView), findsNWidgets(2));
  });

  testWidgets('hemen çıkılırsa kutlama ana ekranda gösterilir', (tester) async {
    final game = await newGame();
    await openCraft(tester, game);
    await dragOut(tester, 'fire', const Offset(-80, -380));
    await dragOut(tester, 'water', const Offset(80, -380));
    final a = tester.getCenter(piece('fire'));
    final b = tester.getCenter(piece('water'));
    await tester.dragFrom(b, a - b);
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.byType(DiscoveryScreen), findsNothing); // henüz gelmedi

    // Kutlama gelmeden geri dön: ana ekranda gösterilir.
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoveryScreen), findsOneWidget);
    expect(find.text('YENİ ÖĞE KEŞFEDİLDİ'), findsOneWidget);
    await tester.tap(find.byType(DiscoveryScreen));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoveryScreen), findsNothing);
    expect(game.hasCelebrations, isFalse);
  });

  testWidgets('çoklu kategori seçimi, çekmece ve ipucu', (tester) async {
    final game = await newGame(found: ['steam', 'cloud', 'plant']);
    await openCraft(tester, game);
    Finder intro() => find.ancestor(
      of: find.textContaining('Öğelere dokun'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(intro().first).opacity, 1);
    // Yönerge, çalışma alanının (başlık ile çekmece arası) içinde
    final hintY = tester.getCenter(find.textContaining('Öğelere dokun')).dy;
    final top = tester
        .getBottomLeft(find.byKey(const ValueKey('drawer-handle')))
        .dy;
    expect(hintY, lessThan(top));

    // Doğa (1) + Yaşam (2) aynı anda seçilebilir
    expect(find.byKey(const ValueKey('chip-plant')), findsOneWidget);
    await tester.tap(find.text('Yaşam'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chip-plant')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-water')), findsNothing);
    await tester.tap(find.text('Doğa'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chip-plant')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-steam')), findsOneWidget);
    await tester.tap(find.text('Tümü'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chip-water')), findsOneWidget);

    // Çekmece tutamaçla yukarı uzar (daha çok satır), aşağı çekince eski haline döner
    int rows() =>
        (tester.widget<GridView>(find.byType(GridView)).gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount;
    expect(rows(), 2);
    await tester.drag(
      find.byKey(const ValueKey('drawer-handle')),
      const Offset(0, -260),
    );
    await tester.pumpAndSettle();
    expect(rows(), greaterThan(2));
    await tester.drag(
      find.byKey(const ValueKey('drawer-handle')),
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();
    expect(rows(), 2);

    // İpucu: bir hak harcar, iki öğeyi çalışma alanına koyar
    await tester.tap(find.text('💡'));
    await tester.pumpAndSettle();
    expect(find.text('İpucu'), findsOneWidget);
    expect(find.textContaining('Kalan ipucu: 2'), findsOneWidget);
    await tester.tap(find.text('Çalışma alanına koy'));
    await tester.pumpAndSettle();
    expect(find.byType(PieceView), findsNWidgets(2));

    // Yönerge: ilk öğe konunca söner ve geri gelmez
    expect(tester.widget<AnimatedOpacity>(intro().first).opacity, 0);
  });

  testWidgets('çekmece büyüyünce altında kalan parça içeri alınır', (
    tester,
  ) async {
    final game = await newGame();
    await openCraft(tester, game);
    double drawerTop() => tester.getTopLeft(find.byType(InventoryDrawer)).dy;

    // Parçayı çekmecenin hemen üstüne koy.
    await tester.tap(find.byKey(const ValueKey('chip-fire')));
    await tester.pump(const Duration(milliseconds: 400));
    final p = tester.getCenter(piece('fire'));
    await tester.dragFrom(p, Offset(0, drawerTop() - 40 - p.dy));
    await tester.pump(const Duration(milliseconds: 400));
    final before = drawerTop();
    expect(tester.getCenter(piece('fire')).dy, greaterThan(before - 80));

    // Tutamaca dokununca çekmece açılır; parça yukarı itilir.
    await tester.tap(find.byKey(const ValueKey('drawer-handle')));
    await tester.pumpAndSettle();
    expect(drawerTop(), lessThan(before));
    expect(tester.getCenter(piece('fire')).dy, lessThan(drawerTop()));
  });

  testWidgets('ipucu butonu takılınca nabız gibi atar, basınca durur', (
    tester,
  ) async {
    final game = await newGame(reduceMotion: false);
    await openCraft(tester, game);
    expect(find.byKey(const ValueKey('hint-nudge')), findsNothing);

    for (var i = 0; i < GameState.nudgeAfter; i++) {
      game.recordMiss();
    }
    await tester.pump();
    expect(find.byKey(const ValueKey('hint-nudge')), findsOneWidget);
    // Nabız: buton zamanla büyüyüp küçülür.
    Matrix4 scale() => tester
        .widget<Transform>(
          find
              .descendant(
                of: find.byKey(const ValueKey('hint-nudge')),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform;
    final a = scale().getMaxScaleOnAxis();
    await tester.pump(const Duration(milliseconds: 425));
    expect(scale().getMaxScaleOnAxis(), isNot(a));

    await tester.tap(find.byKey(const ValueKey('hint-button')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('hint-nudge')), findsNothing);
  });

  testWidgets('kilitli tarif "henüz erken" der, boş deneme sayılmaz', (
    tester,
  ) async {
    final game = await newGame(found: ['coal', 'crucible']);
    await openCraft(tester, game);
    await dragOut(tester, 'coal', const Offset(0, -350));
    await dragOut(tester, 'crucible', const Offset(0, -350));

    final a = tester.getCenter(piece('coal'));
    final b = tester.getCenter(piece('crucible'));
    await tester.dragFrom(b, a - b);
    await tester.pump(const Duration(milliseconds: 300));

    expect(game.has('nigredo'), isFalse);
    expect(game.misses, 0);
    expect(find.byType(PieceView), findsNWidgets(2));
    expect(
      find.text('Henüz erken: bu dönüşüm 50 keşiften sonra mümkün'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('parça başarısız birleştirmede sallanır', (tester) async {
    final data = PieceData(uid: 0, id: 'fire', pos: Offset.zero);
    Widget view() => MaterialApp(
      home: Center(
        child: PieceView(
          data: data,
          emoji: '🔥',
          label: 'Ateş',
          lang: 'tr',
          size: 66,
          hot: false,
          dragging: false,
          reduceMotion: false,
        ),
      ),
    );
    double dx() => tester
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(PieceView),
            matching: find.byType(Transform),
          ),
        )
        .map((t) => t.transform.getTranslation().x.abs())
        .fold(0.0, math.max);

    await tester.pumpWidget(view());
    await tester.pumpAndSettle();
    expect(dx(), 0);
    data.shake++; // aynı nesne yerinde değişir, craft ekranındaki gibi
    await tester.pumpWidget(view());
    await tester.pump(const Duration(milliseconds: 30));
    expect(dx(), greaterThan(1));
  });
}
