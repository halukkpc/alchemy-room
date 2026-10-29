// AdMob reklamlarının başlatılması: rıza ve SDK platform kanalları sahte.
import 'dart:async';

import 'package:alchemy_room/ads.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'
    show InitializationStatus;
// Sahte kanallar eklentinin kendi kodlayıcılarıyla konuşmalı.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final ump = MethodChannel(
    'plugins.flutter.io/google_mobile_ads/ump',
    StandardMethodCodec(UserMessagingCodec()),
  );
  final sdk = MethodChannel(
    'plugins.flutter.io/google_mobile_ads',
    StandardMethodCodec(AdMessageCodec()),
  );

  late int inits;
  late bool initFails, showFails;
  late List<MethodCall> calls;
  setUp(() {
    inits = 0;
    initFails = true;
    showFails = false;
    calls = [];
    messenger.setMockMethodCallHandler(ump, (call) async {
      return switch (call.method) {
        'ConsentInformation#canRequestAds' => true,
        'ConsentInformation#getPrivacyOptionsRequirementStatus' => 0,
        _ => null,
      };
    });
    messenger.setMockMethodCallHandler(sdk, (call) async {
      calls.add(call);
      if (call.method == 'MobileAds#initialize') {
        inits++;
        if (initFails) {
          throw PlatformException(code: 'init', message: 'SDK başlamadı');
        }
        return InitializationStatus({});
      }
      if (call.method == 'showAdWithoutView' && showFails) {
        throw PlatformException(code: 'show', message: 'gösterilemedi');
      }
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(ump, null);
    messenger.setMockMethodCallHandler(sdk, null);
  });

  test(
    'SDK başlatılamazsa hata dışarı çıkar, sonraki start yeniden dener',
    () async {
      final ads = AdMobAds(const AdUnits(rewarded: 'r', interstitial: 'i'));
      await expectLater(ads.start(), throwsA(isA<PlatformException>()));
      await expectLater(ads.start(), throwsA(isA<PlatformException>()));
      expect(inits, 2, reason: 'başlamadı sayılmalı');
    },
  );

  test(
    'gizlilik formu açılamazsa hata yutulur, reklamlar yine başlar',
    () async {
      initFails = false;
      messenger.setMockMethodCallHandler(ump, (call) async {
        return switch (call.method) {
          'UserMessagingPlatform#showPrivacyOptionsForm' =>
            throw MissingPluginException(),
          'ConsentInformation#canRequestAds' => true,
          _ => null,
        };
      });
      final ads = AdMobAds(const AdUnits(rewarded: 'r', interstitial: 'i'));
      await ads.showPrivacyOptions();
      expect(inits, 1);
    },
  );

  test('gizlilik seçeneklerinden sonra başlatma hatası yutulur', () async {
    final ads = AdMobAds(const AdUnits(rewarded: 'r', interstitial: 'i'));
    await ads.showPrivacyOptions();
    expect(inits, 1);
  });

  /// SDK'dan "reklam yüklendi" bildirimi gelir.
  Future<void> loaded(int adId) async {
    await messenger.handlePlatformMessage(
      sdk.name,
      sdk.codec.encodeMethodCall(
        MethodCall('onAdEvent', {'adId': adId, 'eventName': 'onAdLoaded'}),
      ),
      (_) {},
    );
  }

  List<int> loads(String method) => [
    for (final c in calls)
      if (c.method == method) (c.arguments as Map)['adId'] as int,
  ];

  test('süresi dolan reklam gösterilmez, atılıp yenisi istenir', () async {
    initFails = false;
    var now = DateTime(2026, 10, 29, 12);
    final ads = AdMobAds(
      const AdUnits(rewarded: 'r', interstitial: 'i'),
      clock: () => now,
    );
    await ads.start();
    await pumpEventQueue();
    await loaded(loads('loadRewardedAd').single);
    await loaded(loads('loadInterstitialAd').single);
    expect(ads.rewardedReady.value, isTrue);
    expect(ads.interstitialReady, isTrue);

    now = now.add(AdMobAds.lifetime - const Duration(minutes: 1));
    expect(ads.interstitialReady, isTrue, reason: 'henüz taze');

    now = now.add(const Duration(minutes: 1));
    await ads.start(); // uygulama öne geldi
    expect(ads.rewardedReady.value, isFalse);
    expect(ads.interstitialReady, isFalse);
    expect(await ads.showRewarded(), isFalse);
    expect(await ads.showInterstitial(), isFalse);
    await pumpEventQueue();
    expect(loads('loadRewardedAd'), hasLength(2), reason: 'yenisi istendi');
    expect(loads('loadInterstitialAd'), hasLength(2));
    expect(calls.where((c) => c.method == 'disposeAd'), hasLength(2));
    expect(calls.where((c) => c.method == 'showAdWithoutView'), isEmpty);
  });

  test(
    'gösterim platformda hata verirse sonuç gelir, yenisi istenir',
    () async {
      initFails = false;
      showFails = true;
      final ads = AdMobAds(const AdUnits(rewarded: 'r', interstitial: 'i'));
      await ads.start();
      await pumpEventQueue();
      await loaded(loads('loadRewardedAd').single);
      await loaded(loads('loadInterstitialAd').single);

      expect(
        await ads.showRewarded().timeout(const Duration(seconds: 2)),
        isFalse,
      );
      expect(
        await ads.showInterstitial().timeout(const Duration(seconds: 2)),
        isFalse,
      );
      await pumpEventQueue();
      expect(loads('loadRewardedAd'), hasLength(2), reason: 'yenisi istendi');
      expect(loads('loadInterstitialAd'), hasLength(2));
    },
  );

  test(
    'rıza sorgusu hiç cevap vermezse beklenmez, sonra yeniden sorulur',
    () async {
      var asks = 0;
      messenger.setMockMethodCallHandler(ump, (call) async {
        return switch (call.method) {
          // İlk sorguya hiç cevap gelmez (ağ takıldı): iki geri çağrı da olmaz.
          'ConsentInformation#requestConsentInfoUpdate' =>
            ++asks == 1 ? await Completer<void>().future : null,
          'ConsentInformation#canRequestAds' => false,
          'ConsentInformation#getPrivacyOptionsRequirementStatus' => 0,
          _ => null,
        };
      });
      final ads = AdMobAds(
        const AdUnits(rewarded: 'r', interstitial: 'i'),
        consentWait: const Duration(milliseconds: 100),
      );
      await ads.start().timeout(const Duration(seconds: 2));
      await ads.start().timeout(const Duration(seconds: 2));
      expect(asks, 2, reason: 'takılı kalmadı, yeniden soruldu');
    },
  );
}
