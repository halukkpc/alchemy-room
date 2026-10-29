# Alchemy Room – Kod İncelemesi

> **Güncelleme (2026-10-29, düzeltmelerden sonra):** Kodla çözülebilen bulguların hepsi düzeltildi. Her adımdan sonra `flutter analyze` çalıştırıldı ve her seferinde "No issues found!" verdi. Tam test paketi **388 test, hepsi geçiyor** (öncesi 374; 14 test eklendi). Henüz commit edilmedi. Ayrıntılar en altta, "Düzeltmelerin durumu" bölümünde.

Tarih: 2026-10-29 · Branch: `main` (f14bbbd + commit edilmemiş değişiklikler) · Sürüm: 1.0.0+2 · Tarif kitabı 0.9.0

Kapsam: `lib/` altındaki 32 Dart dosyası (≈9.250 satır), `recipes.json`, `encyclopedia.json`, `pubspec.yaml`, Android ve iOS ayarları. **Hiçbir kaynak dosya değiştirilmedi**; tek yeni dosya bu rapor.

> **Not:** İnceleme çalışma ağacının şimdiki halini kapsıyor. Ağaçta commit edilmemiş 23 dosya var (`lib/ads.dart` stage'de; `store.dart`, `game_state.dart`, `settings_screen.dart`, çeviriler ve testler değişmiş; `test/ads_test.dart` yeni). Mağaza geri yükleme akışıyla ilgili bulgu (Ö2) bu commit edilmemiş değişikliklere ait.
>
> Önceki QA raporunda (`QA_RAPORU.md`, 22 bulgu) düzeltilmiş olanlar burada tekrarlanmadı. Yalnızca hâlâ açık olan ya da yeni görülenler var.

---

## Özet

| Önem | Sayı |
|---|---|
| KRİTİK | 0 |
| ÖNEMLİ | 5 |
| İYİLEŞTİRME | 22 |

**Kritik bulgu yok.** Kayıt sistemi sağlam: kayıt tek anahtarlı ve sürüm numaralı. Bozuk kayıt saklanıp kurtarılıyor, daha yeni sürümün kaydı ezilmiyor, reklamsız hakkı ayrı bir anahtarda yedekli tutuluyor. Tarif grafı da sağlam: 383 öğenin hepsine ulaşılıyor ve Felsefe Taşı'na giden yol kapanmıyor. Controller, timer ve stream'lerin hepsi dispose ediliyor. `await` sonrası `context` kullanılan yerlerde `mounted` kontrolü var.

Açık kalanların ağırlığı şunlarda: açılıştaki tek korunmasız nokta, mağaza ve reklam akışlarının kenar durumları, birkaç gereksiz yeniden çizim ve kod tekrarı.

---

## `flutter analyze` sonucu

```
Analyzing alchemy-room...
No issues found! (ran in 6.8s)
```

Lint seti `flutter_lints ^6.0.0`. `pub get` çıktısına göre 18 paketin, sürüm kısıtlarının dışında kalan daha yeni sürümü var. Çoğu dolaylı bağımlılık. Doğrudan bağımlılıklardan `google_mobile_ads` 9.1.0 → 9.2.0 yükseltilebilir.

---

## Doğrulanan ve sorunsuz çıkanlar

- **Tarif tutarlılığı** (`recipes.json` bağımsız bir betikle tarandı):
  - 383 öğe, 1.718 tarif.
  - Yinelenen öğe kimliği yok, aynı çiftin iki kez tanımlandığı tarif yok, var olmayan öğeye giden tarif yok.
  - Hiçbir tarif kendi girdisini ya da bir temel öğeyi vermiyor.
  - **383 öğenin 383'üne de ulaşılıyor.** Hiçbir tarifle yapılamayan (temel ve zamanla açılanlar dışında) öğe yok.
  - Büyük Eser zinciri (Nigredo → Albedo → Citrinitas → Rubedo → Taş) tutarlı. Her evre hem tarifle yapılabiliyor hem de keşif sayısıyla kendiliğinden açılıyor (75/150/190/225). Yani oyuncu hiçbir durumda Taş'a giden yolda kilitlenmiyor. `craft_min_found` (Nigredo ≥ 50) bu yolu kapatmıyor.
  - 32 öğe hiçbir tarifte girdi olarak kullanılmıyor (ör. `elixir`, `unicorn`, `pizza`). Bunlar uç öğeler; tasarım gereği olabilir, hata değil.
  - 73 özel ikonun hepsi diskte var. Ansiklopedide her öğenin 10 dilde metni var. 8 ek dilde öğe adı eksiği yok.
  - Bunların çoğu zaten testlerle korunuyor (`test/data_test.dart`, `test/qa/graph_test.dart`).
- **Kaynak yönetimi:** Bütün `AnimationController`'lar, `CurvedAnimation`'lar, `ValueNotifier`'lar, `AppLifecycleListener`, `Workbench` timer'ları ve `game` dinleyicisi dispose ediliyor.
- **`mounted` kontrolü:** `await` sonrasında `context` kullanılan her yerde var. `Workbench._later` timer'ları da `mounted` kontrolünden geçiyor.
- **Yayın temizliği:** `print(`, `TODO`, `FIXME` yok. Test kodu yalnızca `test/`, `integration_test/` ve `test_driver/` altında, pakete girmiyor.
- **Android (birleştirilmiş release manifest'i incelendi):**
  - `INTERNET`, `BILLING` ve `AD_ID` izinleri eklentilerden geliyor.
  - `minSdk` 24, `targetSdk` 36.
  - R8 için WorkManager kuralı var.
  - `key.properties` olmadan AAB derlemesi durduruluyor. `key.properties` ve `*.jks` git dışında.
- **iOS:** `GADApplicationIdentifier`, `SKAdNetworkItems`, `NSUserTrackingUsageDescription` (dillere çevrilmiş) ve `ITSAppUsesNonExemptEncryption=false` tanımlı. Yalnızca dikey yön destekleniyor.
- **Görseller:** Öğe ikonları 320×320 px. Ekranda en büyük gösterim yaklaşık 300 fiziksel piksel olduğundan boyut uygun.

---

## KRİTİK (çökme veya veri kaybı riski)

Doğrulanmış kritik bulgu yok. En yakın aday Ö1. Etkisi büyük, ama olasılığı çok düşük olduğu için ÖNEMLİ'ye kondu.

---

## ÖNEMLİ (hata veya belirgin performans sorunu)

### Ö1 — Açılıştaki bir hata uygulamayı açılış ekranında bırakıyor
**Dosya:** [lib/main.dart:28](lib/main.dart:28), [lib/game_state.dart:207-223](lib/game_state.dart:207)

**Sorun:** `main()` içindeki `await GameState.create()` çağrısı korumasız. İçindeki `RecipeBook.load()` (JSON okuma ya da tip dönüşümü) veya `SharedPreferences.getInstance()` hata fırlatırsa `runApp` hiç çağrılmaz. Hata `PlatformDispatcher.onError` tarafından yalnızca günlüğe yazılır. QA'daki B5 düzeltmesi yalnızca iki nedeni kapattı (`adFree` tipi ve `PackageInfo`); bu iki çağrı hâlâ açık.

**Neden önemli:** Olasılık düşük, çünkü `recipes.json` uygulamayla birlikte paketleniyor. Ama ileride yanlış biçimlenmiş bir `recipes.json` güncellemesi ya da bozuk bir tercih dosyası olursa uygulama **her açılışta** sonsuza kadar açılış ekranında kalır. Oyuncu hiçbir mesaj görmez; mağazada "açılmıyor" yorumuna dönüşür.

**Öneri:**
- `create()` çağrısını `try/catch` içine alın. Hata olursa basit bir "Oyun yüklenemedi, yeniden dene" ekranıyla `runApp` çağrılsın.
- `SharedPreferences` alınamazsa oyun kayıtsız (salt bellek) modda açılabilir ve oyuncuya not düşülebilir.

### Ö2 — Geri yüklemede satın alma bulunsa bile "bulunamadı" denebilir *(commit edilmemiş değişiklik)*
**Dosya:** [lib/store.dart:144-158](lib/store.dart:144), [lib/screens/settings_screen.dart:595-603](lib/screens/settings_screen.dart:595)

**Sorun:** `restore()`, `restorePurchases()` bittikten sonra bulunan satın almaların akıştan gelmesi için yalnızca tek bir olay döngüsü turu bekliyor (`Future.delayed(Duration.zero)`). Ayarlar ekranı hemen ardından `game.adFree` değerine bakıyor; değer hâlâ `false` ise "satın alma bulunamadı" (`restoreNone`) penceresini açıyor. Satın alma olayları platform kanalından ayrı mesajlar olarak geliyor ve özellikle iOS'ta bu bekleme süresinden sonra ulaşabilir.

**Neden önemli:** Parasını ödemiş oyuncu "bulunamadı" mesajı görür; birkaç saniye sonra reklamsız hakkı sessizce gelir. Bu, güven kaybına ve gereksiz destek taleplerine yol açar. Ayrıca bu akış testlerde sahte mağazayla deneniyor; gerçek mağazanın zamanlamasını yansıtmıyor.

**Öneri:**
- `restore()` içinde `_onPurchases`'ın `restored` durumunda tamamladığı bir `Completer` bekleyin; birkaç saniyelik zaman aşımı koyun.
- "Bulunamadı" mesajını yalnızca zaman aşımı dolunca gösterin.
- Değişikliği commit etmeden önce Play "lisans testçisi" hesabıyla ve iOS sandbox'ta cihazda deneyin.

### Ö3 — Bekleyen (pending) satın almada düğme süresiz kilitli kalıyor
**Dosya:** [lib/store.dart:105-106](lib/store.dart:105), [lib/screens/settings_screen.dart:573-596](lib/screens/settings_screen.dart:573)

**Sorun:** `PurchaseStatus.pending` geldiğinde `busy = true` oluyor ve ancak satın almanın sonucu gelince `false`'a dönüyor. "Satın alma isteği" (iOS Ask to Buy), Play'deki nakit veya ertelenmiş ödeme gibi durumlarda sonuç saatler ya da günler sonra gelebilir. O süre boyunca:
- Satın al düğmesi dönen bir göstergeyle kilitli kalır.
- Ayarlardaki "Geri yükle" satırı `busy` yüzünden hiçbir şey yapmaz (satır 596).
- Uygulama yeniden açılmadıkça durum düzelmez.

**Neden önemli:** Bu durumda oyuncu ne geri yükleme yapabilir ne de ne olduğunu anlayabilir. Para akışındaki her belirsizlik iade ve kötü yorum riski taşır.

**Öneri:** "İşlem sürüyor" (`busy`) ile "onay bekleniyor" (`pending`) ayrı durumlar olarak tutulsun. Pending durumunda düğmede "Onay bekleniyor" yazsın ama geri yükleme engellenmesin. Satın alma sonucu zaten akıştan gelip `grantAdFree` çağrısını tetikliyor; bu kısım değişmeden kalabilir.

### Ö4 — Reklam gösterimi platformda hata verirse beklenen sonuç hiç gelmiyor
**Dosya:** [lib/ads.dart:269](lib/ads.dart:269), [lib/ads.dart:293](lib/ads.dart:293)

**Sorun:** `ad.show(...)` bir `Future` döndürüyor ama bu ne bekleniyor ne de hatası yakalanıyor. Platform kanalı burada hata fırlatırsa ve SDK `onAdFailedToShowFullScreenContent` çağırmazsa `finish()` hiç çalışmaz. Bunun sonuçları:
- `showRewarded()` / `showInterstitial()` futures'ı hiç tamamlanmaz.
- `watchRewarded()` / `adBreak()` sonsuza kadar bekler.
- Bir sonraki reklam yüklenmez (`_loadRewarded` yalnızca `finish` içinde çağrılıyor).
- Hata "yakalanmamış hata" olarak günlüğe düşer.

**Neden önemli:** Oyuncunun ipucu hakkı bittiyse ödüllü reklam hazır görünmez. Oyun ancak oyuncu ipucuna yeniden basınca (`retryAds`) ya da arka plandan dönünce toparlanır. Arayüz donmuyor, ama ipucu akışı sessizce bozuluyor. Bu, istenen "async/await sorunları" maddesine giriyor.

**Öneri:** `ad.show(...).catchError((e) { debugPrint(...); finish(false); })` ekleyin. Ödüllü reklamda `finish` hem `earned` değerini hem de bu yolu karşılamalı. İsteğe bağlı olarak `done.future` için uzun bir güvenlik zaman aşımı (ör. 2 dakika) konabilir.

### Ö5 — Tezgâh ekranı her durum değişikliğinde baştan kuruluyor; envanter listesi her karede yeniden hesaplanıyor
**Dosya:** [lib/screens/craft_screen.dart:100-145](lib/screens/craft_screen.dart:100), [lib/widgets/inventory_drawer.dart:96-119](lib/widgets/inventory_drawer.dart:96), [lib/widgets/inventory_drawer.dart:153-157](lib/widgets/inventory_drawer.dart:153)

**Sorun:**
- `CraftScreen` bütün `Scaffold`'u (başlık, çekmece, tezgâh) tek bir `ListenableBuilder(game)` içinde kuruyor. `notifyListeners` keşifte, ipucunda, ayarda ve **yeni öğeye ilk dokunuşta** (`markSeen`) çağrılıyor; her seferinde bütün ekran yeniden kuruluyor.
- `InventoryDrawer._grid` her kuruluşta `_inventory()` fonksiyonunu çalıştırıyor: 383'e kadar öğeyi eşliyor, süzüyor, arama varsa her öğe için `searchKey(...)` metni üretiyor, A–Z sırasında dile duyarlı `compareText` ile sıralıyor.
- `_grid` bir `AnimatedContainer` içindeki `LayoutBuilder`'da duruyor. Çekmece boyu değişirken (160 ms) bu hesap **her karede** tekrar yapılıyor.

**Neden önemli:** QA ölçümleri amiral gemisi bir cihazda (Galaxy S23) yapıldı ve orada sorun görünmüyor. Düşük uçlu Android cihazlarda, oyunun sonlarına doğru (300+ öğe, A–Z sırası, arama açık) keşif anında ve çekmece animasyonunda kare kaçması beklenebilir. Bu en sık kullanılan ekran.

**Öneri:**
- `_inventory()` sonucunu `(found.length, _query, _layers, sort, lang)` anahtarıyla önbellekleyin.
- Öğelerin arama anahtarını dil başına bir kez hesaplayıp saklayın.
- Başlık, çekmece ve tezgâh yalnızca kendi ihtiyaç duyduğu değişikliği dinlesin (ör. `markSeen` yalnızca rozet için ayrı bir `ValueNotifier`).
- Düşük uçlu bir cihazda `--profile` ile ölçün.

---

## İYİLEŞTİRME (temizlik, okunabilirlik, sağlamlık)

### Veri ve kayıt

**İ1 — Bozuk kayıt yedeği ikinci bir bozulmada eziliyor** · [lib/game_state.dart:677](lib/game_state.dart:677)
`_salvage`, ham kaydı her seferinde aynı `simya.v1.bozuk` anahtarına yazıyor. Kayıt ikinci kez bozulursa ilk yedek kaybolur.
*Öneri:* Anahtar zaten doluysa ilk yedeği koruyun ya da anahtara zaman damgası ekleyin.

**İ2 — Öğe kimliği değişirse ilerleme sessizce siliniyor** · [lib/game_state.dart:599-602](lib/game_state.dart:599)
Kayıttaki kimlik `recipes.json`'da yoksa atılıyor. Doğrusu da bu; ama ileride bir öğenin kimliği yeniden adlandırılırsa oyuncunun o keşfi uyarısız kaybolur.
*Öneri:* Yayınlanan kimlikleri "değişmez sözleşme" kabul edin. Yayınlanmış kimlik listesini sabitleyen bir test ekleyin. Gerekirse `recipes.json`'a eski → yeni kimlik eşlemesi (`renamed`) koyun.

**İ3 — `found` için açık bir setter var, `fresh` dışarıdan değiştirilebiliyor** · [lib/game_state.dart:123-131](lib/game_state.dart:123)
`set found(List)` dışarıdan verilen listeyi kopyalamadan saklıyor; çağıranın listesi sonradan değişirse küme ile liste ayrışabilir. `fresh` da herkese açık, değiştirilebilir bir `Set`.
*Öneri:* Setter'ı `_setFound` yapın ya da `@visibleForTesting` ile işaretleyip kopya alın. `fresh` için salt okunur bir görünüm döndürün.

### Async ve hata yönetimi

**İ4 — Gizlilik politikası bağlantısının sonucu kontrol edilmiyor** · [lib/screens/settings_screen.dart:154](lib/screens/settings_screen.dart:154)
`launchUrl` beklenmiyor. Tarayıcı yoksa oluşan `false` sonucu ya da istisna oyuncuya hiçbir şey göstermiyor; istisna "yakalanmamış hata" olarak düşüyor.
*Öneri:* Çağrıyı `await` edip başarısızlıkta kısa bir mesaj gösterin.

**İ5 — Gizlilik seçenekleri formunun hatası yakalanmıyor** · [lib/screens/settings_screen.dart:612](lib/screens/settings_screen.dart:612), [lib/ads.dart:299](lib/ads.dart:299)
`showPrivacyOptions()` beklenmiyor. İçindeki `ConsentForm.showPrivacyOptionsForm` çağrısı `try` bloğunun dışında.
*Öneri:* Bu çağrıyı da `try` içine alın.

**İ6 — İpucu düğmesine hızlı çift dokunuş iki pencere açabiliyor** · [lib/screens/craft_screen.dart:76-97](lib/screens/craft_screen.dart:76)
`_onHint` içinde yeniden girişe karşı koruma yok. Pencere açılmadan önceki kısa sürede ikinci dokunuş ikinci bir alt pencere (ya da ikinci bir reklam akışı) başlatıyor. Hak iki kez harcanmıyor, çünkü gösterilen ipucu ücretsiz; yani etkisi görsel.
*Öneri:* `bool _hintOpen` gibi bir bayrakla ikinci çağrıyı yok sayın.

**İ7 — Rıza sorgusunda sıkışma ihtimali** · [lib/ads.dart:162-176](lib/ads.dart:162)
UMP geri çağrılarından hiçbiri gelmezse `done` hiç tamamlanmaz ve `_starting` sonsuza kadar `true` kalır. O oturumda reklam başlatma bir daha denenmez. Pratikte SDK her zaman geri çağırıyor, ama güvence ucuz.
*Öneri:* `done.future.timeout(...)` ekleyin.

**İ8 — `book.goal!` zorunlu açması** · [lib/screens/start_screen.dart:62](lib/screens/start_screen.dart:62)
`recipes.json`'da `goal` işaretli öğe yoksa ana ekran çöker. Veri testlerle korunuyor; yine de `Orrery` zaten `stone` için `null` kabul ediyor.
*Öneri:* `null` geldiğinde Taş'ı çizmeyin.

### Performans

**İ9 — Keşif ekranı her karede bütün sayfayı yeniden boyuyor** · [lib/screens/discovery_screen.dart:149-155](lib/screens/discovery_screen.dart:149), [:254-259](lib/screens/discovery_screen.dart:254)
Dönen ışınlar `AnimatedBuilder` ile her karede yeni bir `CustomPaint` kuruyor ve arada `RepaintBoundary` yok. Bu yüzden 70 px bulanıklıklı gölgesi olan madalyon dahil bütün rota her karede boyanıyor. Bu ekran her keşifte açılıyor.
*Öneri:*
- Işınları `RepaintBoundary` içine alın.
- Painter'a `super(repaint: _rays)` verin; böylece widget her karede yeniden kurulmaz.

**İ10 — İpucu araması aynı işlemde birkaç kez yapılıyor** · [lib/game_state.dart:364-405](lib/game_state.dart:364)
`useHint` → `hintAccess` → `findHint` → tekrar `findHint` zinciriyle bir işlemde 1.718 tarif 2–3 kez taranıyor ve her anahtar için `split('|')` çalışıyor. `hintNudge` (boş deneme ≥ 5 iken) her başlık kuruluşunda da tarıyor.
*Öneri:* Bu tarama ucuz, ama tek bir sonucu önbelleğe alıp `discover`/`reset` sırasında geçersiz kılmak hem daha hızlı hem daha okunaklı olur. Tarif çiftlerini `RecipeBook` içinde önceden bölünmüş tutmak da bir seçenek.

**İ11 — Emoji görseline çevirme çizim sırasında eşzamanlı yapılıyor** · [lib/widgets/emoji_text.dart:53](lib/widgets/emoji_text.dart:53), [:89](lib/widgets/emoji_text.dart:89)
`toImageSync` ilk kullanımda `build` içinde çalışıyor. Ansiklopedi ya da envanter ilk açıldığında görünen 30–40 emoji aynı karede rasterleniyor.
*Öneri:* Açılışta ya da boşta (`SchedulerBinding.scheduleTask`) bulunan öğelerin emojilerini önceden ısıtın.

### Kod temizliği

**İ12 — Uzun dosyalar ve çok sorumluluklu `GameState`**
`orrery.dart` (859 satır), `game_state.dart` (738), `settings_screen.dart` (668), `encyclopedia_screen.dart` (665), `start_screen.dart` (648), `workbench.dart` (607). `GameState` tek sınıfta şunları topluyor: keşif mantığı, ipucu ekonomisi, reklam zamanlama kuralları, oturum takibi, ayarlar, ses ve titreşim, kayıt ve kurtarma.
*Öneri:* Davranışı değiştirmeden şu parçalara ayırın: `SaveStore` (`_restore`/`_save`/`_salvage`), `AdPolicy` (`interstitialDue`, oturum, öneri) ve `HintEconomy`. `settings_screen.dart` içindeki satır widget'ları (`_SwitchRow`, `_SegRow`, `_GridRow`, `_LinkRow`) ayrı bir dosyaya taşınabilir.

**İ13 — Sabit yazılmış renkler** · `lib/` genelinde 91 `Color(0x…)` (yalnızca 10'u `theme.dart`'ta)
Altın zemin üstündeki koyu yazı rengi `0xFF2B1A00` on yerde tekrar ediyor (`start_screen`, `craft_screen`, `settings_screen`, `ad_free_offer`, …).
*Öneri:* Bu rengi `AppColors.onGold` olarak tanımlayın. Tekrar eden diğer tonları da `AppColors`'a taşıyın. `orrery.dart` ve `start_screen.dart`'taki yıldız ve küre renkleri sahneye özgü; onlar yerinde kalabilir.

**İ14 — Katman sayısı sabit yazılmış** · [lib/widgets/filters.dart:54](lib/widgets/filters.dart:54)
`itemCount: 7` ifadesi "Tümü + 6 katman" anlamına geliyor. `recipes.json`'a yeni bir katman eklenirse süzgeçte görünmez.
*Öneri:* Sayıyı `book.categories` içindeki en büyük katmandan türetin.

**İ15 — İpucu aralığı metinde de sabit yazılmış** · [lib/strings.dart:50](lib/strings.dart:50), [:191](lib/strings.dart:191) ve 8 çeviri dosyası
`'hintNext': '… {n}/10 …'` metnindeki 10, `GameState.hintEvery` ile ayrı ayrı tutuluyor. Biri değişirse metin yanlış olur.
*Öneri:* Metinde `{n}/{m}` kullanıp ikinci değeri koddan verin.

**İ16 — `replaceAll('{n}', …)` 15 yerde tekrar ediyor**
*Öneri:* `GameState.tn(String key, Object n)` gibi tek bir yardımcı yazın.

**İ17 — Tekrar eden arayüz kodu**
- Arama metni aynı ifadeyle iki yerde kuruluyor: [inventory_drawer.dart:106](lib/widgets/inventory_drawer.dart:106) ve [encyclopedia_screen.dart:100](lib/screens/encyclopedia_screen.dart:100). Bunu `Item.searchText(lang)` olarak tanımlayın.
- Dönen göstergeli "satın al" düğmesi iki kopya: [settings_screen.dart:564-588](lib/screens/settings_screen.dart:564) ve [ad_free_offer.dart:40-60](lib/widgets/ad_free_offer.dart:40).
- Tek düğmeli bilgi penceresi iki kopya: [start_screen.dart:272-287](lib/screens/start_screen.dart:272) ve [settings_screen.dart:622-638](lib/screens/settings_screen.dart:622).
- `'n / total'` sayacı ve ilerleme çubuğu üç ekranda ayrı ayrı yazılmış.

**İ18 — Anlamı belirsiz metin anahtarları**
`'disc'`, `'cont'`, `'enc'`, `'lVib'`, `'dVib'`, `'gSound'` gibi kısaltmalar var. `'hintClose'` ise ipucuyla ilgisiz 8 pencerede genel "Kapat/Tamam" olarak kullanılıyor.
*Öneri:* Genel anahtarları ayırın (ör. `'close'`). Yeni anahtarlarda `settings.sound.title` gibi okunur adlar kullanın.

**İ19 — Kullanılmayan bağımlılık ve şablon yorumlar** · [pubspec.yaml:36](pubspec.yaml:36)
`cupertino_icons` hiçbir yerde kullanılmıyor. `pubspec.yaml` içinde `flutter create` şablonunun uzun İngilizce yorumları duruyor.
*Öneri:* Bağımlılığı kaldırın, yorumları temizleyin.

### Yayın hazırlığı

**İ20 — Commit edilmemiş değişiklikler ve hata raporlama**
- Çalışma ağacında 23 değişmiş dosya var (mağaza yeniden deneme, geri yükleme, reklam testleri). Yayın derlemesi alınmadan önce bunlar commit edilmeli ve tam test paketi çalıştırılmalı. Ö2 ve Ö3 bu değişikliklerle ilgili.
- 30 `debugPrint` çağrısı var. Yayın sürümünde de logcat ve Xcode konsoluna yazıyorlar; içerikleri hassas veri taşımıyor ve bu bilinçli bir seçim (QA B21).
- Sahadaki hataları görmek için bir hata raporlama servisi hâlâ yok (B21 kısmen açık). Bu bir ürün ve gizlilik kararı; eklenirse `installErrorHandlers()` içinden beslenir.

**İ21 — Android'de mağaza beyanları**
Birleştirilmiş manifest `com.google.android.gms.permission.AD_ID` ve `ACCESS_ADSERVICES_*` izinlerini içeriyor. Bunlar şu yerlerde beyan edilmeli:
- Play Console → "Reklam kimliği" beyanı
- "Veri güvenliği" formu

`allowBackup` varsayılan değerinde (`true`): Android Otomatik Yedekleme oyunun kaydını yeni telefona ve yeniden kuruluma taşır. Bu istenen bir davranış; bilinçli olarak böyle bırakılabilir.

**İ22 — iOS'ta kontrol edilecekler**
- **ATT izni:** Kodda `requestTrackingAuthorization` çağrısı yok. ATT izin penceresi yalnızca AdMob → "Gizlilik ve mesajlaşma" bölümünde UMP'nin "IDFA açıklama mesajı" yayındaysa çıkar. Mesaj yayında değilse IDFA hiç alınmaz ve gelir düşer. AdMob panelinden kontrol edin.
- **Geliştirici ekibi:** `project.pbxproj` içinde `DEVELOPMENT_TEAM` yok. Arşivden önce Xcode'da ekip seçilmeli.
- **Gizlilik bildirimi:** Uygulama hedefinde `PrivacyInfo.xcprivacy` yok. Eklentiler ve AdMob kendi bildirimlerini getiriyor. Göndermeden önce Xcode → Archive → "Generate Privacy Report" ile toplu raporu kontrol edin.

---

## Önerilen sıra

1. **Yayından önce:**
   - **Ö1:** Açılışı koruyun (küçük iş).
   - **Ö2 + Ö3:** Geri yükleme ve pending akışını düzeltin, sonra cihazda sandbox ile deneyin.
   - **Ö4:** Reklam `show()` hatasını yakalayın (tek satır).
   - **İ20:** Bekleyen değişiklikleri commit edin ve testleri çalıştırın.
   - **İ21 / İ22:** Mağaza beyanlarını ve iOS kontrollerini tamamlayın.
2. **Yayından hemen sonra:**
   - **Ö5 ve İ9:** Önce düşük uçlu bir cihazda ölçün, sorun görülürse düzeltin.
   - **İ1, İ2:** Kayıt sağlamlığı.
3. **Zamanla:** İ12–İ19 arasındaki temizlik maddeleri. Hiçbiri davranışı değiştirmiyor; testler bu tür bir yeniden düzenlemeyi güvenle taşıyacak kadar kapsamlı.

---

## Düzeltmelerin durumu (2026-10-29)

Her bulgudan sonra `flutter analyze` çalıştırıldı ve hepsinde "No issues found!" çıktı. Tam paket: **388 test, hepsi geçiyor.** Hiçbiri commit edilmedi.

| # | Durum | Ne yapıldı | Test |
|---|---|---|---|
| Ö1 | Düzeltildi | `main()` → `boot()`. Yükleme hata verirse telefonun dilinde "Oyun yüklenemedi / Yeniden dene" ekranı (`BootFailure`) açılıyor. 10 dile `bootFail` ve `retry` metinleri eklendi. | `boot_test.dart` |
| Ö2 | Düzeltildi | `restore()` artık bir tur beklemiyor; satın alma akıştan gelene kadar bekliyor, en çok `restoreWait` (5 sn). Geç gelen satın alma artık "bulunamadı" demiyor. | `store_test.dart`: geç gelen satın alma |
| Ö3 | Düzeltildi | `Store.pending` ayrı bir durum oldu. Onay beklenirken düğmede "Onay bekleniyor" yazıyor, ikinci satın alma açılmıyor, geri yükleme kilitlenmiyor. 10 dile `buyPending` eklendi. | `store_test.dart`, `monetization_test.dart` |
| Ö4 | Düzeltildi | `ad.show()` hatası yakalanıyor: sonuç `false` dönüyor ve sıradaki reklam yükleniyor. | `ads_test.dart` |
| Ö5 | Düzeltildi | Envanter listesi (arama, katman, sıra, dil, keşif sayısı) önbellekte tutuluyor. Arama anahtarları dil başına bir kez hesaplanıyor. Dinleyiciler daraltılmadı; önbellek kurulumu ucuzlattığı için gerek kalmadı. | `inventory_test.dart` (yeni) |
| İ1 | Düzeltildi | İkinci bozulmada ilk yedek korunuyor; yeni bozuk kayıt `simya.v1.bozuk.son` anahtarına yazılıyor. | `save_attack_test.dart` |
| İ2 | Düzeltildi | `recipes.json` → `renamed` tablosu (eski → yeni kimlik) eklendi; kayıt okunurken uygulanıyor. Yayınlanmış 383 kimlik `test/data/released_ids.json`'da sabitlendi. | `data_test.dart`, `game_state_test.dart` |
| İ3 | Düzeltildi | `found` setter'ı listeyi kopyalıyor ve `@visibleForTesting` oldu. `fresh` artık salt okunur. | mevcut testler |
| İ4 | Düzeltilmişti | Öbür oturum yapmış (`policyFail` penceresi). | `privacy_page_test.dart` |
| İ5 | Düzeltildi | Gizlilik formu çağrısı `try` içine alındı. (Eklenti `PlatformException`'ı zaten yakalıyor; koruma diğer hataları, ör. `MissingPluginException`'ı karşılıyor.) | `ads_test.dart`; düzeltme kaldırılınca test düşüyor |
| İ6 | Değişiklik gerekmedi | Hata üretilemedi: ilk dokunuşta açılan alt pencerenin perdesi ikinci dokunuşu zaten engelliyor. Eklenen koruma geri alındı; testteki "tek pencere" doğrulaması kaldı. | `monetization_test.dart` |
| İ7 | Düzeltildi | Rıza bilgisi güncellemesine zaman aşımı (`consentWait`, 20 sn) kondu. Oyuncunun okuduğu form adımına süre konmadı. | `ads_test.dart` |
| İ8 | Düzeltildi | `book.goal!` kaldırıldı; hedef öğe yoksa küre Taş'sız çiziliyor. | `edge_widget_test.dart` |
| İ9 | Düzeltildi | Işınlar `RepaintBoundary` içinde ve `CustomPainter(repaint:)` ile çiziliyor; widget her karede yeniden kurulmuyor. | görsel karşılaştırma testleri değişmedi |
| İ10 | Düzeltildi | İpucu araması önbellekte tutuluyor (keşif, sıfırlama ve ipucu kullanımı sonucu geçersiz kılıyor). Tarif çiftleri `RecipeBook.pairs`'te önceden bölünmüş duruyor. | özellik ve maymun testleri |
| İ11 | Düzeltildi | Açılıştan sonra bulunan öğelerin emojileri boşta hazırlanıyor (`prewarmEmojis`). Madalyon boyutları adlandırıldı. | `boot_test.dart` |
| İ12 | Kısmen | Kayıt kodu `lib/game_save.dart`'a taşındı (`game_state.dart` 738 → ~605 satır). Ayarlar satırları `lib/screens/settings_rows.dart`'a taşındı (`settings_screen.dart` 668 → 349). `orrery.dart` tek bir sahne olduğu için bölünmedi. Reklam kuralları alanlarıyla birlikte `GameState`'te kaldı: ayrılması, alanları ve yöntemleri ayrı dosyalara dağıtırdı. | tam paket |
| İ13 | Düzeltildi | `AppColors.onGold` eklendi. `bg0`/`bg1`/`bg2` kopyaları temaya bağlandı. Kalan renkler ana ekran ve küre sahnesine özgü. | görsel karşılaştırma testleri değişmedi |
| İ14 | Düzeltildi | Katman sayısı veriden (`RecipeBook.layerCount`). | `data_test.dart`, `text_test.dart` |
| İ15 | Düzeltilmişti | Öbür oturum yapmış (`{n}/{m}`). | — |
| İ16 | Düzeltildi | `game.t(key, {'n': …})`: 10 `replaceAll` çağrısı tek yere toplandı. | `text_test.dart` |
| İ17 | Düzeltildi | Ortak `BuyButton`, ortak `showNotice` ve `Item.searchText` eklendi. Sayaç ve ilerleme çubuğu üç ekranda farklı görünüyor; ortaklaştırılmadı. | tam paket |
| İ18 | Düzeltildi | `hintClose` → `close`; `disc`/`cont`/`enc` → `discovered`/`continue`/`encyclopedia`. Anahtar adlandırma düzeni `strings.dart` başında yazıldı. | `text_test.dart` |
| İ19 | Düzeltildi | `cupertino_icons` kaldırıldı, `pubspec.yaml` şablon yorumları temizlendi. | — |
| İ20 | Senin kararın | Değişiklikler commit edilmedi. Hata raporlama servisi (B21) eklenmedi. | — |
| İ21 | Elle yapılacak | Play Console: "Reklam kimliği" beyanı (AD_ID var) ve "Veri güvenliği" formu. | — |
| İ22 | Elle yapılacak | AdMob → Gizlilik ve mesajlaşma: IDFA açıklama mesajı yayında mı? Xcode: ekip seçimi. Archive → "Generate Privacy Report". | — |

**Yeni not:** `.gitignore` içindeki `*.lock` kuralı `pubspec.lock` dosyasını da dışarıda bırakıyor. Uygulamalarda bu dosyanın repoda olması önerilir: yayın derlemesi her makinede aynı paket sürümleriyle yapılır.
