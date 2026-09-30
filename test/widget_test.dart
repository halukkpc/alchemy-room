import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:alchemy_room/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  craftFlowTest();
  late RecipeBook book;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  test('tarif kitabı yüklenir, tarifler sıradan bağımsızdır', () {
    expect(book.total, greaterThan(300));
    expect(
      book.baseItems.map((i) => i.id),
      containsAll(['air', 'earth', 'fire', 'water']),
    );
    expect(book.combine('fire', 'water'), 'steam');
    expect(book.combine('water', 'fire'), 'steam');
    expect(book.combine('air', 'air'), 'wind');
  });

  test('tüm tarifler geçerli öğelere işaret eder', () {
    for (final r in book.recipes.entries) {
      final ids = [...r.key.split('|'), r.value];
      for (final id in ids) {
        expect(
          book.items.containsKey(id),
          isTrue,
          reason: '$id bulunamadı (${r.key})',
        );
      }
    }
  });

  test(
    'ipucu: sadece eldeki öğelerle yapılabilen, bulunmamış bir tarif önerir',
    () async {
      final game = GameState(book, await SharedPreferences.getInstance());
      final h = game.useHint()!;
      expect(game.has(h.a.id) && game.has(h.b.id), isTrue);
      expect(game.has(h.result.id), isFalse);
      expect(book.combine(h.a.id, h.b.id), h.result.id);
      expect(game.hints, GameState.startingHints - 1);
      // Aynı ipucu çözülene kadar tekrar ücret alınmaz
      expect(game.useHint()!.result.id, h.result.id);
      expect(game.hints, GameState.startingHints - 1);
      // Çözülünce bir sonrakine geçer
      game.discover(h.result.id);
      expect(game.useHint()!.result.id, isNot(h.result.id));
    },
  );

  test('her 10 keşifte bir ipucu kazanılır', () async {
    final game = GameState(book, await SharedPreferences.getInstance());
    final before = game.hints;
    var earned = 0;
    for (final id in ['wind', 'dust', 'smoke', 'mist', 'steam', 'cloud']) {
      game.discover(id);
      if (game.lastDiscoveryEarnedHint) earned++;
    }
    expect(game.found.length, 10);
    expect(earned, 1);
    expect(game.hints, before + 1);
  });

  test('emojiler benzersiz ve boş değil', () {
    final seen = <String, String>{};
    for (final i in book.itemList) {
      expect(i.emoji.trim(), isNotEmpty, reason: i.id);
      expect(
        seen.containsKey(i.emoji),
        isFalse,
        reason: '${i.id} ile ${seen[i.emoji]} aynı emojiyi kullanıyor',
      );
      seen[i.emoji] = i.id;
    }
  });

  test('keşif, sıfırlama ve kalıcılık', () async {
    final prefs = await SharedPreferences.getInstance();
    final game = GameState(book, prefs);
    expect(game.found.length, 4);
    expect(game.started, isFalse);

    expect(game.discover('steam'), isTrue);
    expect(game.discover('steam'), isFalse);
    expect(game.started, isTrue);

    game.update(lang: 'en', size: 'l', haptic: 'light');
    final again = GameState(book, prefs);
    expect(again.has('steam'), isTrue);
    expect(again.lang, 'en');
    expect(again.pieceSize, 80);
    expect(again.haptic, 'light');

    again.reset();
    expect(again.found.length, 4);
  });
}

void craftFlowTest() {
  testWidgets('craft: envanterden sürükle, birleştir, keşfet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final game = GameState(book, await SharedPreferences.getInstance())
      ..update(reduceMotion: true);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.textContaining('OYNA'));
    await tester.pumpAndSettle();

    // Envanterden iki parça sürükle
    await tester.drag(
      find.byKey(const ValueKey('chip-fire')),
      const Offset(0, -350),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.drag(
      find.byKey(const ValueKey('chip-water')),
      const Offset(120, -350),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PieceView), findsNWidgets(2));

    // Suyu ateşin üstüne bırak
    final fire = tester.getCenter(find.byType(PieceView).first);
    final water = tester.getCenter(find.byType(PieceView).last);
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

    // Ekranın kenarına sürüklenen öğe silinir
    final steam = tester.getCenter(find.byType(PieceView).last);
    await tester.dragFrom(steam, Offset(-steam.dx + 5, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PieceView), findsNothing);

    // Sağ kenar da silmeli
    await tester.tap(find.byKey(const ValueKey('chip-earth')));
    await tester.pump(const Duration(milliseconds: 400));
    final earth = tester.getCenter(find.byType(PieceView).last);
    await tester.dragFrom(earth, Offset(750 / 2 - earth.dx - 3, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PieceView), findsNothing);
  });

  testWidgets('craft: çoklu kategori seçimi ve ipucu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final game = GameState(book, await SharedPreferences.getInstance())
      ..update(reduceMotion: true)
      ..discover('steam')
      ..discover('cloud')
      ..discover('plant');
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('DEVAM'));
    await tester.pumpAndSettle();
    final introOpacity = find.ancestor(
      of: find.textContaining('Öğelere dokun'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(introOpacity.first).opacity, 1);
    // Yönerge, çalışma alanının (header ile çekmece arası) tam ortasında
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

    // İpucu: hak harcar, iki öğeyi çalışma alanına koyar
    expect(game.hints, 3);
    await tester.tap(find.text('💡'));
    await tester.pumpAndSettle();
    expect(find.text('İpucu'), findsOneWidget);
    expect(game.hints, 2);
    await tester.tap(find.text('Çalışma alanına koy'));
    await tester.pumpAndSettle();
    expect(find.byType(PieceView), findsNWidgets(2));

    // Yönerge: ilk öğe konunca söner ve geri gelmez
    final intro = find.ancestor(
      of: find.textContaining('Öğelere dokun'),
      matching: find.byType(AnimatedOpacity),
    );
    expect(tester.widget<AnimatedOpacity>(intro.first).opacity, 0);
  });
}
