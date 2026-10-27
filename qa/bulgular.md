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
