// Ekranlar küçük telefonda, büyük yazıyla ve uzun çevirilerle taşmamalı.
import 'dart:io';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/store.dart';
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/widgets/ad_free_offer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Fiyatı bilinen, hiçbir şey satmayan mağaza (öneri penceresi için).
class _PricedStore implements Store {
  @override
  final ValueNotifier<String?> price = ValueNotifier('R\$ 19,90');
  @override
  final busy = ValueNotifier(false);
  @override
  final pending = ValueNotifier(false);
  @override
  Future<void> start(VoidCallback onOwned) async {}
  @override
  Future<void> buy() async {}
  @override
  Future<bool> restore() async => true;
}

/// Ekranları sırayla açıp her adımda yakalanan hataları (taşma vb.) toplar.
class _Tour {
  _Tour(this.tester, this.game, {required this.animate});
  final WidgetTester tester;
  final GameState game;
  final bool animate;
  final problems = <String>{};

  Future<void> settle() async {
    if (animate) {
      await play(tester, 2);
    } else {
      await tester.pumpAndSettle();
    }
  }

  /// Şu an hangi ekranda olunduğu; yakalanan hatalar buna yazılır.
  String where = 'ana ekran';

  /// Çizimde atılan bir hata: ilk satırı ve hatayı veren widget'ın yeri.
  void record(FlutterErrorDetails d) {
    final at = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch('$d')?[0] ?? '?';
    final what = d.exceptionAsString().split('\n').first;
    problems.add('$where: $what ($at)');
  }

  Future<void> check(String where) async {
    this.where = where;
    await settle();
  }

