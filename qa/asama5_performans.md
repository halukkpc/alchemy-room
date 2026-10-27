# Aşama 5 – Performans (otomatik çıktı)

`flutter test test/qa/perf_test.dart` üretir. Test ortamı: masaüstü JIT, gerçek çizim yok; cihaz ölçümü değildir.

- Açılış: recipes.json 294 KB okuma 18.28 ms, ayrıştırma ilk 21.56 ms / ısınmış 5.64 ms; encyclopedia.json 990 KB okuma 15.20 ms, ayrıştırma ilk 6.13 ms / ısınmış 4.25 ms; tam kayıttan GameState ilk 1.57 ms / ısınmış 331 µs. Ansiklopedi açılışta, ilk kareden önce yükleniyor (GameState.create).
- Birleştirme 0 µs; keşif (kayıt dahil) 10 öğede 10 µs, 370 öğede 78 µs; ipucu araması başta 0 µs, ortada 70 µs, oyun bitince 184 µs (bitince 1718 tarifin hepsi dolaşılıyor). Birleştirme başına süre 16 ms kare bütçesinin çok altında.
- Ana ekran boşta 60 kare (animasyonlar açık): 0 kurulum; en çok: 
- Tezgâhta 60 karelik sürükleme (2 parça): 2508 kurulum; en çok: Positioned 488, AnimatedOpacity 246, Text 244, Container 123, GestureDetector 122, RawGestureDetector 122, PieceView 122, TweenAnimationBuilder<double> 122
- Bırakma + birleştirme karesi (yeni keşif): 89 kurulum; en çok: Positioned 16, AnimatedOpacity 10, Text 8, Container 5, GestureDetector 4, RawGestureDetector 4, PieceView 4, TweenAnimationBuilder<double> 4
- Sürüklerken tezgâh her karede bütün parçaları yeniden kurar: 2 parça → kare başına 41 widget kurulumu (PieceView 2); 25 parça → kare başına 432 widget kurulumu (PieceView 25); 50 parça → kare başına 857 widget kurulumu (PieceView 50); 100 parça → kare başına 1707 widget kurulumu (PieceView 100).
