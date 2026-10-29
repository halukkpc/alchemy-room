// Reklamsız satın alması: mağazadan gelen her durumda para alınmadan
// reklamsız verilmemeli, para alınınca da mutlaka verilmeli.
import 'dart:async';

import 'package:alchemy_room/game_state.dart';
import 'package:alchemy_room/store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

import 'helpers.dart';

/// Mağazanın sahte platformu: satın alma akışına elle durum gönderilir.
class FakeIap extends InAppPurchasePlatform {
  final purchases = StreamController<List<PurchaseDetails>>.broadcast();
  bool available = true;
  bool hasProduct = true;

  /// Mağaza penceresi açıldı mı; null ise açarken hata verir.
  bool? opens = true;
  bool restoreThrows = false;
  int buys = 0, restores = 0;
  final completed = <PurchaseDetails>[];

  /// Geri yüklemede akışa gelecek satın almalar (oyuncunun sahip oldukları).
  List<PurchaseDetails> owned = [];

  /// Varsa geri yüklenen satın almalar, çağrı bittikten bu kadar sonra
  /// gelir (iOS'ta olduğu gibi).
  Duration? ownedLate;

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => purchases.stream;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          if (hasProduct)
            ProductDetails(
              id: AppStore.productId,
              title: 'Reklamsız',
              description: '',
              price: '₺89,99',
              rawPrice: 89.99,
              currencyCode: 'TRY',
            ),
        ],
        notFoundIDs: [if (!hasProduct) AppStore.productId],
      );
  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    buys++;
    return opens ?? (throw PlatformExceptionLike());
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase);
  @override
  Future<void> restorePurchases({String? applicationUserName}) async {
    restores++;
    if (restoreThrows) throw PlatformExceptionLike();
    if (owned.isEmpty) return;
    final list = owned;
    if (ownedLate case final d?) {
      Timer(d, () => purchases.add(list));
    } else {
      purchases.add(list);
    }
  }

  /// Akışa bir satın alma durumu gönderir ve işlenmesini bekler.
  Future<void> send(PurchaseStatus status, {String id = AppStore.productId}) {
    purchases.add([purchase(status, id: id)]);
    return pumpEventQueue();
  }
}

class PlatformExceptionLike implements Exception {}

