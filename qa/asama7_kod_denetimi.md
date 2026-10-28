# Aşama 7 – Kod denetimi (2026-10-28)

Kapsam: `lib/` (l10n hariç). `flutter analyze` temiz.

## 1. Null olabilecek yerde `!` (21 kullanım)

| Yer | Değerlendirme |
|---|---|
| game_state.dart:115 `book.goal!` | Hemen önce `!= null` denetimi var. Güvenli. |
| game_state.dart:248, 328, 337; workbench.dart:352, 359, 524; encyclopedia_screen.dart:197; inventory_drawer.dart:97 `book.items[id]!` | Kimlikler tarif kitabından ya da yüklenirken süzülmüş kayıttan geliyor (`_restore` var olmayanları atıyor, `discover` bilinmeyeni reddediyor). Veri değişmezleri graph_test/data_test ile korunuyor. Güvenli. |
| game_state.dart:254 `autoUnlockAt!` | `autoUnlocks` yalnızca null olmayanları içeriyor. Güvenli. |
| start_screen.dart:61 `book.goal!` | recipes.json'da `goal` öğesi olmazsa ana ekran çöker; veri testleri bunu yakalıyor. Güvenli (veri değişmezi). |
| discovery_screen.dart:25 `nextCelebration()!` | `hasCelebrations` denetimi ile arasında `await` yok. Güvenli. |
| store.dart:74 `_product!` | Bir satır önce atanıyor. Güvenli. |
| main.dart:79 `child!` | MaterialApp `home` verdiği için hiç null olmaz. Güvenli. |
| discovery_screen.dart:121, 141; opus.dart:136; orrery.dart:451, 504 `Color.lerp(...)!` | İki girdi de null değil; sonuç null olamaz. Güvenli. |
| workbench.dart:467 `_notice!` | Yalnızca not gösterilirken kuruluyor. Güvenli. |

Diğer riskli erişimler: `as` dönüşümleri yalnızca paketle gelen JSON'u okurken (models.dart) ve `findRenderObject()` sonrası (craft_screen nullable, workbench `_box` yalnızca kurulu durumda). `.first` kullanımları boş olamayan listelerde. **Bulgu yok.**

## 2. Sessizce yutulan hatalar

| Yer | Durum |
|---|---|
| game_state.dart:496, 542 `_restore` | Yalnızca `debugPrint`; kayıt yedeklenmiyor, oyuncuya söylenmiyor → **B4** |
| models.dart:205 `Lore.load` `catch (_)` | **Hiç kayıt düşmüyor**; ansiklopedi metinleri sessizce boş kalır → **B20** |
| sfx.dart, store.dart, ads.dart | Her hata `debugPrint` ile yazılıyor; bilinçli ve yerinde. |
| store.dart:115 `_alreadyOwned` | Play hata mesajında `itemAlreadyOwned` metnini arıyor; mesaj biçimi değişirse sessiz geri yükleme kaçar (Android açılışta zaten geri yüklüyor). Düşük, not. |
| Global hata yakalayıcı yok | `FlutterError.onError` / `PlatformDispatcher.onError` ayarlı değil, hata raporlama (Crashlytics vb.) yok. Dart hataları uygulamayı çökertmediği için Play Console'a da düşmez: yayından sonra sahadaki hatalar görünmez → **B21** |
| main.dart:25 `await GameState.create()` | Korumasız: herhangi bir hata `runApp`'i engeller, uygulama açılışta takılır (B5'in genel hali) → **B5'e eklendi** |
| Yakalanmayan asenkron hatalar | `startServices`, `adBreak`, `_onHint` → **B19** |

## 3. `await` sonrası `mounted` denetimsiz `setState` / `context`

| Yer | Durum |
|---|---|
| craft_screen.dart `_onHint` (83–92) | Her `await`ten sonra `mounted` denetleniyor. |
| start_screen.dart 128–146, 179–183 | `context.mounted` denetleniyor. |
| discovery_screen.dart `showCelebrations` | Döngü `context.mounted` ile. |
| workbench.dart `_later` | Zamanlayıcı `mounted` denetliyor, dispose'da iptal. |
| orrery.dart 158–166 | `whenComplete` içinde `mounted` denetimi var. |
| start_screen.dart 243 | Kare sonrası geri çağrıda `mounted` var. |

**Bulgu yok.**

## 4. Yarış durumu yaratabilecek kayıt çağrıları

- `_save()` 10 yerden, beklenmeden çağrılıyor; her çağrı kaydın **tamamını** tek anahtara yazıyor. SharedPreferences bellekteki önbelleği eşzamanlı güncelliyor; Android eklentisi yazmaları seri bir kuyrukta `commit()` ile yapıyor (sıra korunuyor). Eski bir anlık görüntünün yenisinin üstüne yazılması mümkün değil.
- `grantAdFree`: önce `simya.adFree`, sonra ana kayıt; arada ölünürse yedek anahtar zaten yazılmış. Doğru sıra.
- `adBreak`: `await` sırasında `_lastAd` önceden yazılıyor ki ikinci bir mola reklam açmasın; gösterilemezse geri alınıyor (hata fırlatırsa alınmıyor → B19).
- Tek GameState örneği var; aynı anahtara ikinci yazıcı yok.
- Kaydedilmeyen durum: `_activeHintKey` (→ **B1/B2**), `misses`, `_lastAd`, `_sessionStart` (bilinçli).

Aşama 2'deki 5 milyon hamlelik maymun ve Aşama 3'teki "yazma sırasında ölüm" testi bunu doğruluyor. **Yeni bulgu yok.**

## 5. Sabit kodlanmış sayılar

Oyun kuralı sayıları `GameState`'te adlandırılmış (`startHints`, `hintEvery`, `nudgeAfter`, `adFreeDiscoveries`, `adSessionGrace`, `adGap`, `offerEvery`, `newSessionAfter`); eşikler veride (`auto_unlock_at`, `craft_min_found`). Adsız kalan ve oynanışı etkileyenler:

| Yer | Sayı | Anlamı |
|---|---|---|
| workbench.dart:307 | `pieceSize * .75` | Birleşme mesafesi (en önemli oynanış ayarı) |
| workbench.dart:365 | 120 ms | Sonucun belirme gecikmesi (B12 ile ilgili) |
| workbench.dart:407 | 720 ms | Zamanla açılan kutlamanın gecikmesi |
| workbench.dart:282 | 240 ms | Silinen parçanın kaybolma süresi (`_remove` ile animasyon eşleşmeli) |
| workbench.dart:393 | 2800 ms | Not süresi |
| workbench.dart:188, 165, 178 | 1.4 / 1.6 / .6 / 150 | Boş yer arama |
| workbench.dart:336, 347 | 1.05 | Birleşmeyen parçanın itilme mesafesi |
| game_state.dart:523, 526 | 9999 | Kayıttan okunan sayaçların üst sınırı (iki yerde) |

→ **B22** (Düşük, bakım): en azından birleşme mesafesi ve animasyonla eşleşmesi gereken süreler adlandırılmalı.
