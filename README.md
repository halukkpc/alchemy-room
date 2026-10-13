# Alchemy Room

Dört temel elementten (Hava, Ateş, Toprak, Su) yola çıkıp öğeleri birleştirerek
yüzlerce keşif yapılan ve Büyük Eser'in dört evresinden geçip Felsefe Taşı'na
ulaşılan bir simya oyunu. Flutter ile yazıldı; 10 dilde oynanır (Türkçe,
İngilizce, Almanca, İspanyolca, Rusça, İtalyanca, Yunanca, Fransızca, Brezilya
Portekizcesi, Japonca). İlk açılışta telefonun dili seçilir.

## Çalıştırma

```bash
flutter pub get
flutter run
```

Testler:

```bash
flutter test
```

## Dosyalar

- `recipes.json`: öğeler (her dilde adlarıyla: `name`, `name_tr`, `name_de`…),
  kategoriler ve tarifler.
- `encyclopedia.json`: her öğenin her dilde ansiklopedi metni ve "Simya" sekmesi.
- `lib/strings.dart` ve `lib/l10n/`: arayüz metinleri ve dil listesi.
- `lib/`: oyun kodu (`game_state.dart` kayıt ve kurallar, `screens/`, `widgets/`).
- `site/`: bobigames.net'in tamamı (ana sayfa, `app-ads.txt`, gizlilik
  politikası). Site Cloudflare Pages'te, Git bağlantısı yok: klasör olduğu
  gibi **bobigames → Create deployment** ile yüklenir. Her yükleme sitenin
  tamamının yerine geçtiği için hep bu klasörün tamamı yüklenmeli. Ayarlar
  ekranı `/alchemy-room/privacy/` adresini açar.
- `assets/fonts/NotoColorEmoji-Regular.ttf`: yalnızca oyunda kullanılan emojileri
  içeren küçültülmüş font. Tam font `tool/fonts/` altında, uygulamaya girmez.

## Araçlar

- `python tool/gen_assets.py`: uygulama ikonunu üretir.
- `python tool/import_sfx.py <klasör>`: ses efektlerini [Kenney](https://kenney.nl/assets)'nin CC0 ses paketlerinden alır.
- `python tool/subset_emoji.py`: emoji fontunu kullanılan emojilere indirir.
  Yeni bir öğe emojisi ya da arayüzde yeni bir emoji eklenince yeniden
  çalıştırılmalı; yoksa o emoji boş görünür. `fonttools` gerektirir.
- `python tool/store_shot.py [--ios] <ham.png> <çıktı.png> "<satır 1>|<satır 2>" "<alt başlık>"`:
  ham ekran görüntüsünü (oranı fark etmez) başlıklı, telefon çerçeveli
  1080×1920 Play Store görseline çevirir. `--ios` ile App Store'un 6.9"
  iPhone boyutu (1290×2796) çıkar. Pillow ve Windows'un Georgia/Segoe UI
  fontlarını kullanır; Japonca metinde Yu Gothic'e geçer.
- `python tool/feature_graphic.py <çıktı.png> "<slogan>"`: Play Store'un
  1024×500 öne çıkan görselini üretir; slogan her dil için ayrı verilebilir.
- `python tool/capture_shots.py <ham klasör> [dil ...]`: 8 mağaza sahnesini
  her dilde telefondan adb ile çeker (hazır kayıt yazıp birleştirmeleri
  dokunuşlarla yapar). Hata ayıklanabilir `.shots` sürümü gerekir; adımlar
  betiğin başında.
- `python tool/store_batch.py <ham klasör> <çıktı klasörü> [--ios]`: başlık,
  alt başlık ve sloganları `tool/store_texts.json`'dan alıp bütün dillerin
  görsellerini ve öne çıkan görsellerini üretir. Play görselleri
  `screenshots/play/<dil>/`, App Store görselleri `screenshots/appstore/<dil>/`
  altında.
- `python tool/capture_video.py <dil> [sahne ...] [--dry]`: ~30 saniyelik
  oynanış videosunun üç sahnesini telefondan scrcpy ile sesli kaydeder
  (`build/video/raw/`). `capture_shots.py` ile aynı `.shots` sürümünü
  gerektirir; kayıttan önce telefonda Rahatsız Etmeyin açılmalı.
- `python tool/edit_video.py [--sheet] [dil ...]`: kayıtları kurgular,
  sonuna kapanış kartını (`tool/video_card.py`, resmî rozetler
  `tool/badges/`) ekler ve Instagram, App Store önizlemesi ve Google
  Play/YouTube için `videos/` altına yazar. `--sheet` kesim noktalarını
  seçmek için zaman damgalı kareler üretir; yeni çekimde `CUTS` güncellenmeli.
  ffmpeg gerektirir.
- `python tool/store_listing.py <klasör>`: Play ve App Store mağaza
  metinlerini (ad, kısa/tam açıklama, alt başlık, tanıtım metni, anahtar
  kelimeler) 10 dilde iki dosyaya yazar; karakter sınırlarını denetler.
- `python tool/merge_l10n.py <dil> <klasör>`: bir dilin öğe adlarını,
  ansiklopedi metinlerini ve Simya rehberini `recipes.json` ve
  `encyclopedia.json`'a yazar. Yeni dil eklemenin adımları betiğin başında.
