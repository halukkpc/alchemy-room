# Cihaz ölçümleri (2026-10-28)

Cihaz: Samsung Galaxy S23 (SM-S911B), Android 16, 1080×2340, Impeller (Vulkan).
Sürüm: profil derlemesi (Google test reklam birimleri), temiz kurulum.

## Açılış
- Temiz kurulum: telefon dili en-GB → oyun İngilizce açıldı, 4/383.
- Soğuk açılış (`am start -W`, 5 ölçüm): 632, 633, 646, 654, 667 ms.
- `flutter run --profile --trace-startup`: framework hazır 98 ms, ilk kare 255 ms, ilk kare ekranda 372 ms (motor başlangıcından). İlk kareye kadar en büyük pay (157 ms) `main()` içinde: GameState.create (tarif kitabı + ansiklopedi + kayıt) ve ilk çizim.

## B13 – bellek (test ortamında görülen büyüme)
- 4 öğe: ansiklopedi 75×, tezgâh 50× aç/kapat (adb dokunuşları) → PSS 309 → 371 → 374 → 376 MB; tezgâh turlarında 374 MB'ta sabit.
- 150 öğe (integration_test): ansiklopedi 100× aç/kapat + kaydırma → RSS 252 → 334 → 325 → 331 → 337 MB.
- Sonuç: ilk turlarda önbellekler doluyor, sonra düz. Cihazda sızıntı yok; test ortamındaki büyüme test motoruna özgü.

## B14 – sürüklerken kare süreleri (integration_test, `traceAction`)
| Parça | Kare kurulumu ort. | %90 | %99 | En kötü | Bütçeyi aşan | 3 sn'de kare | Raster ort. |
|---|---|---|---|---|---|---|---|
| 2 | 2,1 ms | 4,8 ms | 8,1 ms | 10,0 ms | 0 | 255 | 3,7 ms |
| 50 | 5,0 ms | 17,5 ms | 19,4 ms | 20,3 ms | 21 | 112 | 5,9 ms |
| 100 | 5,1 ms | 23,1 ms | 28,2 ms | 29,0 ms | 15 | 87 | 6,7 ms |
- Darboğaz kare kurulumu (UI iş parçacığı); raster sorun değil. Amiral gemisi telefonda bile 50+ parçada kare kaçıyor; orta/alt segmentte daha kötü olur.
- Tekrar: `flutter drive --profile --no-dds -d <cihaz> --driver=test_driver/perf_driver.dart --target=integration_test/device_perf_test.dart` (çıktılar build/*.timeline_summary.json, build/device_perf.json). `--no-dds` olmadan traceAction VM servisine bağlanamıyor.

## B17 – çevrimdışı ilk açılış
1. Temiz veri (`pm clear`), uçak modu açık, uygulama açıldı → `Rıza bilgisi alınamadı: Error making request.`; 35 sn boyunca reklam SDK'sından hiç kayıt yok.
2. Uçak modu kapatıldı, aynı süreç (pid 17868) 75 sn izlendi → reklam SDK kaydı 0.
3. Arka plana alıp öne getirme → 30 sn, kayıt 0.
4. Uygulama kapatılıp açıldı → 30 sn içinde 18 SDK kaydı; reklamlar başladı.
- Sonuç: B17 doğrulandı. Çevrimdışı ilk açılışta o oturum boyunca ödüllü reklam yok; hakkı biten oyuncu ipucu alamaz, uygulamayı yeniden başlatması gerekir.

## Yapılmadı
- Güncelleme sonrası ilk açılış: bu branch'te oyun kodu ve kayıt biçimi değişmedi; birim testleri kapsıyor.
- `pm clear` sonrası reklamsızın mağazadan dönmesi: yan yüklenen profil derlemesinde Play faturalandırma çalışmaz; 2026-10-13'te Play sürümüyle doğrulanmıştı.

## Düzeltmelerden sonra yeniden doğrulama (2026-10-28 akşam, aynı cihaz)

### B14 (551603b)
| Parça | Kare kurulumu %90 (önce → sonra) | En kötü | Bütçeyi aşan | 3 sn'de kare | Raster %90 |
|---|---|---|---|---|---|
| 2 | 4,8 → 4,7 ms | 8,5 ms | 0 → 0 | 255 → 260 | 4,2 ms |
| 50 | 17,5 → 3,4 ms | 4,4 ms | 21 → 0 | 112 → 258 | 6,3 ms |
| 100 | 23,1 → 3,0 ms | 3,9 ms | 15 → 0 | 87 → 258 | 6,8 ms |

Ansiklopedi 100× aç/kapat: RSS 252 → 338 → 330 → 335 → 342 MB (düz).

### B17 (80c231a)
1. Temiz veri, uçak modu, uygulama açıldı → `Rıza bilgisi alınamadı`; reklam SDK kaydı 0.
2. Uçak modu kapatıldı, uygulamaya dokunmadan 10 sn → 0 (yeniden deneme öne gelişte ve ipucunda).
3. Arka plana alıp öne getirme, aynı süreç (pid 13618) → 30 sn içinde 14 SDK kaydı: **reklamlar başladı**. Düzeltmeden önce bu adımda 0'dı.
