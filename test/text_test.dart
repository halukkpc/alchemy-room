// Metinler: çeviriler, Türkçe büyük/küçük harf, arama ve sıralama.
import 'package:alchemy_room/strings.dart';
import 'package:alchemy_room/theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('bütün diller aynı metin anahtarlarına sahip ve boş metin yok', () {
    final keys = translations('tr').keys.toSet();
    for (final lang in languageNames.keys) {
      expect(translations(lang).keys.toSet(), keys, reason: lang);
      expect(
        translations(lang).entries
            .where((e) => e.value.trim().isEmpty)
            .map((e) => e.key),
        isEmpty,
        reason: lang,
      );
    }
    // Kodda adıyla kurulan anahtarlar (kategori, katman, evre) da var olmalı.
    for (final lang in languageNames.keys) {
      final keys = translations(lang).keys.toSet();
      expect(
        [
          for (final c in book.categories) 'cat.$c',
          for (var i = 0; i <= 6; i++) 'layer.$i',
          for (final o in book.opus) 'opus.${o.id}',
        ].where((k) => !keys.contains(k)),
        isEmpty,
        reason: lang,
      );
    }
  });

  test('arama Türkçe I/ı harflerini eşler', () {
    for (final q in ['ışık', 'IŞIK', 'Işık', 'işik']) {
      expect(searchKey('Light Işık').contains(searchKey(q)), isTrue, reason: q);
    }
    expect(searchKey('Hayat İksiri').contains(searchKey('iksir')), isTrue);
    expect(searchKey('Iron Demir').contains(searchKey('iron')), isTrue);
  });

  test('büyük harf dile göre: Türkçede i → İ, ı → I', () {
    expect(upper('tr', 'Ses ve his'), 'SES VE HİS');
    expect(upper('tr', 'Işık ve İksir'), 'IŞIK VE İKSİR');
    expect(upper('en', 'Iron fire'), 'IRON FIRE');
  });

  test('Yunanca büyük harfte vurgu kalkar', () {
    expect(upper('el', 'Ρυθμίσεις ήχου'), 'ΡΥΘΜΙΣΕΙΣ ΗΧΟΥ');
    expect(upper('el', 'ΐ ΰ'), 'Ϊ Ϋ');
  });

  test('arama vurguları yok sayar, Türkçe harfleri ayırır', () {
    expect(searchKey('Café Νερό').contains(searchKey('cafe νερο')), isTrue);
    expect(searchKey('Ёлка').contains(searchKey('елка')), isTrue);
    expect(searchKey('Şarap').contains(searchKey('sarap')), isFalse);
    // Japonca evre adlarındaki görünmez birleştirici aramayı bozmaz.
    expect(searchKey('黄\u2060化').contains(searchKey('黄化')), isTrue);
  });

  test('A–Z: Türkçe harfler kendi yerinde sıralanır', () {
    final words = ['Zaman', 'Çamur', 'Işık', 'İnsan', 'Hava', 'Şarap', 'Su'];
    words.sort((a, b) => compareText('tr', a, b));
    expect(words, ['Çamur', 'Hava', 'Işık', 'İnsan', 'Su', 'Şarap', 'Zaman']);
    final en = ['water', 'Air', 'fire', 'Earth'];
    en.sort((a, b) => compareText('en', a, b));
    expect(en, ['Air', 'Earth', 'fire', 'water']);
    final fr = ['Été', 'eau', 'Fer', 'école'];
    fr.sort((a, b) => compareText('fr', a, b));
    expect(fr, ['eau', 'école', 'Été', 'Fer']);
  });

  test('tema emoji fontunu yedek yapmaz (boşluklar ondan çizilmesin)', () {
    final t = buildTheme().textTheme;
    for (final style in [t.bodyMedium!, t.bodyLarge!, t.titleMedium!]) {
      expect(style.fontFamilyFallback ?? const [], isNot(contains(emojiFont)));
    }
  });
}
