import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/encyclopedia_screen.dart';
import 'package:alchemy_room/screens/rank_screen.dart';
import 'package:alchemy_room/widgets/opus.dart';
import 'package:alchemy_room/widgets/orrery.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/ranks.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  craftFlowTest();
  encyclopediaTest();
  opusTest();
  pieceShakeTest();
  rankTest();
  hintNudgeTest();
  guideTest();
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

  test('arama Türkçe I/ı harflerini eşler', () {
    for (final q in ['ışık', 'IŞIK', 'Işık', 'işik']) {
      expect(searchKey('Light Işık').contains(searchKey(q)), isTrue, reason: q);
    }
    expect(searchKey('Hayat İksiri').contains(searchKey('iksir')), isTrue);
    expect(searchKey('Iron Demir').contains(searchKey('iron')), isTrue);
  });

  test('büyük harf dile göre: Türkçede i → İ, ı → I', () {
    expect(upper('tr', 'Ses ve his'), 'SES VE HİS');
    expect(upper('tr', 'Işık ve İksir'), 'IŞIK VE İKSİR');
    expect(upper('en', 'Iron fire'), 'IRON FIRE');
  });

  test('tema emoji fontunu yedek yapmaz (boşluklar ondan çizilmesin)', () {
    final t = buildTheme().textTheme;
    for (final style in [t.bodyMedium!, t.bodyLarge!, t.titleMedium!]) {
      expect(style.fontFamilyFallback ?? const [], isNot(contains(emojiFont)));
    }
  });

  test('zamanla açılanlar zincirleme ve hemen kaydedilir', () async {
    final prefs = await SharedPreferences.getInstance();
    final game = GameState(book, prefs);
    // Zaman (100) açılmadan önce 100 keşfe ulaş.
    for (final i in book.itemList) {
      if (game.found.length >= 100) break;
      if (i.autoUnlockAt == null && !i.goal) game.discover(i.id);
    }
    expect(game.has('time'), isFalse);
    final opened = game.unlockDue().map((i) => i.id);
    expect(opened, contains('time'));
    expect(game.unlockDue(), isEmpty);
    expect(GameState(book, prefs).has('time'), isTrue);
  });

  test('Taş bulununca oyun kazanılır', () async {
    final game = GameState(book, await SharedPreferences.getInstance());
    expect(game.won, isFalse);
    game.discover('philosopher_stone');
    expect(game.won, isTrue);
  });

  test('kayıt: tekrarlar ve eski öğeler atılır, eksik temel öğe eklenir', () {
    SharedPreferences.setMockInitialValues({
      'simya.v1': jsonEncode({
        'found': ['fire', 'steam', 'steam', 'gone_item'],
        'fresh': ['steam', 'gone_item', 'mud'],
      }),
    });
    return SharedPreferences.getInstance().then((prefs) {
      final game = GameState(book, prefs);
      expect(game.found.where((i) => i == 'steam').length, 1);
      expect(game.has('gone_item'), isFalse);
      for (final b in book.baseItems) {
        expect(game.has(b.id), isTrue, reason: b.id);
      }
      expect(game.fresh, {'steam'});
    });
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

  testWidgets('Büyük Eser: ana ekranda evre yuvaları yok', (tester) async {
    final game = await boot(tester, ['steam', 'nigredo', 'albedo']);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(OpusTrack), findsNothing);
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

  testWidgets('Büyük Eser: Taş bulununca kürenin yerini alır', (tester) async {
    final game =
        await boot(tester, ['nigredo', 'albedo', 'citrinitas', 'rubedo'])
          ..update(reduceMotion: false)
          ..markOpusShown(4);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    final stone = find.descendant(
      of: find.byType(Orrery),
      matching: find.byType(Image),
    );
    expect(stone, findsNothing);

    game.discover('philosopher_stone');
    await tester.pump();
    expect(stone, findsOneWidget); // animasyonsuz, hemen
    await tester.pump(const Duration(seconds: 3));
    expect(game.opusShown, 5);
  });
}

void pieceShakeTest() {
  testWidgets('parça: başarısız birleştirmede sallanır', (tester) async {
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

void rankTest() {
  late RecipeBook book;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  /// Taş ve zamanla açılanlar dışında [n] keşfe tamamlar.
  void fill(GameState game, int n) {
    for (final i in book.itemList) {
      if (game.found.length >= n) break;
      if (i.autoUnlockAt == null && !i.opus) game.discover(i.id);
    }
  }

  test('rütbe: 8 rütbe, sırayla; Taş olmadan Adept\'ten öteye yok', () async {
    expect(ranks.length, 8);
    final game = GameState(book, await SharedPreferences.getInstance());
    expect(game.rank, 0);
    expect(game.toNextRank, 11); // 4 temel öğe, Körükçü 15'te
    fill(game, 15);
    expect(game.rank, 1);
    fill(game, 110);
    expect(game.rank, 3);
    expect(game.toNextRank, isNull); // sonraki rütbe Taş'la gelir
    fill(game, 300);
    expect(game.rank, 3, reason: 'Taş bulunmadan Filozof olunmaz');
    game.discover('philosopher_stone');
    expect(game.rank, 5); // Adept ve 270'teki Filozof birlikte
    expect(game.toNextRank, 29); // 301 keşif, Üstat 330'da
  });

  test(
    'rütbe: kutlanan rütbe kaydedilir; eski kayıtlarda yeniden kutlanmaz',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final game = GameState(book, prefs);
      fill(game, 40);
      game.markRankShown(game.rank);
      expect(GameState(book, prefs).rankShown, 2);
      game.reset();
      expect(game.rank, 0);
      expect(game.rankShown, 0);

      // rankShown alanı olmayan eski kayıt: ulaşılmış rütbe görülmüş sayılır.
      final old = GameState(book, prefs);
      fill(old, 45);
      final raw = jsonDecode(prefs.getString('simya.v1')!) as Map;
      raw.remove('rankShown');
      await prefs.setString('simya.v1', jsonEncode(raw));
      expect(GameState(book, prefs).rankShown, 2);
    },
  );

  testWidgets('rütbe: eşiği geçen keşiften sonra terfi kutlaması gelir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = GameState(book, await SharedPreferences.getInstance())
      ..update(reduceMotion: true);
    for (final i in book.itemList) {
      if (game.found.length >= 14) break;
      if (i.autoUnlockAt == null && !i.opus && i.id != 'steam') {
        game.discover(i.id);
      }
    }
    expect(game.rank, 0);

    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('DEVAM'));
    await tester.pumpAndSettle();

    // Dokunmak parçayı rastgele bir yere koyar; iki parça üst üste
    // düşerse sürükleme eşiği aşılmaz. Sabit mesafelerle sürüklenir.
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
    final fire = tester.getCenter(find.byType(PieceView).first);
    final water = tester.getCenter(find.byType(PieceView).last);
    await tester.dragFrom(water, fire - water);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));

    expect(game.rank, 1);
    expect(find.byType(DiscoveryScreen), findsOneWidget); // önce öğe
    expect(find.byType(RankScreen), findsNothing);
    await tester.tap(find.byType(DiscoveryScreen));
    await tester.pumpAndSettle();
    expect(find.byType(RankScreen), findsOneWidget); // sonra terfi
    expect(find.text('Körükçü'), findsOneWidget);
    expect(game.rankShown, 1);
    await tester.tap(find.byType(RankScreen));
    await tester.pumpAndSettle();
    expect(find.byType(RankScreen), findsNothing);
  });

  testWidgets('rütbe: mühür animasyonu baştan sona hatasız oynar', (
    tester,
  ) async {
    final game = GameState(book, await SharedPreferences.getInstance());
    expect(game.reduceMotion, isFalse);
    await tester.pumpWidget(MaterialApp(home: RankScreen(game: game, rank: 4)));
    for (var ms = 0; ms <= 2400; ms += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
    expect(find.text('Adept'), findsOneWidget);
    expect(find.byKey(const ValueKey('rank-7')), findsOneWidget);
    // Sonsuz dönen çember: ekran kapanınca zamanlayıcı kalmasın.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('rütbe: test butonu her dokunuşta sonraki rütbeyi kutlar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = GameState(book, await SharedPreferences.getInstance())
      ..update(reduceMotion: true);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));

    // Çırak'tan başlar: Körükçü, Kalfa, Sanatkâr … sonra başa döner.
    for (final name in ['Körükçü', 'Kalfa', 'Sanatkâr']) {
      await tester.tap(find.byKey(const ValueKey('rank-preview')));
      await tester.pumpAndSettle();
      expect(find.byType(RankScreen), findsOneWidget);
      expect(find.text(name), findsOneWidget);
      await tester.tap(find.byType(RankScreen));
      await tester.pumpAndSettle();
    }
    // Yalnızca gösterir: ilerleme ve kayıtlı rütbe değişmez.
    expect(game.rank, 0);
    expect(game.rankShown, 0);
    expect(game.found.length, 4);
  });
}

