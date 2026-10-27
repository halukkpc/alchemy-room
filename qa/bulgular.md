# Bulgular (çalışma listesi; sonda QA_RAPORU.md'ye taşınacak)

| # | Aşama | Başlık | Önem | Test |
|---|---|---|---|---|
| B1 | 2 | Gösterilen ipucu kaydedilmiyor: yeniden açılışta aynı ipucu için tekrar hak harcanıyor | Orta | property_test P4b |
| B2 | 2 | Hakkı bitmiş oyuncu reklamla aldığı ipucu için açılıştan sonra yeniden reklam izliyor (B1'in sonucu) | Orta | property_test P4c |
| B3 | 2 | `GameState.combine` girdilerin bulunmuş olduğunu denetlemiyor (Taş yokken Taş+Su → İksir); bugün arayüzden tetiklenemiyor | Düşük | property_test P2b |
| D1 | 1 | 32 öğe hiçbir tarife girmiyor (çıkmaz) | Düşük (tasarım) | graph_test |
| D2 | 1 | Taş'tan sonra açılan içerik yok | Düşük (tasarım) | graph_test |
| D3 | 1 | Zamanla açılan evreler (Kararma…) hiç ipucu olarak önerilmiyor | Düşük (tasarım) | graph_test |
| D4 | 1 | Geç oyunda (366. keşif) tek yapılabilir tarife inilebiliyor | Düşük | graph_test |

## B1/B2 ayrıntı
- Tekrar: yeni oyun → ipucu al (hak 3→2) → uygulamayı kapat/aç → ipucuna bas → hak 2→1 (aynı ipucu).
- Beklenen: çözülmemiş gösterilmiş ipucu ücretsiz kalır. Gerçek: `_activeHintKey` `_save`'e yazılmıyor.
- Öneri: `hints` altına `active` alanı ekle, `_restore`'da hâlâ geçerliyse (sonuç bulunmamış, girdiler elde) geri yükle. Zorluk: kolay.

## B3 ayrıntı
- Tekrar: `newGame()` → `combine('philosopher_stone','water')` → `'elixir'`.
- Öneri: `combine`/`lockedUntil` içinde `has(a) && has(b)` şartı. Zorluk: çok kolay.
