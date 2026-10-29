// QA Aşama 6: yaşam döngüsü ve ortam. Cihaz saatinin ileri/geri alınması,
// çevrimdışıyken reklam ve mağaza hataları, oyunun sonu (Taş), sıfırlama ve
// yeniden oynama. Cihaz gerektirenler (temiz kurulum, güncelleme, veri silme)
// raporda ayrıca listelenir. Notlar qa/asama6_yasam.md'ye yazılır.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/main.dart' show installErrorHandlers;
import 'package:alchemy_room/models.dart';
import 'package:alchemy_room/screens/discovery_screen.dart';
import 'package:alchemy_room/screens/start_screen.dart';
import 'package:alchemy_room/widgets/workbench.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'report.dart';
import '../monetization_test.dart' show FakeAds, FakeStore, clockedGame;
import '../recipe_scan_test.dart' show playThrough;

final notes = <String>[];

/// Başlatılma sayısını tutan, istenirse başlarken hata veren mağaza.
class CountingStore extends FakeStore {
  bool startThrows = false;
  int starts = 0;
  @override
  Future<void> start(VoidCallback onOwned) async {
    starts++;
    if (startThrows) throw Exception('mağaza yok');
    await super.start(onOwned);
  }
}

/// Başlarken ya da gösterirken hata fırlatan reklamlar (çevrimdışı, SDK
/// hatası).
class BrokenAds extends FakeAds {
  bool startThrows = false, rewardedThrows = false, interstitialThrows = false;
  @override
  Future<void> start() async {
    if (startThrows) throw PlatformException(code: 'network');
    started = true;
  }

  @override
  Future<bool> showRewarded() async {
    if (rewardedThrows) throw PlatformException(code: 'network');
    return super.showRewarded();
  }

  @override
  Future<bool> showInterstitial() async {
    if (interstitialThrows) throw PlatformException(code: 'network');
    return super.showInterstitial();
  }
}

class BrokenStore extends FakeStore {
  bool startThrows = false, started = false;
  @override
  Future<void> start(VoidCallback onOwned) async {
    started = true;
    if (startThrows) throw PlatformException(code: 'network');
    await super.start(onOwned);
  }
}

/// Cihaz saati ([setWall]) ile gerçekten geçen süre ([pass]) ayrı sürülen oyun.
Future<
  ({
    GameState game,
    void Function(Duration) pass,
    void Function(Duration) setWall,
  })
>
twoClockGame() async {
  SharedPreferences.setMockInitialValues({});
  var wall = DateTime(2026, 10, 8, 12), steady = wall;
  final game = GameState(
    book,
    await SharedPreferences.getInstance(),
    ads: FakeAds(),
    clock: () => wall,
    steady: () => steady,
  );
  return (
    game: game,
    pass: (Duration d) {
      wall = wall.add(d);
      steady = steady.add(d);
    },
    setWall: (Duration d) => wall = wall.add(d),
  );
}

/// [start] çağrılarını sayan reklamlar.
class CountingAds extends BrokenAds {
  int starts = 0;
  @override
  Future<void> start() {
    starts++;
    return super.start();
  }
}

/// Hepsi bulunmuş ama Taş'ı ve Taş'lı tariflerin sonuçlarını bulmamış oyun.
Future<GameState> almostWon() async {
  final full = await newGame();
  playThrough(full);
  final stone = book.goal!.id;
  final afterStone = {for (final (_, res) in book.usesOf(stone)) res};
  return newGame(
    found: [
      for (final id in full.found)
        if (id != stone && !afterStone.contains(id)) id,
    ],
  );
}

