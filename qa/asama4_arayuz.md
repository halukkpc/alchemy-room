# Aşama 4 – Arayüz stresi (otomatik çıktı)

`flutter test test/qa/ui_stress_test.dart --dart-define=QA_REPORT=true` üretir.

- Aynı karede iki bırakma: yalnızca ilk parmak birleştirdi (Lav); çökme yok.
- Sonuç belirmeden aynı yere bırakılan parça: çökme yok; iki parça 104 px aralıkla duruyor (üst üste binme yok).
- Kutlama ekranının altında süren sürükleme: birleştirme yapmadı.
- Evre açan birleştirme + 40 kez geri tuşu: açılan kutlamalar {obsidian, nigredo} (geri tuşu her birini ilk karede kapattı); son ekran ana ekran; bekleyen kutlama yok.
- 260 parça: koyma 1188 ms; sürükleme karesi (test ortamı, cihaz değil) medyan 0 ms, en kötü 0 ms; çökme yok.
