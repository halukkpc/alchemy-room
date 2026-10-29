# Alchemy Room – QA Raporu

Tarih: 2026-10-28 · Branch: `qa/stress-test` · Sürüm: 1.0.0+2 (tarif kitabı 0.9.0)
Kapsam: 7 aşama (tarif grafı, özellik/fuzz, kayıt saldırısı, arayüz stresi, performans, yaşam döngüsü, kod denetimi) + Galaxy S23 üzerinde cihaz ölçümleri.

> **Güncelleme (2026-10-28, düzeltmelerden sonra):** 22 bulgudan 18'i düzeltildi, B21 kısmen; B9 ve B16 gerekçesiyle bırakıldı, B13 cihazda tekrarlanmadığı için kapandı. Her düzeltme ayrı commit, ardından tam test paketi. Paket **364 test, hepsi geçiyor** (QA öncesi 195 + QA 169). Açık kalanlar ve gerekçeleri en altta, "Düzeltmeler" bölümünde. B17 ve B14 düzeltmeleri cihazda doğrulandı (qa/cihaz_olcumleri.md).

**Kritik bulgu yok.** Oyunun çekirdeği sağlam: hiçbir durumda kilitlenme yok (matematiksel olarak kanıtlandı), 5 milyon rastgele hamlede hiçbir değişmez bozulmadı, kayıt atomik ve bozuk kayıtların neredeyse hepsinde çökme yok. Bulguların ağırlığı reklam/ipucu akışında, kayıt sağlamlığının kenarlarında ve küçük ekranlarda.

---

## Yayından önce mutlaka düzeltilmesi gerekenler (hepsi düzeltildi)

