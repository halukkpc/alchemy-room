# Aşama 5 – Uzun oturum ve sızıntılar (otomatik çıktı)

`flutter test test/qa/session_test.dart --dart-define=QA_REPORT=true` üretir.

- 1 saatlik oturum: 2115 hamle, 688 birleştirme denemesi, 131 ekran değişimi, 173 keşif. Başta eleman 889, RSS 357 MB.
-   - 16 dk: eleman 1534, parça 8, keşif 57, görüntü önbelleği 12000 KB, RSS 683 MB
-   - 21 dk: eleman 1254, parça 0, keşif 68, görüntü önbelleği 12000 KB, RSS 787 MB
-   - 25 dk: eleman 1953, parça 13, keşif 81, görüntü önbelleği 12000 KB, RSS 929 MB
-   - 29 dk: eleman 1254, parça 0, keşif 91, görüntü önbelleği 12000 KB, RSS 1054 MB
-   - 33 dk: eleman 2643, parça 0, keşif 105, görüntü önbelleği 12000 KB, RSS 1178 MB
-   - 38 dk: eleman 1292, parça 1, keşif 115, görüntü önbelleği 12000 KB, RSS 1233 MB
-   - 46 dk: eleman 2658, parça 0, keşif 144, görüntü önbelleği 12000 KB, RSS 1446 MB
-   - 50 dk: eleman 2660, parça 0, keşif 153, görüntü önbelleği 12000 KB, RSS 1559 MB

## leak_tracker

Sızıntı yok.