PurchaseDetails purchase(
  PurchaseStatus status, {
  String id = AppStore.productId,
}) =>
    PurchaseDetails(
        productID: id,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'test',
        ),
        transactionDate: null,
        status: status,
      )
      ..pendingCompletePurchase = status != PurchaseStatus.pending
      ..error = status == PurchaseStatus.error
          ? IAPError(source: 'test', code: 'test', message: 'hata')
          : null;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeIap iap;
  late AppStore store;

  setUpAll(() {
    // Gerçek platform eklentisi kaydolmasın (Android/iOS dışı bir platform).
    debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
    InAppPurchase.instance;
    debugDefaultTargetPlatformOverride = null;
  });

  setUp(() {
    iap = FakeIap();
    InAppPurchasePlatform.instance = iap;
    store = AppStore(restoreWait: const Duration(milliseconds: 300));
  });
  tearDown(() => store.dispose());

  /// Mağazası açılmış yeni bir oyun.
  Future<(GameState, int Function())> started() async {
    final game = await newGame();
    var owned = 0;
    await store.start(() {
      owned++;
      game.grantAdFree();
    });
    return (game, () => owned);
  }

  test('fiyat gelir; Android açılışta sessizce geri yükler', () async {
    iap.owned = [purchase(PurchaseStatus.restored)];
    final (game, _) = await started();
    await pumpEventQueue();
    expect(store.price.value, '₺89,99');
    expect(iap.restores, 1);
    expect(game.adFree, isTrue, reason: 'yeniden kurulumda hak döner');
    expect(iap.completed, hasLength(1));
  });

  test(
    'bekleyen satın alma: onay beklenir, reklamsız yok; onaylanınca verilir',
    () async {
      final (game, _) = await started();
      await store.buy();
      expect(store.busy.value, isTrue);
      await iap.send(PurchaseStatus.pending);
      expect(store.pending.value, isTrue);
      expect(store.busy.value, isFalse, reason: 'geri yükleme kilitlenmez');
      expect(game.adFree, isFalse, reason: 'para alınmadı');
      expect(iap.completed, isEmpty);

      // Onay saatler sürebilir: bu arada ikinci satın alma açılmaz, geri
      // yükleme yapılabilir.
      await store.buy();
      expect(iap.buys, 1);
      final before = iap.restores;
      expect(await store.restore(), isTrue);
      expect(iap.restores, before + 1);
      expect(store.pending.value, isTrue);

      await iap.send(PurchaseStatus.purchased);
      expect(game.adFree, isTrue);
      expect(store.busy.value, isFalse);
      expect(store.pending.value, isFalse);
      expect(iap.completed, hasLength(1), reason: 'onaylanmazsa iade edilir');
      expect((await reload()).adFree, isTrue);
    },
  );

  test('iptal ve hata: reklamsız verilmez, düğme serbest kalır', () async {
    for (final status in [PurchaseStatus.canceled, PurchaseStatus.error]) {
      final (game, _) = await started();
      await store.buy();
      await iap.send(status);
      expect(game.adFree, isFalse, reason: '$status');
      expect(store.busy.value, isFalse, reason: '$status');
      store.dispose();
      store = AppStore();
    }
    expect(iap.completed, hasLength(2), reason: 'işlem kapatılır');
  });

  test('aynı satın alma iki kez gelirse tek hak, sorun yok', () async {
    final (game, owned) = await started();
    await iap.send(PurchaseStatus.purchased);
    await iap.send(PurchaseStatus.purchased);
    await iap.send(PurchaseStatus.restored);
    expect(game.adFree, isTrue);
    expect(owned(), 3);
    expect(iap.completed, hasLength(3));
  });

  // Android, satın alma listesi boş dönen sonuçları (iptal, "zaten sahipsin",
  // bağlantı hatası) ürün kimliği boş tek bir kayıtla bildirir.
  PurchaseDetails productless(PurchaseStatus status, {String? message}) =>
      PurchaseDetails(
          purchaseID: '',
          productID: '',
          verificationData: PurchaseVerificationData(
            localVerificationData: '',
            serverVerificationData: '',
            source: 'google_play',
          ),
          transactionDate: null,
          status: status,
        )
        ..error = message == null
            ? null
            : IAPError(
                source: 'google_play',
                code: 'purchase_error',
                message: message,
              );

  test('Android ürünsüz iptal ve hata: düğme serbest kalır', () async {
    for (final (status, message) in [
      (PurchaseStatus.canceled, 'BillingResponse.userCanceled'),
      (PurchaseStatus.error, 'BillingResponse.serviceUnavailable'),
    ]) {
      final (game, _) = await started();
      await store.buy();
      iap.purchases.add([productless(status, message: message)]);
      await pumpEventQueue();
      expect(store.busy.value, isFalse, reason: '$status');
      expect(game.adFree, isFalse, reason: '$status');
      store.dispose();
      store = AppStore();
    }
  });

  test('Android "zaten sahipsin": geri yükler ve hakkı verir', () async {
    final (game, _) = await started();
    final before = iap.restores;
    iap.owned = [purchase(PurchaseStatus.restored)];
    await store.buy();
    iap.purchases.add([
      productless(
        PurchaseStatus.error,
        message: 'BillingResponse.itemAlreadyOwned',
      ),
    ]);
    await pumpEventQueue();
    expect(iap.restores, before + 1);
    expect(game.adFree, isTrue);
    expect(store.busy.value, isFalse);
  });

  test('ürünsüz "satın alındı" reklamsız vermez', () async {
    final (game, _) = await started();
    await store.buy();
    iap.purchases.add([productless(PurchaseStatus.purchased)]);
    await pumpEventQueue();
    expect(game.adFree, isFalse, reason: 'hangi ürün olduğu bilinmiyor');
    expect(store.busy.value, isFalse);
  });

  test('başka bir ürünün satın alması reklamsız vermez', () async {
    final (game, _) = await started();
    await iap.send(PurchaseStatus.purchased, id: 'baska_urun');
    expect(game.adFree, isFalse);
    expect(iap.completed, isEmpty);
  });

  test(
    'mağaza yok ya da ürün bulunamazsa fiyat yok, satın alma açılmaz',
    () async {
      iap.available = false;
      await started();
      expect(store.price.value, isNull);
      await store.buy();
      expect(iap.buys, 0);
      expect(store.busy.value, isFalse);

      store.dispose();
      store = AppStore();
      iap
        ..available = true
        ..hasProduct = false;
      await started();
      expect(store.price.value, isNull);
      await store.buy();
      expect(iap.buys, 0);
    },
  );

  test('mağaza ilk açılışta yoksa yeniden denenince fiyat gelir', () async {
    iap.available = false;
    final (game, owned) = await started();
    expect(store.price.value, isNull);

    // Bağlantı geldi; oyun öne gelince yeniden dener.
    iap
      ..available = true
      ..owned = [purchase(PurchaseStatus.restored)];
    await store.start(game.grantAdFree);
    await pumpEventQueue();
    expect(store.price.value, '₺89,99');
    expect(iap.restores, 1, reason: 'kaçan sessiz geri yükleme yapılır');
    expect(game.adFree, isTrue);
    expect(owned(), 0, reason: 'yeni geri çağrı kullanılır');

    // Akış bir kez dinlenir: aynı satın alma tek kez işlenir.
    await store.start(game.grantAdFree);
    await iap.send(PurchaseStatus.purchased);
    expect(iap.completed, hasLength(2));
    expect(iap.restores, 1, reason: 'ürün bilindikten sonra yeniden sorulmaz');
  });

  test('geri yükleme: bulunursa hak verilir, hata false döner', () async {
    final (game, _) = await started();
    expect(await store.restore(), isTrue);
    expect(game.adFree, isFalse, reason: 'sahip olunan yok');
    expect(store.busy.value, isFalse);

    iap.restoreThrows = true;
    expect(await store.restore(), isFalse);
    expect(store.busy.value, isFalse);

    iap
      ..restoreThrows = false
      ..owned = [purchase(PurchaseStatus.restored)];
    expect(await store.restore(), isTrue);
    expect(game.adFree, isTrue, reason: 'dönmeden önce işlenir');
  });

  test('geri yükleme: satın alma geç gelse de beklenir', () async {
    final (game, _) = await started();
    iap
      ..owned = [purchase(PurchaseStatus.restored)]
      ..ownedLate = const Duration(milliseconds: 100);
    final watch = Stopwatch()..start();
    expect(await store.restore(), isTrue);
    expect(game.adFree, isTrue, reason: 'ekran "bulunamadı" dememeli');
    expect(
      watch.elapsed,
      lessThan(const Duration(milliseconds: 300)),
      reason: 'satın alma gelince süre dolmadan döner',
    );
    expect(store.busy.value, isFalse);
  });

  test(
    'mağaza penceresi açılmazsa ya da hata verirse düğme serbest kalır',
    () async {
      await started();
      iap.opens = false;
      await store.buy();
      expect(store.busy.value, isFalse);
      iap.opens = null;
      await store.buy();
      expect(store.busy.value, isFalse);
      expect(iap.buys, 2);
    },
  );

  test('meşgulken ikinci satın al isteği gönderilmez', () async {
    await started();
    await store.buy();
    await store.buy();
    expect(iap.buys, 1);
  });

  test('uygulama yeniden açılınca yarım kalan satın alma tamamlanır', () async {
    // Satın alma sırasında uygulama kapandı; mağaza açılışta yeniden bildirir.
    final (game, _) = await started();
    await store.buy();
    store.dispose();
    store = AppStore();
    final again = await reload();
    await store.start(again.grantAdFree);
    expect(store.busy.value, isFalse);
    await iap.send(PurchaseStatus.purchased);
    expect(again.adFree, isTrue);
    expect(game.adFree, isFalse, reason: 'eski oturum kapandı');
  });

  test('satın alma akışı hata verirse düğme takılı kalmaz', () async {
    await started();
    await store.buy();
    iap.purchases.addError(Exception('bağlantı koptu'));
    await pumpEventQueue();
    expect(store.busy.value, isFalse);
  });
}