| # | Başlık | Önem | Zorluk |
|---|---|---|---|
| [B17](#b17) | Çevrimdışı ilk açılışta reklamlar oturum boyunca başlamıyor; hakkı biten oyuncu ipucu alamıyor (cihazda doğrulandı) | Yüksek | Kolay |
| [B1/B2](#b1-b2) | Alınan ipucu kaydedilmiyor: yeniden açılışta aynı ipucu için yine hak harcanıyor / yine reklam izleniyor | Yüksek | Kolay |
| [B8](#b8) | Kayıtta sürüm alanı yok; ancak ilk sürümde eklenirse ileride işe yarar | Yüksek | Kolay |
| [B5](#b5) | `GameState.create()` içindeki herhangi bir hata uygulamayı açılışta kalıcı olarak kilitliyor | Yüksek | Çok kolay |

Yayından önce **önerilen** (karar senin):

| # | Başlık | Önem | Zorluk |
|---|---|---|---|
| [B21](#b21) | Hata raporlama yok; sahadaki hatalar görünmeyecek | Orta | Kolay (ürün/gizlilik kararı) |
| [B10](#b10) | 280 dp genişlikte (katlanabilir kapak ekranı) kutlamada evre sırası taşıyor | Orta | Kolay |
| [B4](#b4) | Okunamayan kayıt sessizce eziliyor, yedeklenmiyor | Orta | Kolay–orta |
| [B14](#b14) | 50+ parçada sürüklerken kare kaçıyor (amiral gemisinde bile) | Orta | Orta |

---

## Bütün bulgular

Önem: **Kritik** (çökme/veri kaybı, sık) · **Yüksek** (oyuncuyu doğrudan etkiler, gerçekçi) · **Orta** (belirli koşullarda etkiler) · **Düşük** (nadir, kozmetik ya da bakım).

| # | Aşama | Başlık | Önem | Zorluk | Durum |
|---|---|---|---|---|---|
| B17 | 6 | Çevrimdışı ilk açılışta reklamlar başlamıyor | Yüksek | Kolay | Düzeltildi (80c231a), cihazda doğrulandı |
| B1 | 2 | Gösterilen ipucu kaydedilmiyor, yeniden hak harcanıyor | Yüksek | Kolay | Düzeltildi (c42dea2) |
| B2 | 2 | Reklamla alınan ipucu için yeniden reklam (B1'in sonucu) | Yüksek | (B1 ile) | Düzeltildi (c42dea2) |
| B8 | 3 | Kayıtta sürüm yok; eski sürüm yeni kaydı ezer | Yüksek | Kolay | Düzeltildi (30aabf6) |
| B5 | 3, 7 | Açılışta herhangi bir hata uygulamayı kilitler | Yüksek | Çok kolay | Düzeltildi (4ffc677) |
| B21 | 7 | Global hata yakalayıcı / hata raporlama yok | Orta | Kolay | Kısmen (ec8ac89): yakalayıcı var; servis kararı sende |
| B10 | 4 | 280 dp genişlikte taşmalar | Orta | Kolay | Düzeltildi (b82bfff) |
| B4 | 3 | Bozuk kayıt sessizce eziliyor | Orta | Kolay–orta | Düzeltildi (c89e930) |
| B14 | 5 | Sürüklerken bütün parçalar yeniden kuruluyor | Orta | Orta | Düzeltildi (551603b), cihazda doğrulandı |
| B19 | 6 | Reklam/mağaza hataları yakalanmıyor | Düşük | Kolay | Düzeltildi (8a78fdc) |
| B18 | 6 | Saat geri alınınca geçiş reklamı susuyor | Düşük | Kolay | Düzeltildi (116e4e3) |
| B7 | 3 | Disk doluyken yazma hatası okunmuyor | Düşük | Kolay | Düzeltildi (11bf178) |
| B6 | 3 | Yazma istisnası yakalanmıyor | Düşük | Çok kolay | Düzeltildi (11bf178) |
| B3 | 2 | `combine` girdilerin bulunmuş olduğunu denetlemiyor | Düşük | Çok kolay | Düzeltildi (964e87e) |
| B9 | 3 | Elle düzenlenen kayıtla reklamsız açılabiliyor | Düşük | Orta | Değiştirilmedi (gerekçe en altta) |
| B11 | 4 | 240×320 dp'de taşmalar (Android en küçüğünün altı) | Düşük | Orta | Düzeltildi (a8b3789) |
| B12 | 4 | Sonuç parçası yeni bırakılan parçanın üstünde beliriyor | Düşük | Kolay | Düzeltildi (82824a1) |
| B15 | 5 | Emoji önbelleğinden çıkan görüntü dispose edilmiyor | Düşük | Çok kolay | Düzeltildi (7bc97d7) |
| B16 | 5 | Ansiklopedi ilk kareden önce yükleniyor | Düşük | Kolay | Değiştirilmedi (gerekçe en altta) |
| B20 | 7 | `Lore.load` hatayı kaydetmeden yutuyor | Düşük | Çok kolay | Düzeltildi (ec8ac89) |
| B22 | 7 | Oynanışı etkileyen adsız sayılar | Düşük | Çok kolay | Düzeltildi (bee87a2) |
| B13 | 5 | Uzun oturumda bellek büyümesi | — | — | **Kapandı**: cihazda yok, test motoruna özgü |
| D1–D4 | 1 | Tasarım notları (çıkmaz öğeler, Taş sonrası içerik…) | Düşük | — | Karar senin |

---

### <a id="b17"></a>B17 – Çevrimdışı ilk açılışta reklamlar oturum boyunca başlamıyor
- **Önem:** Yüksek · **Zorluk:** Kolay
- **Tekrar (cihazda yapıldı, qa/cihaz_olcumleri.md):** Temiz kurulum → uçak modu → uygulamayı aç → günlükte `Rıza bilgisi alınamadı` → uçak modunu kapat → 75 sn bekle: reklam SDK'sından hiç kayıt yok → arka plana al/öne getir: yine yok → uygulamayı kapatıp aç: reklamlar başlıyor.
- **Beklenen:** Bağlantı gelince reklamlar yüklenmeli; hakkı biten oyuncu ipucu reklamı izleyebilmeli.
- **Gerçek:** `AdMobAds.start()` yalnızca açılışta bir kez çağrılıyor (`main.dart:27` → `ads.dart:107–127`). Rıza bilgisi alınamayınca `canRequestAds()` false, `_begin()` hiç çağrılmıyor; sonradan yeniden denenmiyor. İpucu penceresi oturum boyunca "bekle" der.
- **Önerilen çözüm:** `_started` false ise `start()`'ı uygulama öne gelince (`resumed`) ve ipucu penceresi açılınca yeniden çağır (yeniden girişe karşı bir bayrakla).

### <a id="b1-b2"></a>B1 / B2 – Alınan ipucu yeniden açılışta kayboluyor
- **Önem:** Yüksek · **Zorluk:** Kolay
- **Tekrar:** `test/qa/property_test.dart` P4b, P4c. Yeni oyun → ipucu al (hak 3→2) → uygulamayı kapat/aç → ipucuna bas → hak 2→1, aynı ipucu. Hakkı bitmişse reklam izle → kapat/aç → aynı ipucu için yine reklam.
- **Beklenen:** Gösterilmiş ama çözülmemiş ipucu, `useHint`'in kendi sözleşmesindeki gibi, yeniden ücretsiz gösterilmeli.
- **Gerçek:** `_activeHintKey` `_save()`'e yazılmıyor.
- **Önerilen çözüm:** `hints` altına `active` alanı; `_restore`'da sonuç hâlâ bulunmamış ve girdiler eldeyse geri yükle.

### <a id="b8"></a>B8 – Kayıtta sürüm alanı yok
- **Önem:** Yüksek (şimdi ucuz, sonra imkânsız) · **Zorluk:** Kolay
- **Tekrar:** `test/qa/save_attack_test.dart` "sürüm" grubu. `{"v":2,"data":{…}}` ya da `found`→`items` adı değişmiş kayıt → yeni oyun açılıyor, ilk hamlede eski kayıt eziliyor.
- **Beklenen:** Uygulama tanımadığı (daha yeni) bir kaydı ezmemeli.
- **Gerçek:** Kayıtta sürüm yok; tanınmayan biçim yeni oyun sayılıp üzerine yazılıyor. Android otomatik yedekleme açık olduğu için yeni telefona/eski sürüme geri yüklemede gerçekleşebilir.
- **Önerilen çözüm:** 1.0'dan itibaren `"v":1` yaz; okurken `v` bilinenden büyükse kaydı ezme (salt okunur aç ya da uyar). Bu kural ilk yayında olmalı ki sonraki sürümlerde işe yarasın.

### <a id="b5"></a>B5 – Açılıştaki bir hata uygulamayı kalıcı olarak kilitliyor
- **Önem:** Yüksek (etki kritik, olasılık düşük) · **Zorluk:** Çok kolay
- **Tekrar:** `save_attack_test.dart` "depoda yanlış tipte değer": `simya.adFree` = `"true"` (metin) → `GameState(...)` → `type 'String' is not a subtype of type 'bool?'`.
- **Beklenen:** Uygulama açılmalı; bozuk değer varsayılana dönmeli.
- **Gerçek:** `_restore`'daki `getBool(_adFreeKey)` korumasız. Daha genel olarak `main()` `await GameState.create()`'i korumasız bekliyor: içindeki herhangi bir hata `runApp`'i engeller, uygulama veriler silinene kadar her açılışta takılı kalır.
- **Önerilen çözüm:** `_pick<bool>(_prefs.get(_adFreeKey))`; `main()`'de `create()` hatasında boş kayıtla açılış (ve hatayı kaydet).

### <a id="b21"></a>B21 – Hata raporlama yok
- **Önem:** Orta · **Zorluk:** Kolay (ürün ve gizlilik kararı)
- **Gerçek:** `FlutterError.onError` / `PlatformDispatcher.onError` ayarlı değil. Dart hataları uygulamayı çökertmediği için Play Console'a da düşmez; yayından sonra sahadaki hatalar görünmez.
- **Önerilen çözüm:** Firebase Crashlytics (ya da benzeri). Eklenirse Play veri güvenliği ve App Store gizlilik formları güncellenmeli ("teşhis" verisi zaten AdMob için beyan edildi).

### <a id="b10"></a>B10 – 280 dp genişlikte taşmalar
- **Önem:** Orta · **Zorluk:** Kolay
- **Tekrar:** `flutter test test/qa/ui_stress_test.dart --plain-name "Galaxy Z Fold"` (20 test, her dil × yazı ×1.0/×2.0).
- **Gerçek:** `lib/widgets/opus.dart:47` beş evre sırası Sarartma ve Taş kutlamasında 18 px taşıyor (her dil). ×1.3 yazıda ayrıca `settings_screen.dart:296` 12 px, `discovery_screen.dart:354` 1.6 px, Rusça `start_screen.dart:542` 20 px.
- **Beklenen:** Taşma yok (320×568'de hiç yok).
- **Önerilen çözüm:** Evre sırasını genişliğe göre küçült (`FittedBox` ya da durak çapı); ayar satırı başlığını `Flexible` yap.

### <a id="b4"></a>B4 – Okunamayan kayıt sessizce eziliyor
- **Önem:** Orta · **Zorluk:** Kolay–orta
- **Tekrar:** `save_attack_test.dart` "silinmeden saklanır": gerçek kaydın ilk yarısı → aç → bir birleştirme → eski metin depoda yok. 2158 kesim noktasının hepsinde ilerlemenin tamamı gidiyor.
- **Beklenen:** Kurtarılabilen kurtarılmalı, kurtarılamıyorsa oyuncu bilgilendirilmeli ve bozuk kayıt saklanmalı.
- **Gerçek:** Yeni oyun açılıyor, oyuncuya bir şey söylenmiyor, ilk hamlede eski kayıt eziliyor. (Platform yazmaları atomik olduğu için kendiliğinden bozulma olasılığı düşük.)
- **Önerilen çözüm:** Okunamayan metni `simya.v1.bozuk`'a taşı; `"found":[` içindeki tam kimlikleri kurtar; ilk ekranda kısa bir not.

### <a id="b14"></a>B14 – Sürüklerken bütün parçalar yeniden kuruluyor
- **Önem:** Orta · **Zorluk:** Orta
- **Tekrar:** `flutter drive --profile --no-dds -d <cihaz> --driver=test_driver/perf_driver.dart --target=integration_test/device_perf_test.dart`.
- **Gerçek (Galaxy S23):** 2 parça: kare kurulumu %90'da 4,8 ms, 3 sn'de 255 kare. 50 parça: 17,5 ms, 21 kare bütçeyi aştı, 112 kare. 100 parça: 23,1 ms, 87 kare. Test ortamında parça başına ≈17 widget yeniden kuruluyor (100 parçada kare başına 1707).
- **Beklenen:** Sürüklenen tek parça kare başına yeniden çizilmeli.
- **Önerilen çözüm:** Sürüklenen parçayı kendi `ValueNotifier`'lı ayrı katmanda çiz; duran parçaların widget'larını önbelleğe al. Tipik oyuncu tezgâhta az parça tuttuğu için acil değil.

### B19 – Reklam/mağaza hataları yakalanmıyor
- **Önem:** Düşük (gerçek SDK sonuçları geri çağrıyla bildiriyor) · **Zorluk:** Kolay
- **Tekrar:** `test/qa/lifecycle_test.dart` "çevrimdışı ve hizmet hataları" (3 test).
- **Gerçek:** `startServices` (Future.wait, beklenmeden çağrılıyor), `adBreak` (hata fırlatırsa `_lastAd` geri alınmıyor, 5 dk reklam yok), ipucu reklamı (`craft_screen` `_onHint`) yakalanmamış hata üretiyor. İpucu ekranı takılmıyor; bağlantı gelince yeniden deneme çalışıyor.
- **Önerilen çözüm:** Üç noktada `try/catch` + kayıt; `adBreak`'te hata durumunda `_lastAd = previous`.

### B18 – Saat geri alınınca geçiş reklamı susuyor
- **Önem:** Düşük (yalnızca gelir) · **Zorluk:** Kolay
- **Tekrar:** `lifecycle_test.dart` "saat 1 gün geri": 31 keşif, 4 dk, reklam → saat −1 gün → 6 dk oyna → `interstitialDue` false.
- **Önerilen çözüm:** Reklam aralığı ve oturum süresi için `Stopwatch` (monoton saat).

### B7 – Disk doluyken yazma hatası okunmuyor
- **Önem:** Düşük · **Zorluk:** Kolay
- **Tekrar:** `save_attack_test.dart` "disk dolu".
- **Gerçek:** `setString` `false` dönüyor, okunmuyor; o sırada uygulama ölürse diskin dolduğu andan sonraki keşifler gider. Yer açılınca sonraki kayıt her şeyi geri yazar.
- **Önerilen çözüm:** Sonuç `false` ise bir kez kısa bir not göster.

### B6 – Yazma istisnası yakalanmıyor
- **Önem:** Düşük · **Zorluk:** Çok kolay
- **Tekrar:** `save_attack_test.dart` "yazma istisna fırlatır" → 1 yakalanmamış asenkron hata (`_save` yazmayı beklemiyor).
- **Önerilen çözüm:** `_prefs.setString(...).catchError(...)`.

### B3 – `combine` sahipliği denetlemiyor
- **Önem:** Düşük (bugün arayüzden tetiklenemiyor) · **Zorluk:** Çok kolay
- **Tekrar:** `property_test.dart` P2b: yeni oyunda `combine('philosopher_stone','water')` → `'elixir'`.
- **Önerilen çözüm:** `combine`/`lockedUntil`'de `has(a) && has(b)`.

### B9 – Elle düzenlenen kayıt
- **Önem:** Düşük · **Zorluk:** Orta
- **Gerçek:** Bütün öğeler elle açılabiliyor (**kararın: serbest kalsın**). `simya.adFree` elle `true` yapılınca reklamlar kalkıyor; mağazaya sorulmuyor (yalnızca root ya da yedek oynamasıyla).
- **Önerilen çözüm:** Açılışta mağazadan sahiplik sorgula (Android `queryPurchases`, iOS StoreKit 2 `Transaction.currentEntitlements`); mağaza yanıt verir ve `remove_ads` yoksa yerel değeri kaldır; mağazaya ulaşılamazsa (çevrimdışı) yerel değeri koru ki gerçek alıcı reklam görmesin.

### B11 – 240×320 dp'de taşmalar
- **Önem:** Düşük (Android'in desteklediği en küçük ekran 320 dp) · **Zorluk:** Orta
- **Tekrar:** `ui_stress_test.dart` "çok küçük telefon" (20) ve "240×320 ×1.3" (10).
- **Gerçek:** Ayarlar, madde sayfası, tezgâh başlığı, kutlama, evre sırası, reklamsız önerisi taşıyor.

### B12 – Sonuç parçası üst üste biniyor
- **Önem:** Düşük · **Zorluk:** Kolay
- **Tekrar:** `ui_stress_test.dart` "sonuç belirmeden": birleşmeden sonraki 120 ms içinde aynı yere başka parça bırak → sonuç 27 px yakınında beliriyor.
- **Önerilen çözüm:** `_spawn(res, _freeSpot(mid))`.

### B15, B16, B20, B22 – Küçük kod notları
- **B15:** `emoji_text.dart:62` önbellekten çıkan `ui.Image` dispose edilmiyor (cihazda bellek sorunu görülmedi). Çözüm: çıkarırken `image.dispose()` – önce ekranda kullanan olmadığından emin ol.
- **B16:** 990 KB'lık ansiklopedi `GameState.create()` içinde, ilk kareden önce yükleniyor. Cihazda ilk kare 255 ms, kabul edilebilir. Çözüm: ansiklopedi ilk açıldığında yükle.
- **B20:** `models.dart:205` `Lore.load` hatayı hiç kaydetmeden yutuyor. Çözüm: `debugPrint`.
- **B22:** Birleşme mesafesi (`pieceSize * .75`), 120/720/240 ms, 9999 adsız. Çözüm: adlandırılmış sabitler.

### Tasarım notları (D1–D4)
- **D1:** 32 öğe hiçbir tarife girmiyor (Hayat İksiri, Saat, Astronot…).
- **D2:** Taş'tan sonra açılan içerik yok; her öğe Taş'tan önce bulunabiliyor.
- **D3:** Zamanla açılan evreler (Kararma…) ipucu olarak hiç önerilmiyor.
- **D4:** Geç oyunda (366. keşif) tek yapılabilir tarife inilebiliyor.

---

## Sorunsuz çıkanlar (kanıtıyla)

- **Tarif evreni:** 383 öğe, 1718 tarif; yinelenen/bilinmeyen kimlik, çakışan çift, A+B≠B+A, kendine dönen tarif yok. Kilitlenme olmadığı kanıtlandı (en küçük sabit nokta = bütün öğeler). Taş'a en kısa yol 51 keşif (kesin), en uzun 379. N×N: `qa/combinations.csv`.
- **Özellikler:** 50 seed × 100.000 hamle (5 milyon) maymunda keşif hiç azalmadı, her keşif kurallara uydu, evre 0–5'te kaldı ve geri gitmedi, kaydet→yükle birebir.
- **Kayıt:** 45 bozuk kayıt durumunda bir istisna (B5) dışında çökme yok; alan bazında kurtarma çalışıyor. Yazma atomik (Android `commit()` seri kuyruk + `.bak`, iOS NSUserDefaults); geçici dosya + rename gerekmiyor.
- **Arayüz:** İki parmak, kutlama altında sürükleme, birleşmenin ortasında arka plan, evre açılışı + geri tuşu seli, 260 parça, tabletler, 320×568 ×1.3 her dil: sorun yok. 18 golden görüntü `test/qa/goldens/`.
- **Performans ve bellek (cihaz):** Soğuk açılış ≈650 ms, ilk kare 255 ms. Ansiklopedi 100× aç/kapat sonrası bellek düz. Bütün controller/listener dispose ediliyor; leak_tracker temiz.
- **Yaşam döngüsü:** Taş kutlaması ve evre açılışı bir kez; sıfırlama satın almayı ve ayarları koruyor; Taş yeniden yapılabiliyor; saat ileri alma bir şey bozmuyor.
- **Kod:** `flutter analyze` temiz; 21 `!` kullanımının hepsi güvenli; `await` sonrası her yerde `mounted` denetimi var.

---

## Test paketi

| Dosya | Ne |
|---|---|
| test/qa/graph_test.dart | Aşama 1: graf, kilitlenme kanıtı, yollar, N×N CSV |
| test/qa/property_test.dart, monkey.dart, monkey_test.dart | Aşama 2: özellikler, seed'li maymun + kısaltma (`--dart-define=QA_SEEDS=50`) |
| test/qa/save_attack_test.dart | Aşama 3: bozuk kayıt, yazma hatası, yazma sırasında ölüm |
| test/qa/ui_stress_test.dart, golden_test.dart | Aşama 4: etkileşim, ekran boyutları × diller, goldenlar (Windows'ta üretildi) |
| test/qa/perf_test.dart, session_test.dart | Aşama 5: mikro ölçüm, yeniden kurulum sayımı, sızıntı, 1 saatlik oturum |
| test/qa/lifecycle_test.dart | Aşama 6: saat, çevrimdışı, oyun sonu, sıfırlama |
| integration_test/device_perf_test.dart + test_driver/perf_driver.dart | Cihaz: kare süreleri, bellek |

Ayrıntılı çıktılar `qa/` altında (`asama1_graf.md` … `asama7_kod_denetimi.md`, `cihaz_olcumleri.md`, `bulgular.md`). Testler bu dosyaları yalnızca `--dart-define=QA_REPORT=true` ile yazar; düz `flutter test` çalışma ağacını değiştirmez.

**Düzeltmelerden sonra (2026-10-28, `flutter test`): 364 test, hepsi geçiyor.**

Düzeltmelerden önceki çalıştırma: 350 test, 290 geçti, 60 düştü.
- Mevcut 195 test (QA öncesi): hepsi geçiyor.
- QA testleri: 155 testten 60'ı bilerek düşüyor ve hepsi bir bulguya karşılık geliyor:
  - ui_stress 50 → B10 (20), B11 (30)
  - lifecycle 4 → B18 (1), B19 (3)
  - save_attack 3 → B4, B5, B6
  - property 3 → B1, B2, B3

Düşen testlerin hepsi yukarıdaki bulgulardır; hiçbir test gevşetilmedi, hiçbir hata susturulmadı. Düzeltmeler yalnızca bu listeden seçtiğin sırayla, tek tek yapılacak ve her birinden sonra bütün paket yeniden çalıştırılacak.

---

## Düzeltmeler (2026-10-28)

Her bulgu ayrı commit; her commit'ten sonra bütün paket çalıştırıldı. Düzeltmeden önce düşen testler (60) şimdi geçiyor; yeni testler eklendi (B4, B8, B12, B14, B15, B17, B18, B20, B21).

| # | Commit | Ne yapıldı |
|---|---|---|
| B5 | 4ffc677 | `simya.adFree` bool değilse yok sayılır; PackageInfo hatasında sürüm boş kalır. |
| B1/B2 | c42dea2 | Gösterilen ipucu (`hints.active`) kayda yazılır, açılışta geçerliyse geri yüklenir; çözülünce temizlenir. |
| B8 | 30aabf6 | Kayıt `"v": 1` yazar; daha yeni sürümün kaydı salt okunur açılır, ezilmez, oyuncuya bir kez not (10 dil). |
| B17 | 80c231a | `Ads.start` yeniden çağrılabilir; uygulama öne gelince ve hakkı biten oyuncu ipucuna basınca yeniden denenir; başladıysa eksik reklam hemen yüklenir. |
| B4 | c89e930 | Okunamayan kayıt `simya.v1.bozuk`'a saklanır; yarım JSON'daki tam kimlikler kurtarılır; "n keşif kurtarıldı" / "kayıt okunamadı" notu (10 dil). |
| B6/B7 | 11bf178 | Yazma sonucu okunur; başarısızsa oturumda bir kez tezgâhta "depolama dolu olabilir" notu (10 dil). |
| B20/B21 | ec8ac89 | `installErrorHandlers()`: FlutterError ve PlatformDispatcher hataları günlüğe; `Lore.load` hatası yazılır. |
| B19 | 8a78fdc | `startServices`, geçiş ve ödüllü reklam hataları yakalanır; hata reklam aralığını başlatmaz. |
| B18 | 116e4e3 | Oturum ve reklam aralığı monoton saatle; arka plan süresi cihaz saati ile monoton saatin büyüğü. |
| B3 | 964e87e | `combine` iki öğenin de bulunmuş olmasını şart koşar. |
| B10 | b82bfff | Evre sırası, tarif satırı, kutlama notu, ana düğme dar ekranda küçülür; ayar satırının sağ öğesi en çok yarım satır. |
| B11 | a8b3789 | Reklamsız önerisi kaydırılabilir; tezgâh sayacı ve madde tarif satırı çok dar ekranda küçülür. |
| B12 | 82824a1 | Sonuç parçası boş yere konur. |
| B14 | 551603b | Tezgâh parça widget'larını durumlarıyla saklar: 100 parçada kare başına 1707 → 30 kurulum. |
| B15 | 7bc97d7 | Emoji önbelleğinden çıkan görüntü dispose edilir. |
| B22 | bee87a2 | Birleşme mesafesi, gecikmeler, sayaç sınırı adlı sabitler; silinen parça kaybolma geçişi (250 ms) bitince kaldırılır. |

### Değiştirilmeyenler ve gerekçesi
- **B9 (reklamsız mağazadan doğrulansın):** Yapılmadı. Yanlış bir "sahip değil" cevabı (mağaza gecikmesi, hesap değişimi, aile paylaşımı) **parasını ödemiş oyuncunun** reklamsızını silerdi; bunun riski, yalnızca root'lu cihazda yapılabilen hileden büyük. Yapılacaksa Play/App Store faturalandırmasıyla cihazda test edilerek ayrı bir iş olmalı.
- **B16 (ansiklopediyi geç yükle):** Yapılmadı. Cihazda ilk kare 255 ms, soğuk açılış ≈650 ms; kazanç birkaç on ms olur, ansiklopedinin boş açılma riski eklenirdi.
- **B21 (hata raporlama servisi):** Yakalayıcı kuruldu; Crashlytics gibi bir servis senin Firebase projeni ve mağaza gizlilik formlarının güncellenmesini gerektirir. Karar senin; eklenirse `installErrorHandlers()` içinden beslenir.
- **D1–D4:** Tasarım notları; oyun tasarımı kararı.

### Cihazda doğrulama (Galaxy S23, profil)
- **B17:** Uçak modunda temiz açılış → bağlantı geldi → uygulama arka plana alınıp öne getirildi (aynı süreç): 30 sn içinde reklam SDK'sı başladı (14 kayıt; düzeltmeden önce 0).
- **B14:** 100 parçada kare kurulumu %90'da 23,1 → 3,0 ms; bütçeyi aşan kare 15 → 0; 3 sn'de 87 → 258 kare.
