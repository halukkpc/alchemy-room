# Aşama 5 – Performans (otomatik çıktı)

`flutter test test/qa/perf_test.dart --dart-define=QA_REPORT=true` üretir. Test ortamı: masaüstü JIT, gerçek çizim yok; cihaz ölçümü değildir.

- Açılış: recipes.json 294 KB okuma 38.61 ms, ayrıştırma ilk 35.80 ms / ısınmış 9.11 ms; encyclopedia.json 990 KB okuma 21.97 ms, ayrıştırma ilk 12.82 ms / ısınmış 6.63 ms; tam kayıttan GameState ilk 3.40 ms / ısınmış 675 µs. Ansiklopedi açılışta, ilk kareden önce yükleniyor (GameState.create).
- Birleştirme 0 µs; keşif (kayıt dahil) 10 öğede 51 µs, 370 öğede 130 µs; ipucu araması başta 0 µs, ortada 0 µs, oyun bitince 0 µs (bitince 1718 tarifin hepsi dolaşılıyor). Birleştirme başına süre 16 ms kare bütçesinin çok altında.
- Ana ekran boşta 60 kare (animasyonlar açık): 0 kurulum; en çok: 
- Tezgâhta 60 karelik sürükleme (2 parça): 1493 kurulum; en çok: Positioned 305, AnimatedOpacity 185, Text 183, TweenAnimationBuilder<double> 83, Container 62, Workbench 61, GestureDetector 61, RawGestureDetector 61
- Bırakma + birleştirme karesi (yeni keşif): 89 kurulum; en çok: Positioned 16, AnimatedOpacity 10, Text 8, Container 5, GestureDetector 4, RawGestureDetector 4, PieceView 4, TweenAnimationBuilder<double> 4
- Sürüklerken kare başına kurulum (B14): 2 parça → kare başına 24 widget kurulumu (PieceView 1); 25 parça → kare başına 26 widget kurulumu (PieceView 1); 50 parça → kare başına 28 widget kurulumu (PieceView 1); 100 parça → kare başına 28 widget kurulumu (PieceView 1).
