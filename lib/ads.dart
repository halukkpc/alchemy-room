import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Reklam arayüzü; testlerde ve web'de reklamsız sürümü kullanılır.
///
/// Ne zaman gösterileceğine burası değil [GameState] karar verir; burası
/// yalnızca reklamları önceden yükler ve ister istemez gösterir.
abstract class Ads {
  /// Ödüllü reklam gösterilmeye hazır mı (yüklendi, rıza alındı).
  ValueListenable<bool> get rewardedReady;

  bool get interstitialReady;

  /// Gizlilik seçenekleri düğmesi gösterilmeli mi (AB'de rıza değiştirilebilmeli).
  ValueListenable<bool> get privacyOptionsRequired;

  /// Rızayı sorar (gerekiyorsa), SDK'yı başlatır ve reklamları yükler.
  /// Yeniden çağrılabilir: başlatılamadıysa (ör. ilk açılış çevrimdışıydı)
  /// yeniden dener, başladıysa yüklenmemiş reklamı hemen yeniden ister.
  Future<void> start();

  /// Ödüllü reklamı gösterir; oyuncu ödülü hak ettiyse true döner.
  Future<bool> showRewarded();

  /// Geçiş reklamı yüklüyse gösterir ve kapanınca biter; gösterilemediyse
  /// false döner.
  Future<bool> showInterstitial();

  Future<void> showPrivacyOptions();
}

class NoAds implements Ads {
  const NoAds();
  static final _no = ValueNotifier(false);
  @override
  ValueListenable<bool> get rewardedReady => _no;
  @override
  bool get interstitialReady => false;
  @override
  ValueListenable<bool> get privacyOptionsRequired => _no;
  @override
  Future<void> start() async {}
  @override
  Future<bool> showRewarded() async => false;
  @override
  Future<bool> showInterstitial() async => false;
  @override
  Future<void> showPrivacyOptions() async {}
}

/// AdMob reklam birimleri. Hata ayıklama sürümünde her zaman Google'ın test
/// birimleri kullanılır; gerçek birim boş kalırsa yayın sürümü reklamsızdır.
class AdUnits {
  const AdUnits({required this.rewarded, required this.interstitial});
  final String rewarded, interstitial;

  // AdMob'daki gerçek reklam birimleri.
  static const _androidRelease = AdUnits(
    rewarded: 'ca-app-pub-6930370096024747/2173719182',
    interstitial: 'ca-app-pub-6930370096024747/4799882521',
  );
  static const _iosRelease = AdUnits(
    rewarded: 'ca-app-pub-6930370096024747/3590653341',
    interstitial: 'ca-app-pub-6930370096024747/4731599762',
  );

  static const _androidTest = AdUnits(
    rewarded: 'ca-app-pub-3940256099942544/5224354917',
    interstitial: 'ca-app-pub-3940256099942544/1033173712',
  );
  static const _iosTest = AdUnits(
    rewarded: 'ca-app-pub-3940256099942544/1712485313',
    interstitial: 'ca-app-pub-3940256099942544/4411468910',
  );

  /// Bu platformun birimleri; reklam desteklenmiyorsa null.
  static AdUnits? forPlatform() {
    if (kIsWeb) return null;
    final units = switch (defaultTargetPlatform) {
      TargetPlatform.android => kReleaseMode ? _androidRelease : _androidTest,
      TargetPlatform.iOS => kReleaseMode ? _iosRelease : _iosTest,
      _ => null,
    };
    return units == null || units.rewarded.isEmpty ? null : units;
  }
}

class AdMobAds implements Ads {
  AdMobAds(
    this.units, {
    DateTime Function()? clock,
    this.consentWait = const Duration(seconds: 20),
  }) : _now = clock ?? DateTime.now;
  final AdUnits units;
  final DateTime Function() _now;

  /// Rıza bilgisinin güncellenmesi için en çok beklenen süre.
  final Duration consentWait;

  /// Yüklenen reklam bir saat sonra geçersizleşir (Google); biraz önce
  /// atılır ki oyuncu "Reklam izle"ye basınca boş dönmesin.
  static const lifetime = Duration(minutes: 55);

  @override
  final ValueNotifier<bool> rewardedReady = ValueNotifier(false);
  @override
  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(false);

  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  DateTime? _rewardedAt, _interstitialAt;
  bool _started = false;

  /// Rıza sorgusu sürüyor; ikinci bir [start] beklemeden döner.
  bool _starting = false;
  bool _rewardedLoading = false, _interstitialLoading = false;

  /// Yükleme başarısız olunca bir sonraki denemeye kadar beklenen süre;
  /// her hatada ikiye katlanır (çevrimdışıyken boşuna denemesin).
  Duration _rewardedRetry = _minRetry, _interstitialRetry = _minRetry;
  static const _minRetry = Duration(seconds: 15);
  static const _maxRetry = Duration(minutes: 10);

  @override
  bool get interstitialReady {
    _dropStale();
    return _interstitial != null;
  }

  bool _stale(DateTime? loadedAt) =>
      loadedAt != null && _now().difference(loadedAt) >= lifetime;

  /// Süresi dolan reklamları atar ve yenilerini ister.
  void _dropStale() {
    if (_rewarded != null && _stale(_rewardedAt)) {
      _rewarded!.dispose();
      _rewarded = null;
      rewardedReady.value = false;
      _loadRewarded();
    }
    if (_interstitial != null && _stale(_interstitialAt)) {
      _interstitial!.dispose();
      _interstitial = null;
      _loadInterstitial();
    }
  }

