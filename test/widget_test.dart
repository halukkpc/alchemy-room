import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/encyclopedia_screen.dart';
import 'package:alchemy_room/widgets/finale.dart';
import 'package:alchemy_room/widgets/opus.dart';
import 'package:alchemy_room/widgets/orrery.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:alchemy_room/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  craftFlowTest();
  encyclopediaTest();
  opusTest();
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
      // Aynı ipucu çözülene kadar değişmez
      expect(game.useHint()!.result.id, h.result.id);
      // Çözülünce bir sonrakine geçer
      game.discover(h.result.id);
      expect(game.useHint()!.result.id, isNot(h.result.id));
    },
  );

  test('ipuçları sınırsız', () async {
    final game = GameState(book, await SharedPreferences.getInstance());
    for (var i = 0; i < 30; i++) {
      final h = game.useHint();
      if (h == null) break;
      game.discover(h.result.id);
    }
    expect(game.found.length, greaterThanOrEqualTo(30));
  });

  test('tarif dizinleri: bir öğeyi veren ve onun girdiği tarifler', () {
    expect(book.recipesFor('steam'), contains(('fire', 'water')));
    expect(book.usesOf('fire'), contains(('water', 'steam')));
    expect(book.usesOf('water'), contains(('fire', 'steam')));
    // Kendisiyle birleşen öğe kendi listesinde bir kez görünür
    expect(book.usesOf('air').where((u) => u == ('air', 'wind')).length, 1);
  });

  test('ansiklopedi kayıtları geçerli öğelere ait ve iki dilde dolu', () {
    final lore = Lore.fromJson(
      jsonDecode(File('encyclopedia.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    // Her öğenin bir sayfası olmalı
    expect(
      book.itemList
          .where((i) => lore.text(i.id, 'tr') == null)
          .map((i) => i.id),
      isEmpty,
    );
    for (final id in lore.ids) {
      expect(book.items.containsKey(id), isTrue, reason: '$id öğe değil');
      for (final lang in ['tr', 'en']) {
        expect(lore.text(id, lang)?.trim(), isNotEmpty, reason: '$id/$lang');
      }
    }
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

    // İpucu: sınırsız, iki öğeyi çalışma alanına koyar
    expect(find.text('∞'), findsOneWidget);
    await tester.tap(find.text('💡'));
    await tester.pumpAndSettle();
    expect(find.text('İpucu'), findsOneWidget);
    expect(find.textContaining('Sınırsız ipucu'), findsOneWidget);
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

void encyclopediaTest() {
  testWidgets('ansiklopedi: liste, gizli öğeler ve öğe sayfası', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final lore = Lore.fromJson(
      jsonDecode(File('encyclopedia.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final game =
        GameState(book, await SharedPreferences.getInstance(), lore: lore)
          ..update(reduceMotion: true)
          ..discover('steam');
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Ansiklopedi'));
    await tester.pumpAndSettle();
    expect(find.byType(EncyclopediaScreen), findsOneWidget);
    expect(find.text('İlk Elementler'), findsOneWidget);
    expect(find.text('4 / 4'), findsOneWidget);
    // Keşfedilmemiş öğe adını ele vermez
    expect(find.text('???'), findsWidgets);
    expect(find.text('RÜZGÂR'), findsNothing);

    // Arama yalnızca keşfedilenlerde
    await tester.enterText(find.byType(TextField), 'rüzg');
    await tester.pumpAndSettle();
    expect(find.text('Sonuç yok'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'buh');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('enc-steam')), findsOneWidget);
    expect(find.byKey(const ValueKey('enc-water')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('enc-steam')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(find.textContaining('damıtmanın sırrını'), findsOneWidget);
    expect(find.text('Nasıl elde edilir'), findsOneWidget);
    expect(find.text('5. keşfin'), findsOneWidget);
    // Buharın bilinen bir sonucu yok: girdiği tarifler gizli sayılır
    await tester.scrollUntilVisible(
      find.textContaining('gizli tarif'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('gizli tarif'), findsOneWidget);

    // Tarifteki suya dokununca onun sayfası açılır
    await tester.tap(find.text('SU'));
    await tester.pumpAndSettle();
    expect(find.textContaining('İki hidrojen'), findsOneWidget);
    expect(find.text('Temel element'), findsOneWidget);
  });
}

void opusTest() {
  Future<GameState> boot(WidgetTester tester, List<String> ids) async {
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
    ids.forEach(game.discover);
    return game;
  }

  test('Büyük Eser: beş öğe, sırayla ve Taş en sonda', () {
    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    expect(book.opus.map((i) => i.id), [
      'nigredo',
      'albedo',
      'citrinitas',
      'rubedo',
      'philosopher_stone',
    ]);
    expect(book.opus.last.goal, isTrue);
  });

  testWidgets('Büyük Eser: ana ekranda Devam Et\'in üstünde görünür', (
    tester,
  ) async {
    var game = await boot(tester, ['steam']);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(OpusTrack), findsNothing);

    game = await boot(tester, ['steam', 'nigredo', 'albedo']);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(OpusTrack), findsOneWidget);
    expect(find.byKey(const ValueKey('opus-nigredo')), findsOneWidget);
    expect(find.byKey(const ValueKey('opus-albedo')), findsOneWidget);
    expect(find.byKey(const ValueKey('opus-rubedo-empty')), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byType(OpusTrack)).dy,
      lessThan(tester.getTopLeft(find.textContaining('DEVAM')).dy),
    );

    // Bulunan evreye dokununca ansiklopedi sayfası açılır
    await tester.tap(find.byKey(const ValueKey('opus-nigredo')));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
  });

  testWidgets('Büyük Eser: evreye ve Taş\'a özel kutlama', (tester) async {
    final game = await boot(tester, ['nigredo', 'albedo']);
    final albedo = game.book.items['albedo']!;
    await tester.pumpWidget(
      MaterialApp(
        home: DiscoveryScreen(game: game, item: albedo),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('BÜYÜK ESER · 2. EVRE'), findsOneWidget);
    expect(find.text('YENİ ÖĞE KEŞFEDİLDİ'), findsNothing);
    expect(find.byType(OpusTrack), findsOneWidget);

    game.discover('philosopher_stone');
    await tester.pumpWidget(
      MaterialApp(
        home: DiscoveryScreen(
          game: game,
          item: game.book.items['philosopher_stone']!,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('BÜYÜK ESER TAMAMLANDI'), findsOneWidget);
    expect(find.textContaining('efendisi sensin'), findsOneWidget);
  });

  test('Büyük Eser: küredeki ilerleme kaydedilir ve sıfırlanır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final game = GameState(book, prefs);
    expect(game.opusLevel, 0);
    game
      ..discover('nigredo')
      ..discover('albedo');
    expect(game.opusLevel, 2);
    expect(game.opusShown, 0);
    game.markOpusShown(2);
    expect(GameState(book, prefs).opusShown, 2);
    game.reset();
    expect(game.opusLevel, 0);
    expect(game.opusShown, 0);
  });

  testWidgets('Büyük Eser: halka, ana ekran göründüğünde açılır', (
    tester,
  ) async {
    final game = await boot(tester, ['steam'])
      ..update(reduceMotion: false);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Orrery>(find.byType(Orrery)).level, 0);

    // Sahne sürekli döndüğü için pumpAndSettle bitmez; kare kare ilerlet.
    Future<void> play(double seconds) async {
      for (var i = 0; i < seconds * 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    // Craft ekranındayken ilk evre bulunur
    await tester.tap(find.textContaining('DEVAM'));
    await play(1);
    game.discover('nigredo');
    await play(1);

    // Ana ekran altta beklerken açılış oynamaz
    await play(4);
    expect(game.opusShown, 0);

    // Geri dönünce halka açılır ve görülmüş sayılır
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await play(.5);
    expect(game.opusShown, 0);
    await play(3);
    expect(game.opusShown, 1);
    expect(tester.widget<Orrery>(find.byType(Orrery)).level, 1);
  });

  test('Büyük Eser: dört evreden sonra Taş finalde doğar', () async {
    SharedPreferences.setMockInitialValues({});
    final book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final game = GameState(book, await SharedPreferences.getInstance());
    for (final id in ['nigredo', 'albedo', 'citrinitas']) {
      game.discover(id);
    }
    expect(game.stoneDue, isFalse);
    game.bearStone(); // vakti gelmeden Taş doğmaz
    expect(game.has('philosopher_stone'), isFalse);
    game.discover('rubedo');
    expect(game.stoneDue, isTrue);
    game.bearStone();
    expect(game.has('philosopher_stone'), isTrue);
    expect(game.won, isTrue);
    expect(game.stoneDue, isFalse);
  });

  testWidgets('Büyük Eser: final ana ekranda oynar, Taş kürenin yerine geçer', (
    tester,
  ) async {
    final game =
        await boot(tester, ['nigredo', 'albedo', 'citrinitas', 'rubedo'])
          ..update(reduceMotion: false)
          ..markOpusShown(3);
    await tester.pumpWidget(AlchemyApp(game: game));

    Future<void> play(double seconds) async {
      for (var i = 0; i < seconds * 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    double labels() => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.textContaining('DEVAM'),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    final overlay = find.byType(FinaleOverlay);
    final stone = find.descendant(
      of: find.byType(Orrery),
      matching: find.byType(Image),
    );

    // Önce dördüncü halka açılır, final ondan sonra başlar
    await play(.5);
    expect(overlay, findsNothing);
    await play(2.5);
    expect(game.opusShown, 4);
    expect(overlay, findsOneWidget);

    // Yazılar söner, evreler yükselip kürenin etrafında döner
    await play(2);
    expect(labels(), lessThan(.01));
    expect(game.has('philosopher_stone'), isFalse);

    // Patlama ve Taş'ın doğuşu: ortada dönerken kürenin yerinde Taş yok
    await play(Finale.born + 1 - 2);
    expect(stone, findsNothing);
    expect(
      find.descendant(of: overlay, matching: find.byType(Image)),
      findsOneWidget,
    );

    // Taş yerine oturunca bulunmuş sayılır, yazılar geri gelir
    await play(Finale.total - Finale.born);
    expect(game.has('philosopher_stone'), isTrue);
    expect(game.won, isTrue);
    expect(overlay, findsNothing);
    expect(stone, findsOneWidget);
    expect(labels(), 1);
    expect(tester.widget<Orrery>(find.byType(Orrery)).level, 5);
    await play(3);
    expect(game.opusShown, 5);
  });

  testWidgets('Büyük Eser: animasyonlar kapalıysa Taş hemen gelir', (
    tester,
  ) async {
    final game = await boot(tester, [
      'nigredo',
      'albedo',
      'citrinitas',
      'rubedo',
    ]);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(FinaleOverlay), findsNothing);
    expect(game.has('philosopher_stone'), isTrue);
    expect(
      find.descendant(of: find.byType(Orrery), matching: find.byType(Image)),
      findsOneWidget,
    );
  });
}
