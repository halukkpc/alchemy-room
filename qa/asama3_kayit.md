# Aşama 3 – Kayıt saldırısı (otomatik çıktı)

`flutter test test/qa/save_attack_test.dart --dart-define=QA_REPORT=true` üretir. "Keşif": açılıp bir birleştirme yapıldıktan sonraki keşif sayısı (yeni oyun = 5). "Bozuk kayıt duruyor": ilk kayıttan sonra eski metin hâlâ depoda mı.

| Durum | Çöktü | Keşif | Bozuk kayıt duruyor | Not |
|---|---|---|---|---|
| boş metin | hayır | 5 | evet |  |
| yalnızca boşluk | hayır | 5 | evet |  |
| null | hayır | 5 | evet |  |
| dizi | hayır | 5 | evet |  |
| sayı | hayır | 5 | evet |  |
| BOM + geçerli kayıt | hayır | 120 | evet |  |
| iç içe 100 bin dizi | hayır | 5 | evet |  |
| aynı anahtar iki kez (son kazanır) | hayır | 120 | evet |  |
| yarım JSON (2184 kesim noktası, gerçek kayıt 120 keşif) | 0 kez | 51 kesimde ilerlemenin tamamı gitti | 2184 kesimde | kesik kayıttan hiçbir şey kurtarılmıyor |
| found metin | hayır | 5 | hayır |  |
| found nesne | hayır | 5 | hayır |  |
| found içinde sayı/null/dizi karışık | hayır | 120 | evet |  |
| fresh sayı | hayır | 120 | evet |  |
| hints dizi | hayır | 120 | evet |  |
| charges metin "3" | hayır | 120 | evet |  |
| charges 3.0 (ondalık) | hayır | 120 | evet | hak: 3 |
| adFree "true" metin | hayır | 120 | evet | adFree: false |
| adFree 1 | hayır | 120 | evet | adFree: false |
| settings null | hayır | 120 | evet |  |
| lang "İ" | hayır | 120 | evet |  |
| lang emoji | hayır | 120 | evet |  |
| size "xl", haptic "max" | hayır | 120 | evet |  |
| charges -5 | hayır | 120 | evet | hak 0, ilerleme 0, evre gösterildi 0 |
| charges 2^62 | hayır | 120 | evet | hak 9999, ilerleme 0, evre gösterildi 0 |
| charges 1e30 | hayır | 120 | evet | hak 3, ilerleme 0, evre gösterildi 0 |
| progress 999 | hayır | 120 | evet | hak 1, ilerleme 9, evre gösterildi 0 |
| opusShown -3 | hayır | 120 | evet | hak 13, ilerleme 6, evre gösterildi 0 |
| opusShown 99 | hayır | 120 | evet | hak 13, ilerleme 6, evre gösterildi 0 |
| adsSinceOffer -1 | hayır | 120 | evet | hak 13, ilerleme 6, evre gösterildi 0 |
| steam 10.000 kez | hayır | 5 | evet | hak 13, ilerleme 6, evre gösterildi 0 |
| yalnızca var olmayan kimlikler | hayır | 5 | hayır | hak 13, ilerleme 7, evre gösterildi 0 |
| Türkçe/emoji kimlik ve tek vekil karakter | hayır | 5 | hayır | hak 13, ilerleme 7, evre gösterildi 0 |
| version 999 (gelecek) | hayır | 120 | evet | ilerleme okundu |
| version -1 (çok eski) | hayır | 120 | evet | ilerleme okundu |
| gelecekteki sarmalanmış biçim {v:2,data:{…}} | hayır | 5 | evet | ilerleme okunmadı, üzerine yazıldı |
| gelecekteki alan adı (found → items) | hayır | 5 | hayır | ilerleme okunmadı, üzerine yazıldı |
| mojibake (Türkçe + emoji) | hayır | 120 | evet | keşif 120/120 |
| simya.v1 sayı | hayır | 5 | evet |  |
| simya.v1 metin listesi | hayır | 5 | evet |  |
| simya.v1 bool | hayır | 5 | evet |  |
| simya.adFree metin "true" | hayır | 120 | evet |  |
| simya.adFree sayı 1 | hayır | 120 | evet |  |
| 10 MB çöp alan | hayır | 120 | evet | 56 ms |
| disk dolu, sonra öldü | hayır | 4 (2 keşif kayıp) | - | oyuncu tezgâhta bir kez uyarılıyor ("saveFail"); yer açılınca her şey yazılır |
| yazma istisna fırlatır | hayır | - | - | 0 yakalanmamış asenkron hata |
| yazma sırasında ölüm (40 bekleyen yazmanın 23'ü bitti) | hayır | 27 | - | son 17 keşif kayıp; kayıt yarım değil, tam bir eski an |
| kurtarma: kaydın ilk yarısı | hayır | 121 | evet (simya.v1.bozuk) | 116 keşif kurtarıldı, "saveRecovered" notu |
| kayıt sürümü v2 (gelecek) | hayır | 120 | evet | okundu, salt okunur; oyuncuya "saveNewer" notu |
| elle: bütün öğeler açık | hayır | 383 | evet | kazanıldı: true, evre 5, gösterilen 5; hiçbir denetim yok |
| elle: simya.adFree = true | hayır | 120 | evet | reklamsız: true; mağazadan doğrulanmıyor |
