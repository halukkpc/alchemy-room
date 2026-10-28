# Bulgular (çalışma listesi; sonda QA_RAPORU.md'ye taşınacak)

| # | Aşama | Başlık | Önem | Test |
|---|---|---|---|---|
| B1 | 2 | Gösterilen ipucu kaydedilmiyor: yeniden açılışta aynı ipucu için tekrar hak harcanıyor | Orta | property_test P4b |
| B2 | 2 | Hakkı bitmiş oyuncu reklamla aldığı ipucu için açılıştan sonra yeniden reklam izliyor (B1'in sonucu) | Orta | property_test P4c |
| B3 | 2 | `GameState.combine` girdilerin bulunmuş olduğunu denetlemiyor (Taş yokken Taş+Su → İksir); bugün arayüzden tetiklenemiyor | Düşük | property_test P2b |
| B4 | 3 | Okunamayan kayıt ilk hamlede sessizce yeni oyunla eziliyor; yedek yok, oyuncuya söylenmiyor | Orta | save_attack "silinmeden saklanır" |
| B5 | 3 | `simya.adFree` bool değilse GameState kurucusu fırlatır → `runApp` hiç çağrılmaz, uygulama her açılışta takılır | Düşük (olasılık) / Kritik (etki) | save_attack "depoda yanlış tipte değer" |
| B6 | 3 | Yazma istisna fırlatırsa yakalanmamış asenkron hata (`_save` beklemiyor) | Düşük | save_attack "yazma istisna fırlatır" |
| B7 | 3 | Disk doluyken yazma `false` döner, okunmuyor; oyuncu bilmeden ilerleme kaybedebilir | Düşük | save_attack "disk dolu" (geçiyor; davranış raporlandı) |
| B8 | 3 | Kayıtta sürüm alanı yok: yeni biçimli kaydı eski sürüm (geri dönüş, yedekten geri yükleme) yeni oyun sanıp ezer | Orta | save_attack "sürüm" (raporlandı) |
| B9 | 3 | Elle düzenlenen kayıt denetlenmiyor: bütün öğeler / reklamsız açılabiliyor | Düşük (öğeler: kullanıcı kararıyla serbest) | save_attack "elle düzenlenmiş" |
| B10 | 4 | 280 dp genişlikte (Galaxy Z Fold 1 kapak ekranı) Sarartma ve Taş kutlamasında beş evre sırası 18 px taşıyor (her dil); ×1.3 yazıda ayarlar 12 px, tarif satırı 1.6 px, ru ana ekran düğmesi 20 px | Orta | ui_stress "Galaxy Z Fold kapak" |
| B11 | 4 | 240×320 dp (Android'in en küçük desteklediği 320 dp'nin altı): ayarlar, madde sayfası, tezgâh başlığı, kutlama, evre sırası, reklamsız önerisi taşıyor | Düşük | ui_stress "çok küçük telefon", "240×320 ×1.3" |
| B12 | 4 | Birleşmenin sonucu, 120 ms içinde aynı yere bırakılmış parçanın 27 px yakınında beliriyor (üst üste biniyor); `_spawn(res, _clamp(mid))` boş yer aramıyor | Düşük | ui_stress "sonuç belirmeden" (raporlandı) |
| B13 | 5 | Uzun oturumda bellek büyüyor (test ortamı): ansiklopediyi aç/kapat ≈4 MB, tezgâh ≈2 MB; 1 saatlik karışık oturum 284→1043 MB. Ağaç sabit, görüntü önbelleği sınırlı, leak_tracker temiz | Yok (cihazda tekrarlanmadı: 100× aç/kapat sonrası düz; test motoruna özgü) | session_test + qa/cihaz_olcumleri.md |
| B14 | 5 | Sürüklerken tezgâh her karede bütün parçaları yeniden kuruyor: parça başına ≈17 widget; 100 parçada kare başına 1707 kurulum. Cihazda (S23): 50 parçada %90 kare 17,5 ms, 100 parçada 23 ms; 3 sn'de 255 → 87 kare | Orta (cihazda doğrulandı) | perf_test "parça sayısıyla" |
| B15 | 5 | Emoji önbelleğinden çıkan `ui.Image` dispose edilmiyor; yerel bellek GC'ye bırakılıyor | Düşük | kod denetimi (emoji_text.dart:62) |
| B16 | 5 | 990 KB'lık ansiklopedi ilk kareden önce okunup ayrıştırılıyor (açılışı uzatır) | Düşük | perf_test "açılışın parçaları" |
| B17 | 6 | Çevrimdışı ilk açılışta rıza bilgisi alınamayınca reklamlar o oturum hiç başlamıyor (`AdMobAds.start` bir kez çağrılıyor, yeniden denenmiyor): hakkı biten oyuncu ipucu reklamını uygulamayı yeniden başlatana dek izleyemez | Orta (cihazda doğrulandı) | kod denetimi + qa/cihaz_olcumleri.md |
| B18 | 6 | Cihaz saati geri alınınca geçiş reklamı aralığı ve oturum süresi duvar saatiyle ölçüldüğü için reklamlar saat geri gelene dek (ör. 1 gün) hiç gösterilmiyor | Düşük (gelir) | lifecycle "saat 1 gün geri" |
| B19 | 6 | Reklam/mağaza hataları yakalanmıyor: `startServices` (Future.wait, beklenmeden çağrılıyor), `adBreak` (aralığı da başlatmış sayıyor), ipucu reklamı (`_onHint`) hata fırlatırsa yakalanmamış hata | Düşük (gerçek SDK geri çağrı kullanıyor, nadiren fırlatır) | lifecycle "çevrimdışı ve hizmet hataları" (3 test) |
| B20 | 7 | `Lore.load` hatayı hiç kaydetmeden yutuyor; ansiklopedi metinleri sessizce boş kalır | Düşük | asama7 §2 |
| B21 | 7 | Global hata yakalayıcı ve hata raporlama yok: yayından sonra Dart hataları hiçbir yerde görünmez | Orta | asama7 §2 |
| B22 | 7 | Oynanışı etkileyen adsız sayılar (birleşme mesafesi .75, 120/720/240 ms, 9999) | Düşük (bakım) | asama7 §5 |
| D1 | 1 | 32 öğe hiçbir tarife girmiyor (çıkmaz) | Düşük (tasarım) | graph_test |
| D2 | 1 | Taş'tan sonra açılan içerik yok | Düşük (tasarım) | graph_test |
| D3 | 1 | Zamanla açılan evreler (Kararma…) hiç ipucu olarak önerilmiyor | Düşük (tasarım) | graph_test |
| D4 | 1 | Geç oyunda (366. keşif) tek yapılabilir tarife inilebiliyor | Düşük | graph_test |

## B1/B2 ayrıntı
- Tekrar: yeni oyun → ipucu al (hak 3→2) → uygulamayı kapat/aç → ipucuna bas → hak 2→1 (aynı ipucu).
- Beklenen: çözülmemiş gösterilmiş ipucu ücretsiz kalır. Gerçek: `_activeHintKey` `_save`'e yazılmıyor.
- Öneri: `hints` altına `active` alanı ekle, `_restore`'da hâlâ geçerliyse (sonuç bulunmamış, girdiler elde) geri yükle. Zorluk: kolay.

## B3 ayrıntı
- Tekrar: `newGame()` → `combine('philosopher_stone','water')` → `'elixir'`.
- Öneri: `combine`/`lockedUntil` içinde `has(a) && has(b)` şartı. Zorluk: çok kolay.

## B4 ayrıntı
- Tekrar: `simya.v1` = gerçek kaydın ilk yarısı → aç → bir birleştirme → eski metin depoda yok. 2158 kesim noktasının hepsinde ilerlemenin tamamı gidiyor.
- Öneri: okunamayan kaydı `simya.v1.bozuk` anahtarına taşı, ilk ekranda kısa bir bilgi göster; kesik JSON'dan `"found":[` listesindeki tam kimlikleri düzenli ifadeyle kurtar. Zorluk: kolay–orta.

## B5 ayrıntı
- Tekrar: depoda `simya.adFree` = `"true"` (metin) → `GameState(...)` → `type 'String' is not a subtype of type 'bool?'`. `main()` içinde `GameState.create()` hata verirse `runApp` çağrılmaz; uygulama açılış ekranında kalır, veriler silinene kadar.
- Genel hali (Aşama 7): `main()` `GameState.create()`'i korumasız bekliyor; içindeki herhangi bir hata uygulamayı açılışta kilitler.
- Olasılık: yalnızca elle düzenleme / root. Öneri: `_pick<bool>(_prefs.get(_adFreeKey))`; ayrıca `create()` hatasında boş kayıtla açılış. Zorluk: çok kolay.

## B8 ayrıntı
- Tekrar: `{"v":2,"data":{…}}` ya da `found` → `items` adı değişmiş kayıt → yeni oyun, ilk hamlede üzerine yazılır.
- Öneri: 1.0'dan itibaren `"v":1` yaz; okurken `v` bilinenden büyükse kaydı ezme (salt okunur / uyarı). Bu kural yayınlanan ilk sürümde olmalı ki ileride işe yarasın. Zorluk: kolay.

## Atomik yazma
- Dart tarafı her seferinde tam kaydı tek anahtara yazar; yarım kayıt oluşmaz (test: 40 bekleyen yazmanın 23'ü inince açılan kayıt 23. anın tam hali).
- Android: shared_preferences_android 2.4.28 eski API'si `commit()` kullanır, seri arka plan TaskQueue'da; Android SharedPreferencesImpl dosyayı `.bak` yedek + yeniden adlandırma ile yazar → atomik. iOS: NSUserDefaults atomik. Geçici dosya + rename gerekmiyor; ölümde en fazla son birkaç keşif gider.

## B9 ayrıntı
- Öğeler: elle açılan öğeler kabul edilir (kullanıcı kararı, 2026-10-27: engellenmeyecek).
- Reklamsız: `simya.adFree` ya da kayıttaki `adFree` elle `true` yapılınca reklamlar kalkar; mağaza sorulmaz. `store.start` yalnızca hak verir, geri almaz.
- Önerilen çözüm: açılışta mağazadan satın alma geçmişi sorgulansın (Android `queryPurchases` / iOS `restorePurchases` sessiz); mağaza yanıt verir ve `remove_ads` sahipliği yoksa yerel `adFree` kaldırılsın. Mağazaya ulaşılamazsa (çevrimdışı) yerel değer korunsun ki gerçek alıcı reklam görmesin. Zorluk: orta (iOS'ta sessiz geri yükleme oturum açma istemi çıkarabilir; StoreKit 2 `Transaction.currentEntitlements` tercih edilmeli).

## B10 ayrıntı
- Tekrar: `flutter test test/qa/ui_stress_test.dart --plain-name "Galaxy Z Fold"`. Taşan yerler: `lib/widgets/opus.dart:47` (evre sırası, 18 px), `lib/screens/settings_screen.dart:296` (12 px, ×1.3), `lib/screens/discovery_screen.dart:354` (1.6 px, ×1.3), `lib/screens/start_screen.dart:542` (ru, 20 px, ×1.3).
- Öneri: evre sırasını `FittedBox`/`Wrap` ile ya da durak çapını genişliğe göre küçülterek sığdır; ayar satırında başlığı `Flexible` yap. Zorluk: kolay.

## Aşama 4'te sorunsuz çıkanlar
- İki parmak aynı karede aynı hedefe: yalnızca ilk parmak birleştirir.
- Kutlama açılırken süren sürükleme alttaki tezgâhta birleştirme yapmaz.
- Birleşmenin ortasında / sürüklerken arka plana alma: keşif kaydedilir, kutlama bir kez gelir, sürükleme kilitli kalmaz.
- Evre açan birleştirme (75. keşifte Kararma) + 40 kez geri tuşu: iki kutlama da açılıp kapanır, kuyruk boşalır.
- 120 ms dolmadan tezgâhtan çıkış: kutlama ana ekranda bir kez.
- 260 parça: çökme yok, parçalar ekranda, temizleme çalışır.
- 320×568 ×1.3, 10 dil: evre unvanları ve en uzun 5 ad kesilmiyor, taşmıyor. 1600×1000 / 1000×1600 tablet: taşma yok (oyun 480 genişliğe sıkışıyor).
- Goldenlar: test/qa/goldens/ (tr 375×812, de 320×568; 9'ar ekran). Renkli emoji test motorunda çizilmiyor.

## B13 ayrıntı (deneyler, test ortamı, 300 kez aç/kapat)
| Sayfa | RSS başı → sonu |
|---|---|
| Ansiklopedi | 188 → 1383 MB |
| Tezgâh | 190 → 810 MB |
| Ayarlar | 189 → 254 MB |
| 383 EmojiText / ItemGlyph / Medallion / gölgeli daire listesi | ≈188 → 240 MB |
| Tek `TextField` | 188 → 323 MB |
| Düz metin listesi (kontrol) | 188 → 242 MB |
| Hiç hamle yok, 1 saat kare çizimi | 217 → 222 MB |
- Emoji, madalyon ve gölge tek başına büyütmüyor. Ansiklopedi ve tezgâhın ortak yanı arama kutusu (`TextField`); sade bir TextField da test motorunda büyüyor. Yani kısmen test ortamı kaynaklı olabilir, ama ansiklopedideki 4 MB'ın tamamını açıklamıyor.
- Öneri: profil modunda cihazda DevTools Memory ile ansiklopediyi 50 kez aç/kapat, Dart yığını + yerel bellek izlenmeli. Doğrulanırsa kaynağı ikiye bölerek bul (liste, arama kutusu, madde sayfası).

## B14 ayrıntı
- Öneri: sürüklenen parçayı ayrı bir katmanda (kendi `ValueNotifier`'ıyla) çiz; duran parçaların widget'larını önbelleğe al ya da her parçayı `RepaintBoundary` ile sar. Önce cihazda 100 parçayla kare süresini ölç; 16 ms altındaysa gerek yok.

## Kod denetimi: dispose / dinleyici
- Bütün AnimationController'lar (craft, discovery ×3, orrery ×2, piece) ve CurvedAnimation'lar dispose ediliyor; ValueNotifier `_zone` dispose; AppLifecycleListener dispose; tezgâh Timer'ları dispose'da iptal, `_later` mounted denetliyor.
- Uygulama ömrü boyunca yaşayanlar (sorun değil): AdMobAds/Store ValueNotifier'ları, `Store._sub` (dispose hiç çağrılmıyor ama tek örnek), reklam yeniden deneme Timer'ları (üstel geri çekilme, üst sınırlı).
- leak_tracker (bütün ekran turu + 40 birleştirme, animasyonlar açık): sızıntı yok.

## B17 ayrıntı
- Akış: `main` → ilk kareden sonra `startServices` → `AdMobAds.start` → `requestConsentInfoUpdate` çevrimdışıyken hata geri çağrısı → `canRequestAds()` ilk kurulumda false → `_begin()` hiç çağrılmaz. Bağlantı gelince yeniden denenmez; `showPrivacyOptions` dışında `_begin`'e giden yol yok.
- Etki: ödüllü reklam hiç yüklenmez; ipucu penceresi "bekle" der ve oturum boyunca açılmaz. Geçiş reklamı da yok (gelir).
- Öneri: uygulama öne gelince (`resumed`) ve ipucu penceresi açılınca `_started` false ise `start()`'ı yeniden dene. Zorluk: kolay. Cihazda doğrulanmalı (uçak modunda ilk kurulum).

## B18 ayrıntı
- Tekrar: 31 keşif, 4 dk, reklam gösterildi → saat 1 gün geri → 6 dk oyna → `interstitialDue` false.
- Öneri: aralıkları `Stopwatch` (monoton saat) ile ölç; duvar saati yalnızca arka plan süresi için. Zorluk: kolay.

## Aşama 6'da sorunsuz çıkanlar
- Saat ileri alma: zamana bağlı ödül yok, durum bozulmuyor.
- Taş: kutlama bir kez, ana ekranda evre açılışı bir kez; sonrasında Altın/İksir için ipucu çalışıyor.
- Sıfırlama: Vazgeç korur; art arda iki kez sorunsuz; reklamsız ve ayarlar korunur; kayıt sıfırlanır; yeniden oynayınca Taş tekrar yapılır, evreler sırayla gelir. Bekleyen kutlama ve eski parça kalmaz.
- Güncelleme sonrası ilk açılış (eski alanlar, silinmiş öğeler, eklenen temel öğe, eksik evreler): mevcut testler kapsıyor (game_state_test "eski sürüm…", edge_state_test "eski kayıtta evreler eksikse…").
- Düşük depolama: Aşama 3 B7.

## Cihaz oturumu (2026-10-28) → qa/cihaz_olcumleri.md

Aşağıdaki liste yapıldı; güncelleme ve pm clear sonrası reklamsız dışında.

### Planlanan
- Temiz kurulum (Play dahili test) → ilk açılış süresi (`adb shell am start -W`), dil seçimi.
- Uçak modunda ilk kurulum → B17 doğrulaması; bağlantı gelince ipucu reklamı.
- Üstüne güncelleme (+2 → yeni derleme) → kayıt korunuyor mu.
- `pm clear` → reklamsız mağazadan geri geliyor mu (2026-10-13'te doğrulanmıştı; yeniden).
- Profil modu: 100 parçada kare süresi (B14), ansiklopedi 50× aç/kapat bellek (B13).
