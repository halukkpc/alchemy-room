// İpucu hakları, reklamsız satın alması ve geçiş reklamı kuralları.
import 'dart:async';

import 'package:alchemy_room/ads.dart';
import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/screens/settings_screen.dart';
import 'package:alchemy_room/store.dart';
import 'package:alchemy_room/theme.dart';
import 'package:alchemy_room/widgets/piece_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// Hep hazır, izlenince ödül veren ve gösterimleri sayan sahte reklamlar.
class FakeAds implements Ads {
  FakeAds({this.reward = true});
  final bool reward;
  int rewardedShown = 0, interstitialShown = 0;
  bool started = false;

  @override
  final ValueNotifier<bool> rewardedReady = ValueNotifier(true);
  @override
  bool interstitialReady = true;
  @override
  final privacyOptionsRequired = ValueNotifier(false);
  @override
  Future<void> start() async => started = true;
  @override
  Future<bool> showRewarded() async {
    rewardedShown++;
    return reward;
  }

  /// false ise geçiş reklamı yüklü görünür ama gösterilemez.
  bool interstitialShows = true;
  @override
  Future<bool> showInterstitial() async {
    if (!interstitialShows) return false;
    interstitialShown++;
    return true;
  }

  @override
  Future<void> showPrivacyOptions() async {}
}

/// Fiyatı bilinen, "Satın al"a basılınca hemen satan sahte mağaza.
class FakeStore implements Store {
  late VoidCallback _onOwned;
  int bought = 0;
  @override
  final ValueNotifier<String?> price = ValueNotifier('₺89,99');
  @override
  final busy = ValueNotifier(false);
  @override
  final ValueNotifier<bool> pending = ValueNotifier(false);
  @override
  Future<void> start(VoidCallback onOwned) async => _onOwned = onOwned;
  @override
  Future<void> buy() async {
    bought++;
    _onOwned();
  }

  /// Geri yüklemede mağazaya ulaşılır mı, satın alma bulunur mu.
  bool restoreReaches = true, restoreFinds = false;
  @override
  Future<bool> restore() async {
    if (restoreReaches && restoreFinds) _onOwned();
    return restoreReaches;
  }
}

/// Başlatılınca hiç cevap vermeyen mağaza (ör. Play hizmetleri takıldı).
class _SilentStore implements Store {
  @override
  final ValueNotifier<String?> price = ValueNotifier(null);
  @override
  final busy = ValueNotifier(false);
  @override
  final pending = ValueNotifier(false);
  @override
  Future<void> start(VoidCallback onOwned) => Completer<void>().future;
  @override
  Future<void> buy() async {}
  @override
  Future<bool> restore() async => true;
}

/// Saati elle ilerletilebilen oyun.
Future<(GameState, void Function(Duration))> clockedGame({
  Ads ads = const NoAds(),
  Store store = const NoStore(),
}) async {
  SharedPreferences.setMockInitialValues({});
  var now = DateTime(2026, 10, 8, 12);
  final game = GameState(
    book,
    await SharedPreferences.getInstance(),
    ads: ads,
    store: store,
    clock: () => now,
  );
  await store.start(game.grantAdFree);
  return (game, (Duration d) => now = now.add(d));
}

/// İpucu harcamadan [n] yeni öğe keşfeder.
void discoverSome(GameState game, int n) {
  for (var i = 0; i < n; i++) {
    game.discover(game.findHint()!.result.id);
  }
}

