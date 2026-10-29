# Aşama 1 – Tarif grafı (otomatik çıktı)

`flutter test test/qa/graph_test.dart --dart-define=QA_REPORT=true` üretir; elle düzenlemeyin.

## Ham dosya

- Öğe: 383, tarif satırı: 1718, yüklenen tarif: 1718
- Yinelenen öğe kimliği: yok
- Var olmayan kimliğe işaret eden tarif: yok
- Birden çok tanımlı çift (A+B / B+A dahil): yok
- Kendi girdisini veren tarif: yok
- Tanımsız kategorili öğe (katmanı sessizce 1 olur): yok
- Ulaşılamaz eşik (≥ öğe sayısı): yok
- Dosyası olmayan görsel: yok

## Adlar

- Diller: 10; sorun: yok
- En uzun Türkçe ad: "Citrinitas (Sararma)" (20 harf)

## Kilitlenme

- Temel öğelerden kurallarla ulaşılan en küçük sabit nokta: 383/383 öğe. Eksik: yok → hiçbir durumda takılma olmaz

## Rastgele oyunlar (100 seed)

- Takılma: yok. En dar an: 1 seçenek (seed 0, 382. öğede: {bicycle})
- İpucu sorulan adım: 37607; "öneri yok" dönen: 0
- Yapılamayan tarif öneren ipucu: yok

## Daraltan oyuncu

- Takılma: yok. En dar an: 1 seçenek, 366 keşifteyken
- İpucunun "öneri yok" dediği en uzun ardışık adım: 0

## Felsefe Taşı yolları

- Kilit olmasaydı en küçük tarif kümesi (üst sınır): 30 keşif: Çamur, Lav, Taş, Kum, Kil, Enerji, Bataklık, Yaşam, Golem, İnsan, Metal, Elektrik, Cam, Ampul, Fikir, Felsefe, Bitki, Ağaç, Kömür, Çömlek, Pota, Nigredo (Kararma), Albedo (Ağarma), Buhar, Bulut, Gökyüzü, Güneş, Citrinitas (Sararma), Rubedo (Kızıllaşma), Felsefe Taşı
- Gerçek kurallarla en kısa: 51 keşif (alt sınır 51, yani kesin en kısa). Sıra: Enerji → Lav → Çamur → Buhar → Taş → Kum → Kil → Bataklık → Bulut → Gökyüzü → Güneş → Metal → Cam → Elektrik → Yaşam → Bitki → Ağaç → Kömür → Golem → İnsan → Çömlek → Ampul → Fikir → Felsefe → Pota → Rüzgâr → Kara → Göl → Toz → Duman → Sis → Dağ → Yanardağ → Çöl → Kıta → Orman → Deniz → Ada → Kumsal → Okyanus → Nehir → Şelale → Yağmur → Fırtına → Şimşek → Kar → Nigredo (Kararma) → Albedo (Ağarma) → Citrinitas (Sararma) → Rubedo (Kızıllaşma) → Felsefe Taşı
- En uzun: Taş'tan önce 378 keşif, Taş 379. keşif
- Yalnızca Taş'tan sonra yapılabilenler (oyun sonu içeriği): 
- Taş'ın derinliği: 13 tur; en derin öğe Felsefe Taşı (13 tur)

## Graf yapısı

- Hiçbir tarife girmeyen (çıkmaz) öğe: 32: Kum Fırtınası, Amip, Kuyu, Köprü, Çit, Kızak, Pazar, Müzisyen, Pasta, Salata, Baklava, Çay, Pilav, Saat, Video Oyunu, Denizaltı, Balon, Deniz Feneri, Dondurma, Pizza, Reçel, Döner, Gazete, Kristal Küre, Zombi, Mumya, Kurt Adam, Tek Boynuzlu At, Uzaylı, Kutup Işıkları, Astronot, Hayat İksiri
- Tek tarifle yapılan öğe: 0
- Sonucu temel öğe olan tarif: yok
- Döngü (birbirini yapan öğe grupları): 8 grup; en büyüğü 299 öğe. Keşif bir küme olduğu için döngüler sonsuz döngü yaratmaz; yalnızca zaten bilinen sonucu verir.

## N×N tarama

- 383 öğe → 73536 sırasız çift (kendisiyle dahil); sonuç veren 1718 (%2.34). A+B ≠ B+A: yok
