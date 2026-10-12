import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// Tek seferlik "reklamsız" satın alması. Testlerde ve
/// web'de mağazasız sürümü kullanılır.
abstract class Store {
  /// Mağazanın yerel fiyat metni (ör. "₺89,99"); bilinmiyorsa null ve
  /// satın alma düğmesi gizlenir.
  ValueListenable<String?> get price;

  /// Satın alma sürüyor (mağaza penceresi açık ya da onay bekleniyor).
  ValueListenable<bool> get busy;

  /// Mağazayı dinlemeye başlar. Ürün satın alınınca ya da geri yüklenince
  /// [onOwned] çağrılır (her açılışta tekrar gelebilir).
  Future<void> start(VoidCallback onOwned);

  Future<void> buy();

  /// Önceki satın almayı geri getirir (yeni telefon, yeniden kurulum).
  Future<void> restore();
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
  Future<void> start(VoidCallback onOwned) async {}
  @override
  Future<void> buy() async {}
  @override
  Future<void> restore() async {}
}

class AppStore implements Store {
  /// Play Console ve App Store Connect'te açılan tüketilmeyen ürünün kimliği.
  static const productId = 'remove_ads';

  final _iap = InAppPurchase.instance;
  @override
  final ValueNotifier<String?> price = ValueNotifier(null);
  @override
  final ValueNotifier<bool> busy = ValueNotifier(false);

  ProductDetails? _product;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  late VoidCallback _onOwned;

  @override
  Future<void> start(VoidCallback onOwned) async {
    _onOwned = onOwned;
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) {
        debugPrint('Satın alma akışı: $e');
        busy.value = false;
      },
    );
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
          busy.value = true;
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          busy.value = false;
          // Hangi ürün olduğu bilinmeyen sonuç hak vermez.
          if (ours) _onOwned();
        case PurchaseStatus.error || PurchaseStatus.canceled:
          busy.value = false;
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
    if (product == null || busy.value) return;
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
  Future<void> restore() async {
    try {
      await _iap.restorePurchases();
    } catch (e) {
      debugPrint('Geri yükleme: $e');
    }
  }

  void dispose() => _sub?.cancel();
}
