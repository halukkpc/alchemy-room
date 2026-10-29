import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Tek seferlik "reklamsız" satın alması. Testlerde ve
/// web'de mağazasız sürümü kullanılır.
abstract class Store {
  /// Mağazanın yerel fiyat metni (ör. "₺89,99"); bilinmiyorsa null ve
  /// satın alma düğmesi gizlenir.
  ValueListenable<String?> get price;

  /// Satın alma ya da geri yükleme sürüyor (mağaza penceresi açık).
  ValueListenable<bool> get busy;

  /// Satın alma mağazanın onayını bekliyor (aile onayı, ertelenmiş ödeme).
  /// Sonuç saatler sonra gelebilir: bu sürede yeniden satın alınmaz ama
  /// geri yükleme yapılabilir.
  ValueListenable<bool> get pending;

  /// Mağazayı dinlemeye başlar. Ürün satın alınınca ya da geri yüklenince
  /// [onOwned] çağrılır (her açılışta tekrar gelebilir). Yeniden çağrılabilir:
  /// ürün bilgisi alınamadıysa (ör. ilk açılış çevrimdışıydı) yeniden dener.
  Future<void> start(VoidCallback onOwned);

  Future<void> buy();

  /// Önceki satın almayı geri getirir (yeni telefon, yeniden kurulum).
  /// Bulunan satın alma [start]'taki geri çağrıyla gelir; mağazaya
  /// ulaşılamadıysa false döner.
  Future<bool> restore();
}

class NoStore implements Store {
  const NoStore();
  static final _price = ValueNotifier<String?>(null);
  static final _busy = ValueNotifier(false);
  @override
  ValueListenable<String?> get price => _price;
  @override
  ValueListenable<bool> get busy => _busy;
  @override
  ValueListenable<bool> get pending => _busy;
  @override
  Future<void> start(VoidCallback onOwned) async {}
  @override
  Future<void> buy() async {}
  @override
  Future<bool> restore() async => false;
}

class AppStore implements Store {
  AppStore({this.restoreWait = const Duration(seconds: 5)});

  /// Play Console ve App Store Connect'te açılan tüketilmeyen ürünün kimliği.
  static const productId = 'remove_ads';

  /// Geri yüklemede bulunan satın almanın akıştan gelmesi için en çok
  /// beklenen süre; dolarsa "bulunamadı" denir.
  final Duration restoreWait;

  /// Süren geri yükleme; satın alma akıştan gelince tamamlanır.
  Completer<void>? _restoring;

  final _iap = InAppPurchase.instance;
  @override
  final ValueNotifier<String?> price = ValueNotifier(null);
  @override
  final ValueNotifier<bool> busy = ValueNotifier(false);
  @override
  final ValueNotifier<bool> pending = ValueNotifier(false);

  ProductDetails? _product;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  late VoidCallback _onOwned;

  /// Ürün sorgusu sürüyor; ikinci bir [start] beklemeden döner.
  bool _starting = false;

  @override
  Future<void> start(VoidCallback onOwned) async {
    _onOwned = onOwned;
    // Akış bir kez dinlenir; yeniden denemede her satın alma iki kez gelmesin.
    _sub ??= _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) {
        debugPrint('Satın alma akışı: $e');
        busy.value = false;
      },
    );
    if (_product != null || _starting) return;
    _starting = true;
    try {
      if (!await _iap.isAvailable()) return;
      final res = await _iap.queryProductDetails({productId});
      if (res.productDetails.isEmpty) {
        debugPrint('Ürün bulunamadı: ${res.notFoundIDs} ${res.error}');
        return;
      }
      _product = res.productDetails.first;
      price.value = _product!.price;
      // Android'de geri yükleme sessizdir: yeniden kurulumda hak kendiliğinden
      // döner. iOS'ta Apple hesabı parolası sorabileceği için yalnızca
      // oyuncu isteyince yapılır.
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _iap.restorePurchases();
      }
    } catch (e) {
      debugPrint('Mağaza başlatılamadı: $e');
    } finally {
      _starting = false;
    }
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final p in purchases) {
      // Android, satın alma listesi boş dönen sonuçları (iptal, "zaten
      // sahipsin", bağlantı hatası) ürün kimliği boş bir kayıtla bildirir;
      // bunlar o an süren satın almanın sonucudur.
      final ours = p.productID == productId;
      if (!ours && p.productID.isNotEmpty) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          // Mağaza penceresi kapandı; sonuç onaydan sonra akıştan gelir.
          busy.value = false;
          pending.value = true;
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          busy.value = false;
          pending.value = false;
          // Hangi ürün olduğu bilinmeyen sonuç hak vermez.
          if (ours) {
            _onOwned();
            if (_restoring case final r? when !r.isCompleted) r.complete();
          }
        case PurchaseStatus.error || PurchaseStatus.canceled:
          busy.value = false;
          pending.value = false;
          if (p.error != null) debugPrint('Satın alma: ${p.error}');
          // Açılıştaki sessiz geri yükleme kaçırdıysa hak burada döner.
          if (_alreadyOwned(p.error)) restore();
      }
      if (p.pendingCompletePurchase) _iap.completePurchase(p);
    }
  }

  /// Play Billing'in "ürün zaten satın alınmış" cevabı
  /// (`BillingResponse.itemAlreadyOwned`).
  static bool _alreadyOwned(IAPError? e) =>
      e?.message.contains('itemAlreadyOwned') ?? false;

  @override
  Future<void> buy() async {
    final product = _product;
    if (product == null || busy.value || pending.value) return;
    busy.value = true;
    try {
      // Sonuç satın alma akışından gelir; false ise pencere hiç açılmadı.
      final opened = await _iap.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      if (!opened) busy.value = false;
    } catch (e) {
      debugPrint('Satın alma başlatılamadı: $e');
      busy.value = false;
    }
  }

  @override
  Future<bool> restore() async {
    if (busy.value) return true;
    busy.value = true;
    final found = _restoring = Completer<void>();
    try {
      await _iap.restorePurchases();
      // Bulunan satın alma akıştan, çoğu zaman bu çağrı bittikten biraz
      // sonra gelir (özellikle iOS). Gelmezse oyuncunun satın alması yok;
      // en çok [restoreWait] beklenir.
      await found.future.timeout(restoreWait, onTimeout: () {});
      return true;
    } catch (e) {
      debugPrint('Geri yükleme: $e');
      return false;
    } finally {
      _restoring = null;
      busy.value = false;
    }
  }

  void dispose() => _sub?.cancel();
}
