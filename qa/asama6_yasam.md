# Aşama 6 – Yaşam döngüsü ve ortam (otomatik çıktı)

`flutter test test/qa/lifecycle_test.dart --dart-define=QA_REPORT=true` üretir.

- Saat 1 gün geri alındı, 6 dk oynandı: geçiş reklamı gösterilebilir (B18 düzeltildi: aralık monoton saatle).
- Saat 1 yıl ileri: keşif, ipucu hakkı ve ilerleme aynı kaldı; oyunda zamanla gelen ödül yok ("Zaman" öğesi keşif sayısıyla açılıyor). Uzun arka plan yeni oturum sayılıyor (beklenen).
- Reklam ve mağaza başlatma hata fırlatınca: 0 yakalanmamış hata (main() `startServices`i beklemiyor, Future.wait hatayı yukarı atıyor). Gerçek AppStore hatalarını kendi yakalıyor; AdMobAds.start yakalamıyor.
- Geçiş reklamı hata fırlatınca: mola false döndü; sonraki reklam hemen gösterilebilir.
- Ödüllü reklam hata fırlatınca: ilk denemede ipucu verilmedi; hata craft_screen _onHint içinde yakalanmıyor (test bunu yakalanmamış hata olarak düşürür). Bağlantı gelince ikinci deneme çalıştı, ekran takılmadı.
- B17 düzeltmesi: öne gelişte ve hakkı biten oyuncu ipucuna basınca reklam başlatma yeniden çağrılıyor (AdMobAds: başlamadıysa rıza sorgusu, başladıysa eksik reklamı hemen yükleme).
- Taş yapıldı: "BÜYÜK ESER TAMAMLANDI" kutlaması bir kez, ana ekranda evre açılışı bir kez (opusShown 5). Sonrasında ipucu: ore+sun→gold.
- Sıfırlama: Vazgeç durumu korudu; iki kez art arda Sıfırla sorunsuz; keşif 4, evre 0, ipucu hakkı 3 (17 idi), reklamsız ve ayarlar korundu. Yeniden oynayınca Taş tekrar yapıldı, evreler sırayla.
- Android otomatik yedekleme açık: kayıt (simya.v1) ve simya.adFree Google Drive yedeğine girer, yeniden kurulumda / yeni telefonda geri gelir. Eski sürüm kuruluysa bu geri dönüşte B8 (sürümsüz kayıt) devreye girer.