void main() {
  tearDownAll(() {
    writeReport(
      'qa/asama6_yasam.md',
      '# Aşama 6 – Yaşam döngüsü ve ortam (otomatik çıktı)\n\n'
          '`flutter test test/qa/lifecycle_test.dart --dart-define=QA_REPORT=true` üretir.\n\n'
          '${notes.map((n) => '- $n').join('\n')}\n',
    );
  });

  group('cihaz saati', () {
    // Oyun reklam aralıklarını cihaz saatinden bağımsız (monoton) bir saatle
    // ölçer. Test ikisini ayrı sürer: [wall] oyuncunun ayarlayabildiği saat,
    // [steady] gerçekten geçen süre.
    test('saat 1 gün geri alınınca geçiş reklamı bir gün susmaz', () async {
      final c = await twoClockGame();
      final game = c.game;
      for (var i = 0; i < GameState.adFreeDiscoveries + 1; i++) {
        game.discover(game.findHint()!.result.id);
      }
      c.pass(const Duration(minutes: 4));
      expect(await game.adBreak(), isTrue);
      c.setWall(const Duration(days: -1)); // oyuncu saati geri aldı
      c.pass(const Duration(minutes: 6)); // gerçekte 6 dk oynadı
      notes.add(
        'Saat 1 gün geri alındı, 6 dk oynandı: geçiş reklamı '
        '${game.interstitialDue ? 'gösterilebilir (B18 düzeltildi: aralık monoton saatle)' : '**bir gün boyunca gösterilmez**'}.',
      );
      expect(game.interstitialDue, isTrue);
    });

    test(
      'arka plandayken saat geri alınsa da 40 dk sonra dönüş yeni oturum',
      () async {
        final c = await twoClockGame();
        final game = c.game;
        for (var i = 0; i < GameState.adFreeDiscoveries + 1; i++) {
          game.discover(game.findHint()!.result.id);
        }
        c.pass(const Duration(minutes: 10));
        expect(game.interstitialDue, isTrue);
        game.paused();
        c.setWall(const Duration(days: -1));
        c.pass(const Duration(minutes: 40));
        game.resumed();
        expect(game.interstitialDue, isFalse, reason: 'yeni oturumun başı');
        c.pass(const Duration(minutes: 3));
        expect(game.interstitialDue, isTrue);
      },
    );

    test(
      'telefon uyurken monoton saat dursa da 40 dk sonra dönüş yeni oturum',
      () async {
        final c = await twoClockGame();
        final game = c.game;
        c.pass(const Duration(minutes: 10));
        game.paused();
        c.setWall(const Duration(minutes: 40)); // uykuda: yalnız cihaz saati
        game.resumed();
        expect(game.interstitialDue, isFalse, reason: 'yeni oturumun başı');
      },
    );

    test('saat 1 yıl ileri alınınca: zamana bağlı ödül yok, bir şey '
        'bozulmaz', () async {
      final (game, tick) = await clockedGame(ads: FakeAds());
      final before = (game.found.length, game.hintCharges, game.hintProgress);
      game.paused();
      tick(const Duration(days: 365));
      game.resumed();
      expect((game.found.length, game.hintCharges, game.hintProgress), before);
      notes.add(
        'Saat 1 yıl ileri: keşif, ipucu hakkı ve ilerleme aynı kaldı; oyunda '
        'zamanla gelen ödül yok ("Zaman" öğesi keşif sayısıyla açılıyor). '
        'Uzun arka plan yeni oturum sayılıyor (beklenen).',
      );
    });
  });

  group('çevrimdışı ve hizmet hataları', () {
    test('reklam ve mağaza başlatılırken hata: yakalanmamış hata yok, biri '
        'ötekini durdurmaz', () async {
      final ads = BrokenAds()..startThrows = true;
      final store = BrokenStore()..startThrows = true;
      SharedPreferences.setMockInitialValues({});
      final game = GameState(
        book,
        await SharedPreferences.getInstance(),
        ads: ads,
        store: store,
      );
      final errors = <Object>[];
      // main() ile aynı: ilk kareden sonra beklenmeden çağrılır.
      runZonedGuarded(game.startServices, (e, _) => errors.add(e));
      await pumpEventQueue();
      expect(store.started, isTrue, reason: 'reklam hatası mağazayı durdurdu');
      notes.add(
        'Reklam ve mağaza başlatma hata fırlatınca: ${errors.length} '
        'yakalanmamış hata (main() `startServices`i beklemiyor, Future.wait '
        'hatayı yukarı atıyor). Gerçek AppStore hatalarını kendi yakalıyor; '
        'AdMobAds.start yakalamıyor.',
      );
      expect(errors, isEmpty);
    });

    test('geçiş reklamı hata fırlatırsa mola false döner, aralık başlamaz', () async {
      final ads = BrokenAds()..interstitialThrows = true;
      final (game, tick) = await clockedGame(ads: ads);
      for (var i = 0; i < GameState.adFreeDiscoveries + 1; i++) {
        game.discover(game.findHint()!.result.id);
      }
      tick(const Duration(minutes: 4));
      Object? thrown;
      bool? shown;
      try {
        shown = await game.adBreak();
      } catch (e) {
        thrown = e;
      }
      notes.add(
        'Geçiş reklamı hata fırlatınca: '
        '${thrown == null ? 'mola $shown döndü' : 'hata yukarı çıktı ($thrown); ana ekranın _adBreak çağrısı yakalamıyor'}; '
        'sonraki reklam ${game.interstitialDue ? 'hemen gösterilebilir' : '5 dk bekler (aralık başlamış sayıldı)'}.',
      );
      expect(thrown, isNull);
      expect(game.interstitialDue, isTrue);
    });

    testWidgets('ödüllü reklam hata fırlatırsa ipucu ekranı takılmaz, sonra '
        'yeniden denenebilir', (tester) async {
      final ads = BrokenAds()..rewardedThrows = true;
      SharedPreferences.setMockInitialValues({});
      final game = GameState(
        book,
        await SharedPreferences.getInstance(),
        ads: ads,
        store: FakeStore(),
      )..update(reduceMotion: true);
      for (var i = 0; i < GameState.startHints; i++) {
        game.discover(game.useHint()!.result.id);
      }
      await openCraft(tester, game);
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      // Reklamın hatası _onHint'ten yukarı çıkarsa test çerçevesi bunu
      // yakalanmamış hata sayıp testi düşürür; bu not yine de yazılır.
      final first = find.text('Çalışma alanına koy').evaluate().isNotEmpty;
      // Bağlantı geldi: aynı düğmeyle yeniden.
      ads.rewardedThrows = false;
      if (find.byKey(const ValueKey('hint-ad')).evaluate().isEmpty) {
        await tester.tap(find.byKey(const ValueKey('hint-button')));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      final retried = find.text('Çalışma alanına koy').evaluate().isNotEmpty;
      notes.add(
        'Ödüllü reklam hata fırlatınca: ilk denemede ipucu '
        '${first ? 'verildi' : 'verilmedi'}; hata craft_screen _onHint içinde '
        'yakalanmıyor (test bunu yakalanmamış hata olarak düşürür). Bağlantı '
        'gelince ikinci deneme ${retried ? 'çalıştı, ekran takılmadı' : 'ÇALIŞMADI'}.',
      );
      expect(find.text('Çalışma alanına koy'), findsOneWidget);
    });
  });

  group('Mağaza başlatılamadıysa yeniden denenir', () {
    test('uygulama öne gelince mağaza yeniden başlatılır, hatası yakalanır; '
        'reklamsız alındıysa denenmez', () async {
      final store = CountingStore();
      final (game, _) = await clockedGame(store: store);
      store
        ..startThrows = true
        ..starts = 0;
      final errors = <Object>[];
      await runZonedGuarded(() async {
        game
          ..paused()
          ..resumed();
        await pumpEventQueue();
      }, (e, _) => errors.add(e));
      expect(store.starts, 1);
      expect(errors, isEmpty);

      game.grantAdFree();
      game
        ..paused()
        ..resumed();
      expect(store.starts, 1);
    });
  });

  group('B17: reklamlar başlatılamadıysa yeniden denenir', () {
    test('uygulama öne gelince reklam başlatma yeniden çağrılır, hatası '
        'yakalanır', () async {
      final ads = CountingAds()..startThrows = true;
      final (game, _) = await clockedGame(ads: ads);
      final errors = <Object>[];
      await runZonedGuarded(() async {
        game
          ..paused()
          ..resumed();
        await pumpEventQueue();
      }, (e, _) => errors.add(e));
      expect(ads.starts, 1);
      expect(errors, isEmpty);
    });

    testWidgets('hakkı biten oyuncu ipucuna basınca reklam yeniden istenir', (
      tester,
    ) async {
      final ads = CountingAds()..rewardedReady.value = false;
      SharedPreferences.setMockInitialValues({});
      final game = GameState(
        book,
        await SharedPreferences.getInstance(),
        ads: ads,
        store: FakeStore(),
      )..update(reduceMotion: true);
      for (var i = 0; i < GameState.startHints; i++) {
        game.discover(game.useHint()!.result.id);
      }
      await openCraft(tester, game);
      final before = ads.starts;
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      expect(ads.starts, before + 1);
      notes.add(
        'B17 düzeltmesi: öne gelişte ve hakkı biten oyuncu ipucuna basınca '
        'reklam başlatma yeniden çağrılıyor (AdMobAds: başlamadıysa rıza '
        'sorgusu, başladıysa eksik reklamı hemen yükleme).',
      );
    });
  });

  group('hata kaydı (B20, B21)', () {
    late List<String> logs;
    setUp(() {
      logs = [];
      final old = debugPrint;
      debugPrint = (m, {wrapWidth}) => logs.add('$m');
      addTearDown(() => debugPrint = old);
    });

    test('yakalanmamış hatalar günlüğe yazılır, uygulama sürer', () {
      final oldFlutter = FlutterError.onError;
      final oldPlatform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = oldFlutter;
        PlatformDispatcher.instance.onError = oldPlatform;
      });
      FlutterError.onError = (_) {}; // test çerçevesinin işleyicisi yerine
      installErrorHandlers();
      expect(
        PlatformDispatcher.instance.onError!(
          StateError('asenkron'),
          StackTrace.empty,
        ),
        isTrue,
      );
      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('çizim')),
      );
      expect(logs.join(' '), allOf(contains('asenkron'), contains('çizim')));
    });

    test('ansiklopedi okunamazsa metinsiz açılır ve hata yazılır', () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMessageHandler('flutter/assets', (key) async {
        final name = utf8.decode(key!.buffer.asUint8List());
        return name.contains('encyclopedia.json')
            ? ByteData.sublistView(utf8.encode('{bozuk'))
            : null;
      });
      addTearDown(
        () => messenger.setMockMessageHandler('flutter/assets', null),
      );
      final lore = await Lore.load();
      expect(lore.ids, isEmpty);
      expect(logs.join(), contains('Ansiklopedi okunamadı'));
    });
  });

  group('oyunun sonu', () {
    testWidgets('Taş: kutlama bir kez, ana ekranda evre açılışı bir kez; '
        'sonra oyun sürer', (tester) async {
      final game = await almostWon();
      game.update(reduceMotion: false);
      game.markOpusShown(game.opusLevel);
      expect(game.won, isFalse);
      await openCraft(tester, game);
      final r = book.recipesFor(book.goal!.id).first;
      tester
          .state<WorkbenchState>(find.byType(Workbench))
          .placePair(r.$1, r.$2);
      await play(tester, 0.5);
      final a = tester.getCenter(piece(r.$1));
      final b = tester.getCenter(piece(r.$2));
      final g = await tester.startGesture(a);
      for (var i = 1; i <= 10; i++) {
        await g.moveTo(Offset.lerp(a, b, i / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await play(tester, 1.5);
      expect(game.won, isTrue);
      expect(find.text(game.t('opusDone')), findsOneWidget);
      await tester.tap(find.byType(DiscoveryScreen));
      await play(tester, 1);
      expect(find.byType(DiscoveryScreen), findsNothing);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await play(tester, 6); // kürede Taş'ın açılışı
      expect(game.opusShown, 5);
      expect(find.byType(StartScreen), findsOneWidget);

      // Taş'tan sonra: kalan öğeler (Altın, İksir) yapılabilir, ipucu çalışır.
      final rest = game.findHint();
      notes.add(
        'Taş yapıldı: "${game.t('opusDone')}" kutlaması bir kez, ana ekranda '
        'evre açılışı bir kez (opusShown 5). Sonrasında ipucu: '
        '${rest == null ? 'yok' : '${rest.a.id}+${rest.b.id}→${rest.result.id}'}.',
      );
      expect(rest, isNotNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sıfırlama: Vazgeç bir şey değiştirmez; Sıfırla her şeyi '
        'başa alır ama satın almayı ve ayarları korur; Taş yeniden yapılır', (
      tester,
    ) async {
      final full = await newGame();
      playThrough(full);
      final game = await newGame(found: full.found);
      game
        ..grantAdFree()
        ..update(lang: 'tr', sound: false, size: PieceSize.large)
        ..markOpusShown(5)
        ..hintCharges = 17;
      expect(game.won, isTrue);
      await openApp(tester, game);
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await tester.pumpAndSettle();
      final reset = find.textContaining(game.t('reset'), findRichText: true);
      await tester.scrollUntilVisible(
        reset,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // Satır görünür alanın kenarında kalmasın.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(reset);
      await tester.pumpAndSettle();
      await tester.tap(find.text(game.t('cancel')));
      await tester.pumpAndSettle();
      expect(game.found.length, book.total, reason: 'Vazgeç sıfırladı');

      for (var i = 0; i < 2; i++) {
        // İkinci kez: zaten sıfır olan oyunu sıfırlamak da sorunsuz.
        await tester.tap(reset);
        await tester.pumpAndSettle();
        await tester.tap(find.text(game.t('ok')));
        await tester.pumpAndSettle();
      }
      expect(game.found.length, book.baseItems.length);
      expect(game.won, isFalse);
      expect(game.opusShown, 0);
      expect(game.hintCharges, GameState.startHints);
      expect(game.adFree, isTrue, reason: 'satın alma sıfırlamada gitmemeli');
      expect(
        (game.lang, game.sound, game.size),
        ('tr', false, PieceSize.large),
      );
      final saved = GameState(book, await SharedPreferences.getInstance());
      expect(saved.found.length, book.baseItems.length, reason: 'kayıt');
      expect(saved.adFree, isTrue);

      // Yeniden oyna: kurallarla Taş'a kadar; evreler yine sırayla.
      final order = playThrough(game);
      expect(game.won, isTrue);
      expect([
        for (final id in order)
          if (book.items[id]!.opus) id,
      ], book.opus.map((i) => i.id));
      expect(game.opusShown, 0, reason: 'açılışlar yeniden oynatılacak');
      notes.add(
        'Sıfırlama: Vazgeç durumu korudu; iki kez art arda Sıfırla sorunsuz; '
        'keşif 4, evre 0, ipucu hakkı 3 (17 idi), reklamsız ve ayarlar '
        'korundu. Yeniden oynayınca Taş tekrar yapıldı, evreler sırayla.',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('sıfırladıktan sonra tezgâhta önceki oyunun kutlaması ya da '
        'parçası kalmaz', (tester) async {
      final game = await newGame(reduceMotion: true);
      await openCraft(tester, game);
      tester
          .state<WorkbenchState>(find.byType(Workbench))
          .placePair('fire', 'water');
      await tester.pump(const Duration(milliseconds: 400));
      game.discover('steam');
      game.celebrate(Celebration(book.items['steam']!));
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      // Ana ekran bekleyen kutlamayı gösterir; oyuncu kapatmadan sıfırlar.
      while (find.byType(DiscoveryScreen).evaluate().isNotEmpty) {
        await tester.tap(find.byType(DiscoveryScreen));
        await tester.pumpAndSettle();
      }
      game.reset();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(DiscoveryScreen), findsNothing);
      expect(
        tester.widgetList(find.byKey(const ValueKey('chip-steam'))),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    });
  });

  test('ortam: Android otomatik yedekleme açık (allowBackup varsayılan)', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final backup = !manifest.contains('android:allowBackup="false"');
    notes.add(
      'Android otomatik yedekleme ${backup ? 'açık' : 'kapalı'}: kayıt '
      '(simya.v1) ve simya.adFree Google Drive yedeğine girer, yeniden '
      'kurulumda / yeni telefonda geri gelir. Eski sürüm kuruluysa bu geri '
      'dönüşte B8 (sürümsüz kayıt) devreye girer.',
    );
    expect(backup, isTrue);
  });
}