  NavigatorState get nav => tester.state(find.byType(Navigator).first);

  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f);
    await tester.pump();
    await tester.tap(f, warnIfMissed: false);
  }

  Future<void> back() async {
    nav.pop();
    await settle();
  }

  /// Kaydırılabilir alanı sonuna dek kaydırır (aşağıdaki satırlar da çizilsin).
  Future<void> scrollAll(String where) async {
    final s = find.byType(Scrollable);
    if (s.evaluate().isEmpty) return;
    for (var i = 0; i < 6; i++) {
      await tester.drag(s.first, const Offset(0, -500), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await check('$where (aşağı)');
  }
}

/// Uzun adlı öğeler ve evrelerle dolu bir oyun.
Future<GameState> richGame(String lang, {required bool animate}) async {
  SharedPreferences.setMockInitialValues({});
  final game = GameState(
    book,
    await SharedPreferences.getInstance(),
    lore: lore,
    store: _PricedStore(),
  );
  game.update(lang: lang, reduceMotion: !animate);
  for (final i in book.itemList.take(120)) {
    game.discover(i.id);
  }
  for (final id in ['nigredo', 'albedo', 'citrinitas']) {
    game.discover(id);
  }
  game.markOpusShown(game.opusLevel);
  return game;
}

Future<List<String>> tour(
  WidgetTester tester, {
  required String lang,
  required Size size,
  required double scale,
  bool animate = false,
}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final game = await richGame(lang, animate: animate);
  final t = _Tour(tester, game, animate: animate);
  // Hatalar testi ilk hatada düşürmesin; hepsi toplanıp sonda gösterilir.
  final onError = FlutterError.onError;
  FlutterError.onError = t.record;
  try {
    await _walk(tester, t);
  } finally {
    FlutterError.onError = onError;
  }
  return t.problems.toList();
}

Future<void> _walk(WidgetTester tester, _Tour t) async {
  final game = t.game;
  await tester.pumpWidget(AlchemyApp(game: game));
  await t.check('ana ekran');

  await t.tap(find.byIcon(Icons.settings_rounded));
  await t.check('ayarlar');
  await t.scrollAll('ayarlar');
  await t.back();

  await t.tap(find.byIcon(Icons.menu_book_rounded));
  await t.check('ansiklopedi');
  await t.scrollAll('ansiklopedi');
  await t.tap(find.byKey(const ValueKey('tab-guide')));
  await t.check('simya sekmesi');
  await t.scrollAll('simya sekmesi');
  await t.tap(find.byKey(const ValueKey('tab-items')));
  await t.settle();
  await t.scrollAll('ansiklopedi');
  for (final id in ['albedo', 'steam']) {
    await tester.enterText(find.byType(TextField), book.items[id]!.name);
    await t.check('ansiklopedi araması');
    final entry = find.byKey(ValueKey('enc-$id'));
    // Büyük yazıda sonuç görünür alanın altında kalabilir.
    await tester.scrollUntilVisible(
      entry,
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.tap(entry);
    await t.check('öğe sayfası $id');
    await t.scrollAll('öğe sayfası $id');
    await t.back();
  }
  await t.back();

  await t.tap(find.byIcon(Icons.play_arrow_rounded));
  await t.check('tezgâh');
  await t.tap(find.byKey(const ValueKey('drawer-handle')));
  await t.check('tezgâh, çekmece açık');
  await t.tap(find.byKey(const ValueKey('hint-button')));
  await t.check('ipucu penceresi');
  await t.back();
  game
    ..discover(game.findHint()!.result.id)
    ..hintCharges = 0;
  await t.tap(find.byKey(const ValueKey('hint-button')));
  await t.check('ipucu hakkı bitti penceresi');
  await t.back();

  for (final (id, from) in [
    ('steam', (book.items['fire']!, book.items['water']!)),
    ('citrinitas', null),
    ('philosopher_stone', null),
  ]) {
    t.nav.push(
      celebrationRoute(
        DiscoveryScreen(game: game, item: book.items[id]!, from: from),
      ),
    );
    await t.check('kutlama $id');
    await t.back();
  }

  showAdFreeOffer(tester.element(find.byType(Scaffold).last), game);
  await t.check('reklamsız önerisi');
  await t.back();
}

/// Testin varsayılan fontu her harfi kare çizer; metin gerçekte olduğundan
/// çok geniş görünür. Ölçümler gerçek fontlarla yapılır: gövde metni için
/// Android'in Roboto'su (Flutter SDK'da), başlıklar için Georgia (iOS'ta
/// var; Windows'tan okunur). Japonca harfler zaten kareye yakındır.
Future<void> loadRealFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final files = paths.map(File.new).where((f) => f.existsSync()).toList();
    if (files.isEmpty) return;
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(f.readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  // flutter_tester: <sdk>/bin/cache/artifacts/engine/<platform>/
  final artifacts = File(Platform.resolvedExecutable).parent.parent.parent;
  await load('Roboto', [
    for (final w in ['regular', 'medium', 'bold', 'black'])
      '${artifacts.path}/material_fonts/roboto-$w.ttf',
  ]);
  final windir = Platform.environment['WINDIR'] ?? r'C:\Windows';
  await load('Georgia', [
    for (final f in ['georgia', 'georgiab', 'georgiai', 'georgiaz'])
      '$windir/Fonts/$f.ttf',
  ]);
}

void main() {
  setUpAll(loadRealFonts);

  const small = Size(320, 568), phone = Size(375, 812);

  testWidgets('sistem yazısı ne kadar büyük olsa da oyunda en çok ×1.3', (
    tester,
  ) async {
    for (final (system, inGame) in [(0.85, 0.85), (1.3, 1.3), (2.0, 1.3)]) {
      tester.platformDispatcher.textScaleFactorTestValue = system;
      await tester.pumpWidget(AlchemyApp(game: await newGame()));
      final ctx = tester.element(find.byType(Scaffold).first);
      expect(MediaQuery.textScalerOf(ctx).scale(10), closeTo(inGame * 10, .01));
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  for (final scale in [1.0, 1.3, 1.5, 2.0]) {
    for (final lang in languageNames.keys) {
      testWidgets('320×568, yazı ×$scale, $lang: taşma yok', (tester) async {
        final problems = await tour(
          tester,
          lang: lang,
          size: small,
          scale: scale,
        );
        expect(problems, isEmpty);
      });
    }
  }

  for (final lang in ['de', 'el', 'ja']) {
    testWidgets('375×812, animasyonlar açık, $lang: taşma yok', (tester) async {
      final problems = await tour(
        tester,
        lang: lang,
        size: phone,
        scale: 1.0,
        animate: true,
      );
      expect(problems, isEmpty);
    });
  }
}