void hintNudgeTest() {
  late RecipeBook book;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  test(
    'ipucu dürtmesi: 5 boş denemede uyanır, keşifte ve ipucunda söner',
    () async {
      final game = GameState(book, await SharedPreferences.getInstance());
      for (var i = 0; i < GameState.nudgeAfter - 1; i++) {
        game.recordMiss();
      }
      expect(game.hintNudge, isFalse);
      game.recordMiss();
      expect(game.hintNudge, isTrue);

      game.discover('steam');
      expect(game.hintNudge, isFalse, reason: 'yeni keşif sayacı sıfırlar');

      for (var i = 0; i < GameState.nudgeAfter; i++) {
        game.recordMiss();
      }
      expect(game.hintNudge, isTrue);
      game.useHint();
      expect(game.hintNudge, isFalse, reason: 'ipucuna basmak sayacı sıfırlar');
    },
  );

  test('ipucu dürtmesi: önerilecek tarif yoksa parlamaz', () async {
    final game = GameState(book, await SharedPreferences.getInstance());
    game.found = [for (final i in book.itemList) i.id];
    for (var i = 0; i < GameState.nudgeAfter; i++) {
      game.recordMiss();
    }
    expect(game.findHint(), isNull);
    expect(game.hintNudge, isFalse);
  });

  testWidgets('ipucu dürtmesi: buton nabız gibi atar, basınca durur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = GameState(book, await SharedPreferences.getInstance());
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('OYNA'));
    await tester.pumpAndSettle();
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
}