void main() {
  group('ipucu hakları', () {
    test(
      'yeni oyun 3 hakla başlar; açık ipucunu yeniden görmek bedava',
      () async {
        final game = await newGame();
        expect(game.hintCharges, GameState.startHints);
        expect(game.hintAccess, HintAccess.charge);
        final h = game.useHint()!;
        expect(game.hintCharges, 2);
        expect(game.hintAccess, HintAccess.free);
        expect(game.useHint()!.key, h.key);
        expect(game.hintCharges, 2, reason: 'çözülmemiş ipucu hak istemez');
      },
    );

    test('her 10 keşifte bir hak gelir', () async {
      final game = await newGame();
      discoverSome(game, GameState.hintEvery - 1);
      expect(game.hintCharges, 3);
      expect(game.hintProgress, GameState.hintEvery - 1);
      discoverSome(game, 1);
      expect(game.hintCharges, 4);
      expect(game.hintProgress, 0);
    });

    test(
      'hak bitince kilitlenir; reklamla ipucu hak harcamadan gelir',
      () async {
        final game = await newGame();
        for (var i = 0; i < GameState.startHints; i++) {
          game.discover(game.useHint()!.result.id);
        }
        expect(game.hintCharges, 0);
        expect(game.hintAccess, HintAccess.locked);
        expect(game.useHint(), isNull);
        final h = game.useHint(rewarded: true);
        expect(h, isNotNull);
        expect(game.hintCharges, 0);
        expect(game.hintAccess, HintAccess.free, reason: 'açık ipucu');
      },
    );

    test('önerilecek tarif yoksa hak harcanmaz', () async {
      final game = await newGame();
      game.found = [for (final i in book.itemList) i.id];
      expect(game.hintAccess, HintAccess.none);
      expect(game.useHint(), isNull);
      expect(game.hintCharges, 3);
    });

    test('reklamsız alınınca ipucu hakları değişmez', () async {
      final game = await newGame();
      game.grantAdFree();
      expect(game.hintAccess, HintAccess.charge);
      game.useHint();
      expect(game.hintCharges, 2);
    });

    test(
      'haklar, ilerleme ve satın alma kayıtta kalır; sıfırlama hakları yeniler',
      () async {
        final game = await newGame();
        game.useHint();
        discoverSome(game, 3);
        game.grantAdFree();
        final again = await reload();
        expect(again.hintCharges, 2);
        expect(again.hintProgress, 3);
        expect(again.adFree, isTrue);
        again.reset();
        expect(again.hintCharges, 3);
        expect(again.hintProgress, 0);
        expect(again.adFree, isTrue, reason: 'satın alma sıfırlanmaz');
      },
    );
  });

  group('geçiş reklamı', () {
    test('yeni oyuncuya, oturum başında ve sık sık gösterilmez', () async {
      final ads = FakeAds();
      final (game, advance) = await clockedGame(ads: ads);
      advance(const Duration(minutes: 10));
      discoverSome(game, GameState.adFreeDiscoveries - 1);
      expect(game.interstitialDue, isFalse, reason: 'henüz 29 keşif');
      discoverSome(game, 1);
      expect(game.interstitialDue, isTrue);

      await game.adBreak();
      expect(ads.interstitialShown, 1);
      advance(const Duration(minutes: 4));
      await game.adBreak();
      expect(ads.interstitialShown, 1, reason: 'iki reklam arası 5 dakika');
      advance(const Duration(minutes: 1));
      await game.adBreak();
      expect(ads.interstitialShown, 2);
    });

    test('oturumun ilk 3 dakikasında gösterilmez', () async {
      final (game, advance) = await clockedGame();
      discoverSome(game, GameState.adFreeDiscoveries);
      advance(const Duration(minutes: 2));
      expect(game.interstitialDue, isFalse);
      advance(const Duration(minutes: 1));
      expect(game.interstitialDue, isTrue);
    });

    test(
      'ödüllü reklamdan sonra, kutlama beklerken ve satın alınca gösterilmez',
      () async {
        final ads = FakeAds();
        final (game, advance) = await clockedGame(ads: ads);
        discoverSome(game, GameState.adFreeDiscoveries);
        advance(const Duration(minutes: 10));
        await game.watchRewarded();
        expect(game.interstitialDue, isFalse);
        advance(const Duration(minutes: 5));
        expect(game.interstitialDue, isTrue);

        game.celebrate(Celebration(book.items['steam']!));
        expect(game.interstitialDue, isFalse);
        game.nextCelebration();
        expect(game.interstitialDue, isTrue);

        game.grantAdFree();
        expect(game.interstitialDue, isFalse);
      },
    );

    test('sıfırlamadan sonra ilk 30 keşif yine reklamsız', () async {
      final (game, advance) = await clockedGame(ads: FakeAds());
      discoverSome(game, GameState.adFreeDiscoveries);
      advance(const Duration(minutes: 10));
      expect(game.interstitialDue, isTrue);
      game.reset();
      expect(game.interstitialDue, isFalse);
      discoverSome(game, GameState.adFreeDiscoveries);
      expect(game.interstitialDue, isTrue);
    });

    test(
      'saat geri alınınca reklam gelmez; ileri atılınca aralık geçer',
      () async {
        final ads = FakeAds();
        final (game, advance) = await clockedGame(ads: ads);
        discoverSome(game, GameState.adFreeDiscoveries);
        advance(const Duration(minutes: 10));
        expect(await game.adBreak(), isTrue);
        advance(const Duration(hours: -2));
        expect(game.interstitialDue, isFalse);
        expect(await game.adBreak(), isFalse);
        advance(const Duration(hours: 2) + GameState.adGap);
        expect(game.interstitialDue, isTrue);
        advance(const Duration(days: 1));
        expect(await game.adBreak(), isTrue);
        expect(await game.adBreak(), isFalse, reason: 'arka arkaya iki reklam');
        expect(ads.interstitialShown, 2);
      },
    );

    test('reklam yüklü değilse mola sayılmaz, sayaçlar ilerlemez', () async {
      final ads = FakeAds()..interstitialReady = false;
      final (game, advance) = await clockedGame(ads: ads, store: FakeStore());
      discoverSome(game, GameState.adFreeDiscoveries);
      advance(const Duration(minutes: 10));
      expect(await game.adBreak(), isFalse);
      expect(ads.interstitialShown, 0);
      expect(game.adsSinceOffer, 0);
      ads.interstitialReady = true;
      expect(await game.adBreak(), isTrue, reason: 'beklemeye girmez');
    });

    testWidgets('arka plandan uzun süre sonra dönmek yeni oturum sayılır', (
      tester,
    ) async {
      final ads = FakeAds();
      final (game, advance) = await clockedGame(ads: ads, store: FakeStore());
      game.update(reduceMotion: true);
      await openApp(tester, game);
      discoverSome(game, GameState.adFreeDiscoveries);
      advance(const Duration(minutes: 10));
      expect(game.interstitialDue, isTrue);

      Future<void> background(Duration d) async {
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
        advance(d);
        for (final s in [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(s);
        }
        await tester.pump();
      }

      // Kısa bir ara (ör. bildirime bakmak) oturumu bölmez.
      await background(const Duration(minutes: 10));
      expect(game.interstitialDue, isTrue);
      // Oyuncu uygulamayı arka plana atıp ertesi gün geri açar.
      await background(const Duration(hours: 20));
      expect(
        game.interstitialDue,
        isFalse,
        reason: 'dönüşün ilk 3 dakikası reklamsız olmalı',
      );
      advance(GameState.adSessionGrace);
      expect(game.interstitialDue, isTrue);
    });
  });

  test('gösterilemeyen geçiş reklamı sayılmaz, aralığı başlatmaz', () async {
    final ads = FakeAds()..interstitialShows = false;
    final (game, advance) = await clockedGame(ads: ads, store: FakeStore());
    discoverSome(game, GameState.adFreeDiscoveries);
    advance(const Duration(minutes: 10));
    expect(await game.adBreak(), isFalse);
    expect(game.adsSinceOffer, 0);
    ads.interstitialShows = true;
    expect(game.interstitialDue, isTrue, reason: 'hemen yeniden denenebilir');
    expect(await game.adBreak(), isTrue);
    expect(game.adsSinceOffer, 1);
  });

  group('reklamsız önerisi', () {
    /// Reklam kurallarının izin verdiği [n] geçiş reklamı gösterir.
    Future<void> showAds(
      GameState game,
      void Function(Duration) advance,
      int n,
    ) async {
      for (var i = 0; i < n; i++) {
        advance(GameState.adGap);
        expect(await game.adBreak(), isTrue);
      }
    }

    test('her 3 reklamda bir ve oturumda bir kez önerilir', () async {
      final (game, advance) = await clockedGame(
        ads: FakeAds(),
        store: FakeStore(),
      );
      discoverSome(game, GameState.adFreeDiscoveries);
      await showAds(game, advance, GameState.offerEvery - 1);
      expect(game.adFreeOfferDue, isFalse);
      await showAds(game, advance, 1);
      expect(game.adFreeOfferDue, isTrue);

      game.markAdFreeOffered();
      await showAds(game, advance, GameState.offerEvery);
      expect(game.adFreeOfferDue, isFalse, reason: 'oturumda bir kez');

      // Sayaç kayıtta kalır: yeni oturumda sıra kaldığı yerden sürer.
      final again = GameState(
        book,
        await SharedPreferences.getInstance(),
        store: game.store,
      );
      expect(again.adsSinceOffer, GameState.offerEvery);
      expect(again.adFreeOfferDue, isTrue);
    });

    test('fiyat bilinmiyorsa ya da satın alındıysa önerilmez', () async {
      final store = FakeStore();
      final (game, advance) = await clockedGame(ads: FakeAds(), store: store);
      discoverSome(game, GameState.adFreeDiscoveries);
      await showAds(game, advance, GameState.offerEvery);
      store.price.value = null;
      expect(game.adFreeOfferDue, isFalse);
      store.price.value = '₺89,99';
      expect(game.adFreeOfferDue, isTrue);
      game.grantAdFree();
      expect(game.adFreeOfferDue, isFalse);
    });

    test('yeni oturumda (30 dk arka plan) öneri yeniden yapılabilir', () async {
      final (game, advance) = await clockedGame(
        ads: FakeAds(),
        store: FakeStore(),
      );
      discoverSome(game, GameState.adFreeDiscoveries);
      await showAds(game, advance, GameState.offerEvery);
      game.markAdFreeOffered();
      await showAds(game, advance, GameState.offerEvery);
      game.paused();
      advance(GameState.newSessionAfter - const Duration(minutes: 1));
      game.resumed();
      expect(game.adFreeOfferDue, isFalse, reason: 'aynı oturum');
      game.paused();
      advance(GameState.newSessionAfter);
      game.resumed();
      expect(game.adFreeOfferDue, isTrue);
    });

    test('fiyat reklamdan sonra gelirse öneri sonraki molaya kalır', () async {
      final store = FakeStore()..price.value = null;
      final (game, advance) = await clockedGame(ads: FakeAds(), store: store);
      discoverSome(game, GameState.adFreeDiscoveries);
      await showAds(game, advance, GameState.offerEvery);
      expect(game.adFreeOfferDue, isFalse);
      store.price.value = '₺89,99';
      await showAds(game, advance, 1);
      expect(game.adFreeOfferDue, isTrue);
      game.markAdFreeOffered();
      expect(game.adsSinceOffer, 0);
      expect((await reload()).adsSinceOffer, 0);
    });
  });

  group('mağaza', () {
    test('mağaza hiç cevap vermezse reklamlar yine başlar', () async {
      final ads = FakeAds();
      SharedPreferences.setMockInitialValues({});
      final game = GameState(
        book,
        await SharedPreferences.getInstance(),
        ads: ads,
        store: _SilentStore(),
      );
      unawaited(game.startServices());
      await pumpEventQueue();
      expect(
        ads.started,
        isTrue,
        reason: 'yoksa ödüllü reklam hiç yüklenmez, hakkı biten takılır',
      );
    });
  });

  group('ekranlar', () {
    Future<GameState> outOfHints({Ads? ads, Store? store}) async {
      SharedPreferences.setMockInitialValues({});
      final game = GameState(
        book,
        await SharedPreferences.getInstance(),
        ads: ads ?? FakeAds(),
        store: store ?? FakeStore(),
      );
      game.update(reduceMotion: true);
      await game.store.start(game.grantAdFree);
      for (var i = 0; i < GameState.startHints; i++) {
        game.discover(game.useHint()!.result.id);
      }
      return game;
    }

    testWidgets('hak bitince reklam izleyip ipucu alınır', (tester) async {
      final ads = FakeAds();
      final game = await outOfHints(ads: ads);
      await openCraft(tester, game);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('hint-badge')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      expect(find.text('İpucu hakların bitti.'), findsOneWidget);
      expect(
        find.textContaining('₺89,99'),
        findsNothing,
        reason: 'reklamsız ipucu vermez, önerilmez',
      );

      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      expect(ads.rewardedShown, 1);
      expect(find.text('Çalışma alanına koy'), findsOneWidget);
      await tester.tap(find.text('Çalışma alanına koy'));
      await tester.pumpAndSettle();
      expect(find.byType(PieceView), findsNWidgets(2));
      expect(game.hintCharges, 0);
    });

    testWidgets('ana ekrandan reklamsız satın alınır', (tester) async {
      final store = FakeStore();
      final game = await outOfHints(store: store);
      await openApp(tester, game);
      await tester.tap(find.byKey(const ValueKey('remove-ads')));
      await tester.pumpAndSettle();
      expect(find.text('Reklamsız oyna'), findsOneWidget);
      expect(find.textContaining('İpucu videoları'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('offer-buy')));
      await tester.pumpAndSettle();
      expect(store.bought, 1);
      expect(game.adFree, isTrue);
      expect(find.text('Satın alındı. Teşekkürler!'), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('remove-ads')), findsNothing);
    });

    testWidgets('ayarlarda geri yükleme sonucu oyuncuya söylenir', (
      tester,
    ) async {
      final store = FakeStore();
      final game = await newGame();
      final shop = GameState(
        game.book,
        await SharedPreferences.getInstance(),
        store: store,
      );
      await store.start(shop.grantAdFree);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(),
          home: SettingsScreen(game: shop),
        ),
      );
      final row = find.text('Satın almaları geri yükle');

      Future<void> restore() async {
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(row);
        await tester.pumpAndSettle();
      }

      store.restoreReaches = false;
      await restore();
      expect(find.textContaining('Mağazaya bağlanılamadı'), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();

      store.restoreReaches = true;
      await restore();
      expect(find.textContaining('satın alma bulunamadı'), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();

      store.restoreFinds = true;
      await restore();
      expect(shop.adFree, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Satın alındı. Teşekkürler!'), findsOneWidget);
    });

    testWidgets('onay bekleyen satın almada düğme bunu söyler', (tester) async {
      final store = FakeStore()..pending.value = true;
      final game = await outOfHints(store: store);
      await openApp(tester, game);
      await tester.tap(find.byKey(const ValueKey('remove-ads')));
      await tester.pumpAndSettle();
      final buy = find.byKey(const ValueKey('offer-buy'));
      expect(
        find.descendant(of: buy, matching: find.text('Onay bekleniyor')),
        findsOneWidget,
      );
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(store.bought, 0, reason: 'ikinci satın alma açılmaz');

      store.pending.value = false;
      await tester.pump();
      expect(
        find.descendant(of: buy, matching: find.text('₺89,99')),
        findsOneWidget,
      );
    });

    testWidgets('mağaza fiyat vermezse bağlantı görünmez', (tester) async {
      final store = FakeStore()..price.value = null;
      final game = await outOfHints(store: store);
      await openApp(tester, game);
      expect(find.byKey(const ValueKey('remove-ads')), findsNothing);
      store.price.value = '₺89,99';
      await tester.pump();
      expect(find.byKey(const ValueKey('remove-ads')), findsOneWidget);
    });

    testWidgets('reklam yarıda kapatılırsa ipucu verilmez', (tester) async {
      final game = await outOfHints(ads: FakeAds(reward: false));
      await openCraft(tester, game);
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      expect(find.text('Çalışma alanına koy'), findsNothing);
      expect(find.byType(PieceView), findsNothing);
    });

    testWidgets('ipucuna art arda iki kez basmak tek hak harcar', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final game = GameState(book, await SharedPreferences.getInstance())
        ..update(reduceMotion: true);
      await openCraft(tester, game);
      final button = find.byKey(const ValueKey('hint-button'));
      await tester.tap(button);
      await tester.tap(button, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(game.hintCharges, GameState.startHints - 1);
      expect(find.text('Çalışma alanına koy'), findsOneWidget);
      // Tek pencere açılmış olmalı (ikincisi birincinin altında kalırdı).
      expect(find.byType(BottomSheet, skipOffstage: false), findsOneWidget);
    });

    testWidgets('ödüllü reklam yüklenmediyse düğme bekler, gelince açılır', (
      tester,
    ) async {
      final ads = FakeAds()..rewardedReady.value = false;
      final game = await outOfHints(ads: ads);
      await openCraft(tester, game);
      await tester.tap(find.byKey(const ValueKey('hint-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      expect(ads.rewardedShown, 0);
      expect(find.text(game.t('hintAdWait')), findsOneWidget);
      expect(
        find.text(
          'Yeni hak: ${game.hintProgress}/${GameState.hintEvery} keşif',
        ),
        findsOneWidget,
      );
      // Kısa beklemede açıklama yok; reklam uzun süre gelmezse nedeni yazar.
      expect(find.byKey(const ValueKey('hint-ad-slow')), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      expect(find.byKey(const ValueKey('hint-ad-slow')), findsOneWidget);
      ads.rewardedReady.value = true;
      await tester.pump();
      expect(find.byKey(const ValueKey('hint-ad-slow')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('hint-ad')));
      await tester.pumpAndSettle();
      expect(ads.rewardedShown, 1);
      expect(find.text('Çalışma alanına koy'), findsOneWidget);
      expect(game.hintCharges, 0);
    });
  });
}
