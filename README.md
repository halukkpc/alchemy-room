# Alchemy Room

Dört temel elementten (Hava, Ateş, Toprak, Su) yola çıkıp öğeleri birleştirerek
yüzlerce keşif yapılan ve Büyük Eser'in dört evresinden geçip Felsefe Taşı'na
ulaşılan bir simya oyunu. Flutter ile yazıldı; Türkçe ve İngilizce.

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

- `recipes.json`: öğeler, kategoriler ve tarifler.
- `encyclopedia.json`: her öğenin iki dilde ansiklopedi metni ve "Simya" sekmesi.
- `lib/`: oyun kodu (`game_state.dart` kayıt ve kurallar, `screens/`, `widgets/`).
- `assets/fonts/NotoColorEmoji-Regular.ttf`: yalnızca oyunda kullanılan emojileri
  içeren küçültülmüş font. Tam font `tool/fonts/` altında, uygulamaya girmez.

## Araçlar

- `python tool/gen_assets.py`: ses efektlerini ve uygulama ikonunu üretir.
- `python tool/subset_emoji.py`: emoji fontunu kullanılan emojilere indirir.
  Yeni bir öğe emojisi ya da arayüzde yeni bir emoji eklenince yeniden
  çalıştırılmalı; yoksa o emoji boş görünür. `fonttools` gerektirir.