  @override
  Future<void> start() async {
    if (_started) {
      _dropStale();
      // Bağlantı geri gelmiş olabilir: geri çekilme süresini beklemeden dene.
      _loadRewarded();
      _loadInterstitial();
      return;
    }
    if (_starting) return;
    _starting = true;
    try {
      await _requestConsent();
    } finally {
      _starting = false;
    }
  }

  Future<void> _requestConsent() async {
    final updated = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (error) {
        // Güncelleme başarısızsa önceki oturumun rızası geçerli kalır.
        debugPrint('Rıza bilgisi alınamadı: ${error.message}');
        updated.complete(false);
      },
    );
    // Eklenti bazı hatalarda iki geri çağrıyı da yapmaz; ağ da cevap
    // vermeyebilir. Sonsuza kadar beklenmez: önceki rıza geçerli kalır,
    // bir sonraki [start] yeniden sorar. Form adımı oyuncuyu bekler, ona
    // süre konmaz.
    final ok = await updated.future.timeout(
      consentWait,
      onTimeout: () {
        debugPrint('Rıza bilgisi zamanında gelmedi.');
        return false;
      },
    );
    if (ok) {
      final shown = Completer<void>();
      ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('Rıza formu: ${error.message}');
        shown.complete();
      });
      await shown.future;
    }
    privacyOptionsRequired.value =
        await ConsentInformation.instance
            .getPrivacyOptionsRequirementStatus() ==
        PrivacyOptionsRequirementStatus.required;
    if (await ConsentInformation.instance.canRequestAds()) await _begin();
  }

  Future<void> _begin() async {
    if (_started) return;
    _started = true;
    try {
      await MobileAds.instance.initialize();
    } catch (e) {
      // Başlamadı sayılır: bir sonraki [start] yeniden dener.
      _started = false;
      rethrow;
    }
    _loadRewarded();
    _loadInterstitial();
  }

  void _loadRewarded() {
    if (_rewarded != null || _rewardedLoading) return;
    _rewardedLoading = true;
    RewardedAd.load(
      adUnitId: units.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedLoading = false;
          _rewarded = ad;
          _rewardedAt = _now();
          _rewardedRetry = _minRetry;
          rewardedReady.value = true;
        },
        onAdFailedToLoad: (error) {
          _rewardedLoading = false;
          debugPrint('Ödüllü reklam yüklenemedi: ${error.message}');
          Timer(_rewardedRetry, _loadRewarded);
          _rewardedRetry = _backoff(_rewardedRetry);
        },
      ),
    );
  }

  void _loadInterstitial() {
    if (_interstitial != null || _interstitialLoading) return;
    _interstitialLoading = true;
    InterstitialAd.load(
      adUnitId: units.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialLoading = false;
          _interstitial = ad;
          _interstitialAt = _now();
          _interstitialRetry = _minRetry;
        },
        onAdFailedToLoad: (error) {
          _interstitialLoading = false;
          debugPrint('Geçiş reklamı yüklenemedi: ${error.message}');
          Timer(_interstitialRetry, _loadInterstitial);
          _interstitialRetry = _backoff(_interstitialRetry);
        },
      ),
    );
  }

  static Duration _backoff(Duration d) => d * 2 > _maxRetry ? _maxRetry : d * 2;

  @override
  Future<bool> showRewarded() {
    _dropStale();
    final ad = _rewarded;
    if (ad == null) return Future.value(false);
    _rewarded = null;
    rewardedReady.value = false;
    final done = Completer<bool>();
    var earned = false;
    void finish() {
      ad.dispose();
      _loadRewarded();
      if (!done.isCompleted) done.complete(earned);
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Ödüllü reklam gösterilemedi: ${error.message}');
        finish();
      },
    );
    // Gösterim platformda hata verirse SDK geri çağırmayabilir: sonuç yine
    // gelsin, sıradaki reklam yüklensin.
    ad.show(onUserEarnedReward: (_, _) => earned = true).catchError((Object e) {
      debugPrint('Ödüllü reklam gösterilemedi: $e');
      finish();
    });
    return done.future;
  }

  @override
  Future<bool> showInterstitial() {
    _dropStale();
    final ad = _interstitial;
    if (ad == null) return Future.value(false);
    _interstitial = null;
    final done = Completer<bool>();
    void finish(bool shown) {
      ad.dispose();
      _loadInterstitial();
      if (!done.isCompleted) done.complete(shown);
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => finish(true),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Geçiş reklamı gösterilemedi: ${error.message}');
        finish(false);
      },
    );
    ad.show().catchError((Object e) {
      debugPrint('Geçiş reklamı gösterilemedi: $e');
      finish(false);
    });
    return done.future;
  }

  @override
  Future<void> showPrivacyOptions() async {
    // Ayarlar ekranı bunu beklemeden çağırır: hata yukarı çıkmaz.
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Gizlilik seçenekleri: ${error.message}');
      });
    } catch (e) {
      debugPrint('Gizlilik seçenekleri açılamadı: $e');
    }
    // Oyuncu rıza verdiyse reklamlar artık başlayabilir.
    try {
      if (await ConsentInformation.instance.canRequestAds()) await _begin();
    } catch (e) {
      debugPrint('Reklamlar başlatılamadı: $e');
    }
  }
}