void guideTest() {
  late RecipeBook book;
  late Lore lore;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    book = RecipeBook.fromJson(
      jsonDecode(File('recipes.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    lore = Lore.fromJson(
      jsonDecode(File('encyclopedia.json').readAsStringSync())
          as Map<String, dynamic>,
    );
  });

  test(
    'simya rehberi: uygulamanın yükleme yolu (paketlenmiş dosya) okur',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final loaded = await Lore.load();
      expect(loaded.guide('tr').length, lore.guide('tr').length);
      expect(loaded.text('air', 'tr'), isNotNull);
    },
  );

  test('simya rehberi: iki dilde aynı başlık ve madde sayısı, boş değil', () {
    final tr = lore.guide('tr'), en = lore.guide('en');
    expect(tr, isNotEmpty);
    expect(tr.length, en.length);
    for (final (i, s) in tr.indexed) {
      expect(s.title.trim(), isNotEmpty);
      expect(s.items, isNotEmpty);
      expect(s.items.length, en[i].items.length, reason: s.title);
      expect(s.items.every((m) => m.trim().isNotEmpty), isTrue);
    }
  });

  testWidgets('ansiklopedi: Simya sekmesi madde madde bilgi gösterir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(750, 1624);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final game = GameState(
      book,
      await SharedPreferences.getInstance(),
      lore: lore,
    )..update(reduceMotion: true);
    await tester.pumpWidget(AlchemyApp(game: game));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Ansiklopedi'));
    await tester.pumpAndSettle();

    expect(find.text('Öğeler'), findsOneWidget);
    expect(find.text('Simya nedir?'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tab-guide')));
    await tester.pumpAndSettle();
    expect(find.text('Simya nedir?'), findsOneWidget);
    expect(find.textContaining('el-kîmyâ'), findsOneWidget);

    // Dil değişince rehber de değişir.
    game.update(lang: 'en');
    await tester.pumpAndSettle();
    expect(find.text('What is alchemy?'), findsOneWidget);
  });
}
